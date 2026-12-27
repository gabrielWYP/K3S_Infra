"""Point-in-time historical backtesting and factor signal (Spearman IC) engine.

Strict zero look-ahead bias:
- At each annual rebalance date T (April 1st of 2019..2025), only SEC XBRL facts
  with `filed <= T` and `end <= T` are visible to the model.
- Historical prices are adjusted accurately for post-filing stock splits when computing
  point-in-time Market Cap, while forward returns use split+dividend adjusted closes.
"""

import argparse
from concurrent.futures import ThreadPoolExecutor, as_completed
import json
import math
import os
import threading
import time
from datetime import datetime, timedelta
from typing import Any, Dict, List, Optional, Tuple

from market_data import MarketDataClient
from metrics import FLOW_TAGS, INSTANT_TAGS, compute_company_metrics
from scoring import score_company
from sec_client import SecEdgarClient
from universe import BACKTEST35_USA, get_universe

DATA_DIR = os.environ.get(
    "EQUITY_RADAR_DATA_DIR",
    os.path.join(os.path.dirname(os.path.abspath(__file__)), "data"),
)
BACKTEST_RESULT_PATH = os.path.join(DATA_DIR, "backtest_latest.json")
BACKTEST_OOT_PATH = os.path.join(DATA_DIR, "backtest_oot_2014_2018.json")
SLIM_CACHE_DIR = os.path.join(DATA_DIR, "cache")

DEFAULT_YEARS = [2019, 2020, 2021, 2022, 2023, 2024, 2025]
HORIZONS = [1, 2, 3, 5]

# Candidate factors to test for predictive signal.
# direction = +1 means higher metric -> expected higher return;
# direction = -1 means lower metric (cheaper multiple / lower debt / buybacks) -> expected higher return.
FACTOR_SPECS: List[Dict[str, Any]] = [
    {"key": "score_global", "label": "Indice Global (Nuestro)", "group": "Indices", "dir": 1},
    {"key": "score_short", "label": "Indice 1-2 Anos (Nuestro)", "group": "Indices", "dir": 1},
    {"key": "score_long", "label": "Indice 5-10+ Anos (Nuestro)", "group": "Indices", "dir": 1},
    {"key": "pillar_valuation", "label": "Pilar Valoracion", "group": "Pilares", "dir": 1},
    {"key": "pillar_quality", "label": "Pilar Calidad / Moat", "group": "Pilares", "dir": 1},
    {"key": "pillar_health", "label": "Pilar Solidez Balance", "group": "Pilares", "dir": 1},
    {"key": "pillar_growth", "label": "Pilar Crecimiento", "group": "Pilares", "dir": 1},
    {"key": "roic", "label": "ROIC / ROE (Calidad)", "group": "Calidad", "dir": 1},
    {"key": "op_margin", "label": "Margen Operativo", "group": "Calidad", "dir": 1},
    {"key": "net_margin", "label": "Margen Neto", "group": "Calidad", "dir": 1},
    {"key": "fcf_conversion", "label": "Conversion a Caja (FCF/NI)", "group": "Calidad", "dir": 1},
    {"key": "rev_cagr_3y", "label": "Crecimiento Ingresos (3a)", "group": "Crecimiento", "dir": 1},
    {"key": "ni_cagr_3y", "label": "Crecimiento Utilidad (3a)", "group": "Crecimiento", "dir": 1},
    {"key": "fcf_cagr_3y", "label": "Crecimiento FCF (3a)", "group": "Crecimiento", "dir": 1},
    {"key": "pe", "label": "P/E Bajo (Barato)", "group": "Valoracion", "dir": -1},
    {"key": "peg", "label": "PEG Bajo (P/E vs Crecimiento)", "group": "Valoracion", "dir": -1},
    {"key": "rule_of_40", "label": "Regla del 40 (Crec + Margen)", "group": "Calidad", "dir": 1},
    {"key": "p_fcf", "label": "P/FCF Bajo (Barato)", "group": "Valoracion", "dir": -1},
    {"key": "fcf_yield", "label": "FCF Yield Alto", "group": "Valoracion", "dir": 1},
    {"key": "ps", "label": "P/S Bajo (Ingresos/Val)", "group": "Valoracion", "dir": -1},
    {"key": "ev_ebitda", "label": "EV/EBITDA Bajo", "group": "Valoracion", "dir": -1},
    {"key": "margin_of_safety", "label": "Margen de Seguridad DCF", "group": "Valoracion", "dir": 1},
    {"key": "net_debt_ebitda", "label": "Baja Deuda Neta/EBITDA", "group": "Solidez", "dir": -1},
    {"key": "share_change_3y", "label": "Recompras de Acciones (3a)", "group": "Solidez", "dir": -1},
    {"key": "return_1y", "label": "Momentum 12m Previo", "group": "Mercado", "dir": 1},
]

# Precompute the exact set of XBRL tags we need so point-in-time filtering is super fast
_USED_GAAP_TAGS = set()
for _lst in FLOW_TAGS.values():
    _USED_GAAP_TAGS.update(_lst)
for _lst in INSTANT_TAGS.values():
    _USED_GAAP_TAGS.update(_lst)


def _slim_facts(raw_facts: Dict[str, Any]) -> Dict[str, Any]:
    """Keep only tags used by metrics.py so multi-year filtering runs in milliseconds."""
    out_gaap: Dict[str, Any] = {}
    us_gaap = (raw_facts.get("facts") or {}).get("us-gaap") or {}
    for tag in _USED_GAAP_TAGS:
        if tag in us_gaap:
            out_gaap[tag] = us_gaap[tag]
    dei = (raw_facts.get("facts") or {}).get("dei") or {}
    out_dei = {}
    if "EntityCommonStockSharesOutstanding" in dei:
        out_dei["EntityCommonStockSharesOutstanding"] = dei["EntityCommonStockSharesOutstanding"]
    return {"facts": {"us-gaap": out_gaap, "dei": out_dei}}


def _filter_facts_as_of(slim_facts: Dict[str, Any], as_of_date: str) -> Tuple[Dict[str, Any], str]:
    """Filter SEC XBRL facts strictly to `filed <= as_of_date` and `end <= as_of_date`.

    Returns (filtered_facts, latest_shares_filed_date).
    """
    filtered_ns: Dict[str, Any] = {}
    shares_filed_date = ""
    share_tags = set(FLOW_TAGS["diluted_shares"]) | set(INSTANT_TAGS["shares_instant"]) | {
        "EntityCommonStockSharesOutstanding"
    }

    for ns, tag_map in (slim_facts.get("facts") or {}).items():
        ns_out: Dict[str, Any] = {}
        for tag, tag_obj in tag_map.items():
            units_out: Dict[str, List[Dict[str, Any]]] = {}
            for unit, rows in (tag_obj.get("units") or {}).items():
                kept = []
                for r in rows:
                    filed = r.get("filed") or ""
                    end = r.get("end") or ""
                    if filed and filed <= as_of_date and end and end <= as_of_date:
                        kept.append(r)
                        if tag in share_tags and filed > shares_filed_date:
                            shares_filed_date = filed
                if kept:
                    units_out[unit] = kept
            if units_out:
                ns_out[tag] = {"units": units_out}
        filtered_ns[ns] = ns_out

    return {"facts": filtered_ns}, (shares_filed_date or as_of_date)


def _find_price_bar(prices: List[Dict[str, Any]], target_date: str, max_days_gap: int = 20) -> Optional[Dict[str, Any]]:
    """Find latest weekly bar on or before target_date (or closest within tolerance)."""
    if not prices:
        return None
    target_dt = datetime.strptime(target_date, "%Y-%m-%d")
    best = None
    best_diff = 9999
    for bar in prices:
        b_dt = datetime.strptime(bar["date"], "%Y-%m-%d")
        diff = (target_dt - b_dt).days
        if 0 <= diff <= max_days_gap and diff < best_diff:
            best = bar
            best_diff = diff
    if best is not None:
        return best
    # Fallback: closest bar within +/- max_days_gap
    for bar in prices:
        b_dt = datetime.strptime(bar["date"], "%Y-%m-%d")
        diff = abs((target_dt - b_dt).days)
        if diff <= max_days_gap and diff < best_diff:
            best = bar
            best_diff = diff
    return best


def _build_pit_quote(
    ticker: str,
    hist: Dict[str, Any],
    as_of_date: str,
    shares_filed_date: str,
) -> Optional[Dict[str, Any]]:
    """Construct point-in-time quote matching the share basis as of shares_filed_date."""
    prices = hist.get("prices") or []
    splits = hist.get("splits") or []

    bar = _find_price_bar(prices, as_of_date, max_days_gap=20)
    if not bar:
        return None

    # Unadjust Yahoo's split-adjusted close back to the share-count basis of `shares_filed_date`
    split_factor = 1.0
    for sp in splits:
        if sp["date"] > shares_filed_date:
            split_factor *= float(sp["ratio"])

    unadj_price = bar["close"] * split_factor

    # 52-week trailing window (in adjusted close for clean relative position & 1y momentum)
    dt_as_of = datetime.strptime(as_of_date, "%Y-%m-%d")
    dt_1y_ago = (dt_as_of - timedelta(days=365)).strftime("%Y-%m-%d")
    trail = [p["adjclose"] for p in prices if dt_1y_ago <= p["date"] <= as_of_date]

    bar_1y = _find_price_bar(prices, dt_1y_ago, max_days_gap=25)
    ret_1y = (
        (bar["adjclose"] / bar_1y["adjclose"] - 1.0)
        if (bar_1y and bar_1y["adjclose"] > 0)
        else None
    )

    h52 = max(trail) * split_factor if trail else unadj_price
    l52 = min(trail) * split_factor if trail else unadj_price

    return {
        "ticker": ticker,
        "source": "yahoo_pit",
        "price": round(unadj_price, 4),
        "adjclose_at_t": bar["adjclose"],
        "high_52w": round(h52, 4),
        "low_52w": round(l52, 4),
        "return_1y": round(ret_1y, 4) if ret_1y is not None else None,
        "price_history": [],
    }


def _rank_values(vals: List[float]) -> List[float]:
    """Average-tie ranks for Spearman rank correlation."""
    n = len(vals)
    indexed = sorted(enumerate(vals), key=lambda x: x[1])
    ranks = [0.0] * n
    i = 0
    while i < n:
        j = i
        while j + 1 < n and indexed[j + 1][1] == indexed[i][1]:
            j += 1
        avg_rank = (i + j) / 2.0 + 1.0
        for k in range(i, j + 1):
            ranks[indexed[k][0]] = avg_rank
        i = j + 1
    return ranks


def _spearman_corr(xs: List[float], ys: List[float]) -> Optional[float]:
    n = len(xs)
    if n < 5:
        return None
    rx = _rank_values(xs)
    ry = _rank_values(ys)
    mx = sum(rx) / n
    my = sum(ry) / n
    num = sum((a - mx) * (b - my) for a, b in zip(rx, ry))
    dx = math.sqrt(sum((a - mx) ** 2 for a in rx))
    dy = math.sqrt(sum((b - my) ** 2 for b in ry))
    if dx == 0 or dy == 0:
        return None
    return num / (dx * dy)


def _mean(vals: List[float]) -> Optional[float]:
    return (sum(vals) / len(vals)) if vals else None


def _extract_factor_map(rec: Dict[str, Any]) -> Dict[str, Optional[float]]:
    sc = rec["scoring"]
    return {
        "score_global": sc["scores"]["global"],
        "score_short": sc["scores"]["short"],
        "score_long": sc["scores"]["long"],
        "pillar_valuation": sc["pillars"]["valuation"],
        "pillar_quality": sc["pillars"]["quality"],
        "pillar_health": sc["pillars"]["health"],
        "pillar_growth": sc["pillars"]["growth"],
        "roic": rec.get("roic"),
        "op_margin": rec.get("op_margin"),
        "net_margin": rec.get("net_margin"),
        "fcf_conversion": rec.get("fcf_conversion"),
        "rev_cagr_3y": rec.get("rev_cagr_3y"),
        "ni_cagr_3y": rec.get("ni_cagr_3y"),
        "fcf_cagr_3y": rec.get("fcf_cagr_3y"),
        "pe": rec.get("pe"),
        "peg": rec.get("peg"),
        "rule_of_40": rec.get("rule_of_40"),
        "p_fcf": rec.get("p_fcf"),
        "fcf_yield": rec.get("fcf_yield"),
        "ps": rec.get("ps"),
        "ev_ebitda": rec.get("ev_ebitda"),
        "margin_of_safety": rec.get("margin_of_safety"),
        "net_debt_ebitda": rec.get("net_debt_ebitda"),
        "share_change_3y": rec.get("share_change_3y"),
        "return_1y": rec.get("return_1y"),
    }


def _evaluate_index_strategy(
    observations: List[Dict[str, Any]],
    spy_returns: Dict[str, Dict[int, Optional[float]]],
    score_key: str,
    years: List[int],
) -> Dict[str, Any]:
    """Evaluate Top quartile vs Bottom quartile vs Equal-Weight vs SPY across horizons."""
    by_horizon: Dict[str, Any] = {}

    for h in HORIZONS:
        ret_field = f"fwd_{h}y"
        yearly_rows: List[Dict[str, Any]] = []
        top_rets_all: List[float] = []
        mid_rets_all: List[float] = []
        bot_rets_all: List[float] = []
        ew_rets_all: List[float] = []
        spy_rets_all: List[float] = []
        ics: List[float] = []

        for yr in years:
            as_of = f"{yr}-04-01"
            cohort = [
                o
                for o in observations
                if o["year"] == yr
                and o["factors"].get(score_key) is not None
                and o.get(ret_field) is not None
            ]
            if len(cohort) < 6:
                continue

            cohort.sort(key=lambda x: x["factors"][score_key], reverse=True)
            q_size = max(2, round(len(cohort) * 0.25))
            top_grp = cohort[:q_size]
            bot_grp = cohort[-q_size:]
            mid_grp = cohort[q_size:-q_size] if len(cohort) > 2 * q_size else cohort

            top_avg = _mean([x[ret_field] for x in top_grp])
            mid_avg = _mean([x[ret_field] for x in mid_grp])
            bot_avg = _mean([x[ret_field] for x in bot_grp])
            ew_avg = _mean([x[ret_field] for x in cohort])
            spy_r = (spy_returns.get(as_of) or {}).get(h)

            ic = _spearman_corr(
                [x["factors"][score_key] for x in cohort],
                [x[ret_field] for x in cohort],
            )
            if ic is not None:
                ics.append(ic)

            top_rets_all.append(top_avg)
            mid_rets_all.append(mid_avg)
            bot_rets_all.append(bot_avg)
            ew_rets_all.append(ew_avg)
            if spy_r is not None:
                spy_rets_all.append(spy_r)

            yearly_rows.append(
                {
                    "year": yr,
                    "as_of": as_of,
                    "n": len(cohort),
                    "top_return": round(top_avg, 4),
                    "mid_return": round(mid_avg, 4),
                    "bottom_return": round(bot_avg, 4),
                    "ew_return": round(ew_avg, 4),
                    "spy_return": round(spy_r, 4) if spy_r is not None else None,
                    "spread": round(top_avg - bot_avg, 4),
                    "ic": round(ic, 3) if ic is not None else None,
                    "top_tickers": [x["ticker"] for x in top_grp[:5]],
                    "bottom_tickers": [x["ticker"] for x in reversed(bot_grp[-5:])],
                }
            )

        wins_vs_bottom = sum(1 for r in yearly_rows if r["spread"] > 0)
        wins_vs_spy = sum(
            1 for r in yearly_rows if r["spy_return"] is not None and r["top_return"] > r["spy_return"]
        )

        # Compounded 1-year rebalanced equity curve (base 100) for h == 1
        equity_curve = []
        if h == 1 and yearly_rows:
            eq_top, eq_bot, eq_ew, eq_spy = 100.0, 100.0, 100.0, 100.0
            equity_curve.append(
                {"label": str(yearly_rows[0]["year"]), "top": 100.0, "bottom": 100.0, "ew": 100.0, "spy": 100.0}
            )
            for row in yearly_rows:
                eq_top *= 1.0 + row["top_return"]
                eq_bot *= 1.0 + row["bottom_return"]
                eq_ew *= 1.0 + row["ew_return"]
                if row["spy_return"] is not None:
                    eq_spy *= 1.0 + row["spy_return"]
                equity_curve.append(
                    {
                        "label": str(row["year"] + 1),
                        "top": round(eq_top, 1),
                        "bottom": round(eq_bot, 1),
                        "ew": round(eq_ew, 1),
                        "spy": round(eq_spy, 1),
                    }
                )

        avg_top = _mean(top_rets_all)
        avg_bot = _mean(bot_rets_all)
        by_horizon[f"{h}y"] = {
            "horizon_years": h,
            "cohorts": len(yearly_rows),
            "avg_top": round(avg_top, 4) if avg_top is not None else None,
            "avg_mid": round(_mean(mid_rets_all), 4) if mid_rets_all else None,
            "avg_bottom": round(avg_bot, 4) if avg_bot is not None else None,
            "avg_ew": round(_mean(ew_rets_all), 4) if ew_rets_all else None,
            "avg_spy": round(_mean(spy_rets_all), 4) if spy_rets_all else None,
            "avg_spread": round(avg_top - avg_bot, 4) if (avg_top is not None and avg_bot is not None) else None,
            "mean_ic": round(_mean(ics), 3) if ics else None,
            "win_rate_vs_bottom": round(wins_vs_bottom / len(yearly_rows), 3) if yearly_rows else None,
            "win_rate_vs_spy": round(wins_vs_spy / len(yearly_rows), 3) if yearly_rows else None,
            "yearly": yearly_rows,
            "equity_curve": equity_curve,
        }

    return by_horizon


def _evaluate_all_factors(observations: List[Dict[str, Any]], years: List[int]) -> Dict[str, List[Dict[str, Any]]]:
    """Compute Spearman Rank IC, Top-vs-Bottom Spread, and Hit Rate for every factor."""
    results_by_horizon: Dict[str, List[Dict[str, Any]]] = {}

    for h in HORIZONS:
        ret_field = f"fwd_{h}y"
        factor_rows: List[Dict[str, Any]] = []

        for spec in FACTOR_SPECS:
            fkey = spec["key"]
            direction = spec["dir"]
            ics: List[float] = []
            spreads: List[float] = []
            top_rets: List[float] = []
            bot_rets: List[float] = []

            for yr in years:
                cohort = [
                    o
                    for o in observations
                    if o["year"] == yr
                    and o["factors"].get(fkey) is not None
                    and o.get(ret_field) is not None
                ]
                if len(cohort) < 6:
                    continue

                # Oriented signal: higher = theoretically better
                oriented = [(o["factors"][fkey] * direction, o[ret_field]) for o in cohort]
                ic = _spearman_corr([x[0] for x in oriented], [x[1] for x in oriented])
                if ic is not None:
                    ics.append(ic)

                oriented.sort(key=lambda x: x[0], reverse=True)
                q = max(2, round(len(oriented) * 0.25))
                t_avg = _mean([x[1] for x in oriented[:q]])
                b_avg = _mean([x[1] for x in oriented[-q:]])
                if t_avg is not None and b_avg is not None:
                    top_rets.append(t_avg)
                    bot_rets.append(b_avg)
                    spreads.append(t_avg - b_avg)

            mean_ic = _mean(ics)
            mean_spread = _mean(spreads)
            hit_rate = (sum(1 for x in ics if x > 0) / len(ics)) if ics else None

            if mean_ic is None:
                signal_label = "Datos insuficientes"
                signal_tone = "neutral"
            elif mean_ic >= 0.15:
                signal_label = "Señal Fuerte"
                signal_tone = "emerald"
            elif mean_ic >= 0.06:
                signal_label = "Señal Moderada"
                signal_tone = "amber"
            elif mean_ic > -0.06:
                signal_label = "Ruido / Neutra"
                signal_tone = "neutral"
            else:
                signal_label = "Invertida en este periodo"
                signal_tone = "rose"

            factor_rows.append(
                {
                    "key": fkey,
                    "label": spec["label"],
                    "group": spec["group"],
                    "direction": "Mayor es mejor" if direction == 1 else "Menor es mejor",
                    "cohorts": len(ics),
                    "mean_ic": round(mean_ic, 3) if mean_ic is not None else None,
                    "avg_top": round(_mean(top_rets), 4) if top_rets else None,
                    "avg_bottom": round(_mean(bot_rets), 4) if bot_rets else None,
                    "avg_spread": round(mean_spread, 4) if mean_spread is not None else None,
                    "hit_rate": round(hit_rate, 3) if hit_rate is not None else None,
                    "signal_label": signal_label,
                    "signal_tone": signal_tone,
                }
            )

        factor_rows.sort(key=lambda r: (r["mean_ic"] if r["mean_ic"] is not None else -9.0), reverse=True)
        results_by_horizon[f"{h}y"] = factor_rows

    return results_by_horizon


def _build_insights(
    indices_eval: Dict[str, Any],
    factor_eval: Dict[str, List[Dict[str, Any]]],
    universe_name: str,
    n_companies: int,
) -> List[str]:
    insights: List[str] = []

    g1 = indices_eval["global"]["1y"]
    g3 = indices_eval["global"]["3y"]
    l3 = indices_eval["long"]["3y"]

    if g1.get("avg_spread") is not None:
        sp1 = g1["avg_spread"] * 100
        wr1 = (g1.get("win_rate_vs_bottom") or 0) * 100
        insights.append(
            f"A 1 año (rebalanceo anual 2019-2025), el cuartil Top del Índice Global rindió "
            f"{g1['avg_top']*100:+.1f}% vs {g1['avg_bottom']*100:+.1f}% del cuartil Bottom "
            f"(diferencial de {sp1:+.1f} pts, ganando en el {wr1:.0f}% de los años)."
        )

    if g3.get("avg_spread") is not None:
        sp3 = g3["avg_spread"] * 100
        insights.append(
            f"A 3 años, el Índice Global generó un spread acumulado de {sp3:+.1f} pts entre Top Comprar "
            f"({g3['avg_top']*100:+.1f}%) y No Comprar ({g3['avg_bottom']*100:+.1f}%), y el Índice Largo Plazo "
            f"logró {l3['avg_top']*100:+.1f}% vs {l3['avg_bottom']*100:+.1f}%."
        )

    top_factors_3y = [
        f for f in factor_eval.get("3y", [])
        if f["group"] not in ("Indices", "Pilares") and f["mean_ic"] is not None
    ]
    if len(top_factors_3y) >= 3:
        best3 = ", ".join(f"{f['label']} (IC {f['mean_ic']:+.2f})" for f in top_factors_3y[:3])
        worst2 = ", ".join(f"{f['label']} (IC {f['mean_ic']:+.2f})" for f in top_factors_3y[-2:])
        insights.append(f"Señales individuales más fuertes a 3 años: {best3}.")
        insights.append(f"Métricas con señal más débil o invertida en 2019-2026: {worst2}.")

    insights.append(
        f"Nota científica (sesgo de supervivencia): este backtest cubre {n_companies} empresas actuales del "
        f"universo '{universe_name}' con datos estrictamente point-in-time (`filed <= fecha`). Sirve para medir "
        f"qué factores separaron ganadores de rezagados, pero no incluye empresas quebradas o expulsadas del S&P 500."
    )
    return insights


def _get_slim_facts(sec: SecEdgarClient, cik: str) -> Dict[str, Any]:
    """Load or build a compact (~40KB) cached subset of SEC XBRL facts for fast backtests."""
    cik10 = str(int(cik)).zfill(10)
    slim_path = os.path.join(SLIM_CACHE_DIR, f"slim_CIK{cik10}.json")
    raw_path = os.path.join(SLIM_CACHE_DIR, f"facts_CIK{cik10}.json")
    if os.path.exists(slim_path):
        if not os.path.exists(raw_path) or os.path.getmtime(slim_path) >= os.path.getmtime(raw_path):
            try:
                with open(slim_path, "r", encoding="utf-8") as f:
                    return json.load(f)
            except Exception:
                pass
    raw_facts = sec.get_company_facts(cik10, force=False)
    slim = _slim_facts(raw_facts)
    tmp = slim_path + ".tmp"
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump(slim, f)
    os.replace(tmp, slim_path)
    return slim


def run_backtest(
    universe_name: str = "backtest35",
    years: Optional[List[int]] = None,
    limit: Optional[int] = None,
    price_range: Optional[str] = None,
    out_path: Optional[str] = None,
    progress_cb: Optional[Any] = None,
) -> Dict[str, Any]:
    """Run full point-in-time historical backtest and persist results to JSON."""
    years = years or list(DEFAULT_YEARS)
    if price_range is None:
        price_range = "15y" if min(years) < 2018 else "10y"
    target_out = out_path or BACKTEST_RESULT_PATH
    sec = SecEdgarClient()
    market = MarketDataClient()
    companies = get_universe(universe_name, limit=limit)

    sec.get_ticker_map(force=False)

    # Fetch SPY benchmark history
    spy_hist = market.get_long_history("SPY", range_str=price_range)
    spy_prices = spy_hist["prices"]
    spy_returns: Dict[str, Dict[int, Optional[float]]] = {}
    for yr in years:
        as_of = f"{yr}-04-01"
        b0 = _find_price_bar(spy_prices, as_of, max_days_gap=20)
        spy_returns[as_of] = {}
        for h in HORIZONS:
            b1 = _find_price_bar(spy_prices, f"{yr + h}-04-01", max_days_gap=20)
            if b0 and b1 and b0["adjclose"] > 0:
                spy_returns[as_of][h] = b1["adjclose"] / b0["adjclose"] - 1.0
            else:
                spy_returns[as_of][h] = None

    observations: List[Dict[str, Any]] = []
    loaded_tickers: List[str] = []
    errors: List[Dict[str, str]] = []
    total = len(companies)
    done_count = 0
    progress_lock = threading.Lock()

    def _process_company(meta: Dict[str, Any]) -> Tuple[str, List[Dict[str, Any]], Optional[str]]:
        sym = meta["ticker"]
        try:
            cik = sec.resolve_cik(sym)
            if not cik:
                raise ValueError("CIK no encontrado")
            slim = _get_slim_facts(sec, cik)
            hist = market.get_long_history(sym, range_str=price_range)
            prices = hist["prices"]

            comp_obs: List[Dict[str, Any]] = []
            for yr in years:
                as_of = f"{yr}-04-01"
                pit_facts, shares_filed = _filter_facts_as_of(slim, as_of)
                pit_quote = _build_pit_quote(sym, hist, as_of, shares_filed)
                if not pit_quote:
                    continue

                dummy_filings = {"cik": cik, "entity_name": meta["name"]}
                m = compute_company_metrics(meta, pit_facts, dummy_filings, pit_quote)
                if not m.get("market_cap") or not m.get("revenue_ttm"):
                    continue
                sc = score_company(m)
                m["scoring"] = sc

                adj0 = pit_quote["adjclose_at_t"]
                obs: Dict[str, Any] = {
                    "ticker": sym,
                    "name": meta["name"],
                    "sector": meta["sector"],
                    "year": yr,
                    "as_of": as_of,
                    "price_unadj": pit_quote["price"],
                    "factors": _extract_factor_map(m),
                }
                for h in HORIZONS:
                    b1 = _find_price_bar(prices, f"{yr + h}-04-01", max_days_gap=20)
                    if b1 and adj0 > 0:
                        obs[f"fwd_{h}y"] = round(b1["adjclose"] / adj0 - 1.0, 4)
                    else:
                        obs[f"fwd_{h}y"] = None

                comp_obs.append(obs)

            return sym, comp_obs, None
        except Exception as exc:
            return sym, [], str(exc)

    workers = 6 if total > 20 else 4
    with ThreadPoolExecutor(max_workers=workers) as pool:
        future_map = {pool.submit(_process_company, meta): meta["ticker"] for meta in companies}
        for fut in as_completed(future_map):
            sym, comp_obs, err = fut.result()
            with progress_lock:
                done_count += 1
                if err is None:
                    loaded_tickers.append(sym)
                    observations.extend(comp_obs)
                    if progress_cb:
                        progress_cb(done_count, total, sym, "ok")
                else:
                    errors.append({"ticker": sym, "error": err})
                    if progress_cb:
                        progress_cb(done_count, total, sym, f"error: {err}")

    indices_eval = {
        "global": _evaluate_index_strategy(observations, spy_returns, "score_global", years),
        "short": _evaluate_index_strategy(observations, spy_returns, "score_short", years),
        "long": _evaluate_index_strategy(observations, spy_returns, "score_long", years),
    }
    factor_eval = _evaluate_all_factors(observations, years)
    insights = _build_insights(indices_eval, factor_eval, universe_name, len(loaded_tickers))

    # Strict Out-of-Sample check: exclude the 35 calibration companies when testing full S&P 500
    calibration_set = {c["ticker"] for c in BACKTEST35_USA}
    oos_obs = [o for o in observations if o["ticker"] not in calibration_set]
    oos_tickers = sorted({o["ticker"] for o in oos_obs})
    out_of_sample = None
    if len(oos_tickers) >= 25:
        oos_indices = {
            "global": _evaluate_index_strategy(oos_obs, spy_returns, "score_global", years),
            "short": _evaluate_index_strategy(oos_obs, spy_returns, "score_short", years),
            "long": _evaluate_index_strategy(oos_obs, spy_returns, "score_long", years),
        }
        out_of_sample = {
            "companies_count": len(oos_tickers),
            "observations_count": len(oos_obs),
            "indices": oos_indices,
        }
        g3_oos = oos_indices["global"]["3y"]
        g5_oos = oos_indices["global"]["5y"]
        if g3_oos.get("avg_spread") is not None and g5_oos.get("avg_spread") is not None:
            insights.insert(
                0,
                f"Validación sobre las {len(oos_tickers)} empresas del S&P 500 fuera de la muestra inicial de 35: "
                f"el Índice Global v3 logró spread de {g3_oos['avg_spread']*100:+.1f} pts a 3 años (IC {g3_oos['mean_ic']:+.2f}) "
                f"y {g5_oos['avg_spread']*100:+.1f} pts a 5 años (IC {g5_oos['mean_ic']:+.2f}).",
            )

    result = {
        "generated_at": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
        "model_version": "v3-SP500-ValueGrowth",
        "universe": universe_name,
        "years": years,
        "horizons": [f"{h}y" for h in HORIZONS],
        "companies_count": len(loaded_tickers),
        "companies": sorted(loaded_tickers),
        "observations_count": len(observations),
        "errors": errors,
        "indices": indices_eval,
        "factors": factor_eval,
        "out_of_sample": out_of_sample,
        "insights": insights,
    }

    os.makedirs(DATA_DIR, exist_ok=True)
    tmp = target_out + ".tmp"
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump(result, f, ensure_ascii=False, indent=2)
    os.replace(tmp, target_out)
    return result


def load_saved_backtest(period: str = "recent") -> Optional[Dict[str, Any]]:
    path = BACKTEST_OOT_PATH if period == "oot_2014_2018" else BACKTEST_RESULT_PATH
    if not os.path.exists(path):
        return None
    try:
        with open(path, "r", encoding="utf-8") as f:
            return json.load(f)
    except Exception:
        return None


def _print_summary(res: Dict[str, Any]) -> None:
    print("\n" + "=" * 100)
    print(
        f"BACKTEST POINT-IN-TIME ({res['universe']} | {res['companies_count']} empresas | "
        f"{res['observations_count']} observaciones empresa-ano)"
    )
    print("=" * 100)

    for idx_name, label in [("global", "INDICE GLOBAL"), ("short", "INDICE 1-2 ANOS"), ("long", "INDICE 5-10+ ANOS")]:
        print(f"\n>>> {label}")
        print(f"{'HORIZ':<6} {'COHORT':>6} {'TOP 25%':>10} {'BOT 25%':>10} {'SPREAD':>10} {'SPY':>10} {'IC':>7} {'WIN%':>7}")
        for h in ["1y", "2y", "3y", "5y"]:
            d = res["indices"][idx_name][h]
            if not d["cohorts"]:
                continue
            spy_s = f"{d['avg_spy']*100:+.1f}%" if d["avg_spy"] is not None else "N/D"
            ic_s = f"{d['mean_ic']:+.3f}" if d["mean_ic"] is not None else "N/D"
            wr_s = f"{d['win_rate_vs_bottom']*100:.0f}%" if d["win_rate_vs_bottom"] is not None else "N/D"
            print(
                f"{h:<6} {d['cohorts']:>6} {d['avg_top']*100:>+9.1f}% {d['avg_bottom']*100:>+9.1f}% "
                f"{d['avg_spread']*100:>+9.1f}% {spy_s:>10} {ic_s:>7} {wr_s:>7}"
            )

    print("\n>>> RANKING DE SENAL POR METRICA (HORIZONTE 1 ANO vs 3 ANOS - Spearman Rank IC)")
    f1_map = {r["key"]: r for r in res["factors"]["1y"]}
    f3_rows = res["factors"]["3y"]
    print(f"{'METRICA':<30} {'GRUPO':<12} {'IC 1A':>8} {'SPR 1A':>9} {'IC 3A':>8} {'SPR 3A':>9}  {'DIAGNOSTICO 3A'}")
    print("-" * 100)
    for r3 in f3_rows:
        r1 = f1_map.get(r3["key"], {})
        ic1 = f"{r1['mean_ic']:+.3f}" if r1.get("mean_ic") is not None else "N/D"
        sp1 = f"{r1['avg_spread']*100:+.1f}%" if r1.get("avg_spread") is not None else "N/D"
        ic3 = f"{r3['mean_ic']:+.3f}" if r3.get("mean_ic") is not None else "N/D"
        sp3 = f"{r3['avg_spread']*100:+.1f}%" if r3.get("avg_spread") is not None else "N/D"
        print(f"{r3['label']:<30} {r3['group']:<12} {ic1:>8} {sp1:>9} {ic3:>8} {sp3:>9}  {r3['signal_label']}")

    print("\n>>> CONCLUSIONES AUTOMATICAS:")
    for line in res["insights"]:
        print(" -", line)
    print()


def main() -> int:
    parser = argparse.ArgumentParser(description="Backtest historico point-in-time (SEC EDGAR)")
    parser.add_argument("--universe", default="backtest35", help="top10, top25, backtest35, sp500")
    parser.add_argument("--limit", type=int, default=None, help="Limite opcional de empresas")
    parser.add_argument("--years", default=None, help="Anos separados por coma (ej. 2014,2015,2016,2017,2018)")
    parser.add_argument("--range", dest="price_range", default=None, help="Rango Yahoo (10y o 15y)")
    parser.add_argument("--out", default=None, help="Ruta JSON de salida")
    args = parser.parse_args()

    years = [int(x.strip()) for x in args.years.split(",") if x.strip()] if args.years else None

    def cb(idx: int, total: int, sym: str, status: str) -> None:
        if idx % 25 == 0 or idx == total or status != "ok" or total <= 40:
            print(f"[{idx}/{total}] {sym}: {status}", flush=True)

    res = run_backtest(
        universe_name=args.universe,
        years=years,
        limit=args.limit,
        price_range=args.price_range,
        out_path=args.out,
        progress_cb=cb,
    )
    _print_summary(res)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

"""Deterministic financial metrics extraction from SEC EDGAR XBRL facts + market quotes."""

from datetime import datetime
from typing import Any, Dict, List, Optional, Tuple

# Ordered candidate US-GAAP tags (highest priority first)
FLOW_TAGS: Dict[str, List[str]] = {
    "revenue": [
        "RevenueFromContractWithCustomerExcludingAssessedTax",
        "Revenues",
        "SalesRevenueNet",
        "RevenueFromContractWithCustomerIncludingAssessedTax",
        "SalesRevenueGoodsNet",
        "InterestAndDividendIncomeOperating",
    ],
    "operating_income": [
        "OperatingIncomeLoss",
        "IncomeLossFromContinuingOperationsBeforeIncomeTaxesExtraordinaryItemsNoncontrollingInterest",
    ],
    "net_income": [
        "NetIncomeLoss",
        "ProfitLoss",
        "NetIncomeLossAvailableToCommonStockholdersBasic",
    ],
    "operating_cash_flow": [
        "NetCashProvidedByUsedInOperatingActivities",
        "NetCashProvidedByUsedInOperatingActivitiesContinuingOperations",
    ],
    "capex": [
        "PaymentsToAcquirePropertyPlantAndEquipment",
        "PaymentsToAcquireProductiveAssets",
        "CapitalExpendituresIncurredButNotYetPaid",
    ],
    "da": [
        "DepreciationDepletionAndAmortization",
        "DepreciationAndAmortization",
        "Depreciation",
    ],
    "interest_expense": [
        "InterestExpense",
        "InterestExpenseDebt",
        "InterestAndDebtExpense",
    ],
    "tax_expense": [
        "IncomeTaxExpenseBenefit",
    ],
    "pretax_income": [
        "IncomeLossFromContinuingOperationsBeforeIncomeTaxesExtraordinaryItemsNoncontrollingInterest",
        "IncomeLossFromContinuingOperationsBeforeIncomeTaxesMinorityInterestAndIncomeLossFromEquityMethodInvestments",
    ],
    "diluted_shares": [
        "WeightedAverageNumberOfDilutedSharesOutstanding",
        "WeightedAverageNumberOfSharesOutstandingBasic",
    ],
}

INSTANT_TAGS: Dict[str, List[str]] = {
    "cash": [
        "CashAndCashEquivalentsAtCarryingValue",
        "CashCashEquivalentsRestrictedCashAndRestrictedCashEquivalents",
        "Cash",
    ],
    "short_term_investments": [
        "MarketableSecuritiesCurrent",
        "ShortTermInvestments",
        "AvailableForSaleSecuritiesDebtSecuritiesCurrent",
    ],
    "equity": [
        "StockholdersEquity",
        "StockholdersEquityIncludingPortionAttributableToNoncontrollingInterest",
    ],
    "current_assets": [
        "AssetsCurrent",
    ],
    "current_liabilities": [
        "LiabilitiesCurrent",
    ],
    "total_assets": [
        "Assets",
    ],
    "long_term_debt": [
        "LongTermDebtNoncurrent",
        "LongTermDebt",
        "LongTermDebtAndCapitalLeaseObligations",
        "LongTermNotesPayable",
    ],
    "short_term_debt": [
        "LongTermDebtCurrent",
        "ShortTermBorrowings",
        "DebtCurrent",
        "CommercialPaper",
        "LongTermDebtAndCapitalLeaseObligationsCurrent",
    ],
    "shares_instant": [
        "CommonStockSharesOutstanding",
    ],
}


def _parse_date(date_str: Optional[str]) -> Optional[datetime]:
    if not date_str:
        return None
    try:
        return datetime.strptime(date_str[:10], "%Y-%m-%d")
    except Exception:
        return None


def _days_between(start_str: Optional[str], end_str: Optional[str]) -> Optional[int]:
    d1 = _parse_date(start_str)
    d2 = _parse_date(end_str)
    if not d1 or not d2:
        return None
    return (d2 - d1).days


def _get_fact_rows(facts: Dict[str, Any], namespace: str, tag: str, unit_candidates: Tuple[str, ...]) -> List[Dict[str, Any]]:
    ns_dict = (facts.get("facts") or {}).get(namespace) or {}
    tag_obj = ns_dict.get(tag)
    if not tag_obj:
        return []
    units = tag_obj.get("units") or {}
    for unit in unit_candidates:
        if unit in units and units[unit]:
            return units[unit]
    return []


def _extract_flow_series(
    facts: Dict[str, Any],
    tags: List[str],
    unit_candidates: Tuple[str, ...] = ("USD",),
) -> Dict[str, Any]:
    """Extract annual 10-K history and TTM (using 10-K + newer 10-Q YTD when available)."""
    annual_by_end: Dict[str, Tuple[int, str, float]] = {}  # end -> (priority, filed, val)
    ytd_records: Dict[Tuple[str, str], Tuple[int, str, float, int]] = {}  # (start, end) -> (prio, filed, val, days)

    for prio, tag in enumerate(tags):
        rows = _get_fact_rows(facts, "us-gaap", tag, unit_candidates)
        for row in rows:
            form = row.get("form", "")
            if form not in ("10-K", "10-Q", "10-K/A", "10-Q/A"):
                continue
            val = row.get("val")
            if val is None:
                continue
            start = row.get("start")
            end = row.get("end")
            filed = row.get("filed", "")
            days = _days_between(start, end)
            if days is None:
                continue

            if 330 <= days <= 385 and form.startswith("10-K"):
                prev = annual_by_end.get(end)
                # Prefer higher priority tag; for same tag priority, prefer latest filed
                if prev is None or (prio < prev[0]) or (prio == prev[0] and filed > prev[1]):
                    annual_by_end[end] = (prio, filed, float(val))
            elif 70 <= days <= 300:
                key = (start, end)
                prev = ytd_records.get(key)
                if prev is None or (prio < prev[0]) or (prio == prev[0] and filed > prev[1]):
                    ytd_records[key] = (prio, filed, float(val), days)

    # Deduplicate annual entries within 20 days of each other (keeps latest end date)
    sorted_annual = sorted(annual_by_end.items(), key=lambda kv: kv[0])
    annual_clean: List[Dict[str, Any]] = []
    for end, (_, filed, val) in sorted_annual:
        if annual_clean:
            prev_dt = _parse_date(annual_clean[-1]["end"])
            cur_dt = _parse_date(end)
            if prev_dt and cur_dt and abs((cur_dt - prev_dt).days) < 60:
                annual_clean[-1] = {"end": end, "filed": filed, "year": int(end[:4]), "val": val}
                continue
        annual_clean.append({"end": end, "filed": filed, "year": int(end[:4]), "val": val})

    if not annual_clean:
        return {"ttm": None, "ttm_end": None, "is_ttm": False, "annual": []}

    latest_annual = annual_clean[-1]
    latest_annual_dt = _parse_date(latest_annual["end"])
    ttm_val = latest_annual["val"]
    ttm_end = latest_annual["end"]
    is_ttm = False

    # Look for a newer YTD record from 10-Q after the latest 10-K
    if latest_annual_dt:
        newer_ytds = []
        for (start, end), (prio, filed, val, days) in ytd_records.items():
            end_dt = _parse_date(end)
            start_dt = _parse_date(start)
            if not end_dt or not start_dt:
                continue
            # Must end after latest 10-K and start near latest 10-K end (i.e. YTD of new fiscal year)
            if end_dt > latest_annual_dt and abs((start_dt - latest_annual_dt).days) <= 20:
                newer_ytds.append((end, days, prio, val, start))

        if newer_ytds:
            # Pick the furthest-along YTD period (latest end date, longest duration)
            newer_ytds.sort(key=lambda x: (x[0], x[1]), reverse=True)
            cur_end, cur_days, _, cur_val, _ = newer_ytds[0]
            cur_end_dt = _parse_date(cur_end)

            # Find matching prior-year YTD (same duration bucket, ~365 days earlier)
            best_prior = None
            best_diff = 999
            for (p_start, p_end), (_, _, p_val, p_days) in ytd_records.items():
                p_end_dt = _parse_date(p_end)
                if not p_end_dt or not cur_end_dt:
                    continue
                end_gap = abs((cur_end_dt - p_end_dt).days - 365)
                dur_gap = abs(cur_days - p_days)
                if end_gap <= 25 and dur_gap <= 20 and end_gap < best_diff:
                    best_diff = end_gap
                    best_prior = p_val

            if best_prior is not None:
                ttm_val = latest_annual["val"] + cur_val - best_prior
                ttm_end = cur_end
                is_ttm = True

    return {
        "ttm": ttm_val,
        "ttm_end": ttm_end,
        "is_ttm": is_ttm,
        "annual": annual_clean[-6:],
    }


def _extract_instant_series(
    facts: Dict[str, Any],
    tags: List[str],
    unit_candidates: Tuple[str, ...] = ("USD",),
    namespace: str = "us-gaap",
) -> Dict[str, Any]:
    """Extract latest instant value and annual snapshots from balance sheet."""
    by_end: Dict[str, Tuple[int, str, float]] = {}
    for prio, tag in enumerate(tags):
        rows = _get_fact_rows(facts, namespace, tag, unit_candidates)
        for row in rows:
            form = row.get("form", "")
            if form not in ("10-K", "10-Q", "10-K/A", "10-Q/A"):
                continue
            val = row.get("val")
            end = row.get("end")
            filed = row.get("filed", "")
            if val is None or not end:
                continue
            prev = by_end.get(end)
            if prev is None or (prio < prev[0]) or (prio == prev[0] and filed > prev[1]):
                by_end[end] = (prio, filed, float(val))

    if not by_end:
        return {"latest": None, "latest_end": None, "history": []}

    sorted_items = sorted(by_end.items(), key=lambda kv: kv[0])
    latest_end, (_, latest_filed, latest_val) = sorted_items[-1]
    history = [{"end": e, "filed": fl, "year": int(e[:4]), "val": v} for e, (_, fl, v) in sorted_items[-12:]]
    return {"latest": latest_val, "latest_end": latest_end, "latest_filed": latest_filed, "history": history}


def _safe_div(num: Optional[float], den: Optional[float]) -> Optional[float]:
    if num is None or den is None or den == 0:
        return None
    return num / den


def _calc_cagr(series: List[Dict[str, Any]], lookback_years: int = 3) -> Optional[float]:
    """Compute compound annual growth rate over the last N available annual points."""
    if len(series) < 2:
        return None
    end_pt = series[-1]
    start_idx = max(0, len(series) - 1 - lookback_years)
    start_pt = series[start_idx]
    v0 = start_pt["val"]
    v1 = end_pt["val"]
    years = max(1, end_pt["year"] - start_pt["year"])
    if v0 is None or v1 is None or v0 <= 0 or v1 <= 0:
        return None
    try:
        return (v1 / v0) ** (1.0 / years) - 1.0
    except Exception:
        return None


def _estimate_dcf_intrinsic_value(
    base_cash_flow: Optional[float],
    growth_hint: Optional[float],
    cash: float,
    total_debt: float,
    shares: Optional[float],
    is_financial: bool = False,
) -> Optional[float]:
    """Conservative 10-year DCF / Owner Earnings intrinsic value per share."""
    if not base_cash_flow or base_cash_flow <= 0 or not shares or shares <= 0:
        return None

    discount_rate = 0.095  # 9.5% Buffett-style hurdle rate
    terminal_growth = 0.025

    # Clamp growth aggressively so bubble years don't distort intrinsic value
    raw_g = growth_hint if growth_hint is not None else 0.06
    g1 = max(0.02, min(0.15, raw_g * 0.70))
    g2 = max(0.02, min(0.08, g1 * 0.65))

    pv = 0.0
    cf = base_cash_flow
    for yr in range(1, 11):
        g = g1 if yr <= 5 else g2
        cf = cf * (1.0 + g)
        pv += cf / ((1.0 + discount_rate) ** yr)

    terminal_val = (cf * (1.0 + terminal_growth)) / (discount_rate - terminal_growth)
    pv_terminal = terminal_val / ((1.0 + discount_rate) ** 10)
    enterprise_intrinsic = pv + pv_terminal

    if is_financial:
        equity_intrinsic = enterprise_intrinsic
    else:
        equity_intrinsic = enterprise_intrinsic + cash - total_debt

    if equity_intrinsic <= 0:
        return None
    return equity_intrinsic / shares


def compute_company_metrics(
    meta: Dict[str, Any],
    facts: Dict[str, Any],
    filings: Dict[str, Any],
    quote: Dict[str, Any],
) -> Dict[str, Any]:
    """Compute full fundamental, valuation, quality, health, and growth metrics."""
    ticker = meta["ticker"]
    is_financial = bool(meta.get("is_financial", False))
    price = float(quote["price"])

    # 1. Extract flow series (TTM + annual history)
    rev_s = _extract_flow_series(facts, FLOW_TAGS["revenue"])
    opinc_s = _extract_flow_series(facts, FLOW_TAGS["operating_income"])
    ni_s = _extract_flow_series(facts, FLOW_TAGS["net_income"])
    ocf_s = _extract_flow_series(facts, FLOW_TAGS["operating_cash_flow"])
    capex_s = _extract_flow_series(facts, FLOW_TAGS["capex"])
    da_s = _extract_flow_series(facts, FLOW_TAGS["da"])
    int_s = _extract_flow_series(facts, FLOW_TAGS["interest_expense"])
    tax_s = _extract_flow_series(facts, FLOW_TAGS["tax_expense"])
    pretax_s = _extract_flow_series(facts, FLOW_TAGS["pretax_income"])
    shares_flow = _extract_flow_series(facts, FLOW_TAGS["diluted_shares"], unit_candidates=("shares",))

    # 2. Extract balance sheet instants
    cash_s = _extract_instant_series(facts, INSTANT_TAGS["cash"])
    sti_s = _extract_instant_series(facts, INSTANT_TAGS["short_term_investments"])
    eq_s = _extract_instant_series(facts, INSTANT_TAGS["equity"])
    ca_s = _extract_instant_series(facts, INSTANT_TAGS["current_assets"])
    cl_s = _extract_instant_series(facts, INSTANT_TAGS["current_liabilities"])
    lt_debt_s = _extract_instant_series(facts, INSTANT_TAGS["long_term_debt"])
    st_debt_s = _extract_instant_series(facts, INSTANT_TAGS["short_term_debt"])
    shares_inst = _extract_instant_series(facts, INSTANT_TAGS["shares_instant"], unit_candidates=("shares",))
    if not shares_inst["latest"]:
        shares_inst = _extract_instant_series(
            facts, ["EntityCommonStockSharesOutstanding"], unit_candidates=("shares",), namespace="dei"
        )

    # Choose consolidated diluted share count (fallback to instant common shares)
    shares = None
    shares_filed_date = ""
    if shares_flow["annual"]:
        shares = shares_flow["annual"][-1]["val"]
        shares_filed_date = shares_flow["annual"][-1].get("filed") or shares_flow["annual"][-1].get("end") or ""
    if not shares or shares <= 0:
        shares = shares_inst["latest"]
        shares_filed_date = shares_inst.get("latest_filed") or shares_inst.get("latest_end") or ""

    # Adjust pre-split SEC share count if a stock split occurred after the shares filing date
    quote_splits = quote.get("splits") or []
    if shares and shares > 0 and shares_filed_date and quote_splits:
        for sp in quote_splits:
            sp_date = sp.get("date") or ""
            sp_ratio = float(sp.get("ratio") or 1.0)
            if sp_date > shares_filed_date and sp_ratio > 0 and sp_ratio != 1.0:
                shares = shares * sp_ratio

    # Berkshire Hathaway Class B adjustment (SEC reports Class A equivalent shares: 1 A = 1,500 B)
    if ticker == "BRK-B" and shares and shares < 10_000_000:
        shares = shares * 1500.0
        for row in shares_flow["annual"]:
            row["val"] = row["val"] * 1500.0

    # Core TTM values
    revenue_ttm = rev_s["ttm"]
    op_income_ttm = opinc_s["ttm"]
    net_income_ttm = ni_s["ttm"]
    ocf_ttm = ocf_s["ttm"]
    capex_ttm = abs(capex_s["ttm"]) if capex_s["ttm"] is not None else 0.0
    fcf_ttm = (ocf_ttm - capex_ttm) if ocf_ttm is not None else None
    da_ttm = abs(da_s["ttm"]) if da_s["ttm"] is not None else None
    ebitda_ttm = (
        (op_income_ttm + da_ttm)
        if (op_income_ttm is not None and da_ttm is not None)
        else op_income_ttm
    )

    cash_total = (cash_s["latest"] or 0.0) + (sti_s["latest"] or 0.0)
    total_debt = (lt_debt_s["latest"] or 0.0) + (st_debt_s["latest"] or 0.0)
    net_debt = total_debt - cash_total
    equity = eq_s["latest"]

    # Market Cap & Enterprise Value
    market_cap = (price * shares) if (shares and shares > 0) else None
    ev = (market_cap + net_debt) if (market_cap is not None and not is_financial) else market_cap

    # Valuation ratios
    pe = _safe_div(market_cap, net_income_ttm) if (net_income_ttm and net_income_ttm > 0) else None
    ps = _safe_div(market_cap, revenue_ttm) if (revenue_ttm and revenue_ttm > 0) else None
    p_fcf = _safe_div(market_cap, fcf_ttm) if (fcf_ttm and fcf_ttm > 0) else None
    fcf_yield = _safe_div(fcf_ttm, market_cap) if (market_cap and fcf_ttm is not None) else None
    ev_ebitda = (
        _safe_div(ev, ebitda_ttm)
        if (not is_financial and ebitda_ttm and ebitda_ttm > 0 and ev and ev > 0)
        else None
    )
    pb = _safe_div(market_cap, equity) if (equity and equity > 0) else None

    # Quality metrics (Buffett / Munger)
    op_margin = _safe_div(op_income_ttm, revenue_ttm) if (revenue_ttm and revenue_ttm > 0) else None
    net_margin = _safe_div(net_income_ttm, revenue_ttm) if (revenue_ttm and revenue_ttm > 0) else None
    roe = _safe_div(net_income_ttm, equity) if (equity and equity > 0) else None
    fcf_conversion = (
        _safe_div(fcf_ttm, net_income_ttm)
        if (net_income_ttm and net_income_ttm > 0 and fcf_ttm is not None)
        else None
    )

    # Effective tax rate & ROIC = NOPAT / Invested Capital
    eff_tax = 0.21
    if tax_s["ttm"] is not None and pretax_s["ttm"] and pretax_s["ttm"] > 0:
        eff_tax = max(0.05, min(0.35, tax_s["ttm"] / pretax_s["ttm"]))
    invested_capital = None
    if equity is not None:
        invested_capital = equity + total_debt - (cash_s["latest"] or 0.0)
    roic = None
    if not is_financial and op_income_ttm is not None and invested_capital and invested_capital > 0:
        nopat = op_income_ttm * (1.0 - eff_tax)
        roic = nopat / invested_capital
    elif is_financial:
        roic = roe  # For financial holdings, ROE is the primary capital return metric

    # Balance sheet health
    net_debt_ebitda = (
        _safe_div(net_debt, ebitda_ttm)
        if (not is_financial and ebitda_ttm and ebitda_ttm > 0)
        else None
    )
    debt_to_equity = _safe_div(total_debt, equity) if (equity and equity > 0) else None
    current_ratio = (
        _safe_div(ca_s["latest"], cl_s["latest"])
        if (not is_financial and ca_s["latest"] and cl_s["latest"] and cl_s["latest"] > 0)
        else None
    )
    interest_coverage = (
        _safe_div(op_income_ttm, abs(int_s["ttm"]))
        if (not is_financial and op_income_ttm and int_s["ttm"] and abs(int_s["ttm"]) > 0)
        else None
    )

    # Share count change over last ~3 years (negative = buybacks = good for shareholders!)
    share_change_3y = None
    if len(shares_flow["annual"]) >= 2:
        sh_end = shares_flow["annual"][-1]["val"]
        sh_start = shares_flow["annual"][max(0, len(shares_flow["annual"]) - 4)]["val"]
        if sh_start and sh_start > 0 and sh_end and sh_end > 0:
            share_change_3y = (sh_end - sh_start) / sh_start

    # Historical annual series for charts (merged by fiscal year)
    rev_by_yr = {r["year"]: r["val"] for r in rev_s["annual"]}
    ni_by_yr = {r["year"]: r["val"] for r in ni_s["annual"]}
    ocf_by_yr = {r["year"]: r["val"] for r in ocf_s["annual"]}
    capex_by_yr = {r["year"]: abs(r["val"]) for r in capex_s["annual"]}

    all_years = sorted(set(rev_by_yr.keys()) | set(ni_by_yr.keys()))[-5:]
    annual_history: List[Dict[str, Any]] = []
    fcf_series: List[Dict[str, Any]] = []
    for yr in all_years:
        ocf_y = ocf_by_yr.get(yr)
        capex_y = capex_by_yr.get(yr, 0.0)
        fcf_y = (ocf_y - capex_y) if ocf_y is not None else None
        if fcf_y is not None:
            fcf_series.append({"year": yr, "val": fcf_y})
        annual_history.append(
            {
                "year": yr,
                "revenue": rev_by_yr.get(yr),
                "net_income": ni_by_yr.get(yr),
                "fcf": fcf_y,
            }
        )

    # Growth rates (3-year CAGR)
    rev_cagr_3y = _calc_cagr(rev_s["annual"], 3)
    ni_cagr_3y = _calc_cagr(ni_s["annual"], 3)
    fcf_cagr_3y = _calc_cagr(fcf_series, 3)

    # Growth-adjusted valuation (PEG & Rule of 40)
    blended_growth_parts = [g for g in (rev_cagr_3y, ni_cagr_3y, fcf_cagr_3y) if g is not None]
    blended_growth = (
        sum(blended_growth_parts) / len(blended_growth_parts) if blended_growth_parts else None
    )
    peg = None
    if pe is not None and pe > 0 and blended_growth is not None:
        # Clamp growth between 2% and 35% so tiny/negative growth shows expensive PEG and 1-year spikes don't distort
        eff_g_pct = max(2.0, min(35.0, blended_growth * 100.0))
        peg = pe / eff_g_pct

    fcf_margin = _safe_div(fcf_ttm, revenue_ttm) if (revenue_ttm and revenue_ttm > 0 and fcf_ttm is not None) else None
    rule_of_40 = None
    if rev_cagr_3y is not None and (op_margin is not None or fcf_margin is not None):
        margin_ref = op_margin if op_margin is not None else fcf_margin
        rule_of_40 = (rev_cagr_3y + margin_ref) * 100.0

    # Conservative intrinsic value (DCF)
    growth_candidates = [g for g in (rev_cagr_3y, fcf_cagr_3y, ni_cagr_3y) if g is not None]
    growth_hint = sum(growth_candidates) / len(growth_candidates) if growth_candidates else 0.07

    # For DCF base cash flow: prefer FCF TTM; if temporarily depressed by massive CapEx or financial, blend with Net Income
    dcf_base = fcf_ttm
    if is_financial:
        dcf_base = net_income_ttm
    elif dcf_base is not None and net_income_ttm and dcf_base < net_income_ttm * 0.45 and net_income_ttm > 0:
        # e.g., temporary CapEx cycle (Amazon/AI infrastructure buildout): blend conservatively
        dcf_base = 0.5 * max(0.0, dcf_base) + 0.5 * (net_income_ttm * 0.75)
    elif (dcf_base is None or dcf_base <= 0) and net_income_ttm and net_income_ttm > 0:
        dcf_base = net_income_ttm * 0.75

    intrinsic_value = _estimate_dcf_intrinsic_value(
        base_cash_flow=dcf_base,
        growth_hint=growth_hint,
        cash=cash_total,
        total_debt=total_debt,
        shares=shares,
        is_financial=is_financial,
    )
    margin_of_safety = (
        (intrinsic_value - price) / max(intrinsic_value, price)
        if (intrinsic_value and intrinsic_value > 0 and price > 0)
        else None
    )

    # 52-week range position (0 = at 52w low, 1 = at 52w high)
    pos_52w = None
    h52 = quote.get("high_52w")
    l52 = quote.get("low_52w")
    if h52 and l52 and h52 > l52:
        pos_52w = max(0.0, min(1.0, (price - l52) / (h52 - l52)))

    period_label = (
        f"TTM hasta {rev_s['ttm_end']}"
        if rev_s.get("is_ttm") and rev_s.get("ttm_end")
        else f"Anual hasta {rev_s['ttm_end']}" if rev_s.get("ttm_end") else "Ultimo reporte SEC"
    )

    return {
        "ticker": ticker,
        "name": meta.get("name") or filings.get("entity_name") or ticker,
        "sector": meta.get("sector", "General"),
        "is_financial": is_financial,
        "cik": filings.get("cik"),
        "period_label": period_label,
        "price": round(price, 2),
        "high_52w": h52,
        "low_52w": l52,
        "pos_52w": round(pos_52w, 3) if pos_52w is not None else None,
        "return_1y": quote.get("return_1y"),
        "price_source": quote.get("source"),
        "price_history": quote.get("price_history", []),
        "market_cap": market_cap,
        "enterprise_value": ev,
        "shares": shares,
        "revenue_ttm": revenue_ttm,
        "operating_income_ttm": op_income_ttm,
        "net_income_ttm": net_income_ttm,
        "fcf_ttm": fcf_ttm,
        "ebitda_ttm": ebitda_ttm,
        "cash_total": cash_total,
        "total_debt": total_debt,
        "net_debt": net_debt,
        "equity": equity,
        # Ratios
        "pe": round(pe, 2) if pe is not None else None,
        "ps": round(ps, 2) if ps is not None else None,
        "p_fcf": round(p_fcf, 2) if p_fcf is not None else None,
        "fcf_yield": round(fcf_yield, 4) if fcf_yield is not None else None,
        "ev_ebitda": round(ev_ebitda, 2) if ev_ebitda is not None else None,
        "pb": round(pb, 2) if pb is not None else None,
        "intrinsic_value": round(intrinsic_value, 2) if intrinsic_value is not None else None,
        "margin_of_safety": round(margin_of_safety, 4) if margin_of_safety is not None else None,
        "roic": round(roic, 4) if roic is not None else None,
        "roe": round(roe, 4) if roe is not None else None,
        "op_margin": round(op_margin, 4) if op_margin is not None else None,
        "net_margin": round(net_margin, 4) if net_margin is not None else None,
        "fcf_conversion": round(fcf_conversion, 3) if fcf_conversion is not None else None,
        "net_debt_ebitda": round(net_debt_ebitda, 2) if net_debt_ebitda is not None else None,
        "debt_to_equity": round(debt_to_equity, 2) if debt_to_equity is not None else None,
        "current_ratio": round(current_ratio, 2) if current_ratio is not None else None,
        "interest_coverage": round(interest_coverage, 2) if interest_coverage is not None else None,
        "share_change_3y": round(share_change_3y, 4) if share_change_3y is not None else None,
        "rev_cagr_3y": round(rev_cagr_3y, 4) if rev_cagr_3y is not None else None,
        "ni_cagr_3y": round(ni_cagr_3y, 4) if ni_cagr_3y is not None else None,
        "fcf_cagr_3y": round(fcf_cagr_3y, 4) if fcf_cagr_3y is not None else None,
        "peg": round(peg, 2) if peg is not None else None,
        "rule_of_40": round(rule_of_40, 1) if rule_of_40 is not None else None,
        "annual_history": annual_history,
        "filings": filings,
    }

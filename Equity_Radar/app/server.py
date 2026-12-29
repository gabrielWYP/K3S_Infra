"""Lightweight HTTP server and REST API for the Equity Radar web dashboard."""

import argparse
import hmac
import json
import mimetypes
import os
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from typing import Any, Dict, List, Tuple
from urllib.parse import parse_qs, urlparse

from analyzer import EquityAnalyzer
from backtest import load_saved_backtest, run_backtest
from storage import RadarStorage

BASE_DIR = os.path.dirname(os.path.abspath(__file__))
STATIC_DIR = os.path.join(BASE_DIR, "static")

_storage = RadarStorage()
_analyzer = EquityAnalyzer(storage=_storage)

_job_lock = threading.Lock()
_job_state: Dict[str, Any] = {
    "running": False,
    "universe": None,
    "current": 0,
    "total": 0,
    "current_ticker": None,
    "message": "Listo",
    "last_summary": None,
    "updated_at": None,
}

_bt_lock = threading.Lock()
_bt_state: Dict[str, Any] = {
    "running": False,
    "universe": None,
    "current": 0,
    "total": 0,
    "current_ticker": None,
    "message": "Listo",
    "updated_at": None,
}


def _get_bt_snapshot() -> Dict[str, Any]:
    with _bt_lock:
        return dict(_bt_state)


def _start_backtest_job(universe: str = "backtest35", limit: Any = None) -> Dict[str, Any]:
    with _bt_lock:
        if _bt_state["running"]:
            return {"started": False, "reason": "Ya hay un backtest en curso.", "job": dict(_bt_state)}
        _bt_state.update(
            {
                "running": True,
                "universe": universe,
                "current": 0,
                "total": 0,
                "current_ticker": None,
                "message": f"Iniciando backtest de {universe}...",
                "updated_at": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
            }
        )

    def _worker() -> None:
        def cb(idx: int, total: int, sym: str, status: str) -> None:
            with _bt_lock:
                _bt_state.update(
                    {
                        "current": idx,
                        "total": total,
                        "current_ticker": sym,
                        "message": f"[{idx}/{total}] {sym}: {status}",
                        "updated_at": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
                    }
                )

        try:
            res = run_backtest(universe_name=universe, limit=limit, progress_cb=cb)
            with _bt_lock:
                _bt_state.update(
                    {
                        "running": False,
                        "message": (
                            f"Listo: {res['companies_count']} empresas, "
                            f"{res['observations_count']} observaciones."
                        ),
                        "updated_at": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
                    }
                )
        except Exception as exc:
            with _bt_lock:
                _bt_state.update(
                    {
                        "running": False,
                        "message": f"Error: {exc}",
                        "updated_at": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
                    }
                )

    t = threading.Thread(target=_worker, daemon=True)
    t.start()
    return {"started": True, "job": _get_bt_snapshot()}


def _is_admin_required() -> bool:
    require_flag = os.environ.get("EQUITY_RADAR_REQUIRE_ADMIN_TOKEN", "").strip().lower() in (
        "1",
        "true",
        "yes",
    )
    has_token = bool(os.environ.get("EQUITY_RADAR_ADMIN_TOKEN", "").strip())
    return require_flag or has_token


def _check_admin_auth(headers: Any) -> Tuple[bool, int, str]:
    """Validate X-Admin-Token or Bearer token for mutating endpoints."""
    if not _is_admin_required():
        return True, 200, "ok"

    expected = os.environ.get("EQUITY_RADAR_ADMIN_TOKEN", "").strip()
    if not expected:
        return (
            False,
            403,
            "Accion deshabilitada: falta configurar el Secret equity-radar-admin en el servidor.",
        )

    provided = (headers.get("X-Admin-Token") or "").strip()
    if not provided:
        auth_hdr = (headers.get("Authorization") or "").strip()
        if auth_hdr.lower().startswith("bearer "):
            provided = auth_hdr[7:].strip()

    if not provided or not hmac.compare_digest(provided, expected):
        return False, 401, "Token de administrador invalido o faltante."
    return True, 200, "ok"


def _compact_card(rec: Dict[str, Any], horizon: str) -> Dict[str, Any]:
    sc = rec.get("scoring") or {}
    scores = sc.get("scores") or {}
    verdicts = sc.get("verdicts") or {}
    pillars = sc.get("pillars") or {}
    filings = rec.get("filings") or {}
    latest_p = filings.get("latest_periodic") or {}

    h = horizon if horizon in ("global", "short", "long") else "global"
    active_score = scores.get(h, scores.get("global", 0))
    active_verdict = verdicts.get(h, verdicts.get("global", {}))

    if h == "short":
        reason = (sc.get("horizon_notes") or {}).get("short") or sc.get("headline", "")
    elif h == "long":
        reason = (sc.get("horizon_notes") or {}).get("long") or sc.get("headline", "")
    else:
        reason = sc.get("headline", "")

    return {
        "ticker": rec["ticker"],
        "name": rec["name"],
        "sector": rec["sector"],
        "price": rec.get("price"),
        "market_cap": rec.get("market_cap"),
        "return_1y": rec.get("return_1y"),
        "score": active_score,
        "scores": scores,
        "pillars": pillars,
        "verdict": active_verdict,
        "valuation_status": sc.get("valuation_status", ""),
        "pe": rec.get("pe"),
        "peg": rec.get("peg"),
        "rule_of_40": rec.get("rule_of_40"),
        "ps": rec.get("ps"),
        "p_fcf": rec.get("p_fcf"),
        "fcf_yield": rec.get("fcf_yield"),
        "ev_ebitda": rec.get("ev_ebitda"),
        "roic": rec.get("roic"),
        "op_margin": rec.get("op_margin"),
        "rev_cagr_3y": rec.get("rev_cagr_3y"),
        "net_debt_ebitda": rec.get("net_debt_ebitda"),
        "intrinsic_value": rec.get("intrinsic_value"),
        "margin_of_safety": rec.get("margin_of_safety"),
        "reason": reason,
        "latest_form": latest_p.get("form"),
        "latest_filing_date": latest_p.get("filing_date"),
        "latest_filing_url": latest_p.get("url"),
        "period_label": rec.get("period_label"),
        "is_new_filing": bool(rec.get("is_new_filing")),
        "updated_at": rec.get("updated_at"),
    }


def _build_overview(horizon: str = "global") -> Dict[str, Any]:
    h = horizon if horizon in ("global", "short", "long") else "global"
    all_recs = _storage.list_companies()
    cards = [_compact_card(r, h) for r in all_recs]
    sorted_desc = sorted(cards, key=lambda c: (c["score"] or 0), reverse=True)
    sorted_asc = list(reversed(sorted_desc))

    n = len(sorted_desc)
    if n >= 20:
        top_buy = sorted_desc[:10]
        top_avoid = sorted_asc[:10]
    elif n > 1:
        # Avoid overlapping lists when MVP has <= 10 companies
        buy_n = (n + 1) // 2
        avoid_n = n - buy_n
        top_buy = sorted_desc[:buy_n]
        top_avoid = sorted_asc[:avoid_n]
    else:
        top_buy = sorted_desc
        top_avoid = []

    avg_score = round(sum((c["score"] or 0) for c in cards) / n, 1) if n else 0.0
    buy_count = sum(1 for c in cards if (c["score"] or 0) >= 68)
    overvalued_count = sum(
        1 for c in cards if c.get("valuation_status") in ("Exigente / Cara", "Muy Sobrevalorada")
    )
    sectors = sorted({c["sector"] for c in cards if c.get("sector")})

    recent_filings: List[Dict[str, Any]] = sorted(
        [
            {
                "ticker": c["ticker"],
                "name": c["name"],
                "form": c["latest_form"],
                "filing_date": c["latest_filing_date"],
                "url": c["latest_filing_url"],
                "is_new": c["is_new_filing"],
            }
            for c in cards
            if c.get("latest_filing_date")
        ],
        key=lambda x: x["filing_date"],
        reverse=True,
    )[:8]

    return {
        "horizon": h,
        "count": n,
        "avg_score": avg_score,
        "buy_count": buy_count,
        "overvalued_count": overvalued_count,
        "sectors": sectors,
        "top_buy": top_buy,
        "top_avoid": top_avoid,
        "all_companies": sorted_desc,
        "recent_filings": recent_filings,
        "last_run": _storage.get_last_run(),
        "job": _get_job_snapshot(),
        "admin_required": _is_admin_required(),
    }


def _get_job_snapshot() -> Dict[str, Any]:
    with _job_lock:
        return dict(_job_state)


def _start_refresh_job(universe: str, force: bool = False, limit: Any = None) -> Dict[str, Any]:
    with _job_lock:
        if _job_state["running"]:
            return {"started": False, "reason": "Ya hay un analisis en curso.", "job": dict(_job_state)}
        _job_state.update(
            {
                "running": True,
                "universe": universe,
                "current": 0,
                "total": 0,
                "current_ticker": None,
                "message": f"Iniciando analisis de {universe}...",
                "updated_at": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
            }
        )

    def _worker() -> None:
        def cb(idx: int, total: int, sym: str, status: str) -> None:
            with _job_lock:
                _job_state.update(
                    {
                        "current": idx,
                        "total": total,
                        "current_ticker": sym,
                        "message": f"[{idx}/{total}] {sym}: {status}",
                        "updated_at": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
                    }
                )

        try:
            summary = _analyzer.run_universe(
                universe_name=universe,
                limit=limit,
                force=force,
                progress_cb=cb,
            )
            with _job_lock:
                _job_state.update(
                    {
                        "running": False,
                        "message": (
                            f"Listo: {summary['succeeded']}/{summary['total']} empresas "
                            f"({summary['new_filings']} reportes nuevos)."
                        ),
                        "last_summary": {
                            "universe": summary["universe"],
                            "total": summary["total"],
                            "succeeded": summary["succeeded"],
                            "failed": summary["failed"],
                            "new_filings": summary["new_filings"],
                        },
                        "updated_at": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
                    }
                )
        except Exception as exc:
            with _job_lock:
                _job_state.update(
                    {
                        "running": False,
                        "message": f"Error: {exc}",
                        "updated_at": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
                    }
                )

    t = threading.Thread(target=_worker, daemon=True)
    t.start()
    return {"started": True, "job": _get_job_snapshot()}


class EquityRadarHandler(BaseHTTPRequestHandler):
    def log_message(self, format: str, *args: Any) -> None:
        # Keep terminal logs concise
        pass

    def _send_json(self, payload: Dict[str, Any], status: int = 200) -> None:
        body = json.dumps(payload, ensure_ascii=False).encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(body)

    def _serve_static(self, rel_path: str) -> None:
        clean = rel_path.lstrip("/") or "index.html"
        full_path = os.path.normpath(os.path.join(STATIC_DIR, clean))
        if not full_path.startswith(os.path.normpath(STATIC_DIR)) or not os.path.isfile(full_path):
            self.send_error(404, "Archivo no encontrado")
            return
        ctype, _ = mimetypes.guess_type(full_path)
        with open(full_path, "rb") as f:
            data = f.read()
        self.send_response(200)
        self.send_header("Content-Type", (ctype or "application/octet-stream") + "; charset=utf-8")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def do_GET(self) -> None:
        parsed = urlparse(self.path)
        path = parsed.path

        if path == "/health":
            self._send_json(
                {
                    "status": "ok",
                    "service": "equity-radar",
                }
            )
            return

        if path == "/ready":
            try:
                count = len(_storage.list_companies())
                self._send_json(
                    {
                        "status": "ready",
                        "service": "equity-radar",
                        "companies": count,
                    }
                )
            except Exception as exc:
                self._send_json({"status": "error", "error": str(exc)}, status=503)
            return

        if path == "/api/overview":
            qs = parse_qs(parsed.query)
            horizon = (qs.get("horizon") or ["global"])[0]
            self._send_json(_build_overview(horizon))
            return

        if path == "/api/status":
            self._send_json(_get_job_snapshot())
            return

        if path == "/api/backtest":
            qs = parse_qs(parsed.query)
            period = (qs.get("period") or ["recent"])[0]
            saved = load_saved_backtest(period=period)
            self._send_json(
                {
                    "period": period,
                    "exists": saved is not None,
                    "has_oot": load_saved_backtest(period="oot_2014_2018") is not None,
                    "data": saved,
                    "job": _get_bt_snapshot(),
                    "admin_required": _is_admin_required(),
                }
            )
            return

        if path == "/api/backtest/status":
            self._send_json(_get_bt_snapshot())
            return

        if path.startswith("/api/company/"):
            ticker = path.split("/api/company/", 1)[1].strip().upper()
            rec = _storage.get_company(ticker)
            if not rec:
                self._send_json({"error": f"Empresa {ticker} no encontrada"}, status=404)
                return
            self._send_json(rec)
            return

        if path == "/" or path == "/index.html":
            self._serve_static("index.html")
            return

        self._serve_static(path)

    def do_POST(self) -> None:
        parsed = urlparse(self.path)
        length = int(self.headers.get("Content-Length", "0") or "0")
        raw = self.rfile.read(length) if length > 0 else b"{}"
        try:
            body = json.loads(raw.decode("utf-8"))
        except Exception:
            body = {}

        if parsed.path == "/api/auth/check":
            ok, status, msg = _check_admin_auth(self.headers)
            self._send_json({"ok": ok, "message": msg, "admin_required": _is_admin_required()}, status=status)
            return

        if parsed.path == "/api/refresh":
            ok, status, msg = _check_admin_auth(self.headers)
            if not ok:
                self._send_json({"error": msg}, status=status)
                return
            universe = str(body.get("universe") or "top10")
            force = bool(body.get("force", False))
            limit = body.get("limit")
            if limit is not None:
                try:
                    limit = int(limit)
                except Exception:
                    limit = None
            res = _start_refresh_job(universe=universe, force=force, limit=limit)
            self._send_json(res, status=202 if res["started"] else 409)
            return

        if parsed.path == "/api/backtest/run":
            ok, status, msg = _check_admin_auth(self.headers)
            if not ok:
                self._send_json({"error": msg}, status=status)
                return
            universe = str(body.get("universe") or "backtest35")
            limit = body.get("limit")
            if limit is not None:
                try:
                    limit = int(limit)
                except Exception:
                    limit = None
            res = _start_backtest_job(universe=universe, limit=limit)
            self._send_json(res, status=202 if res["started"] else 409)
            return

        self._send_json({"error": "Endpoint no encontrado"}, status=404)


def main() -> None:
    default_port = int(os.environ.get("PORT", "8080"))
    parser = argparse.ArgumentParser(description="Equity Radar Web Dashboard")
    parser.add_argument("--host", default="0.0.0.0", help="Host a escuchar (default 0.0.0.0)")
    parser.add_argument("--port", type=int, default=default_port, help="Puerto HTTP (default env PORT o 8080)")
    args = parser.parse_args()

    httpd = ThreadingHTTPServer((args.host, args.port), EquityRadarHandler)
    print(f"Equity Radar Web corriendo en http://127.0.0.1:{args.port}", flush=True)
    try:
        httpd.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        httpd.server_close()


if __name__ == "__main__":
    main()

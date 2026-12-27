"""Orchestrator and CLI to analyze US equities from SEC EDGAR + market quotes."""

import argparse
from concurrent.futures import ThreadPoolExecutor, as_completed
import sys
import threading
import time
from typing import Any, Callable, Dict, List, Optional

from market_data import MarketDataClient
from metrics import compute_company_metrics
from scoring import score_company
from sec_client import SecEdgarClient
from storage import RadarStorage
from universe import get_universe


class EquityAnalyzer:
    def __init__(
        self,
        sec: Optional[SecEdgarClient] = None,
        market: Optional[MarketDataClient] = None,
        storage: Optional[RadarStorage] = None,
    ):
        self.sec = sec or SecEdgarClient()
        self.market = market or MarketDataClient()
        self.storage = storage or RadarStorage()

    def analyze_one(
        self,
        meta: Dict[str, Any],
        force_filings: bool = False,
        force_quote: bool = False,
    ) -> Dict[str, Any]:
        ticker = meta["ticker"].upper()
        cik = self.sec.resolve_cik(ticker)
        if not cik:
            raise ValueError(f"No se encontro CIK en SEC EDGAR para {ticker}")

        filings = self.sec.get_recent_filings(cik, force=force_filings)
        latest_acc = (filings.get("latest_periodic") or {}).get("accession")
        prev_acc = self.storage.get_existing_accession(ticker)

        # Force-refresh XBRL facts automatically if a brand-new 10-K/10-Q was filed
        need_fresh_facts = force_filings or bool(prev_acc and latest_acc and prev_acc != latest_acc)
        facts = self.sec.get_company_facts(cik, force=need_fresh_facts)
        quote = self.market.get_quote(ticker, force=force_quote)

        metrics = compute_company_metrics(meta, facts, filings, quote)
        scoring = score_company(metrics)
        metrics["scoring"] = scoring

        self.storage.save_analysis(metrics)
        return metrics

    def run_universe(
        self,
        universe_name: str = "top10",
        limit: Optional[int] = None,
        force: bool = False,
        progress_cb: Optional[Callable[[int, int, str, str], None]] = None,
    ) -> Dict[str, Any]:
        started_at = time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime())
        companies = get_universe(universe_name, limit=limit)
        total = len(companies)
        succeeded = 0
        failed = 0
        new_filings = 0
        errors: List[Dict[str, str]] = []
        results: List[Dict[str, Any]] = []

        # Warm SEC ticker->CIK map once
        self.sec.get_ticker_map(force=False)

        done_count = 0
        lock = threading.Lock()
        workers = 6 if total > 20 else 3

        def _work(meta: Dict[str, Any]):
            sym = meta["ticker"]
            try:
                rec = self.analyze_one(meta, force_filings=force, force_quote=force)
                return sym, rec, None
            except Exception as exc:
                return sym, None, str(exc)

        with ThreadPoolExecutor(max_workers=workers) as pool:
            futs = [pool.submit(_work, meta) for meta in companies]
            for fut in as_completed(futs):
                sym, rec, err = fut.result()
                with lock:
                    done_count += 1
                    if err is None and rec is not None:
                        succeeded += 1
                        if rec.get("is_new_filing"):
                            new_filings += 1
                        results.append(rec)
                        if progress_cb:
                            progress_cb(done_count, total, sym, "ok")
                    else:
                        failed += 1
                        errors.append({"ticker": sym, "error": err or "unknown"})
                        if progress_cb:
                            progress_cb(done_count, total, sym, f"error: {err}")

        self.storage.log_run(
            universe=universe_name,
            total_requested=total,
            succeeded=succeeded,
            failed=failed,
            new_filings=new_filings,
            started_at=started_at,
        )

        return {
            "universe": universe_name,
            "total": total,
            "succeeded": succeeded,
            "failed": failed,
            "new_filings": new_filings,
            "errors": errors,
            "results": results,
        }


def _print_table(results: List[Dict[str, Any]]) -> None:
    ordered = sorted(
        results,
        key=lambda r: (r.get("scoring") or {}).get("scores", {}).get("global", 0),
        reverse=True,
    )
    print("\n" + "=" * 108)
    print(
        f"{'TICKER':<7} {'EMPRESA':<24} {'PRECIO':>8} {'GLOBAL':>7} {'1-2A':>6} {'5-10A':>6} "
        f"{'P/E':>6} {'P/S':>6} {'ROIC':>7} {'MOS':>7}  {'VEREDICTO'}"
    )
    print("-" * 108)
    for r in ordered:
        sc = r["scoring"]
        pe = f"{r['pe']:.1f}x" if r.get("pe") is not None else "N/D"
        ps = f"{r['ps']:.1f}x" if r.get("ps") is not None else "N/D"
        roic = f"{r['roic']*100:.1f}%" if r.get("roic") is not None else "N/D"
        mos = f"{r['margin_of_safety']*100:+.0f}%" if r.get("margin_of_safety") is not None else "N/D"
        print(
            f"{r['ticker']:<7} {r['name'][:23]:<24} {r['price']:>8.2f} "
            f"{sc['scores']['global']:>7.1f} {sc['scores']['short']:>6.1f} {sc['scores']['long']:>6.1f} "
            f"{pe:>6} {ps:>6} {roic:>7} {mos:>7}  {sc['verdicts']['global']['label']}"
        )
    print("=" * 108 + "\n")


def main() -> int:
    parser = argparse.ArgumentParser(description="Equity Radar - Analizador fundamental SEC EDGAR")
    parser.add_argument(
        "--universe",
        default="top10",
        help="top10, top25, sp500, o lista separada por comas (ej. AAPL,MSFT,NVDA)",
    )
    parser.add_argument("--limit", type=int, default=None, help="Limite maximo de empresas a analizar")
    parser.add_argument("--force", action="store_true", help="Ignorar cache y descargar datos frescos")
    args = parser.parse_args()

    analyzer = EquityAnalyzer()

    def cb(idx: int, total: int, sym: str, status: str) -> None:
        if total <= 30 or idx % 25 == 0 or idx == total or status != "ok":
            print(f"[{idx}/{total}] {sym}: {status}", flush=True)

    summary = analyzer.run_universe(
        universe_name=args.universe,
        limit=args.limit,
        force=args.force,
        progress_cb=cb,
    )
    _print_table(summary["results"])
    print(
        f"Completado: {summary['succeeded']}/{summary['total']} exitosas, "
        f"{summary['failed']} errores, {summary['new_filings']} reportes trimestrales nuevos detectados."
    )
    if summary["errors"]:
        for err in summary["errors"]:
            print(f"  [ERROR] {err['ticker']}: {err['error']}", file=sys.stderr)
    return 0 if summary["succeeded"] > 0 else 1


if __name__ == "__main__":
    raise SystemExit(main())

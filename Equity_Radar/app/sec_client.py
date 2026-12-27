"""Official SEC EDGAR API client with respectful rate limiting and disk cache."""

import json
import os
import threading
import time
from typing import Any, Dict, List, Optional

import requests

DATA_DIR = os.environ.get(
    "EQUITY_RADAR_DATA_DIR",
    os.path.join(os.path.dirname(os.path.abspath(__file__)), "data"),
)
CACHE_DIR = os.path.join(DATA_DIR, "cache")

SEC_USER_AGENT = os.environ.get(
    "SEC_USER_AGENT", "EquityRadarResearch/1.0 (contact@equity-radar.local)"
)
TICKERS_URL = "https://www.sec.gov/files/company_tickers.json"
SUBMISSIONS_URL = "https://data.sec.gov/submissions/CIK{cik}.json"
COMPANY_FACTS_URL = "https://data.sec.gov/api/xbrl/companyfacts/CIK{cik}.json"

# Fallback CIK map for major US equities in case company_tickers.json is temporarily unreachable
FALLBACK_CIKS = {
    "NVDA": "0001045810",
    "AAPL": "0000320193",
    "MSFT": "0000789019",
    "AMZN": "0001018724",
    "GOOGL": "0001652044",
    "META": "0001326801",
    "AVGO": "0001730168",
    "TSLA": "0001318605",
    "BRK-B": "0001067983",
    "LLY": "0000059478",
    "WMT": "0000104169",
    "JPM": "0000019617",
    "V": "0001403161",
    "XOM": "0000034088",
    "ORCL": "0001341439",
    "MA": "0001141391",
    "COST": "0000909832",
    "UNH": "0000731766",
    "NFLX": "0001065280",
    "JNJ": "0000200406",
    "PG": "0000080424",
    "HD": "0000354950",
    "KO": "0000021344",
    "INTC": "0000050863",
    "AMD": "0000002488",
}


class SecEdgarClient:
    """Thin, rate-limited client for SEC EDGAR submissions and XBRL companyfacts."""

    def __init__(self, cache_dir: str = CACHE_DIR, min_interval: float = 0.15):
        self.cache_dir = cache_dir
        self.min_interval = min_interval
        self._lock = threading.Lock()
        self._last_req_ts = 0.0
        self._ticker_map: Optional[Dict[str, Dict[str, Any]]] = None
        self.session = requests.Session()
        self.session.headers.update(
            {
                "User-Agent": SEC_USER_AGENT,
                "Accept-Encoding": "gzip, deflate",
                "Accept": "application/json",
            }
        )
        os.makedirs(self.cache_dir, exist_ok=True)

    def _throttle(self) -> None:
        with self._lock:
            now = time.time()
            wait = self.min_interval - (now - self._last_req_ts)
            if wait > 0:
                time.sleep(wait)
            self._last_req_ts = time.time()

    def _get_json(self, url: str, cache_path: str, ttl_seconds: int, force: bool = False) -> Dict[str, Any]:
        if not force and os.path.exists(cache_path):
            age = time.time() - os.path.getmtime(cache_path)
            if age < ttl_seconds:
                try:
                    with open(cache_path, "r", encoding="utf-8") as f:
                        return json.load(f)
                except Exception:
                    pass

        self._throttle()
        resp = self.session.get(url, timeout=25)
        resp.raise_for_status()
        data = resp.json()
        tmp_path = cache_path + ".tmp"
        with open(tmp_path, "w", encoding="utf-8") as f:
            json.dump(data, f)
        os.replace(tmp_path, cache_path)
        return data

    def get_ticker_map(self, force: bool = False) -> Dict[str, Dict[str, Any]]:
        if self._ticker_map is not None and not force:
            return self._ticker_map

        cache_path = os.path.join(self.cache_dir, "company_tickers.json")
        mapping: Dict[str, Dict[str, Any]] = {}
        try:
            raw = self._get_json(TICKERS_URL, cache_path, ttl_seconds=7 * 86400, force=force)
            for item in raw.values():
                sym = str(item.get("ticker", "")).upper().strip()
                cik_str = str(int(item["cik_str"])).zfill(10)
                entry = {"cik": cik_str, "title": item.get("title", sym), "ticker": sym}
                mapping[sym] = entry
                if "-" in sym:
                    mapping[sym.replace("-", ".")] = entry
                if "." in sym:
                    mapping[sym.replace(".", "-")] = entry
        except Exception:
            for sym, cik in FALLBACK_CIKS.items():
                mapping[sym] = {"cik": cik, "title": sym, "ticker": sym}

        self._ticker_map = mapping
        return mapping

    def resolve_cik(self, ticker: str) -> Optional[str]:
        sym = ticker.strip().upper()
        tmap = self.get_ticker_map()
        for candidate in (sym, sym.replace(".", "-"), sym.replace("-", ".")):
            if candidate in tmap:
                return tmap[candidate]["cik"]
        return FALLBACK_CIKS.get(sym)

    def get_submissions(self, cik: str, force: bool = False) -> Dict[str, Any]:
        cik10 = str(int(cik)).zfill(10)
        cache_path = os.path.join(self.cache_dir, f"submissions_CIK{cik10}.json")
        return self._get_json(
            SUBMISSIONS_URL.format(cik=cik10),
            cache_path,
            ttl_seconds=12 * 3600,
            force=force,
        )

    def get_company_facts(self, cik: str, force: bool = False) -> Dict[str, Any]:
        cik10 = str(int(cik)).zfill(10)
        cache_path = os.path.join(self.cache_dir, f"facts_CIK{cik10}.json")
        return self._get_json(
            COMPANY_FACTS_URL.format(cik=cik10),
            cache_path,
            ttl_seconds=24 * 3600,
            force=force,
        )

    def get_recent_filings(self, cik: str, force: bool = False) -> Dict[str, Any]:
        """Extract latest 10-K, 10-Q, and 8-K metadata + official EDGAR URLs."""
        cik10 = str(int(cik)).zfill(10)
        cik_int = str(int(cik))
        subs = self.get_submissions(cik10, force=force)
        recent = (subs.get("filings") or {}).get("recent") or {}
        forms = recent.get("form") or []
        accessions = recent.get("accessionNumber") or []
        filing_dates = recent.get("filingDate") or []
        report_dates = recent.get("reportDate") or []
        primary_docs = recent.get("primaryDocument") or []

        latest: Dict[str, Optional[Dict[str, str]]] = {
            "10-K": None,
            "10-Q": None,
            "8-K": None,
            "latest_periodic": None,
        }
        recent_list: List[Dict[str, str]] = []

        for idx, form in enumerate(forms):
            if form not in ("10-K", "10-Q", "8-K"):
                continue
            acc = accessions[idx] if idx < len(accessions) else ""
            fdate = filing_dates[idx] if idx < len(filing_dates) else ""
            rdate = report_dates[idx] if idx < len(report_dates) else ""
            pdoc = primary_docs[idx] if idx < len(primary_docs) else ""
            acc_nodash = acc.replace("-", "")
            url = (
                f"https://www.sec.gov/Archives/edgar/data/{cik_int}/{acc_nodash}/{pdoc}"
                if acc_nodash and pdoc
                else f"https://www.sec.gov/edgar/browse/?CIK={cik10}"
            )
            info = {
                "form": form,
                "accession": acc,
                "filing_date": fdate,
                "report_date": rdate,
                "url": url,
            }
            if latest[form] is None:
                latest[form] = info
            if form in ("10-K", "10-Q"):
                if latest["latest_periodic"] is None:
                    latest["latest_periodic"] = info
                if len(recent_list) < 6:
                    recent_list.append(info)
            if latest["10-K"] and latest["10-Q"] and latest["8-K"] and len(recent_list) >= 6:
                break

        return {
            "cik": cik10,
            "entity_name": subs.get("name", ""),
            "sic_description": subs.get("sicDescription", ""),
            "fiscal_year_end": subs.get("fiscalYearEnd", ""),
            "latest_10k": latest["10-K"],
            "latest_10q": latest["10-Q"],
            "latest_8k": latest["8-K"],
            "latest_periodic": latest["latest_periodic"],
            "recent_periodic": recent_list,
            "edgar_browse_url": f"https://www.sec.gov/edgar/browse/?CIK={cik10}",
        }

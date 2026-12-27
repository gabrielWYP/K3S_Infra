"""Market quote and price history fetcher (Yahoo Finance chart API + Stooq fallback)."""

import csv
import io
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

YAHOO_CHART_URLS = (
    "https://query1.finance.yahoo.com/v8/finance/chart/{ticker}",
    "https://query2.finance.yahoo.com/v8/finance/chart/{ticker}",
)
STOOQ_CSV_URL = "https://stooq.com/q/d/l/?s={symbol}&i=w"


class MarketDataClient:
    """Fetches latest price, 52-week range, and 1-year return with disk caching."""

    def __init__(self, cache_dir: str = CACHE_DIR, ttl_seconds: int = 3600, min_interval: float = 0.25):
        self.cache_dir = cache_dir
        self.ttl_seconds = ttl_seconds
        self.min_interval = min_interval
        self._lock = threading.Lock()
        self._last_req_ts = 0.0
        self.session = requests.Session()
        self.session.headers.update(
            {
                "User-Agent": "Mozilla/5.0",
                "Accept": "application/json,text/plain,*/*",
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

    def get_long_history(self, ticker: str, range_str: str = "10y", force: bool = False) -> Dict[str, Any]:
        """Fetch multi-year weekly OHLC, adjclose, and exact split events for point-in-time backtesting."""
        sym = ticker.strip().upper().replace(".", "-")
        cache_path = os.path.join(self.cache_dir, f"hist_{range_str}_{sym}.json")
        if not force and os.path.exists(cache_path):
            age = time.time() - os.path.getmtime(cache_path)
            if age < 24 * 3600:
                try:
                    with open(cache_path, "r", encoding="utf-8") as f:
                        cached = json.load(f)
                    if cached.get("prices"):
                        return cached
                except Exception:
                    pass

        resp = None
        for attempt in range(3):
            url_tpl = YAHOO_CHART_URLS[attempt % len(YAHOO_CHART_URLS)]
            try:
                self._throttle()
                r = self.session.get(
                    url_tpl.format(ticker=sym),
                    params={"range": range_str, "interval": "1wk", "events": "splits,div"},
                    timeout=20,
                )
                if r.status_code == 200:
                    resp = r
                    break
                if r.status_code == 429:
                    time.sleep(1.0 + attempt * 1.2)
                    continue
            except Exception:
                time.sleep(0.5)
                continue

        if resp is None:
            raise RuntimeError(f"No se pudo obtener historial de {range_str} para {sym}")

        payload = resp.json()
        results = (payload.get("chart") or {}).get("result") or []
        if not results:
            raise RuntimeError(f"Historial vacio para {sym}")
        res = results[0]
        timestamps = res.get("timestamp") or []
        quote_ind = ((res.get("indicators") or {}).get("quote") or [{}])[0]
        adj_ind = ((res.get("indicators") or {}).get("adjclose") or [{}])[0]
        closes = quote_ind.get("close") or []
        adjcloses = adj_ind.get("adjclose") or closes

        prices: List[Dict[str, Any]] = []
        for idx, ts in enumerate(timestamps):
            c = closes[idx] if idx < len(closes) else None
            ac = adjcloses[idx] if idx < len(adjcloses) else c
            if c is not None and c > 0:
                prices.append(
                    {
                        "date": time.strftime("%Y-%m-%d", time.gmtime(ts)),
                        "close": float(c),
                        "adjclose": float(ac) if (ac is not None and ac > 0) else float(c),
                    }
                )

        splits_raw = ((res.get("events") or {}).get("splits") or {}).values()
        splits: List[Dict[str, Any]] = []
        for sp in splits_raw:
            ts = sp.get("date")
            num = float(sp.get("numerator") or 1.0)
            den = float(sp.get("denominator") or 1.0)
            if ts and num > 0 and den > 0:
                splits.append(
                    {
                        "date": time.strftime("%Y-%m-%d", time.gmtime(ts)),
                        "ratio": num / den,
                    }
                )
        splits.sort(key=lambda x: x["date"])

        data = {
            "ticker": sym,
            "range": range_str,
            "prices": prices,
            "splits": splits,
            "fetched_at": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
        }
        tmp_path = cache_path + ".tmp"
        with open(tmp_path, "w", encoding="utf-8") as f:
            json.dump(data, f)
        os.replace(tmp_path, cache_path)
        return data

    def get_quote(self, ticker: str, force: bool = False) -> Dict[str, Any]:
        sym = ticker.strip().upper().replace(".", "-")
        cache_path = os.path.join(self.cache_dir, f"quote_{sym}.json")
        if not force and os.path.exists(cache_path):
            age = time.time() - os.path.getmtime(cache_path)
            if age < self.ttl_seconds:
                try:
                    with open(cache_path, "r", encoding="utf-8") as f:
                        cached = json.load(f)
                    if cached.get("price"):
                        return cached
                except Exception:
                    pass

        # Reuse fresh 10y/15y history cache when available (avoids redundant Yahoo requests on full S&P 500 scans)
        if not force:
            for rng in ("15y", "10y"):
                hpath = os.path.join(self.cache_dir, f"hist_{rng}_{sym}.json")
                if os.path.exists(hpath) and (time.time() - os.path.getmtime(hpath)) < 12 * 3600:
                    try:
                        with open(hpath, "r", encoding="utf-8") as f:
                            hdata = json.load(f)
                        bars = hdata.get("prices") or []
                        if len(bars) >= 2:
                            recent = bars[-52:]
                            closes = [float(b["close"]) for b in recent]
                            adjs = [float(b["adjclose"]) for b in recent]
                            price = closes[-1]
                            ret_1y = ((adjs[-1] - adjs[0]) / adjs[0]) if adjs[0] > 0 else None
                            return {
                                "ticker": sym,
                                "source": f"yahoo_{rng}_cache",
                                "price": round(price, 2),
                                "currency": "USD",
                                "exchange": "US",
                                "high_52w": round(max(closes), 2),
                                "low_52w": round(min(closes), 2),
                                "return_1y": round(float(ret_1y), 4) if ret_1y is not None else None,
                                "price_history": [{"date": b["date"], "close": round(float(b["close"]), 2)} for b in recent],
                                "splits": hdata.get("splits", []),
                                "fetched_at": hdata.get("fetched_at"),
                            }
                    except Exception:
                        pass

        quote = self._fetch_yahoo(sym)
        if not quote or not quote.get("price"):
            quote = self._fetch_stooq(sym)

        if quote and quote.get("price"):
            tmp_path = cache_path + ".tmp"
            with open(tmp_path, "w", encoding="utf-8") as f:
                json.dump(quote, f)
            os.replace(tmp_path, cache_path)
            return quote

        raise RuntimeError(f"No se pudo obtener precio de mercado para {sym}")

    def _fetch_yahoo(self, sym: str) -> Optional[Dict[str, Any]]:
        resp = None
        for attempt in range(3):
            url_tpl = YAHOO_CHART_URLS[attempt % len(YAHOO_CHART_URLS)]
            try:
                self._throttle()
                r = self.session.get(
                    url_tpl.format(ticker=sym),
                    params={"range": "1y", "interval": "1wk", "events": "splits"},
                    timeout=15,
                )
                if r.status_code == 200:
                    resp = r
                    break
                if r.status_code == 429:
                    time.sleep(1.0 + attempt * 1.2)
                    continue
            except Exception:
                time.sleep(0.5)
                continue

        if resp is None:
            return None

        try:
            payload = resp.json()
            results = (payload.get("chart") or {}).get("result") or []
            if not results:
                return None
            res = results[0]
            meta = res.get("meta") or {}
            closes_raw = (((res.get("indicators") or {}).get("quote") or [{}])[0].get("close")) or []
            timestamps = res.get("timestamp") or []

            series: List[Dict[str, Any]] = []
            closes: List[float] = []
            for ts, val in zip(timestamps, closes_raw):
                if val is not None and val > 0:
                    closes.append(float(val))
                    series.append(
                        {
                            "date": time.strftime("%Y-%m-%d", time.gmtime(ts)),
                            "close": round(float(val), 2),
                        }
                    )

            price = meta.get("regularMarketPrice") or (closes[-1] if closes else None)
            if not price or price <= 0:
                return None

            high_52w = meta.get("fiftyTwoWeekHigh") or (max(closes) if closes else price)
            low_52w = meta.get("fiftyTwoWeekLow") or (min(closes) if closes else price)
            ret_1y = ((price - closes[0]) / closes[0]) if len(closes) >= 2 and closes[0] > 0 else None

            splits_raw = ((res.get("events") or {}).get("splits") or {}).values()
            splits_list = []
            for sp in splits_raw:
                ts_sp = sp.get("date")
                num = float(sp.get("numerator") or 1.0)
                den = float(sp.get("denominator") or 1.0)
                if ts_sp and num > 0 and den > 0:
                    splits_list.append(
                        {"date": time.strftime("%Y-%m-%d", time.gmtime(ts_sp)), "ratio": num / den}
                    )
            splits_list.sort(key=lambda x: x["date"])

            return {
                "ticker": sym,
                "source": "yahoo",
                "price": round(float(price), 2),
                "currency": meta.get("currency", "USD"),
                "exchange": meta.get("exchangeName", ""),
                "high_52w": round(float(high_52w), 2) if high_52w else None,
                "low_52w": round(float(low_52w), 2) if low_52w else None,
                "return_1y": round(float(ret_1y), 4) if ret_1y is not None else None,
                "price_history": series[-52:],
                "splits": splits_list,
                "fetched_at": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
            }
        except Exception:
            return None

    def _fetch_stooq(self, sym: str) -> Optional[Dict[str, Any]]:
        try:
            stooq_sym = sym.lower().replace("-", "-") + ".us"
            resp = self.session.get(STOOQ_CSV_URL.format(symbol=stooq_sym), timeout=15)
            if resp.status_code != 200 or "Close" not in resp.text:
                return None
            reader = csv.DictReader(io.StringIO(resp.text))
            rows = []
            for row in reader:
                try:
                    c = float(row["Close"])
                    if c > 0:
                        rows.append({"date": row["Date"], "close": round(c, 2)})
                except Exception:
                    continue
            if not rows:
                return None
            recent = rows[-52:]
            closes = [r["close"] for r in recent]
            price = closes[-1]
            ret_1y = ((price - closes[0]) / closes[0]) if len(closes) >= 2 and closes[0] > 0 else None
            return {
                "ticker": sym,
                "source": "stooq",
                "price": round(price, 2),
                "currency": "USD",
                "exchange": "US",
                "high_52w": round(max(closes), 2),
                "low_52w": round(min(closes), 2),
                "return_1y": round(ret_1y, 4) if ret_1y is not None else None,
                "price_history": recent,
                "fetched_at": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
            }
        except Exception:
            return None

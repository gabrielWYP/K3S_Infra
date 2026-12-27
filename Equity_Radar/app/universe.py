"""Universe definitions (Top 10 USA, Top 25 USA, and full S&P 500)."""

import csv
import io
import json
import os
import time
from typing import Dict, List, Optional

import requests

DATA_DIR = os.environ.get(
    "EQUITY_RADAR_DATA_DIR",
    os.path.join(os.path.dirname(os.path.abspath(__file__)), "data"),
)
SP500_CACHE_PATH = os.path.join(DATA_DIR, "sp500_constituents.json")

SECTOR_ES = {
    "Information Technology": "Tecnologia",
    "Technology": "Tecnologia",
    "Health Care": "Salud",
    "Healthcare": "Salud",
    "Financials": "Finanzas",
    "Consumer Discretionary": "Consumo Discrecional",
    "Communication Services": "Comunicacion",
    "Industrials": "Industria",
    "Consumer Staples": "Consumo Basico",
    "Energy": "Energia",
    "Utilities": "Servicios Publicos",
    "Real Estate": "Bienes Raices",
    "Materials": "Materiales",
}

TOP10_USA: List[Dict[str, str]] = [
    {"ticker": "NVDA", "name": "NVIDIA Corp.", "sector": "Tecnologia", "is_financial": False},
    {"ticker": "AAPL", "name": "Apple Inc.", "sector": "Tecnologia", "is_financial": False},
    {"ticker": "MSFT", "name": "Microsoft Corp.", "sector": "Tecnologia", "is_financial": False},
    {"ticker": "AMZN", "name": "Amazon.com Inc.", "sector": "Consumo Discrecional", "is_financial": False},
    {"ticker": "GOOGL", "name": "Alphabet Inc.", "sector": "Comunicacion", "is_financial": False},
    {"ticker": "META", "name": "Meta Platforms Inc.", "sector": "Comunicacion", "is_financial": False},
    {"ticker": "AVGO", "name": "Broadcom Inc.", "sector": "Tecnologia", "is_financial": False},
    {"ticker": "TSLA", "name": "Tesla Inc.", "sector": "Consumo Discrecional", "is_financial": False},
    {"ticker": "BRK-B", "name": "Berkshire Hathaway Inc.", "sector": "Finanzas", "is_financial": True},
    {"ticker": "LLY", "name": "Eli Lilly & Co.", "sector": "Salud", "is_financial": False},
]

EXTRA_TOP25: List[Dict[str, str]] = [
    {"ticker": "WMT", "name": "Walmart Inc.", "sector": "Consumo Basico", "is_financial": False},
    {"ticker": "JPM", "name": "JPMorgan Chase & Co.", "sector": "Finanzas", "is_financial": True},
    {"ticker": "V", "name": "Visa Inc.", "sector": "Finanzas", "is_financial": False},
    {"ticker": "XOM", "name": "Exxon Mobil Corp.", "sector": "Energia", "is_financial": False},
    {"ticker": "ORCL", "name": "Oracle Corp.", "sector": "Tecnologia", "is_financial": False},
    {"ticker": "MA", "name": "Mastercard Inc.", "sector": "Finanzas", "is_financial": False},
    {"ticker": "COST", "name": "Costco Wholesale Corp.", "sector": "Consumo Basico", "is_financial": False},
    {"ticker": "UNH", "name": "UnitedHealth Group Inc.", "sector": "Salud", "is_financial": False},
    {"ticker": "NFLX", "name": "Netflix Inc.", "sector": "Comunicacion", "is_financial": False},
    {"ticker": "JNJ", "name": "Johnson & Johnson", "sector": "Salud", "is_financial": False},
    {"ticker": "PG", "name": "Procter & Gamble Co.", "sector": "Consumo Basico", "is_financial": False},
    {"ticker": "HD", "name": "Home Depot Inc.", "sector": "Consumo Discrecional", "is_financial": False},
    {"ticker": "KO", "name": "Coca-Cola Co.", "sector": "Consumo Basico", "is_financial": False},
    {"ticker": "INTC", "name": "Intel Corp.", "sector": "Tecnologia", "is_financial": False},
    {"ticker": "AMD", "name": "Advanced Micro Devices", "sector": "Tecnologia", "is_financial": False},
]

TOP25_USA: List[Dict[str, str]] = TOP10_USA + EXTRA_TOP25

EXTRA_BACKTEST_DIVERSE: List[Dict[str, str]] = [
    {"ticker": "PFE", "name": "Pfizer Inc.", "sector": "Salud", "is_financial": False},
    {"ticker": "DIS", "name": "Walt Disney Co.", "sector": "Comunicacion", "is_financial": False},
    {"ticker": "NKE", "name": "Nike Inc.", "sector": "Consumo Discrecional", "is_financial": False},
    {"ticker": "PYPL", "name": "PayPal Holdings Inc.", "sector": "Finanzas", "is_financial": False},
    {"ticker": "BA", "name": "Boeing Co.", "sector": "Industria", "is_financial": False},
    {"ticker": "VZ", "name": "Verizon Communications", "sector": "Comunicacion", "is_financial": False},
    {"ticker": "IBM", "name": "IBM Corp.", "sector": "Tecnologia", "is_financial": False},
    {"ticker": "CVS", "name": "CVS Health Corp.", "sector": "Salud", "is_financial": False},
    {"ticker": "CSCO", "name": "Cisco Systems Inc.", "sector": "Tecnologia", "is_financial": False},
    {"ticker": "MRK", "name": "Merck & Co. Inc.", "sector": "Salud", "is_financial": False},
]

BACKTEST35_USA: List[Dict[str, str]] = TOP25_USA + EXTRA_BACKTEST_DIVERSE

SP500_CSV_URL = (
    "https://raw.githubusercontent.com/datasets/s-and-p-500-companies/main/data/constituents.csv"
)


def normalize_ticker(ticker: str) -> str:
    """Normalize ticker symbol for Yahoo/SEC lookup (e.g., BRK.B -> BRK-B)."""
    return ticker.strip().upper().replace(".", "-")


def load_sp500_constituents(force_refresh: bool = False) -> List[Dict[str, str]]:
    """Fetch and cache the full S&P 500 list, falling back to Top 25 if offline."""
    os.makedirs(DATA_DIR, exist_ok=True)
    if not force_refresh and os.path.exists(SP500_CACHE_PATH):
        age = time.time() - os.path.getmtime(SP500_CACHE_PATH)
        if age < 7 * 86400:
            try:
                with open(SP500_CACHE_PATH, "r", encoding="utf-8") as f:
                    cached = json.load(f)
                if cached:
                    return cached
            except Exception:
                pass

    try:
        resp = requests.get(
            SP500_CSV_URL,
            timeout=15,
            headers={"User-Agent": "EquityRadarMVP/1.0"},
        )
        resp.raise_for_status()
        reader = csv.DictReader(io.StringIO(resp.text))
        items = []
        seen = set()
        for row in reader:
            raw_sym = (row.get("Symbol") or "").strip()
            if not raw_sym:
                continue
            sym = normalize_ticker(raw_sym)
            if sym in seen:
                continue
            seen.add(sym)
            raw_sector = (row.get("GICS Sector") or row.get("Sector") or "General").strip()
            sector_es = SECTOR_ES.get(raw_sector, raw_sector)
            is_fin = raw_sector == "Financials" and sym not in {"V", "MA", "PYPL", "FI", "FIS"}
            items.append(
                {
                    "ticker": sym,
                    "name": (row.get("Security") or row.get("Name") or sym).strip(),
                    "sector": sector_es,
                    "is_financial": is_fin,
                }
            )
        if items:
            with open(SP500_CACHE_PATH, "w", encoding="utf-8") as f:
                json.dump(items, f, ensure_ascii=False, indent=2)
            return items
    except Exception:
        pass

    return list(TOP25_USA)


def get_universe(name: str = "top10", limit: Optional[int] = None) -> List[Dict[str, str]]:
    """Return a list of company metadata dicts for the requested universe."""
    key = (name or "top10").strip().lower()
    if key == "top10":
        items = list(TOP10_USA)
    elif key == "top25":
        items = list(TOP25_USA)
    elif key == "backtest35":
        items = list(BACKTEST35_USA)
    elif key == "sp500":
        items = load_sp500_constituents()
    else:
        known = {c["ticker"]: c for c in load_sp500_constituents()}
        for c in TOP25_USA:
            known.setdefault(c["ticker"], c)
        items = []
        for t in key.split(","):
            sym = normalize_ticker(t)
            if not sym:
                continue
            if sym in known:
                items.append(known[sym])
            else:
                items.append(
                    {"ticker": sym, "name": sym, "sector": "General", "is_financial": False}
                )
    if limit is not None and limit > 0:
        return items[:limit]
    return items

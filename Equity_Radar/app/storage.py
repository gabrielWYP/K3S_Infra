"""SQLite persistence for Equity Radar analyses, filing tracking, and history."""

import json
import os
import sqlite3
import time
from typing import Any, Dict, List, Optional

DATA_DIR = os.environ.get(
    "EQUITY_RADAR_DATA_DIR",
    os.path.join(os.path.dirname(os.path.abspath(__file__)), "data"),
)
DB_PATH = os.path.join(DATA_DIR, "equity_radar.db")


class RadarStorage:
    def __init__(self, db_path: str = DB_PATH):
        self.db_path = db_path
        os.makedirs(os.path.dirname(self.db_path), exist_ok=True)
        self._init_db()

    def _connect(self) -> sqlite3.Connection:
        conn = sqlite3.connect(self.db_path, timeout=20)
        conn.row_factory = sqlite3.Row
        conn.execute("PRAGMA journal_mode=WAL;")
        conn.execute("PRAGMA busy_timeout=15000;")
        return conn

    def _init_db(self) -> None:
        with self._connect() as conn:
            conn.executescript(
                """
                CREATE TABLE IF NOT EXISTS companies (
                    ticker TEXT PRIMARY KEY,
                    name TEXT NOT NULL,
                    sector TEXT NOT NULL,
                    cik TEXT,
                    price REAL,
                    market_cap REAL,
                    global_score REAL,
                    short_score REAL,
                    long_score REAL,
                    valuation_score REAL,
                    quality_score REAL,
                    health_score REAL,
                    growth_score REAL,
                    valuation_status TEXT,
                    latest_form TEXT,
                    latest_accession TEXT,
                    latest_filing_date TEXT,
                    is_new_filing INTEGER DEFAULT 0,
                    updated_at TEXT NOT NULL,
                    payload_json TEXT NOT NULL
                );

                CREATE TABLE IF NOT EXISTS score_history (
                    id INTEGER PRIMARY KEY AUTOINCREMENT,
                    ticker TEXT NOT NULL,
                    accession TEXT,
                    filing_date TEXT,
                    price REAL,
                    global_score REAL,
                    short_score REAL,
                    long_score REAL,
                    recorded_at TEXT NOT NULL
                );

                CREATE TABLE IF NOT EXISTS runs (
                    id INTEGER PRIMARY KEY AUTOINCREMENT,
                    universe TEXT NOT NULL,
                    total_requested INTEGER,
                    succeeded INTEGER,
                    failed INTEGER,
                    new_filings INTEGER,
                    started_at TEXT NOT NULL,
                    finished_at TEXT NOT NULL
                );
                """
            )

    def get_existing_accession(self, ticker: str) -> Optional[str]:
        with self._connect() as conn:
            row = conn.execute(
                "SELECT latest_accession FROM companies WHERE ticker = ?",
                (ticker.upper(),),
            ).fetchone()
            return row["latest_accession"] if row else None

    def save_analysis(self, record: Dict[str, Any]) -> bool:
        """Upsert company analysis and return True if a newer SEC filing was detected."""
        ticker = record["ticker"].upper()
        filings = record.get("filings") or {}
        latest_periodic = filings.get("latest_periodic") or {}
        accession = latest_periodic.get("accession") or ""
        filing_form = latest_periodic.get("form") or ""
        filing_date = latest_periodic.get("filing_date") or ""

        prev_acc = self.get_existing_accession(ticker)
        is_new_filing = bool(prev_acc and accession and prev_acc != accession)

        scores = (record.get("scoring") or {}).get("scores") or {}
        pillars = (record.get("scoring") or {}).get("pillars") or {}
        val_status = (record.get("scoring") or {}).get("valuation_status") or ""
        now_iso = time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime())

        record["updated_at"] = now_iso
        record["is_new_filing"] = is_new_filing

        payload_str = json.dumps(record, ensure_ascii=False)

        with self._connect() as conn:
            conn.execute(
                """
                INSERT INTO companies (
                    ticker, name, sector, cik, price, market_cap,
                    global_score, short_score, long_score,
                    valuation_score, quality_score, health_score, growth_score,
                    valuation_status, latest_form, latest_accession, latest_filing_date,
                    is_new_filing, updated_at, payload_json
                ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                ON CONFLICT(ticker) DO UPDATE SET
                    name = excluded.name,
                    sector = excluded.sector,
                    cik = excluded.cik,
                    price = excluded.price,
                    market_cap = excluded.market_cap,
                    global_score = excluded.global_score,
                    short_score = excluded.short_score,
                    long_score = excluded.long_score,
                    valuation_score = excluded.valuation_score,
                    quality_score = excluded.quality_score,
                    health_score = excluded.health_score,
                    growth_score = excluded.growth_score,
                    valuation_status = excluded.valuation_status,
                    latest_form = excluded.latest_form,
                    latest_accession = excluded.latest_accession,
                    latest_filing_date = excluded.latest_filing_date,
                    is_new_filing = excluded.is_new_filing,
                    updated_at = excluded.updated_at,
                    payload_json = excluded.payload_json
                """,
                (
                    ticker,
                    record.get("name", ticker),
                    record.get("sector", "General"),
                    record.get("cik"),
                    record.get("price"),
                    record.get("market_cap"),
                    scores.get("global"),
                    scores.get("short"),
                    scores.get("long"),
                    pillars.get("valuation"),
                    pillars.get("quality"),
                    pillars.get("health"),
                    pillars.get("growth"),
                    val_status,
                    filing_form,
                    accession,
                    filing_date,
                    1 if is_new_filing else 0,
                    now_iso,
                    payload_str,
                ),
            )

            # Record history snapshot when first seen or when a new filing arrives
            if not prev_acc or is_new_filing:
                conn.execute(
                    """
                    INSERT INTO score_history (
                        ticker, accession, filing_date, price,
                        global_score, short_score, long_score, recorded_at
                    ) VALUES (?, ?, ?, ?, ?, ?, ?, ?)
                    """,
                    (
                        ticker,
                        accession,
                        filing_date,
                        record.get("price"),
                        scores.get("global"),
                        scores.get("short"),
                        scores.get("long"),
                        now_iso,
                    ),
                )

        return is_new_filing

    def log_run(
        self,
        universe: str,
        total_requested: int,
        succeeded: int,
        failed: int,
        new_filings: int,
        started_at: str,
    ) -> None:
        finished_at = time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime())
        with self._connect() as conn:
            conn.execute(
                """
                INSERT INTO runs (
                    universe, total_requested, succeeded, failed,
                    new_filings, started_at, finished_at
                ) VALUES (?, ?, ?, ?, ?, ?, ?)
                """,
                (universe, total_requested, succeeded, failed, new_filings, started_at, finished_at),
            )

    def list_companies(self) -> List[Dict[str, Any]]:
        with self._connect() as conn:
            rows = conn.execute(
                "SELECT payload_json FROM companies ORDER BY global_score DESC"
            ).fetchall()
        results = []
        for row in rows:
            try:
                results.append(json.loads(row["payload_json"]))
            except Exception:
                continue
        return results

    def get_company(self, ticker: str) -> Optional[Dict[str, Any]]:
        with self._connect() as conn:
            row = conn.execute(
                "SELECT payload_json FROM companies WHERE ticker = ?",
                (ticker.upper(),),
            ).fetchone()
            if not row:
                return None
            data = json.loads(row["payload_json"])
            hist_rows = conn.execute(
                """
                SELECT accession, filing_date, price, global_score, short_score, long_score, recorded_at
                FROM score_history WHERE ticker = ? ORDER BY recorded_at DESC LIMIT 12
                """,
                (ticker.upper(),),
            ).fetchall()
            data["score_history"] = [dict(r) for r in hist_rows]
            return data

    def get_last_run(self) -> Optional[Dict[str, Any]]:
        with self._connect() as conn:
            row = conn.execute(
                "SELECT * FROM runs ORDER BY id DESC LIMIT 1"
            ).fetchone()
            return dict(row) if row else None

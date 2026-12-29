"""Unit tests for Equity Radar metrics, v3 scoring, split adjustment, and storage."""

import os
import sys
import tempfile

APP_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
if APP_DIR not in sys.path:
    sys.path.insert(0, APP_DIR)

from metrics import compute_company_metrics  # noqa: E402
from scoring import score_company  # noqa: E402
from storage import RadarStorage  # noqa: E402


def _mock_facts(revenue=100e9, net_income=20e9, ocf=25e9, capex=5e9, shares=1e9, cash=30e9, debt=10e9, equity=60e9):
    """Build synthetic multi-year SEC XBRL companyfacts payload."""
    rev_rows = []
    ni_rows = []
    ocf_rows = []
    capex_rows = []
    sh_rows = []
    for i, yr in enumerate([2022, 2023, 2024, 2025]):
        g = 1.12 ** (i - 3)
        rev_rows.append({"form": "10-K", "start": f"{yr}-01-01", "end": f"{yr}-12-31", "filed": f"{yr+1}-02-15", "val": revenue * g})
        ni_rows.append({"form": "10-K", "start": f"{yr}-01-01", "end": f"{yr}-12-31", "filed": f"{yr+1}-02-15", "val": net_income * g})
        ocf_rows.append({"form": "10-K", "start": f"{yr}-01-01", "end": f"{yr}-12-31", "filed": f"{yr+1}-02-15", "val": ocf * g})
        capex_rows.append({"form": "10-K", "start": f"{yr}-01-01", "end": f"{yr}-12-31", "filed": f"{yr+1}-02-15", "val": capex * g})
        sh_rows.append({"form": "10-K", "start": f"{yr}-01-01", "end": f"{yr}-12-31", "filed": f"{yr+1}-02-15", "val": shares * (1.0 - 0.02 * i)})

    return {
        "facts": {
            "us-gaap": {
                "Revenues": {"units": {"USD": rev_rows}},
                "OperatingIncomeLoss": {"units": {"USD": [{"form": "10-K", "start": "2025-01-01", "end": "2025-12-31", "filed": "2026-02-15", "val": net_income * 1.25}]}},
                "NetIncomeLoss": {"units": {"USD": ni_rows}},
                "NetCashProvidedByUsedInOperatingActivities": {"units": {"USD": ocf_rows}},
                "PaymentsToAcquirePropertyPlantAndEquipment": {"units": {"USD": capex_rows}},
                "WeightedAverageNumberOfDilutedSharesOutstanding": {"units": {"shares": sh_rows}},
                "CashAndCashEquivalentsAtCarryingValue": {"units": {"USD": [{"form": "10-K", "end": "2025-12-31", "filed": "2026-02-15", "val": cash}]}},
                "LongTermDebt": {"units": {"USD": [{"form": "10-K", "end": "2025-12-31", "filed": "2026-02-15", "val": debt}]}},
                "StockholdersEquity": {"units": {"USD": [{"form": "10-K", "end": "2025-12-31", "filed": "2026-02-15", "val": equity}]}},
                "AssetsCurrent": {"units": {"USD": [{"form": "10-K", "end": "2025-12-31", "filed": "2026-02-15", "val": cash * 1.5}]}},
                "LiabilitiesCurrent": {"units": {"USD": [{"form": "10-K", "end": "2025-12-31", "filed": "2026-02-15", "val": cash * 0.7}]}},
            }
        }
    }


def test_attractive_company_scores_high():
    meta = {"ticker": "GOOD", "name": "Good Corp", "sector": "Tecnologia", "is_financial": False}
    facts = _mock_facts(revenue=100e9, net_income=20e9, ocf=25e9, capex=5e9, shares=1e9)
    filings = {"cik": "0000000001", "entity_name": "Good Corp", "latest_periodic": {"form": "10-K", "accession": "0001-26-0001", "filing_date": "2026-02-15"}}
    quote = {"price": 220.0, "high_52w": 240.0, "low_52w": 180.0, "return_1y": 0.15, "source": "test", "splits": []}

    m = compute_company_metrics(meta, facts, filings, quote)
    sc = score_company(m)

    assert sc["model_version"] == "v3-SP500-ValueGrowth"
    assert m["pe"] < 15.0
    assert m["ps"] < 3.0
    assert m["peg"] is not None and m["peg"] < 1.5
    assert sc["scores"]["global"] >= 75.0
    assert sc["verdicts"]["global"]["code"] == "buy"


def test_bubble_company_scores_low():
    meta = {"ticker": "HYPE", "name": "Hype Corp", "sector": "Tecnologia", "is_financial": False}
    facts = _mock_facts(revenue=10e9, net_income=0.5e9, ocf=0.4e9, capex=0.6e9, shares=1e9, cash=2e9, debt=20e9, equity=10e9)
    filings = {"cik": "0000000002", "entity_name": "Hype Corp", "latest_periodic": {"form": "10-K", "accession": "0002-26-0001", "filing_date": "2026-02-15"}}
    quote = {"price": 250.0, "high_52w": 300.0, "low_52w": 120.0, "return_1y": 0.80, "source": "test", "splits": []}

    m = compute_company_metrics(meta, facts, filings, quote)
    sc = score_company(m)

    assert m["pe"] > 400.0
    assert m["margin_of_safety"] is None or m["margin_of_safety"] < -0.5
    assert sc["scores"]["global"] < 45.0


def test_post_filing_stock_split_adjusts_shares():
    meta = {"ticker": "SPLT", "name": "Split Corp", "sector": "Tecnologia", "is_financial": False}
    facts = _mock_facts(revenue=50e9, net_income=10e9, shares=100e6)  # 100M pre-split shares filed 2026-02-15
    filings = {"cik": "0000000003", "entity_name": "Split Corp"}
    # 10-for-1 split happened in April 2026, price is now $150 post-split (Market Cap should be $150B, not $15B)
    quote = {"price": 150.0, "high_52w": 160.0, "low_52w": 110.0, "source": "test", "splits": [{"date": "2026-04-06", "ratio": 10.0}]}

    m = compute_company_metrics(meta, facts, filings, quote)
    assert m["pe"] is not None
    assert 13.0 <= m["pe"] <= 17.0


def test_storage_wal_and_new_filing_detection():
    with tempfile.TemporaryDirectory() as td:
        db = RadarStorage(db_path=os.path.join(td, "test.db"))
        rec = {
            "ticker": "TEST",
            "name": "Test Inc",
            "sector": "Tecnologia",
            "cik": "0000000001",
            "price": 100.0,
            "market_cap": 100e9,
            "filings": {"latest_periodic": {"form": "10-Q", "accession": "acc-1", "filing_date": "2026-05-01"}},
            "scoring": {
                "scores": {"global": 75.0, "short": 74.0, "long": 76.0},
                "pillars": {"valuation": 80.0, "quality": 70.0, "health": 75.0, "growth": 75.0},
                "valuation_status": "Subvalorada",
            },
        }
        assert db.save_analysis(rec) is False
        assert len(db.list_companies()) == 1

        rec["filings"]["latest_periodic"]["accession"] = "acc-2"
        assert db.save_analysis(rec) is True
        loaded = db.get_company("TEST")
        assert loaded is not None
        assert len(loaded["score_history"]) == 2


def test_admin_auth_guards(monkeypatch):
    import server  # noqa: E402

    # Local dev mode (no token required)
    monkeypatch.delenv("EQUITY_RADAR_REQUIRE_ADMIN_TOKEN", raising=False)
    monkeypatch.delenv("EQUITY_RADAR_ADMIN_TOKEN", raising=False)
    assert server._is_admin_required() is False
    assert server._check_admin_auth({})[0] is True

    # Production mode without configured Secret -> 403 fail-closed
    monkeypatch.setenv("EQUITY_RADAR_REQUIRE_ADMIN_TOKEN", "true")
    ok, status, _ = server._check_admin_auth({})
    assert ok is False and status == 403

    # Production mode with Secret configured -> 401 on missing/wrong, 200 on valid
    monkeypatch.setenv("EQUITY_RADAR_ADMIN_TOKEN", "super-secret-token")
    assert server._check_admin_auth({})[:2] == (False, 401)
    assert server._check_admin_auth({"X-Admin-Token": "wrong"})[:2] == (False, 401)
    assert server._check_admin_auth({"X-Admin-Token": "super-secret-token"})[:2] == (True, 200)
    assert server._check_admin_auth({"Authorization": "Bearer super-secret-token"})[:2] == (True, 200)

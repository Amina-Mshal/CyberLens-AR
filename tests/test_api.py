import pytest
from fastapi.testclient import TestClient
from main import app

client = TestClient(app)


def body(**kw):
    d = {"manufacturer": "AcmeNet", "model": "AX-3000", "hardware_version": "1.2", "firmware_version": "1.3.0", "use_mock": True}
    d.update(kw); return d


def test_health():
    assert client.get("/api/v1/health").json()["status"] == "ok"


def test_demo_confirmed_and_kev():
    r = client.post("/api/v1/analyze", json=body()).json()
    assert r["mode"] == "demo" and r["analysis_complete"]
    s = r["summary"]
    assert s["confirmed"] == 2 and s["kev_count"] == 1 and s["highest_severity"] == "Critical"
    assert all(v["is_demo"] and v["cve_id"].startswith("DEMO-") for v in r["vulnerabilities"])
    assert r["firmware"]["update_available"] is True


def test_fixed_firmware_excludes():
    r = client.post("/api/v1/analyze", json=body(firmware_version="1.4.2")).json()
    assert r["summary"]["total"] == 0 and r["summary"]["excluded_not_affected"] == 2
    assert r["firmware"]["status"] == "up_to_date"


def test_unknown_firmware_gives_potential_only_and_no_outdated_claim():
    r = client.post("/api/v1/analyze", json=body(manufacturer="Globex", model="GX-100", hardware_version="1.0", firmware_version=None)).json()
    assert r["summary"]["confirmed"] == 0 and r["summary"]["potential"] == 2
    assert r["firmware"]["update_available"] is None and r["firmware"]["status"] == "unverified"


def test_unknown_device_demo_mode():
    r = client.post("/api/v1/analyze", json=body(manufacturer="Foo", model="Bar-1")).json()
    assert r["summary"]["total"] == 0


def test_validation_error():
    assert client.post("/api/v1/analyze", json={"model": "x"}).status_code == 422


def test_identify_endpoint():
    r = client.post("/api/v1/identify", json={"text": "TP-Link\nModel: Archer C7\nVer: 5.0\nS/N: 22A3456789012"}).json()
    assert r["model"] == "Archer C7" and r["serial_detected"] and "22A3456789012" not in str(r)


def test_live_mode_source_failure_is_reported(monkeypatch):
    """If every upstream source fails, the API must say analysis is INCOMPLETE, not 'safe'."""
    from services import nvd, circl, kev
    async def boom(*a, **k): raise nvd.SourceError("offline")
    monkeypatch.setattr(nvd, "search", boom); monkeypatch.setattr(circl, "search", boom); monkeypatch.setattr(kev, "load", boom)
    r = client.post("/api/v1/analyze", json=body(use_mock=False, manufacturer="TP-Link", model="Archer C7")).json()
    assert r["mode"] == "live" and r["analysis_complete"] is False
    assert not any(s["ok"] for s in r["sources"])


def test_live_mode_with_stubbed_nvd(monkeypatch):
    from services import nvd, kev
    from tests.test_matcher import NVD_SHAPED
    async def fake_search(k, limit=100): return [nvd.parse_cve(NVD_SHAPED)]
    async def fake_kev(): return {"CVE-0000-00001": {"due": "2030-01-01", "action": "Apply updates.", "ransomware": "Unknown"}}
    monkeypatch.setattr(nvd, "search", fake_search); monkeypatch.setattr(kev, "load", fake_kev)
    r = client.post("/api/v1/analyze", json=body(use_mock=False, manufacturer="ExampleCorp", model="EX-100", hardware_version="2.0", firmware_version="1.4.0")).json()
    v = r["vulnerabilities"][0]
    assert v["match_type"] == "confirmed" and v["in_kev"] and v["remediation"].startswith("CISA required action")

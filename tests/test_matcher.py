"""Matcher tests use a SYNTHETIC record shaped like NVD 2.0 output (ID is intentionally invalid)."""
from services import nvd
from services.matcher import classify
from services.versions import in_range, parse_version

NVD_SHAPED = {"cve": {
    "id": "CVE-0000-00001",
    "descriptions": [{"lang": "en", "value": "Synthetic test record for ExampleCorp EX-100. Not a real CVE."}],
    "metrics": {"cvssMetricV31": [{"cvssData": {"baseScore": 8.1, "baseSeverity": "HIGH"}}]},
    "configurations": [{"nodes": [{"cpeMatch": [
        {"vulnerable": True, "criteria": "cpe:2.3:o:examplecorp:ex-100_firmware:*:*:*:*:*:*:*:*",
         "versionStartIncluding": "1.0", "versionEndExcluding": "1.5.2"},
        {"vulnerable": True, "criteria": "cpe:2.3:h:examplecorp:ex-100:2.0:*:*:*:*:*:*:*"}]}]}],
    "references": [{"url": "https://example.com/patch", "tags": ["Patch"]}]}}


def cve():
    return nvd.parse_cve(NVD_SHAPED)


def test_parse():
    c = cve()
    assert c["cvss_score"] == 8.1 and c["severity"] == "High" and len(c["cpes"]) == 2


def test_confirmed():
    assert classify(cve(), "ExampleCorp", "EX-100", "2.0", "1.4.0")[0] == "confirmed"


def test_excluded_when_fixed():
    assert classify(cve(), "ExampleCorp", "EX-100", "2.0", "1.5.2")[0] == "excluded"


def test_potential_without_firmware():
    assert classify(cve(), "ExampleCorp", "EX-100", "2.0", None)[0] == "potential"


def test_potential_on_hardware_mismatch():
    assert classify(cve(), "ExampleCorp", "EX-100", "9.9", "1.4.0")[0] == "potential"


def test_unrelated_dropped():
    assert classify(cve(), "ExampleCorp", "ZZ-999", None, "1.0")[0] is None


def test_insufficient_text_only():
    c = cve(); c["cpes"] = []
    assert classify(c, "ExampleCorp", "EX-100", None, None)[0] == "insufficient"


def test_versions():
    assert parse_version("V3.15.3 Build 2019") == (3, 15, 3)
    assert in_range("1.4", "1.0", None, None, "1.5.2") and not in_range("1.5.2", None, None, None, "1.5.2")

"""Orchestrates one analysis: live (NVD + KEV, CIRCL fallback) or demo mode."""
from datetime import datetime, timezone
from typing import List

import config
from models.schemas import (AnalysisResponse, DeviceQuery, SourceStatus, Summary, Vulnerability)
from services import circl, firmware, kev, matcher, mock_provider, nvd, recommendations
from services.nvd import SourceError

DISCLAIMERS = [
    "Results are informational and may be incomplete. Always verify against the manufacturer's advisories.",
    "'Confirmed' means NVD structured data lists this product and firmware as affected - not that the exact device was tested.",
    "An empty result does not prove a device is secure.",
]
_ORDER = {"Critical": 4, "High": 3, "Medium": 2, "Low": 1, "Unknown": 0}
_MT = {"confirmed": 0, "potential": 1, "insufficient": 2}


def _summary(vulns: List[Vulnerability], excluded: int) -> Summary:
    scores = [v.cvss_score for v in vulns if v.cvss_score is not None]
    top = max((v.severity for v in vulns), key=lambda s: _ORDER.get(s, 0), default="None")
    return Summary(total=len(vulns), confirmed=sum(v.match_type == "confirmed" for v in vulns),
                   potential=sum(v.match_type == "potential" for v in vulns),
                   insufficient=sum(v.match_type == "insufficient" for v in vulns),
                   excluded_not_affected=excluded, highest_severity=top,
                   max_cvss=max(scores) if scores else None, kev_count=sum(v.in_kev for v in vulns))


def _sev(score):
    if score is None:
        return "Unknown"
    return "Critical" if score >= 9 else "High" if score >= 7 else "Medium" if score >= 4 else "Low"


def _remediation(cve: dict, kev_info):
    """Only text/links from official sources; never invented."""
    if kev_info and kev_info.get("action"):
        return f"CISA required action: {kev_info['action']}"
    if cve.get("kev_action"):
        return f"CISA required action: {cve['kev_action']}"
    patch = [r["url"] for r in cve["references"] if {"Patch", "Vendor Advisory"} & set(r["tags"])]
    return ("Vendor patch / advisory: " + ", ".join(patch[:3])) if patch else None


async def analyze(q: DeviceQuery) -> AnalysisResponse:
    use_mock = config.MOCK_MODE_DEFAULT if q.use_mock is None else q.use_mock
    sources: List[SourceStatus] = []
    vulns: List[Vulnerability] = []
    excluded, complete = 0, True

    if use_mock:
        rows, excluded = mock_provider.lookup(q.manufacturer, q.model, q.hardware_version, q.firmware_version)
        for r in rows:
            rec = r["rec"]
            vulns.append(Vulnerability(
                cve_id=rec["id"], title=rec["title"], description=rec["description"],
                cvss_score=rec["cvss_score"], cvss_version=rec["cvss_version"], severity=_sev(rec["cvss_score"]),
                affected=r["affected"], in_kev=rec.get("in_kev", False), kev_due_date=rec.get("kev_due_date"),
                remediation=rec.get("remediation"), references=rec.get("references", []),
                match_type=r["match_type"], match_reason=r["reason"], source="demo", is_demo=True))
        sources.append(SourceStatus(name="Bundled demo data", ok=True, detail="Fictional records (DEMO-*), not real CVEs."))
        fw = firmware.build(q.manufacturer, q.firmware_version,
                            mock_provider.latest_demo_firmware(q.manufacturer, q.model), demo=True)
    else:
        raw: List[dict] = []
        try:
            raw = await nvd.search(f"{q.manufacturer} {q.model}")
            sources.append(SourceStatus(name="NIST NVD", ok=True, detail=f"{len(raw)} candidate CVEs retrieved."))
        except SourceError as e:
            sources.append(SourceStatus(name="NIST NVD", ok=False, detail=str(e)))
            try:
                raw = await circl.search(q.manufacturer, q.model)
                sources.append(SourceStatus(name="CIRCL (fallback)", ok=True,
                                            detail=f"{len(raw)} unverified CVE ids; all marked 'insufficient'."))
            except SourceError as e2:
                sources.append(SourceStatus(name="CIRCL (fallback)", ok=False, detail=str(e2)))
                complete = False
        kev_map = {}
        try:
            kev_map = await kev.load()
            sources.append(SourceStatus(name="CISA KEV", ok=True, detail=f"{len(kev_map)} known-exploited CVEs loaded."))
        except SourceError as e:
            sources.append(SourceStatus(name="CISA KEV", ok=False, detail=str(e)))
            complete = False
        from_circl = any(s.name.startswith("CIRCL") and s.ok for s in sources)
        for cve in raw:
            if from_circl:
                mt, why = "insufficient", "Returned by CIRCL vendor/product search; version applicability not verified."
            else:
                mt, why = matcher.classify(cve, q.manufacturer, q.model, q.hardware_version, q.firmware_version)
            if mt == "excluded":
                excluded += 1
                continue
            if mt is None:
                continue
            k = kev_map.get(cve["id"])
            in_kev = bool(k) or bool(cve.get("kev_added"))
            vulns.append(Vulnerability(
                cve_id=cve["id"], title=cve["description"].split(". ")[0][:140] or cve["id"],
                description=cve["description"], cvss_score=cve["cvss_score"], cvss_version=cve["cvss_version"],
                severity=cve["severity"], affected=[f'{c["vendor"]}:{c["product"]}:{c["version"]}' for c in cve["cpes"] if c["vulnerable"]][:6],
                in_kev=in_kev, kev_due_date=(k or {}).get("due") or cve.get("kev_due"),
                kev_ransomware_use=(k or {}).get("ransomware"), remediation=_remediation(cve, k),
                references=[r["url"] for r in cve["references"]][:8], match_type=mt, match_reason=why,
                source="circl" if from_circl else "nvd"))
        fw = firmware.build(q.manufacturer, q.firmware_version)

    vulns.sort(key=lambda v: (_MT[v.match_type], not v.in_kev, -(v.cvss_score or 0)))
    return AnalysisResponse(
        device=q, mode="demo" if use_mock else "live", analysis_complete=complete, sources=sources,
        summary=_summary(vulns, excluded), vulnerabilities=vulns, firmware=fw,
        recommendations=recommendations.build(vulns, fw, complete), disclaimers=DISCLAIMERS,
        generated_at=datetime.now(timezone.utc).isoformat(timespec="seconds"))

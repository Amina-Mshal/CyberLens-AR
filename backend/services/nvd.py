"""NIST NVD CVE API 2.0 client.  https://nvd.nist.gov/developers/vulnerabilities"""
import asyncio
from typing import Any, Dict, List

import httpx

import config
from database import cache


class SourceError(Exception):
    """Raised when an upstream intelligence source cannot be reached / parsed."""


def _severity(score, label):
    if label:
        return label.capitalize()
    if score is None:
        return "Unknown"
    return "Critical" if score >= 9 else "High" if score >= 7 else "Medium" if score >= 4 else "Low" if score > 0 else "Unknown"


def parse_cve(item: Dict[str, Any]) -> Dict[str, Any]:
    """Convert one NVD 2.0 'vulnerabilities[]' entry into a flat internal dict."""
    cve = item.get("cve", item)
    desc = next((d["value"] for d in cve.get("descriptions", []) if d.get("lang") == "en"), "")
    score = version = label = None
    metrics = cve.get("metrics", {})
    for key, ver in (("cvssMetricV40", "4.0"), ("cvssMetricV31", "3.1"), ("cvssMetricV30", "3.0"), ("cvssMetricV2", "2.0")):
        if metrics.get(key):
            data = metrics[key][0].get("cvssData", {})
            score = data.get("baseScore")
            label = data.get("baseSeverity") or metrics[key][0].get("baseSeverity")
            version = ver
            break
    cpes: List[Dict[str, Any]] = []
    for conf in cve.get("configurations", []):
        for node in conf.get("nodes", []):
            for m in node.get("cpeMatch", []):
                parts = m.get("criteria", "").split(":")
                if len(parts) < 6:
                    continue
                cpes.append({
                    "part": parts[2], "vendor": parts[3], "product": parts[4], "version": parts[5],
                    "vulnerable": m.get("vulnerable", True),
                    "start_inc": m.get("versionStartIncluding"), "start_exc": m.get("versionStartExcluding"),
                    "end_inc": m.get("versionEndIncluding"), "end_exc": m.get("versionEndExcluding"),
                })
    refs = [{"url": r["url"], "tags": r.get("tags", [])} for r in cve.get("references", []) if "url" in r]
    return {
        "id": cve.get("id", "UNKNOWN"), "description": desc, "cvss_score": score, "cvss_version": version,
        "severity": _severity(score, label), "cpes": cpes, "references": refs,
        "kev_added": cve.get("cisaExploitAdd"), "kev_due": cve.get("cisaActionDue"),
        "kev_action": cve.get("cisaRequiredAction"),
    }


async def search(keyword: str, limit: int = 100) -> List[Dict[str, Any]]:
    """Keyword search. Cached; falls back to stale cache if NVD is unreachable."""
    key = f"nvd:{keyword.lower()}"
    hit = cache.get(key)
    if hit is not None:
        return hit
    headers = {"apiKey": config.NVD_API_KEY} if config.NVD_API_KEY else {}
    params = {"keywordSearch": keyword, "resultsPerPage": limit}
    last: Exception = SourceError("unknown")
    for attempt in range(3):
        try:
            async with httpx.AsyncClient(timeout=config.HTTP_TIMEOUT) as client:
                r = await client.get(config.NVD_URL, params=params, headers=headers)
            if r.status_code in (403, 429, 503):
                raise SourceError(f"NVD rate-limited or unavailable (HTTP {r.status_code}). "
                                  "Set NVD_API_KEY to raise the limit.")
            r.raise_for_status()
            out = [parse_cve(v) for v in r.json().get("vulnerabilities", [])]
            cache.put(key, out)
            return out
        except (httpx.HTTPError, ValueError, SourceError) as e:
            last = e
            await asyncio.sleep(1.5 * (attempt + 1))
    stale = cache.get_stale(key)
    if stale is not None:
        return stale
    raise SourceError(f"NVD request failed: {last}")

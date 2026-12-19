"""CIRCL Vulnerability-Lookup fallback (https://vulnerability.circl.lu).

Used ONLY when NVD is unreachable. CIRCL's vendor/product search does not give
verified affected-version data in a stable shape, so every result is reported as
'insufficient' and must be verified manually.  Parsing is deliberately defensive.
"""
import re
from typing import List

import httpx

import config
from services.nvd import SourceError

_CVE = re.compile(r"CVE-\d{4}-\d{4,7}")


async def search(vendor: str, product: str) -> List[dict]:
    url = f"{config.CIRCL_URL}/vulnerability/search/{vendor.lower()}/{product.lower().replace(' ', '_')}"
    try:
        async with httpx.AsyncClient(timeout=config.HTTP_TIMEOUT) as client:
            r = await client.get(url)
        r.raise_for_status()
    except httpx.HTTPError as e:
        raise SourceError(f"CIRCL request failed: {e}")
    ids = sorted(set(_CVE.findall(r.text)))[:50]
    return [{"id": i, "description": "Listed by CIRCL for this vendor/product. Details not verified - see references.",
             "cvss_score": None, "cvss_version": None, "severity": "Unknown", "cpes": [],
             "references": [{"url": f"https://vulnerability.circl.lu/vuln/{i}", "tags": []},
                            {"url": f"https://nvd.nist.gov/vuln/detail/{i}", "tags": []}],
             "kev_added": None, "kev_due": None, "kev_action": None} for i in ids]

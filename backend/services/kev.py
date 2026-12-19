"""CISA Known Exploited Vulnerabilities catalog."""
from typing import Dict

import httpx

import config
from database import cache
from services.nvd import SourceError


async def load() -> Dict[str, dict]:
    """Return {CVE-ID: {due, action, ransomware}}; cached for 24h, stale cache as fallback."""
    key = "kev:catalog"
    hit = cache.get(key, ttl=24 * 3600)
    if hit is not None:
        return hit
    try:
        async with httpx.AsyncClient(timeout=config.HTTP_TIMEOUT) as client:
            r = await client.get(config.KEV_URL)
        r.raise_for_status()
        data = {v["cveID"]: {"due": v.get("dueDate"), "action": v.get("requiredAction"),
                             "ransomware": v.get("knownRansomwareCampaignUse")}
                for v in r.json().get("vulnerabilities", [])}
        cache.put(key, data)
        return data
    except (httpx.HTTPError, ValueError, KeyError) as e:
        stale = cache.get_stale(key)
        if stale is not None:
            return stale
        raise SourceError(f"CISA KEV request failed: {e}")

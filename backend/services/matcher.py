"""Decides how strongly a CVE relates to the scanned device.

  confirmed    - NVD CPE data lists this product AND the given firmware version
                 falls in an affected range (and the hardware revision is not excluded).
  potential    - product matches but firmware (or revision) is unknown / ambiguous.
  insufficient - the CVE only mentions the model in free text, no CPE data.
  excluded     - product matches and the firmware version is NOT in any affected range
                 (not shown to the user, but counted).
Hardware 'h' CPEs and firmware 'o' CPEs are both considered.
"""
from typing import Optional

from services.versions import in_range, norm, parse_version

_SUFFIXES = ("firmware", "fw", "hardware")


def _product_key(p: str) -> str:
    k = norm(p)
    for s in _SUFFIXES:
        if k.endswith(s) and len(k) > len(s) + 1:
            k = k[: -len(s)]
    return k


def _vendor_ok(cpe_vendor: str, manufacturer: str) -> bool:
    a, b = norm(cpe_vendor), norm(manufacturer)
    return bool(a and b and (a == b or a in b or b in a))


def classify(cve: dict, manufacturer: str, model: str,
             hw: Optional[str], fw: Optional[str]):
    """Return (match_type | 'excluded' | None, reason). None = unrelated, drop."""
    m_key = norm(model)
    prod = [c for c in cve["cpes"]
            if c["vulnerable"] and _vendor_ok(c["vendor"], manufacturer) and _product_key(c["product"]) == m_key]
    if prod:
        fw_entries = [c for c in prod if c["part"] == "o"]
        hw_entries = [c for c in prod if c["part"] == "h" and c["version"] not in ("*", "-")]
        hw_conflict = bool(hw and hw_entries and not any(norm(h["version"]) == norm(hw) for h in hw_entries))
        if not fw:
            return "potential", "Model matches NVD configuration data, but no firmware version was provided."
        if not parse_version(fw):
            return "potential", "Model matches, but the firmware version could not be parsed."
        if not fw_entries:
            return "potential", "Model matches, but NVD lists no firmware ranges for this CVE."
        hit = False
        for e in fw_entries:
            ranged = any(e[k] for k in ("start_inc", "start_exc", "end_inc", "end_exc"))
            if ranged and in_range(fw, e["start_inc"], e["start_exc"], e["end_inc"], e["end_exc"]):
                hit = True
            elif e["version"] == "*" and not ranged:
                hit = True
            elif e["version"] not in ("*", "-") and parse_version(e["version"]) == parse_version(fw):
                hit = True
        if not hit:
            return "excluded", "Firmware version is outside every affected range listed by NVD."
        if hw_conflict:
            return "potential", "Firmware version is affected, but NVD lists other hardware revisions only."
        return "confirmed", f"NVD lists {model} firmware {fw} as affected."
    # Free-text mention only
    if len(m_key) >= 4 and m_key in norm(cve["description"]) and norm(manufacturer) in norm(cve["description"]):
        return "insufficient", "The model is mentioned in the description, but NVD has no structured product/version data."
    return None, ""

"""Offline provider backed by sample_data/*.json. Everything it returns is flagged is_demo=True."""
import json
from typing import List, Optional, Tuple

import config
from services.versions import in_range, norm, parse_version


def _load(name: str) -> dict:
    with open(config.SAMPLE_DATA_DIR / name, encoding="utf-8") as f:
        return json.load(f)


def demo_devices() -> List[dict]:
    return _load("devices.json")["devices"]


def latest_demo_firmware(manufacturer: str, model: str) -> Optional[str]:
    for d in demo_devices():
        if norm(d["manufacturer"]) == norm(manufacturer) and norm(d["model"]) == norm(model):
            return d.get("latest_firmware_demo")
    return None


def lookup(manufacturer: str, model: str, hw: Optional[str], fw: Optional[str]) -> Tuple[List[dict], int]:
    """Return (vulnerability dicts with match_type, excluded_count)."""
    out, excluded = [], 0
    for rec in _load("vulnerabilities.json")["vulnerabilities"]:
        for a in rec["affects"]:
            if norm(a["manufacturer"]) != norm(manufacturer) or norm(a["model"]) != norm(model):
                continue
            hw_list = a.get("hardware") or []
            hw_conflict = bool(hw and hw_list and norm(hw) not in [norm(h) for h in hw_list])
            if not fw or not parse_version(fw):
                mt, why = "potential", "DEMO: model matches; no firmware version supplied."
            elif in_range(fw, a.get("fw_start_including"), None, None, a.get("fw_end_excluding")):
                mt, why = ("potential", "DEMO: firmware affected but other hardware revisions are listed.") if hw_conflict \
                    else ("confirmed", f"DEMO: {model} firmware {fw} is in the affected demo range.")
            else:
                excluded += 1
                break
            out.append({"rec": rec, "match_type": mt, "reason": why,
                        "affected": [f"{a['manufacturer']} {a['model']} hw {', '.join(hw_list) or 'any'} "
                                     f"fw {a.get('fw_start_including') or '*'} to <{a.get('fw_end_excluding')}"]})
            break
    return out, excluded

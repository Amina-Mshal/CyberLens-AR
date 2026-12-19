"""Label text parser (server-side twin of mobile_app/lib/services/label_parser.dart).

Pure functions, no I/O. Used by POST /api/v1/identify and by the test-suite.
Serial numbers and MAC addresses are detected but never returned or stored.
"""
import re
from typing import Dict, List, Optional

MANUFACTURERS: Dict[str, List[str]] = {
    "TP-Link": ["tplink", "tpl1nk"], "Cisco": ["cisco"], "Netgear": ["netgear"],
    "D-Link": ["dlink"], "Huawei": ["huawei"], "ASUS": ["asus", "asustek"],
    "Linksys": ["linksys"], "Ubiquiti": ["ubiquiti", "unifi"], "MikroTik": ["mikrotik"],
    "Zyxel": ["zyxel"], "Juniper": ["juniper"], "Aruba": ["aruba"], "ZTE": ["zte"],
    "Tenda": ["tenda"], "Belkin": ["belkin"], "Fortinet": ["fortinet", "fortigate"],
    # Fictional demo vendors used by the bundled sample labels
    "AcmeNet": ["acmenet"], "Contoso Networks": ["contoso"], "Globex": ["globex"],
}

_FW = re.compile(r"(?:\bfw\b|firmware|\bsw\b|software)\s*(?:ver(?:sion)?\.?)?\s*[:#]?\s*v?(\d+(?:\.\d+){1,3}[A-Za-z0-9._\-]*)", re.I)
_HW = re.compile(r"(?:\bh/?w\b|hardware)?\s*\b(?:ver(?:sion)?|rev(?:ision)?)\b\.?\s*[:#]?\s*v?(\d+(?:\.\d+)*)", re.I)
_HW_V = re.compile(r"\bv(\d+\.\d+)\b", re.I)
_MODEL_KEY = re.compile(r"(?:\bmodel(?:\s*(?:no\.?|number|name))?|\bmod\.|\bp/n|\bpart\s*(?:no\.?|number))\s*[:#]?\s*([A-Za-z0-9][A-Za-z0-9\-_/. ]{1,40})", re.I)
_MODEL_CUT = re.compile(r"\b(?:h/?w|ver(?:sion)?|rev(?:ision)?|fw|firmware|input|output|power)\b", re.I)
_MODEL_FALLBACK = re.compile(r"\b[A-Z]{1,6}[- ]?\d{2,5}[A-Z0-9\-]{0,6}\b")
_SERIAL = re.compile(r"(?:\bs/?n\b|serial(?:\s*(?:no\.?|number))?)\s*[:#.]?\s*([A-Z0-9\-]{6,})", re.I)
_MAC = re.compile(r"\b(?:[0-9A-F]{2}[:\-]){5}[0-9A-F]{2}\b", re.I)
_NOISE = re.compile(r"^(?:DC|AC|IP|IEEE|LAN|WAN|USB|MAC|WPS|SSID|FCC|CE|RoHS)\d*$|^\d+V$|^DC\d+V?$", re.I)


def _norm(s: str) -> str:
    return re.sub(r"[^a-z0-9]", "", s.lower())


def parse_label(text: str) -> dict:
    warnings: List[str] = []
    conf: Dict[str, float] = {}
    serial_detected = bool(_SERIAL.search(text))
    clean = _SERIAL.sub(lambda m: m.group(0).replace(m.group(1), "***"), text)
    clean = _MAC.sub("**:**:**:**:**:**", clean)
    lines = [l.strip() for l in re.split(r"[\r\n]+", clean) if l.strip()]

    # Manufacturer
    manufacturer = None
    blob = _norm(clean)
    for canon, aliases in MANUFACTURERS.items():
        if any(a in blob for a in aliases):
            manufacturer, conf["manufacturer"] = canon, 0.9
            break
    if manufacturer is None:
        warnings.append("Manufacturer not recognised - please select or type it.")

    # Firmware first, so firmware version numbers are not mistaken for hardware revisions
    firmware, fw_line_idx = None, set()
    for i, l in enumerate(lines):
        m = _FW.search(l)
        if m:
            firmware, conf["firmware_version"] = m.group(1).rstrip(".-_"), 0.8
            fw_line_idx.add(i)
            break

    # Model
    model = None
    for l in lines:
        m = _MODEL_KEY.search(l)
        if m:
            val = _MODEL_CUT.split(m.group(1))[0].strip(" -_/.:")
            if len(val) >= 2:
                model, conf["model"] = val, 0.85
                break
    if model is None:
        for l in lines:
            for tok in _MODEL_FALLBACK.findall(l):
                if not _NOISE.match(tok.strip()):
                    model, conf["model"] = tok.strip(), 0.4
                    warnings.append("Model was guessed from free text - verify it before analysis.")
                    break
            if model:
                break
    if model is None:
        warnings.append("Model not found - please enter it manually.")
    if manufacturer and model and _norm(model).startswith(_norm(manufacturer)) and len(_norm(model)) > len(_norm(manufacturer)) + 1:
        model = re.sub(r"^\s*" + re.escape(manufacturer) + r"[\s\-_]*", "", model, flags=re.I) or model

    # Hardware revision
    hw = None
    for i, l in enumerate(lines):
        if i in fw_line_idx:
            continue
        m = _HW.search(l)
        if m:
            hw, conf["hardware_version"] = m.group(1), 0.8
            break
    if hw is None:
        for i, l in enumerate(lines):
            if i in fw_line_idx:
                continue
            m = _HW_V.search(l)
            if m:
                hw, conf["hardware_version"] = m.group(1), 0.5
                break
    if hw is None:
        warnings.append("Hardware revision not found - results will be 'potential' only.")
    if firmware is None:
        warnings.append("No firmware version on label - firmware status cannot be determined.")

    return {"manufacturer": manufacturer, "model": model, "hardware_version": hw,
            "firmware_version": firmware, "serial_detected": serial_detected,
            "confidence": conf, "warnings": warnings}

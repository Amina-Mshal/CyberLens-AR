"""Firmware status. We NEVER claim 'outdated' without a verified latest version.

Live mode has no machine-readable official firmware feed for arbitrary vendors,
so latest_version is None and we point to the manufacturer's official portal.
Demo mode supplies a clearly-labelled demo 'latest' version.
"""
from typing import Optional

from models.schemas import FirmwareStatus
from services.versions import compare, norm, parse_version

# Generic ENTRY POINTS to official vendor sites (not model-specific deep links).
VENDOR_PORTALS = {
    "tplink": ("TP-Link download center", "https://www.tp-link.com/support/download/"),
    "cisco": ("Cisco Security Advisories", "https://sec.cloudapps.cisco.com/security/center/publicationListing.x"),
    "netgear": ("NETGEAR support & downloads", "https://www.netgear.com/support/download/"),
    "dlink": ("D-Link support", "https://support.dlink.com/"),
    "huawei": ("Huawei PSIRT advisories", "https://www.huawei.com/en/psirt"),
    "asus": ("ASUS download center", "https://www.asus.com/support/download-center/"),
    "linksys": ("Linksys support", "https://www.linksys.com/support/"),
    "ubiquiti": ("Ubiquiti downloads", "https://ui.com/download"),
    "mikrotik": ("MikroTik downloads", "https://mikrotik.com/download"),
    "zyxel": ("Zyxel downloads", "https://www.zyxel.com/global/en/support/download"),
    "fortinet": ("Fortinet PSIRT", "https://www.fortiguard.com/psirt"),
    "juniper": ("Juniper security advisories", "https://supportportal.juniper.net/s/security-advisories"),
}


def build(manufacturer: str, fw: Optional[str], latest: Optional[str] = None, demo: bool = False) -> FirmwareStatus:
    links = []
    portal = VENDOR_PORTALS.get(norm(manufacturer))
    if portal:
        links.append({"title": portal[0] + " (manufacturer portal, not model-specific)", "url": portal[1]})
    tag = " [DEMO DATA]" if demo else ""
    if latest and fw and parse_version(fw) and parse_version(latest):
        newer = compare(parse_version(latest), parse_version(fw)) > 0
        return FirmwareStatus(
            detected_version=fw, latest_version=latest, update_available=newer,
            status="update_available" if newer else "up_to_date",
            note=("A newer firmware version is listed" if newer else "Detected firmware is the latest listed version") + tag + ".",
            links=links)
    if fw is None:
        note = "No firmware version was read from the label (most labels do not print it). Check it in the device admin page."
    else:
        note = ("Latest firmware version could not be verified from an official machine-readable source. "
                "Compare your version with the manufacturer portal manually.")
    return FirmwareStatus(detected_version=fw, latest_version=latest, update_available=None,
                          status="unverified", note=note, links=links)

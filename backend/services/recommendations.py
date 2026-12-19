"""Builds recommendations. Each item states WHY it is shown (basis)."""
from typing import List


def build(vulns, fw_status, complete: bool) -> List[dict]:
    recs: List[dict] = []
    kev = [v for v in vulns if v.in_kev]
    confirmed = [v for v in vulns if v.match_type == "confirmed"]
    if kev:
        recs.append({"priority": "urgent", "title": "Treat as actively exploited",
                     "detail": f"{len(kev)} CVE(s) are in CISA's Known Exploited Vulnerabilities catalog. "
                               "Follow the CISA required action and isolate the device until fixed.",
                     "basis": "CISA KEV"})
    if fw_status.update_available:
        recs.append({"priority": "high", "title": "Update firmware",
                     "detail": f"Version {fw_status.latest_version} is listed as newer than {fw_status.detected_version}. "
                               "Download only from the official manufacturer site.",
                     "basis": "Firmware comparison"})
    elif confirmed:
        recs.append({"priority": "high", "title": "Check for a security update",
                     "detail": "Confirmed vulnerabilities affect this firmware. Open the official references for patch details.",
                     "basis": "Confirmed matches"})
    elif vulns:
        recs.append({"priority": "medium", "title": "Verify potential matches manually",
                     "detail": "Read the device's firmware version in its admin page and compare with the advisories.",
                     "basis": "Potential matches"})
    if not complete:
        recs.append({"priority": "medium", "title": "Re-run the analysis",
                     "detail": "At least one intelligence source failed, so an empty result does NOT mean the device is safe.",
                     "basis": "Source failure"})
    recs += [
        {"priority": "baseline", "title": "Change default credentials",
         "detail": "Replace the admin password printed on / shipped with the device.", "basis": "General best practice"},
        {"priority": "baseline", "title": "Disable unnecessary remote administration",
         "detail": "Turn off WAN-side web/Telnet/SSH management, UPnP and WPS if unused.", "basis": "General best practice"},
        {"priority": "baseline", "title": "Apply manufacturer security recommendations",
         "detail": "Subscribe to the vendor's security advisories and enable automatic updates if offered.",
         "basis": "General best practice"},
    ]
    return recs

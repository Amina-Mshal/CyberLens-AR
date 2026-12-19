"""Pydantic request / response models (the public API contract)."""
from typing import List, Optional
from pydantic import BaseModel, Field


class DeviceQuery(BaseModel):
    manufacturer: str = Field(..., min_length=1, max_length=80)
    model: str = Field(..., min_length=1, max_length=80)
    hardware_version: Optional[str] = Field(None, max_length=40)
    firmware_version: Optional[str] = Field(None, max_length=60)
    # Optional per-request override of the server default (lets the app toggle demo mode).
    use_mock: Optional[bool] = None
    # NOTE: serial numbers are deliberately NOT part of the API.


class IdentifyRequest(BaseModel):
    text: str = Field(..., max_length=5000)


class IdentifyResponse(BaseModel):
    manufacturer: Optional[str]
    model: Optional[str]
    hardware_version: Optional[str]
    firmware_version: Optional[str]
    serial_detected: bool
    confidence: dict
    warnings: List[str]


class Vulnerability(BaseModel):
    cve_id: str
    title: str
    description: str
    cvss_score: Optional[float] = None
    cvss_version: Optional[str] = None
    severity: str = "Unknown"          # Critical | High | Medium | Low | Unknown
    affected: List[str] = []
    in_kev: bool = False
    kev_due_date: Optional[str] = None
    kev_ransomware_use: Optional[str] = None
    remediation: Optional[str] = None  # only text from an official source, else None
    references: List[str] = []
    match_type: str                    # confirmed | potential | insufficient
    match_reason: str
    source: str                        # nvd | circl | demo
    is_demo: bool = False


class FirmwareStatus(BaseModel):
    detected_version: Optional[str]
    latest_version: Optional[str]
    update_available: Optional[bool]   # None = cannot be determined
    status: str                        # up_to_date | update_available | unverified
    note: str
    links: List[dict] = []


class SourceStatus(BaseModel):
    name: str
    ok: bool
    detail: str


class Summary(BaseModel):
    total: int
    confirmed: int
    potential: int
    insufficient: int
    excluded_not_affected: int
    highest_severity: str
    max_cvss: Optional[float]
    kev_count: int


class AnalysisResponse(BaseModel):
    device: DeviceQuery
    mode: str                          # live | demo
    analysis_complete: bool            # False => a source failed; "no results" != "safe"
    sources: List[SourceStatus]
    summary: Summary
    vulnerabilities: List[Vulnerability]
    firmware: FirmwareStatus
    recommendations: List[dict]
    disclaimers: List[str]
    generated_at: str

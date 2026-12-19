from fastapi import APIRouter

import config
from models.schemas import AnalysisResponse, DeviceQuery, IdentifyRequest, IdentifyResponse
from services import analyzer, mock_provider
from services.parser import parse_label

router = APIRouter(prefix="/api/v1", tags=["analysis"])


@router.get("/health")
async def health():
    return {"status": "ok", "version": config.APP_VERSION,
            "default_mode": "demo" if config.MOCK_MODE_DEFAULT else "live",
            "nvd_api_key_configured": bool(config.NVD_API_KEY)}


@router.post("/identify", response_model=IdentifyResponse)
async def identify(req: IdentifyRequest):
    """Parse raw OCR text. Serial numbers/MACs are detected, then discarded."""
    return parse_label(req.text)


@router.post("/analyze", response_model=AnalysisResponse)
async def analyze(q: DeviceQuery):
    return await analyzer.analyze(q)


@router.get("/demo/devices")
async def demo_devices():
    return {"notice": "Fictional demonstration devices", "devices": mock_provider.demo_devices()}

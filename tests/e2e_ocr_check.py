"""Manual end-to-end check: sample label PNG -> Tesseract OCR -> parser -> running backend.
Usage: python tests/e2e_ocr_check.py [http://127.0.0.1:8000]   (needs: tesseract, pytesseract, httpx)"""
import sys
from pathlib import Path
import httpx, pytesseract
from PIL import Image, ImageOps
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "backend"))
from services.parser import parse_label

base = sys.argv[1] if len(sys.argv) > 1 else "http://127.0.0.1:8000"
for p in sorted((Path(__file__).resolve().parent.parent / "mobile_app/assets/sample_labels").glob("*.png")):
    text = pytesseract.image_to_string(ImageOps.autocontrast(Image.open(p).convert("L")), config="--psm 6")
    d = parse_label(text)
    r = httpx.post(f"{base}/api/v1/analyze", json={"manufacturer": d["manufacturer"] or "?", "model": d["model"] or "?",
          "hardware_version": d["hardware_version"], "firmware_version": d["firmware_version"]}, timeout=60).json()
    s = r["summary"]
    print(f"{p.name:42} -> {d['manufacturer']} | {d['model']} | hw {d['hardware_version']} | fw {d['firmware_version']} "
          f"| mode={r['mode']} total={s['total']} conf={s['confirmed']} pot={s['potential']} kev={s['kev_count']} complete={r['analysis_complete']}")

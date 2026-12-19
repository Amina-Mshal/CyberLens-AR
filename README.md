# CyberLens AR - AI-Powered Network Device Security Scanner

## Project information

| | |
|---|---|
| **Course** | AI-Driven Augmented Reality |
| **School** | ENSA Tanger |
| **Academic year** | 2026-2027 |

## Team

| Member |
|---|
| Amina MSHAL |
| Loubna AZIZOU |
| Douaa ARDCHIR |
| Maryam LAKRIM |
| Mariam KACEM OUALI |

## Project status

- Backend (FastAPI): tested, 23 automated tests pass.
- Mobile app (Flutter): tested on a physical Android phone (USB cable). Scan, analysis, dashboard and AR view work.



Point a phone camera at a router/switch label -> on-device OCR -> device identification (user-confirmed) ->
vulnerability lookup (NIST NVD, CISA KEV, CIRCL fallback) -> AR-style overlay with findings.

```
CyberLens-AR/
  mobile_app/      Flutter app (camera, ML Kit OCR, AR-style HUD, 10 screens)
  backend/         FastAPI service (NVD / KEV / CIRCL, matcher, demo provider, SQLite cache)
  sample_data/     DEMO devices + DEMO-* vulnerability records (fictional, not real CVEs)
  scripts/         make_sample_labels.py, patch_android.py
  tests/           pytest suite (23 tests) + e2e_ocr_check.py
  documentation/   architecture, installation, API, testing
```

## Quick start (5 minutes, no internet needed)
```bash
# 1. Backend
cd backend
python3 -m venv .venv && source .venv/bin/activate      # Windows: .venv\Scripts\activate
pip install -r requirements.txt
cp .env.example .env                                     # Windows: copy .env.example .env
uvicorn main:app --host 0.0.0.0 --port 8000
# open http://localhost:8000/docs

# 2. Mobile app (new terminal; Flutter >= 3.22 installed, Android emulator running or phone connected)
cd mobile_app
flutter create --platforms=android .                     # generates android/ (one-time)
python ../scripts/patch_android.py                       # permissions + minSdk (one-time)
flutter pub get
flutter run
```
In the app: **Start scanning -> Samples** -> pick a label -> *Extract text* -> check the fields -> tick the confirmation ->
*Analyze* -> report -> **AR view**.

* Emulator uses `http://10.0.2.2:8000` (default). Physical phone: Settings -> Backend URL = `http://<your-PC-LAN-IP>:8000`
  (same Wi-Fi; allow port 8000 in the PC firewall).
* **Demo mode** (default ON) uses only bundled fictional data. Turn it OFF in Settings for live NVD / CISA KEV lookups
  (add a free `NVD_API_KEY` to `backend/.env` to avoid rate limits). Try the *TP-Link Archer C7* sample label.

## How "no invented data" is enforced
* Demo records use `DEMO-*` IDs and are flagged `is_demo`; the UI shows a DEMO banner.
* Every finding is `confirmed` / `potential` / `insufficient`, with the reason shown. Only NVD structured CPE data can yield `confirmed`.
* Firmware is never called outdated without a verified latest version (live mode: always "cannot be verified", with official portal links).
* If a data source fails the API returns `analysis_complete: false` and the UI says an empty list is NOT proof of safety.
* Serial numbers / MACs are detected, redacted, never stored or sent.

## Known limitations (read before demoing)
* **AR is a camera-overlay HUD**, not ARCore world-tracking (see documentation/architecture.md). Optional "Live re-scan" re-OCRs every 4 s.
* Live latest-firmware lookup is not possible generically (vendors publish no common feed); only portal links are given.


# Testing

## Automated (backend) - executed during generation: 23 passed
```bash
pip install -r backend/requirements.txt
python -m pytest -q            # from project root
```
Covers parser, version ranges, matcher classification (using a SYNTHETIC NVD-shaped record, id `CVE-0000-00001`), demo API flows, KEV/remediation
enrichment with stubbed upstreams, and the "all sources down => analysis_complete=false" behaviour.

## End-to-end OCR check (executed during generation)
```bash
cd backend && uvicorn main:app --port 8000 &
python tests/e2e_ocr_check.py          # needs `tesseract` + pytesseract; label PNG -> OCR -> parser -> API
```
Result: all 5 sample labels (incl. blurred/rotated) parsed correctly with Tesseract.
NOTE: the phone uses ML Kit, not Tesseract; accuracy will differ.

## Flutter tests (NOT executed - no Flutter SDK was available)
```bash
cd mobile_app && flutter test && flutter analyze
```
## Manual test plan
1. Demo mode: Samples -> AcmeNet AX-3000 -> expect 2 confirmed (1 KEV), highest Critical, firmware update available.
2. Samples -> Globex GX-100 -> expect only *potential* matches and firmware "cannot be verified".
3. Edit the model to garbage -> expect zero findings, no crash.  4. Stop the backend -> expect a clear connection error.
5. Demo OFF without internet -> expect red "Analysis incomplete" banner.  6. Demo OFF with internet + TP-Link Archer C7 label -> live NVD results (UNTESTED here).
7. AR view: panel tap opens report; Live re-scan shows "label matched" for the same label.

## Not tested in the build environment
Flutter compile/run, ML Kit OCR, camera, Android permissions, live NVD/KEV/CIRCL calls (sandbox had no access to these hosts),
CIRCL response format (parsing is defensive and unverified), physical-device Wi-Fi connectivity.

# Installation

## Requirements
Python 3.10+, Flutter 3.22+ (Dart 3.3+), Android Studio (SDK + emulator) or an Android phone (USB debugging), optional NVD API key.

## Backend
```bash
cd backend
python3 -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
cp .env.example .env     # set NVD_API_KEY (optional), CYBERLENS_MOCK_MODE
uvicorn main:app --host 0.0.0.0 --port 8000
curl http://localhost:8000/api/v1/health
```
## Mobile app
```bash
cd mobile_app
flutter create --platforms=android .       # one-time: generates android/ without touching lib/ or pubspec.yaml
python ../scripts/patch_android.py         # one-time: CAMERA/INTERNET, cleartext HTTP, minSdk 23
flutter pub get
flutter run                                # emulator or phone
```
If `flutter pub get` reports a version conflict, run `flutter pub upgrade --major-versions` and re-run; the code uses only stable APIs of
`camera`, `image` 4.x, `google_mlkit_text_recognition`, `image_picker`, `provider`, `http`.

## Connecting phone <-> backend
* Emulator: `http://10.0.2.2:8000` (default).  * Phone: `http://<PC-LAN-IP>:8000`, same Wi-Fi, firewall open on 8000.
* Settings -> *Test connection*. Release builds should put the backend behind HTTPS and remove `usesCleartextTraffic`.

## Emulator camera
AVD -> Extended controls -> Camera -> *Virtual scene* or load a sample label PNG as the scene image; or just use *Samples* / *Gallery* in the app.
Print `mobile_app/assets/sample_labels/*.png` for a real-camera demo (regenerate with `python scripts/make_sample_labels.py`).

"""Run AFTER `flutter create --platforms=android .` inside mobile_app/.
Adds CAMERA + INTERNET permissions, allows cleartext HTTP to the LAN backend, and sets minSdk 23
(required by ML Kit / camera plugins). Idempotent.   Usage: python scripts/patch_android.py"""
import re
from pathlib import Path

app = Path(__file__).resolve().parent.parent / "mobile_app" / "android" / "app"
man = app / "src" / "main" / "AndroidManifest.xml"
if not man.exists():
    raise SystemExit("Run `flutter create --platforms=android .` in mobile_app/ first.")
x = man.read_text()
for perm in ("android.permission.CAMERA", "android.permission.INTERNET"):
    if perm not in x:
        x = x.replace("<application", f'<uses-permission android:name="{perm}"/>\n    <application', 1)
if "usesCleartextTraffic" not in x:
    x = x.replace("<application", '<application android:usesCleartextTraffic="true"', 1)
if "android.hardware.camera" not in x:
    x = x.replace("<application", '<uses-feature android:name="android.hardware.camera" android:required="false"/>\n    <application', 1)
man.write_text(x)
for g in (app / "build.gradle.kts", app / "build.gradle"):
    if g.exists():
        t = g.read_text()
        t = re.sub(r"minSdk\s*=\s*flutter\.minSdkVersion", "minSdk = 23", t)
        t = re.sub(r"minSdkVersion\s+flutter\.minSdkVersion", "minSdkVersion 23", t)
        g.write_text(t)
print("Android project patched.")

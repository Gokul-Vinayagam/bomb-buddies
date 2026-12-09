#!/usr/bin/env python3
from pathlib import Path
import os
import shutil
import zipfile

ROOT = Path(__file__).resolve().parents[1]
templates = Path(os.environ.get("GODOT_TEMPLATES", str(Path.home() / ".local/share/godot/export_templates/4.3.stable")))
build = ROOT / "game/android/build"
if not (build / "gradlew").exists():
    build.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(templates / "android_source.zip") as archive:
        archive.extractall(build)
(build / "gradlew").chmod(0o755)
(ROOT / "game/android/.build_version").write_text("4.3.stable")
(ROOT / "game/android/.gdignore").touch()
manifest = build / "AndroidManifest.xml"
text = manifest.read_text()
if "org.godotengine.plugin.v2.BuddyLan" not in text:
    text = text.replace("<application", '<uses-permission android:name="android.permission.NEARBY_WIFI_DEVICES" android:usesPermissionFlags="neverForLocation" />\n    <application', 1)
    text = text.replace("</application>", '<meta-data android:name="org.godotengine.plugin.v2.BuddyLan" android:value="org.bombbuddies.lan.BuddyLan" />\n    </application>')
    manifest.write_text(text)
text = text.replace('android:name="androidx.core.content.FileProvider"', 'android:name="org.bombbuddies.lan.BuddyLogProvider"')
if 'android:authorities="${applicationId}.diagnostics"' not in text:
    text = text.replace("</application>", '<provider android:name="org.bombbuddies.lan.BuddyLogProvider" android:authorities="${applicationId}.diagnostics" android:exported="false" android:grantUriPermissions="true"><meta-data android:name="android.support.FILE_PROVIDER_PATHS" android:resource="@xml/diagnostic_paths" /></provider>\n</application>')
manifest.write_text(text)
paths = build / "res/xml/diagnostic_paths.xml"
paths.parent.mkdir(parents=True, exist_ok=True)
paths.write_text('<paths xmlns:android="http://schemas.android.com/apk/res/android"><cache-path name="diagnostics" path="diagnostics/" /></paths>')
source = build / "src/org/bombbuddies/lan/BuddyLan.java"
source.parent.mkdir(parents=True, exist_ok=True)
for java in (ROOT / "game/android_plugin").glob("*.java"):
    shutil.copyfile(java, source.parent / java.name)
print("Prepared Android source and LAN plugin")

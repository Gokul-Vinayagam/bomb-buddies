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
source = build / "src/org/bombbuddies/lan/BuddyLan.java"
source.parent.mkdir(parents=True, exist_ok=True)
shutil.copyfile(ROOT / "game/android_plugin/BuddyLan.java", source)
print("Prepared Android source and LAN plugin")

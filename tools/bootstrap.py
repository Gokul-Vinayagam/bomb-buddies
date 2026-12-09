#!/usr/bin/env python3
"""Install pinned Linux Android build dependencies without system-wide changes."""
from pathlib import Path
import os
import shutil
import subprocess
import urllib.request
import zipfile
import tarfile

ROOT = Path(__file__).resolve().parents[1]
CACHE = ROOT / '.cache'
CACHE.mkdir(exist_ok=True)

def fetch(name, url):
    path = CACHE / name
    if not path.exists():
        temporary = path.with_suffix('.part')
        print('Downloading', name, flush=True)
        urllib.request.urlretrieve(url, temporary)
        temporary.replace(path)
    return path

if not os.environ.get('GODOT') and not (CACHE / 'Godot_v4.3-stable_linux.x86_64').exists():
    with zipfile.ZipFile(fetch('godot.zip', 'https://github.com/godotengine/godot-builds/releases/download/4.3-stable/Godot_v4.3-stable_linux.x86_64.zip')) as archive:
        archive.extractall(CACHE)
    (CACHE / 'Godot_v4.3-stable_linux.x86_64').chmod(0o755)
templates = Path(os.environ.get('GODOT_TEMPLATES', str(Path.home() / '.local/share/godot/export_templates/4.3.stable')))
if not (templates / 'android_source.zip').exists():
    templates.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(fetch('templates.tpz', 'https://github.com/godotengine/godot-builds/releases/download/4.3-stable/Godot_v4.3-stable_export_templates.tpz')) as archive:
        for name in ['android_debug.apk', 'android_release.apk', 'android_source.zip']:
            (templates / name).write_bytes(archive.read('templates/' + name))
if not (Path(os.environ['JAVA_HOME']) / 'bin/javac').exists():
    archive_path = fetch('jdk17.tar.gz', 'https://github.com/adoptium/temurin17-binaries/releases/download/jdk-17.0.12%2B7/OpenJDK17U-jdk_x64_linux_hotspot_17.0.12_7.tar.gz')
    with tarfile.open(archive_path) as archive:
        archive.extractall(CACHE, filter='data')

sdk = Path(os.environ['ANDROID_HOME'])
manager = sdk / 'cmdline-tools/latest/bin/sdkmanager'
if not manager.exists():
    temporary = CACHE / 'android-tools'
    with zipfile.ZipFile(fetch('android-tools.zip', 'https://dl.google.com/android/repository/commandlinetools-linux-11076708_latest.zip')) as archive:
        archive.extractall(temporary)
    (sdk / 'cmdline-tools').mkdir(parents=True, exist_ok=True)
    shutil.move(str(temporary / 'cmdline-tools'), str(sdk / 'cmdline-tools/latest'))
    for binary in manager.parent.iterdir():
        binary.chmod(0o755)
if not (sdk / 'platforms/android-34/android.jar').exists() or not (sdk / 'build-tools/34.0.0/apksigner').exists():
    subprocess.run([str(manager), '--sdk_root=' + str(sdk), '--licenses'], input=('y\n' * 100).encode(), check=True)
    subprocess.run([str(manager), '--sdk_root=' + str(sdk), 'platform-tools', 'platforms;android-34', 'build-tools;34.0.0'], check=True)

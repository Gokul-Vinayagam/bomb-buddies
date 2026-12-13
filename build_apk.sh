#!/usr/bin/env bash
set -euo pipefail
python3 "$(dirname "$0")/tools/install_webrtc.py"
cd "$(dirname "$0")"
export GODOT_VERSION=4.3
export ANDROID_HOME="${ANDROID_HOME:-$PWD/.cache/android-sdk}"
if [[ -z "${JAVA_HOME:-}" ]]; then
  if command -v javac >/dev/null; then
    export JAVA_HOME="$(dirname "$(dirname "$(readlink -f "$(command -v javac)")")")"
  else
    export JAVA_HOME="$PWD/.cache/jdk-17.0.12+7"
  fi
fi
export PATH="$JAVA_HOME/bin:$PATH"
export BB_KEYSTORE="$PWD/.cache/debug.keystore"
python3 tools/bootstrap.py
export GODOT="${GODOT:-$PWD/.cache/Godot_v4.3-stable_linux.x86_64}"
mkdir -p build .cache
if [[ ! -f "$BB_KEYSTORE" ]]; then
  keytool -genkeypair -keystore "$BB_KEYSTORE" -storepass android -alias androiddebugkey -keypass android -keyalg RSA -keysize 2048 -validity 10000 -dname 'CN=Bomb Buddies Debug,O=Local Party,C=IN' -noprompt
fi
python3 tools/prepare_android.py
python3 tools/generate_icon.py
python3 tools/configure_export.py
python3 tools/godot_check.py --headless --path game --editor --import --quit
GODOT_CHECK_TIMEOUT=600 python3 tools/godot_check.py --headless --path game --export-debug Android ../build/BombBuddies.apk
"$ANDROID_HOME/build-tools/34.0.0/apksigner" verify --verbose build/BombBuddies.apk
python3 - <<'PY_SIZE'
from pathlib import Path
p = Path('build/BombBuddies.apk')
assert p.stat().st_size < 80_000_000, 'APK exceeds 80 MB budget'
print(f'Built {p} ({p.stat().st_size / 1_000_000:.1f} MB)')
PY_SIZE

python3 tools/export_compat.py
"$ANDROID_HOME/build-tools/34.0.0/apksigner" verify --verbose build/BombBuddies-Compatibility.apk

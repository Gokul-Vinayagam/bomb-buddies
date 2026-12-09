#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
gdformat --check game/scripts game/tests
gdlint game/scripts game/tests
python3 tools/color_lint.py
"$GODOT" --headless --path game --editor --import --quit
for test in test_profile test_netcode test_modes; do
  "$GODOT" --headless --path game --script "res://tests/$test.gd"
done
"$GODOT" --headless --path game -s addons/gut/gut_cmdln.gd -gdir=res://tests/gut -gexit -glog=1
"$GODOT" --headless --path game res://tests/layout.tscn

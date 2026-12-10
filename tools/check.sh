#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
export GODOT="${GODOT:-godot}"
gdformat --check game/scripts game/tests
gdlint game/scripts game/tests
python3 tools/color_lint.py
python3 tools/godot_check.py --headless --path game --editor --import --quit
for test in test_profile test_netcode test_modes; do
  python3 tools/godot_check.py --headless --path game --script "res://tests/$test.gd"
done
python3 tools/godot_check.py --headless --path game -s addons/gut/gut_cmdln.gd -gdir=res://tests/gut -gexit -glog=1
python3 tools/godot_check.py --headless --path game res://tests/layout.tscn

python3 tools/godot_check.py --headless --path game --fixed-fps 60 --script res://tests/climb_native.gd

#!/usr/bin/env python3
"""Godot can return zero for script compilation errors; enforce log and time limits."""
import os
import re
import subprocess
import sys

try:
    result = subprocess.run([os.environ.get('GODOT', 'godot'), *sys.argv[1:]],
                            capture_output=True, text=True, timeout=int(os.environ.get("GODOT_CHECK_TIMEOUT", "180")))
except subprocess.TimeoutExpired as error:
    print(error.stdout or '', error.stderr or '')
    raise SystemExit('Godot check exceeded configured time limit')
output = result.stdout + result.stderr
print(output, end='', flush=True)
if result.returncode or re.search(r'ERROR:|SCRIPT ERROR|Assertion failed', output):
    raise SystemExit(result.returncode or 1)

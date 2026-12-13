#!/usr/bin/env python3
"""Export an independent Compatibility variant without mutating the source project."""
import os
from pathlib import Path
import shutil
import subprocess
ROOT = Path(__file__).resolve().parents[1]
stage = ROOT/'build/compat-project'
if stage.exists(): shutil.rmtree(stage)
shutil.copytree(ROOT/'game', stage, ignore=shutil.ignore_patterns('.godot', 'android', 'tests'))
(stage/'android').symlink_to(ROOT/'game/android', target_is_directory=True)
p = stage/'project.godot'
s = p.read_text().replace('"4.3", "Mobile"','"4.3", "GL Compatibility"').replace('rendering_method="mobile"','rendering_method="gl_compatibility"').replace('rendering_method.mobile="mobile"','rendering_method.mobile="gl_compatibility"')
p.write_text(s)
runner = str(ROOT/'tools/godot_check.py')
subprocess.run(['python3',runner,'--headless','--path',str(stage),'--editor','--import','--quit'],check=True)
env = os.environ.copy(); env['GODOT_CHECK_TIMEOUT']='600'
subprocess.run(['python3',runner,'--headless','--path',str(stage),'--export-debug','Android',str(ROOT/'build/BombBuddies-Compatibility.apk')],env=env,check=True)

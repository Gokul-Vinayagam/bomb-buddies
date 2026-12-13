#!/usr/bin/env python3
"""Capture actual Godot layouts/gameplay. Use an existing X11 display or local Xvfb."""
import argparse
import os
import re
from pathlib import Path
import socket
import subprocess
import time

ROOT = Path(__file__).resolve().parents[1]
parser=argparse.ArgumentParser()
parser.add_argument('--godot',default=os.environ.get('GODOT','godot'))
parser.add_argument('--xvfb')
parser.add_argument('--renderer', choices=['gl_compatibility','mobile'], default='gl_compatibility')
args=parser.parse_args()
env=os.environ.copy()
server=None
if args.xvfb:
    server=subprocess.Popen([args.xvfb,':101','-screen','0','1920x1080x24','-ac','-listen','tcp','-nolisten','unix','-nolisten','local'],stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
    for _ in range(50):
        try:
            with socket.create_connection(('127.0.0.1',6101),timeout=.1):break
        except OSError:time.sleep(.1)
    env['DISPLAY']='127.0.0.1:101'
    env['LIBGL_ALWAYS_SOFTWARE']='1'
try:
    for scene,arguments in [('layout',['--screenshots='+str(ROOT/'docs/screenshots')]),('visual',['--image='+str(ROOT/'docs/gameplay.png')])]:
        command=[args.godot,'--display-driver','x11','--rendering-method',args.renderer,'--audio-driver','Dummy','--disable-vsync','--path',str(ROOT/'game'),f'res://tests/{scene}.tscn','--',*arguments]
        result=subprocess.run(command,env=env,capture_output=True,text=True,timeout=180)
        output=result.stdout+result.stderr
        print(output)
        assert result.returncode==0,output
        assert 'ERROR:' not in output,output
        warnings = re.sub(r'WARNING: Could not set V-Sync mode[^\n]*', '', output)
        assert 'WARNING:' not in warnings, output
finally:
    if server:
        server.terminate();server.wait()

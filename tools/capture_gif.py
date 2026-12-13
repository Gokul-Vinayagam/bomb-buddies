#!/usr/bin/env python3
"""Capture a real scripted Godot scenario; encode frames into a shareable GIF."""
import argparse, os, socket, subprocess, time
from pathlib import Path
from PIL import Image
root=Path(__file__).resolve().parents[1]
p=argparse.ArgumentParser();p.add_argument('--godot',required=True);p.add_argument('--xvfb',required=True);args=p.parse_args()
frames=root/'build/gif-frames';frames.mkdir(parents=True,exist_ok=True)
server=subprocess.Popen([args.xvfb,':102','-screen','0','1280x720x24','-ac','-listen','tcp','-nolisten','unix','-nolisten','local'],stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
env=os.environ.copy();env['DISPLAY']='127.0.0.1:102';env['LIBGL_ALWAYS_SOFTWARE']='1'
try:
 for _ in range(50):
  try:
   with socket.create_connection(('127.0.0.1',6102),timeout=.1):break
  except OSError:time.sleep(.1)
 result=subprocess.run([args.godot,'--display-driver','x11','--rendering-method','gl_compatibility','--audio-driver','Dummy','--fixed-fps','60','--path',str(root/'game'),'--script','res://tests/capture_gameplay.gd','--','--frames='+str(frames)],env=env,capture_output=True,text=True,timeout=180)
 print(result.stdout+result.stderr)
 assert result.returncode==0 and 'ERROR:' not in result.stdout+result.stderr
 pictures=[Image.open(frames/f'{i:03}.png').convert('RGB') for i in range(60)]
 pictures[0].save(root/'docs/gameplay.gif',save_all=True,append_images=pictures[1:],duration=67,loop=0,optimize=True)
 print('PASS GIF:',(root/'docs/gameplay.gif').stat().st_size,'bytes')
finally:
 server.terminate();server.wait()

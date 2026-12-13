#!/usr/bin/env python3
"""Validate package metadata and run its exported resources with desktop Godot.
This does not emulate Android or claim device installation coverage.
"""
import argparse
from pathlib import Path
import re
import subprocess
import zipfile
import shutil

ROOT=Path(__file__).resolve().parents[1]
p=argparse.ArgumentParser()
p.add_argument('--godot',default='godot')
p.add_argument('--sdk',required=True)
p.add_argument('--apk',default=str(ROOT/'build/BombBuddies.apk'))
p.add_argument('--renderer',choices=['mobile','gl_compatibility'],default='mobile')
args=p.parse_args()
apk=Path(args.apk)
assert apk.stat().st_size < 80_000_000
metadata=subprocess.check_output([str(Path(args.sdk)/'build-tools/34.0.0/aapt'),'dump','badging',str(apk)],text=True)
assert "package: name='org.bombbuddies.party'" in metadata
assert "sdkVersion:'26'" in metadata
assert "native-code: 'arm64-v8a'" in metadata
assert "versionCode='4'" in metadata
assert "versionName='0.4.0-dev'" in metadata
manifest=subprocess.check_output([str(Path(args.sdk)/'build-tools/34.0.0/aapt'),'dump','xmltree',str(apk),'AndroidManifest.xml'],text=True)
assert 'org.bombbuddies.lan.BuddyLogProvider' in manifest
assert 'org.bombbuddies.party.diagnostics' in manifest
permissions=subprocess.check_output([str(Path(args.sdk)/'build-tools/34.0.0/aapt'),'dump','permissions',str(apk)],text=True)
for name in ['INTERNET','ACCESS_WIFI_STATE','ACCESS_NETWORK_STATE','CHANGE_WIFI_MULTICAST_STATE','NEARBY_WIFI_DEVICES']:
    assert 'android.permission.'+name in permissions,name
output=ROOT/'build'/('apk-runtime-'+args.renderer)
if output.exists():shutil.rmtree(output)
output.mkdir(exist_ok=True)
with zipfile.ZipFile(apk) as z:
    names=z.namelist()
    assert any('webrtc_native' in n and n.endswith('.so') and 'arm64' in n for n in names), 'Missing Android WebRTC library'
    assert any(b'BuddyLan' in z.read(n) for n in names if n.endswith('.dex')),'Missing Android bridge'
    assert not any(n.startswith('assets/addons/gut/') or n.startswith('assets/tests/') for n in names),'Test dependencies exported'
    for name in names:
        if not name.startswith('assets/') or name.endswith('/'):continue
        relative=Path(name).relative_to('assets')
        assert '..' not in relative.parts
        target=output/relative;target.parent.mkdir(parents=True,exist_ok=True)
        target.write_bytes(z.read(name))
# Android ELF presence is checked above. Desktop resource execution needs its own
# native library; supplying it is not execution of the APK's Android binary.
native = ROOT/'game/addons/webrtc_native/lib/libwebrtc_native.linux.template_debug.x86_64.so'
target = output/'addons/webrtc_native/lib'/native.name
target.parent.mkdir(parents=True, exist_ok=True)
shutil.copy2(native, target)
# Load the actual exported project settings, not source defaults.
check=output/'check_renderer.gd'
check.write_text('extends SceneTree\nfunc _initialize():\n\tassert(ProjectSettings.get_setting("rendering/renderer/rendering_method") == "'+args.renderer+'")\n\tassert(ProjectSettings.get_setting("rendering/renderer/rendering_method.mobile") == "'+args.renderer+'")\n\tprint("PASS exported renderer '+args.renderer+'")\n\tquit()\n')
verify=subprocess.run([args.godot,'--headless','--path',str(output),'--script',str(check)],capture_output=True,text=True,timeout=30)
assert verify.returncode==0 and 'PASS exported renderer' in verify.stdout and 'ERROR:' not in verify.stderr, verify.stdout+verify.stderr
check.unlink()
result=subprocess.run([args.godot,'--headless','--path',str(output),'--','--smoke'],capture_output=True,text=True,timeout=30)
text=result.stdout+result.stderr
assert result.returncode==0,text
assert 'MATCH_COMPLETE' in text,text
assert not re.search(r'ERROR:|WARNING:',text),text
print('PASS APK: package, min SDK 26, arm64, five permissions, LAN bridge, no test dependencies')
print('PASS exported-resource desktop smoke (not an Android installation test)')
print(text)

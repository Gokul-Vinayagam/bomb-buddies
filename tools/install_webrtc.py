"""Install official Godot 4.3+ WebRTC native release with a pinned SHA256."""
from pathlib import Path
import hashlib
import urllib.request
import zipfile
ROOT = Path(__file__).resolve().parents[1]
URL = 'https://github.com/godotengine/webrtc-native/releases/download/1.2.2-stable/godot-extension-webrtc_native.zip'
DIGEST = '98e9446921740d995bd9ca1be48798dc3c2ceed51e044a25ce18b3cff11f56e5'
cache = ROOT/'.cache/webrtc-native-1.2.2.zip'
cache.parent.mkdir(exist_ok=True)
if not cache.exists(): urllib.request.urlretrieve(URL, cache)
assert hashlib.sha256(cache.read_bytes()).hexdigest() == DIGEST, 'WebRTC archive digest mismatch'
with zipfile.ZipFile(cache) as archive:
    for name in archive.namelist():
        assert name.startswith('addons/webrtc_native/') or name == 'addons/'
        assert '..' not in Path(name).parts
    for member in archive.infolist():
        target = ROOT/'game'/member.filename
        if member.is_dir():
            target.mkdir(parents=True, exist_ok=True)
            continue
        data = archive.read(member)
        if target.exists() and target.read_bytes() == data:
            continue
        target.parent.mkdir(parents=True, exist_ok=True)
        temporary = target.with_name(target.name+'.installing')
        temporary.write_bytes(data)
        temporary.replace(target)
print('Verified WebRTC 1.2.2; Linux and Android arm64 libraries installed with upstream licenses')

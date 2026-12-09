#!/usr/bin/env python3
"""Configure the pinned editor's export paths without starting an extra editor tree."""
import json
import os
from pathlib import Path
import re
folder=Path(os.environ.get('XDG_CONFIG_HOME',str(Path.home()/'.config')))/'godot'
folder.mkdir(parents=True,exist_ok=True)
path=folder/'editor_settings-4.3.tres'
text=path.read_text() if path.exists() else '[gd_resource type="EditorSettings" format=3]\n\n[resource]\n'
values={
 'export/android/android_sdk_path':os.environ['ANDROID_HOME'],
 'export/android/java_sdk_path':os.environ['JAVA_HOME'],
 'export/android/debug_keystore':os.environ['BB_KEYSTORE'],
 'export/android/debug_keystore_user':'androiddebugkey',
 'export/android/debug_keystore_pass':'android',
}
for key,value in values.items():
 line=key+' = '+json.dumps(value)
 if re.search('^'+re.escape(key)+' =.*$',text,re.M):text=re.sub('^'+re.escape(key)+' =.*$',lambda _:line,text,flags=re.M)
 else:text+=line+'\n'
path.write_text(text)

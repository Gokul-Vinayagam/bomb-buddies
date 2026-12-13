"""Actual native WebRTC data channels on loopback, not an internet/TURN test."""
import asyncio
import os
from pathlib import Path
import re
import tempfile
import sys

ROOT = Path(__file__).resolve().parents[1]

async def main():
    godot = os.environ.get('GODOT', 'godot')
    children, handles = [], []
    server = await asyncio.create_subprocess_exec(sys.executable, str(ROOT/'online/server.py'), stdout=asyncio.subprocess.DEVNULL)
    await asyncio.sleep(.3)
    with tempfile.TemporaryDirectory() as temp:
        async def launch(index, flag):
            log = Path(temp)/f'{index}.log'; handle = log.open('w'); handles.append(handle)
            env = dict(os.environ, XDG_DATA_HOME=str(Path(temp)/str(index)))
            child = await asyncio.create_subprocess_exec(godot, '--headless', '--path', str(ROOT/'game'),
                '--max-fps', '60', '--', '--integration', '--ticks=360', f'--identity=rtc-{index}', flag,
                stdout=handle, stderr=handle, env=env)
            children.append(child); return log
        try:
            host = await launch(0, '--online-host')
            code = None
            for _ in range(150):
                text = host.read_text()
                match = re.search(r'Online room ([A-Z2-9]{8})', text)
                if match: code = match[1]; break
                if children[0].returncode is not None: break
                await asyncio.sleep(.1)
            assert code, host.read_text()
            logs = [host]
            for i in range(1, 6): logs.append(await launch(i, '--online-join='+code))
            await asyncio.wait_for(asyncio.gather(*(c.wait() for c in children)), 45)
            winners = set()
            for c, log in zip(children, logs):
                text = log.read_text()
                assert c.returncode == 0 and 'ERROR:' not in text, text
                result = re.search(r'MATCH_COMPLETE mode=0 winner=(-?\d+)', text)
                assert result, text
                winners.add(result[1])
            assert len(winners) == 1
            print('PASS six actual Godot native WebRTC processes: signaling, ICE, DTLS data channels, RPC state and winner agreement; loopback only')
        except BaseException:
            for log in Path(temp).glob("*.log"):
                print(log.name, log.read_text(), flush=True)
            raise
        finally:
            for child in children:
                if child.returncode is None: child.terminate()
            await asyncio.gather(*(c.wait() for c in children))
            for h in handles: h.close()
            server.terminate(); await server.wait()

asyncio.run(main())

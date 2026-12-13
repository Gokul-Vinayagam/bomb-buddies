#!/usr/bin/env python3
"""Launch one actual Godot ENet host plus five clients, optionally through UDP impairment."""
import argparse
import asyncio
import json
import os
from pathlib import Path
import re
import sys
import tempfile
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'tools'))
from net_sim import Proxy

ROOT = Path(__file__).resolve().parents[1]


async def match(godot, mode, ticks, stress, room_code=False, client_project=None, players=6):
    proxies = []
    children = []
    logs = []
    with tempfile.TemporaryDirectory(prefix='bb-test-') as temp:
        async def spawn(role, extra):
            log = Path(temp) / f'{role}.log'
            handle = log.open('w')
            env = os.environ.copy()
            env['XDG_DATA_HOME'] = str(Path(temp) / role)
            command = [godot, '--headless', '--path', str(Path(client_project) if client_project and role != 'host' else ROOT / 'game'), '--max-fps', '60', '--', '--integration', f'--mode={mode}', f'--ticks={ticks}', f'--players={players}', f'--identity={role}', *extra]
            child = await asyncio.create_subprocess_exec(*command, stdout=handle, stderr=handle, env=env)
            children.append(child)
            logs.append((role, log, handle))
        try:
            await spawn('host', ['--host'])
            await asyncio.sleep(.6)
            for index in range(players - 1):
                port = 47778
                if stress:
                    port = 48000 + index
                    proxy = Proxy(port, ('127.0.0.1', 47778), seed=42 + index)
                    await proxy.start()
                    proxies.append(proxy)
                address = '127.0.0.1'
                if room_code:
                    alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'
                    value = (127 << 24) | 1
                    value = (value << 5) | ((value * 7 + 13) % len(alphabet))
                    address = ''
                    for _ in range(8):
                        address = alphabet[value % len(alphabet)] + address
                        value //= len(alphabet)
                await spawn(f'client-{index}', [f'--join={address}', f'--net-port={port}'])
            await asyncio.wait_for(asyncio.gather(*(p.wait() for p in children)), ticks / 60 + 40)
            results = []
            for child, (role, log, handle) in zip(children, logs):
                handle.close()
                text = log.read_text()
                assert child.returncode == 0, (role, child.returncode, text)
                assert not re.search(r'ERROR:|WARNING:|SCRIPT ERROR|orphan', text), (role, text)
                found = re.search(r'MATCH_COMPLETE mode=(\d+) winner=(-?\d+) tick=(\d+) slot=(\d+) snapshots=(\d+)', text)
                assert found, (role, text)
                results.append(dict(zip(['mode', 'winner', 'tick', 'slot', 'snapshots'], map(int, found.groups()))))
            assert len({x['winner'] for x in results}) == 1, results
            assert len({x['slot'] for x in results}) == players, results
            if mode == 2:
                assert results[0]['winner'] == 0 and results[0]['tick'] < ticks, ('Climb timeout is a failure', results)
                summit_line = re.search(r'CLIMB_SUMMIT (.+)', logs[0][1].read_text())
                assert summit_line, 'Missing authoritative summit evidence'
                summit = json.loads(summit_line.group(1))
                assert len(summit) == 6 and all(p['height'] >= 27.1 and p['ground'] for p in summit), summit
            report = {'mode': mode, 'players': players, 'stress': stress, 'room_code_without_discovery': room_code, 'results': results, 'summit': summit if mode == 2 else None, 'udp_packets': sum(x.total for x in proxies), 'udp_dropped': sum(x.dropped for x in proxies)}
            print(json.dumps(report), flush=True)
            return report
        finally:
            for child in children:
                if child.returncode is None:
                    child.terminate()
            await asyncio.gather(*(child.wait() for child in children))
            for proxy in proxies:
                proxy.close()
            for _, _, handle in logs:
                if not handle.closed:
                    handle.close()


async def main():
    p = argparse.ArgumentParser()
    p.add_argument('--godot', default=os.environ.get('GODOT', 'godot'))
    p.add_argument('--modes', default='0,1,2,3,4,5')
    p.add_argument('--ticks', type=int, default=5400)
    p.add_argument('--stress', action='store_true')
    p.add_argument('--output')
    p.add_argument('--room-code', action='store_true')
    p.add_argument('--client-project')
    p.add_argument('--players', type=int, choices=[4,5,6], default=6)
    args = p.parse_args()
    reports = []
    for mode in map(int, args.modes.split(',')):
        reports.append(await match(args.godot, mode, args.ticks, args.stress, args.room_code, args.client_project, args.players))
    if args.output:
        Path(args.output).write_text(json.dumps(reports, indent=2))


if __name__ == '__main__':
    asyncio.run(main())

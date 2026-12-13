"""Bounded room signaling. Deploy behind TLS; never handles gameplay or rewards."""
import asyncio
import json
import os
import secrets
import time
from websockets.asyncio.server import serve
from websockets.exceptions import ConnectionClosed

ROOMS = {}
ALPHABET = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'


async def send(ws, message):
    await ws.send(json.dumps(message))


async def handler(ws):
    room = None
    peer = None
    window, messages = time.monotonic(), 0
    try:
        async for raw in ws:
            if time.monotonic() - window > 10:
                window, messages = time.monotonic(), 0
            messages += 1
            if messages > 300:
                await ws.close(1008, 'Signaling rate limit'); break
            try:
                msg = json.loads(raw)
                if not isinstance(msg, dict): raise ValueError()
                kind = msg.get('type')
                if room is None:
                    if kind == 'create':
                        if len(ROOMS) >= 1000: raise ValueError('Service full')
                        code = ''.join(secrets.choice(ALPHABET) for _ in range(8))
                        while code in ROOMS:
                            code = ''.join(secrets.choice(ALPHABET) for _ in range(8))
                        room = {'code': code, 'peers': {}, 'next': 2}
                        ROOMS[code] = room
                        peer = 1
                    elif kind == 'join':
                        code = msg.get('code', '')
                        if not isinstance(code, str) or len(code) != 8: raise ValueError('Invalid room code')
                        room = ROOMS.get(code)
                        if room is None: raise ValueError('Room unavailable or host left')
                        if len(room['peers']) >= 6:
                            room = None
                            raise ValueError('Room full')
                        peer = room['next']; room['next'] += 1
                    else: raise ValueError('Create or join a room first')
                    room['peers'][peer] = ws
                    await send(ws, {'type': 'ready', 'id': peer, 'code': room['code']})
                    if peer != 1:
                        await send(room['peers'][1], {'type': 'peer', 'id': peer})
                elif kind in ('offer', 'answer', 'ice'):
                    target = msg.get('to')
                    if type(target) is not int: raise ValueError('Invalid peer')
                    if target not in room['peers']:
                        await send(ws, {'type': 'peer_error', 'id': target, 'message': 'Peer left before negotiation finished'})
                        continue
                    if peer != 1 and target != 1: raise ValueError('Only host connections allowed')
                    if target == peer: raise ValueError('Self routing forbidden')
                    if kind in ('offer', 'answer'):
                        if (kind == 'offer') != (peer == 1): raise ValueError('Invalid negotiation role')
                        sdp = msg.get('sdp')
                        if not isinstance(sdp, str) or not 1 <= len(sdp) <= 16000: raise ValueError('Invalid SDP')
                        data = {'type': kind, 'from': peer, 'sdp': sdp}
                    else:
                        candidate, mid, index = msg.get('candidate'), msg.get('mid'), msg.get('index')
                        if not isinstance(candidate, str) or len(candidate) > 4096: raise ValueError('Invalid candidate')
                        if not isinstance(mid, str) or len(mid) > 128 or type(index) is not int or not 0 <= index <= 32: raise ValueError('Invalid ICE media')
                        data = {'type': 'ice', 'from': peer, 'candidate': candidate, 'mid': mid, 'index': index}
                    await send(room['peers'][target], data)
                else: raise ValueError('Unknown signaling message')
            except (ValueError, TypeError, KeyError) as error:
                await send(ws, {'type': 'error', 'message': str(error) or 'Malformed signaling message'})
    except ConnectionClosed:
        pass
    finally:
        if room and peer in room['peers']:
            room['peers'].pop(peer)
            if peer == 1:
                ROOMS.pop(room['code'], None)
                await asyncio.gather(*(p.close(1001, 'Host left') for p in list(room['peers'].values())), return_exceptions=True)
            elif 1 in room['peers']:
                try: await send(room['peers'][1], {'type': 'left', 'id': peer})
                except ConnectionClosed: pass


async def main():
    # Bind loopback by default; expose only via a TLS reverse proxy in production.
    async with serve(handler, os.getenv('SIGNAL_BIND', '127.0.0.1'), int(os.getenv('PORT', '9080')),
                     max_size=20000, max_queue=16, ping_interval=20, ping_timeout=20):
        await asyncio.Future()

if __name__ == '__main__': asyncio.run(main())

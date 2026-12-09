#!/usr/bin/env python3
"""Real bidirectional UDP proxy; deterministic latency, jitter and loss per flow."""
import argparse
import asyncio
import random


class Link(asyncio.DatagramProtocol):
    def __init__(self, owner, upstream):
        self.owner, self.upstream = owner, upstream

    def connection_made(self, transport):
        self.transport = transport

    def datagram_received(self, data, address):
        if not self.upstream:
            self.owner.client = address
        elif not self.owner.client:
            return
        self.owner.total += 1
        if self.owner.rng.random() < self.owner.loss:
            self.owner.dropped += 1
            return
        delay = max(0, self.owner.delay + self.owner.rng.uniform(-self.owner.jitter, self.owner.jitter))
        target = self.owner.client if self.upstream else self.owner.target
        transport = self.owner.down.transport if self.upstream else self.owner.up.transport
        asyncio.get_running_loop().call_later(delay, transport.sendto, data, target)


class Proxy:
    def __init__(self, port, target, rtt=80, jitter=10, loss=.05, seed=42):
        self.port, self.target = port, target
        self.delay, self.jitter, self.loss = rtt / 2000, jitter / 1000, loss
        self.client = None
        self.total = self.dropped = 0
        self.rng = random.Random(seed)
        self.down, self.up = Link(self, False), Link(self, True)

    async def start(self):
        loop = asyncio.get_running_loop()
        await loop.create_datagram_endpoint(lambda: self.down, local_addr=('127.0.0.1', self.port))
        await loop.create_datagram_endpoint(lambda: self.up, local_addr=('127.0.0.1', 0))

    def close(self):
        self.down.transport.close()
        self.up.transport.close()


async def main():
    p = argparse.ArgumentParser()
    p.add_argument('--listen', type=int, default=48000)
    p.add_argument('--target', default='127.0.0.1:47778')
    p.add_argument('--rtt', type=float, default=80)
    p.add_argument('--jitter', type=float, default=10)
    p.add_argument('--loss', type=float, default=.05)
    args = p.parse_args()
    host, port = args.target.rsplit(':', 1)
    proxy = Proxy(args.listen, (host, int(port)), args.rtt, args.jitter, args.loss)
    await proxy.start()
    print(f'UDP :{args.listen} → {args.target}, RTT={args.rtt}ms, loss={args.loss:.1%}', flush=True)
    try:
        await asyncio.Future()
    finally:
        proxy.close()


if __name__ == '__main__':
    try:
        asyncio.run(main())
    except KeyboardInterrupt:
        pass

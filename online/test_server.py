import asyncio
import json
import unittest
from websockets.asyncio.client import connect
from websockets.asyncio.server import serve
from server import handler, ROOMS

class SignalingTests(unittest.IsolatedAsyncioTestCase):
    async def asyncSetUp(self):
        ROOMS.clear()
        self.server = await serve(handler, '127.0.0.1', 0, max_size=20000)
        self.url = 'ws://127.0.0.1:'+str(self.server.sockets[0].getsockname()[1])
        self.peers=[]
    async def asyncTearDown(self):
        for peer in self.peers: await peer.close()
        self.server.close(); await self.server.wait_closed()
    async def client(self, msg):
        peer = await connect(self.url);self.peers.append(peer)
        await peer.send(json.dumps(msg));return peer,json.loads(await peer.recv())
    async def test_room_routing_rejoin_and_host_loss(self):
        host,ready=await self.client({'type':'create'})
        guest,joined=await self.client({'type':'join','code':ready['code']})
        self.assertEqual(joined['id'],2);self.assertEqual(json.loads(await host.recv())['type'],'peer')
        await host.send(json.dumps({'type':'offer','to':2,'sdp':'test','from':999}))
        self.assertEqual(json.loads(await guest.recv())['from'],1)
        await guest.send(json.dumps({'type':'offer','to':1,'sdp':'test'}))
        self.assertEqual(json.loads(await guest.recv())['type'],'error')
        await guest.close();self.assertEqual(json.loads(await host.recv())['type'],'left')
        await host.send(json.dumps({'type':'ice','to':2,'mid':'0','index':0,'candidate':'late'}))
        self.assertEqual(json.loads(await host.recv())['type'],'peer_error')
        guest,joined=await self.client({'type':'join','code':ready['code']})
        self.assertEqual(joined['id'],3);await host.recv()
        await host.close();await asyncio.wait_for(guest.wait_closed(),2)
        self.assertFalse(ROOMS)
    async def test_malformed_missing_room_and_capacity(self):
        peer,result=await self.client([]);self.assertEqual(result['type'],'error')
        await peer.send(json.dumps({'type':'join','code':'ABCDEFGH'}))
        self.assertEqual(json.loads(await peer.recv())['type'],'error')
        host,ready=await self.client({'type':'create'})
        for _ in range(5):
            _,result=await self.client({'type':'join','code':ready['code']})
            self.assertEqual(result['type'],'ready');await host.recv()
        _,result=await self.client({'type':'join','code':ready['code']})
        self.assertEqual(result['message'],'Room full')

if __name__=='__main__':unittest.main()

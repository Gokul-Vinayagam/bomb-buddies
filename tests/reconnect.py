#!/usr/bin/env python3
"""Test actual ENet reconnect slot reservation and host-loss cleanup."""
import asyncio
import os
from pathlib import Path
import re
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]
GODOT = os.environ.get('GODOT', 'godot')

async def scenario(drop_host=False):
    processes=[]
    handles=[]
    with tempfile.TemporaryDirectory() as temp:
        async def spawn(identity, suffix, args):
            path=Path(temp)/(identity+suffix+'.log')
            handle=path.open('w');handles.append(handle)
            env=os.environ.copy();env['XDG_DATA_HOME']=str(Path(temp)/identity)
            process=await asyncio.create_subprocess_exec(GODOT,'--headless','--path',str(ROOT/'game'),'--max-fps','60','--','--integration','--mode=2','--ticks=1500','--identity='+identity,*args,stdout=handle,stderr=handle,env=env)
            processes.append(process)
            return process,path
        try:
            host=await spawn('host','',['--host'])
            await asyncio.sleep(.6)
            clients=[]
            for index in range(5):clients.append(await spawn('client-'+str(index),'',['--join=127.0.0.1']))
            for _ in range(100):
                if 'MATCH_STARTED' in host[1].read_text():break
                await asyncio.sleep(.1)
            assert 'MATCH_STARTED' in host[1].read_text(),host[1].read_text()
            await asyncio.sleep(2)
            if drop_host:
                host[0].terminate();await host[0].wait()
                await asyncio.wait_for(asyncio.gather(*(p.wait() for p,_ in clients)),15)
                for p,log in clients:
                    text=log.read_text()
                    assert p.returncode==0 and 'PASS HOST_LEFT' in text,text
                    assert not re.search('ERROR:|WARNING:',text),text
                print('PASS host loss: all five clients returned cleanly',flush=True)
            else:
                old,old_log=clients[2]
                slot=re.search(r'MATCH_STARTED mode=2 slot=(\d+)',old_log.read_text()).group(1)
                old.terminate();await old.wait()
                await asyncio.sleep(6)
                replacement,log=await spawn('client-2','-rejoined',['--join=127.0.0.1'])
                clients[2]=(replacement,log)
                await asyncio.wait_for(asyncio.gather(host[0].wait(),*(p.wait() for p,_ in clients)),40)
                text=log.read_text()
                assert replacement.returncode==0,text
                assert f'MATCH_STARTED mode=2 slot={slot}' in text,text
                assert 'MATCH_COMPLETE' in text,text
                for p,path in [host,*clients]:
                    assert p.returncode==0,path.read_text()
                    assert not re.search('ERROR:|WARNING:',path.read_text()),path.read_text()
                print('PASS reconnect: same installation recovered slot '+slot+' and finished match',flush=True)
        finally:
            for p in processes:
                if p.returncode is None:p.terminate()
            await asyncio.gather(*(p.wait() for p in processes))
            for h in handles:h.close()

async def main():
    await scenario()
    await scenario(drop_host=True)

asyncio.run(main())

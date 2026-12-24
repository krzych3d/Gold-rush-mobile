"""Actual local Worker wire protocol; no public endpoint or user room."""
import asyncio, json, sys
from websockets.asyncio.client import connect
from websockets.exceptions import ConnectionClosed
URL = sys.argv[1] if len(sys.argv)>1 else 'ws://127.0.0.1:8787/duel'
async def send(ws,t,**fields):
    await ws.send(json.dumps(dict(t=t,**fields), separators=(',',':')))
async def recv(ws,t):
    msg=json.loads(await asyncio.wait_for(ws.recv(),4))
    assert msg['t']==t, (t,msg)
    return msg
async def close_received(ws):
    try:
        msg=await asyncio.wait_for(ws.recv(),4)
        raise AssertionError(('expected socket closed',msg))
    except ConnectionClosed:
        pass
async def setup():
    ws=await connect(URL)
    await send(ws,'host',v=2,lobby=True)
    created=await recv(ws,'created')
    await send(ws,'ticket_ack')
    return ws,created
async def enter(code,lobby=True):
    ws=await connect(URL)
    await send(ws,'join',v=2,code=code,lobby=lobby)
    return ws
async def resume(c,ticket):
    ws=await connect(URL)
    await send(ws,'resume',v=2,code=c,ticket=ticket,lobby=True)
    return ws
async def assert_unavailable(c):
    async with await enter(c) as w:
        assert (await recv(w,'error'))['reason']=='unavailable'
async def scenario():
    # 1. Host app pauses/closes. A friend enters while host is away.
    h,room=await setup()
    async with h:
        await send(h,'lobby_suspend')
        await close_received(h)
    code=room['room']; token=room['ticket']
    async with await enter(code,False) as old:
        assert (await recv(old,'error'))['reason']=='retry'
    async with await enter(code) as g:
        queued=await recv(g,'queued')
        assert queued['room']==code and 116000 < queued['ms'] <= 120000
        await send(g,'ticket_ack')
        async with await enter(code) as stranger:
            assert (await recv(stranger,'error'))['reason']=='unavailable'
        async with await resume(code,code) as wrong:
            assert (await recv(wrong,'error'))['reason']=='unavailable'
        await g.send(b'pre-pair command must be discarded')
        async with await resume(code,token) as h2:
            restored=await recv(h2,'created')
            assert restored['room']==code and restored['ticket']!=token
            await send(h2,'ticket_ack')
            await recv(h2,'paired')
            await recv(g,'paired')
            await h2.send(b'first-authoritative-state')
            assert await asyncio.wait_for(g.recv(),2)==b'first-authoritative-state'
            await g.send(b'guest-action')
            assert await asyncio.wait_for(h2.recv(),2)==b'guest-action'
            await send(h2,'leave')
            await recv(g,'ended')
    await assert_unavailable(code)
    print('PASS background host + queued guest: same invite, seat auth, no early board/data, leave')
    # 2. Stale socket takeover while waiting; an old callback cannot close new seat.
    h,room=await setup()
    async with h, await resume(room['room'],room['ticket']) as fresh:
        restored=await recv(fresh,'created'); assert restored['room']==room['room'] and restored['ms']==0
        await send(fresh,'ticket_ack')
        await close_received(h)
        async with await resume(room['room'],room['ticket']) as replay:
            assert (await recv(replay,'error'))['reason']=='unavailable'
        async with await enter(room['room'],False) as g:
            await recv(g,'paired');await recv(fresh,'paired')
            await send(fresh,'leave');await recv(g,'ended')
    await assert_unavailable(room['room'])
    print('PASS stale socket takeover, rotated ticket, late disconnect isolation, old guest compatibility')
    # 3. Host and provisional guest both lose transport; host returns before guest.
    h,room=await setup()
    await h.close();await asyncio.sleep(.2)
    async with await enter(room['room']) as g:
        queued=await recv(g,'queued');await send(g,'ticket_ack')
        await g.close()
    await asyncio.sleep(.2)
    async with await resume(room['room'],room['ticket']) as h2:
        recovered=await recv(h2,'created')
        assert recovered['ms']>110000
        await send(h2,'ticket_ack')
        await recv(h2,'lobby_wait')
        async with await resume(room['room'],queued['ticket']) as g2:
            await recv(g2,'queued');await recv(g2,'paired');await recv(h2,'paired')
            await send(h2,'leave');await recv(g2,'ended')
    print('PASS both lose connection before first pair: both recover the original seats')
    # 4. Explicit leave in waiting lobby invalidates the invite immediately.
    h,room=await setup()
    async with h:
        await send(h,'leave'); await recv(h,'ended')
    await assert_unavailable(room['room'])
    print('PASS explicit leave does not retain phantom lobby')
async def expire():
    h,room=await setup()
    await h.close(); await asyncio.sleep(.4)
    async with await enter(room['room']) as g:
        queued=await recv(g,'queued'); assert 115000 < queued['ms'] <=120000
        await asyncio.sleep(queued['ms']/1000+0.5)
        msg=await recv(g,'ended');assert msg['reason']=='timeout'
    await assert_unavailable(room['room'])
    print('PASS real two-minute pre-match expiry, no stale code')
async def main():
    if '--expiry' in sys.argv: await asyncio.gather(scenario(),expire())
    else: await scenario()
asyncio.run(main())

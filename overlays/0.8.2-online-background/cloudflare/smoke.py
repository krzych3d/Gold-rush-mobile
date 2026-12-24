"""WebSocket protocol v2 smoke, using only fake test players."""
import asyncio, json, os, sys
from websockets.asyncio.client import connect

ENDPOINT = sys.argv[1] if len(sys.argv) > 1 else "ws://127.0.0.1:8787/duel"

async def send(ws, t, **fields):
    await ws.send(json.dumps(dict(t=t, **fields), separators=(",", ":")))

async def recv(ws, t, timeout=4):
    p = json.loads(await asyncio.wait_for(ws.recv(), timeout))
    assert p["t"] == t, (t, p.get("t"))
    return p

async def main():
    async with connect(ENDPOINT) as host, connect(ENDPOINT) as guest:
        await send(host, "host", v=2)
        created = await recv(host, "created")
        code, old_host = created["room"], created["ticket"]
        await send(host, "ticket_ack")
        await send(guest, "join", v=2, code=code)
        joined = await recv(guest, "paired")
        await recv(host, "paired")
        await send(guest, "ticket_ack")
        async with connect(ENDPOINT) as stranger:
            await send(stranger, "join", v=2, code=code)
            assert (await recv(stranger, "error"))["reason"] == "unavailable"
        await host.send(b"host authoritative view")
        assert await guest.recv() == b"host authoritative view"
        await guest.send(b"guest action")
        assert await host.recv() == b"guest action"
        await guest.close()
        paused = await recv(host, "paused")
        assert 56_000 < paused["ms"] <= 60_000 and paused["extend"] is True, paused
        await send(host, "extend")
        extended = await recv(host, "paused")
        assert 116_000 < extended["ms"] <= 120_000 and extended["extend"] is False, extended
        await send(host, "extend")
        await send(host, "ping")
        await recv(host, "pong")
        async with connect(ENDPOINT) as back:
            await send(back, "resume", v=2, code=code, ticket=joined["ticket"])
            ticket = await recv(back, "reserved")
            assert ticket["ticket"] != joined["ticket"]
            await recv(host, "sync")
            await recv(back, "sync")
            await send(back, "ticket_ack")
            await back.send(b"must NOT be forwarded before acknowledgement")
            await host.send(b"fresh authoritative snapshot")
            assert await back.recv() == b"fresh authoritative snapshot"
            await send(back, "sync_ack")
            await recv(host, "paired")
            await recv(back, "paired")
            await back.send(b"allowed after acknowledgement")
            assert await host.recv() == b"allowed after acknowledgement"
            await host.close()
            assert (await recv(back, "paused"))["extend"] is True
            async with connect(ENDPOINT) as second_host:
                await send(second_host, "resume", v=2, code=code, ticket=old_host)
                await recv(second_host, "reserved")
                await recv(back, "sync")
                await recv(second_host, "sync")
                await send(second_host, "ticket_ack")
                await send(back, "sync_ack")
                await recv(second_host, "paired")
                await recv(back, "paired")
                await send(second_host, "leave")
                await recv(back, "ended")
        async with connect(ENDPOINT) as stranger:
            await send(stranger, "join", v=2, code=code)
            assert (await recv(stranger, "error"))["reason"] == "unavailable"
    if "--expiry" in sys.argv[2:]:
        async with connect(ENDPOINT) as host, connect(ENDPOINT) as guest:
            await send(host, "host", v=2)
            waiting = await recv(host, "created")
            await send(guest, "join", v=2, code=waiting["room"])
            await recv(guest, "paired")
            await recv(host, "paired")
            await guest.close()
            paused = await recv(host, "paused")
            await send(host, "deadline_check")
            refreshed = await recv(host, "paused")
            assert 56_000 < refreshed["ms"] <= paused["ms"] <= 60_000
            await asyncio.sleep(refreshed["ms"] / 1000 + 0.4)
            if host.close_code is None:
                try:
                    await send(host, "deadline_check")
                except Exception:
                    if host.close_code is None: raise
            assert (await recv(host, "ended", timeout=8))["reason"] == "timeout"
    print("PASS protocol v2: invite, binary relay, both seats, 60+60, sync, no duplicate extension, close"
          + (", real 60 s expiry" if "--expiry" in sys.argv[2:] else ""))

if __name__ == "__main__":
    asyncio.run(asyncio.wait_for(main(), 90))

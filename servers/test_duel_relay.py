import asyncio
import json
import unittest

from websockets.asyncio.client import connect
from websockets.asyncio.server import serve
from websockets.exceptions import ConnectionClosed

import duel_relay


class RelayTests(unittest.IsolatedAsyncioTestCase):
    async def asyncSetUp(self):
        duel_relay.rooms.clear()
        duel_relay.connections.clear()
        self.server = await serve(duel_relay.relay, "127.0.0.1", 0, origins=[None], compression=None)
        self.reaper = asyncio.create_task(duel_relay.reap_rooms())
        self.endpoint = f"ws://127.0.0.1:{self.server.sockets[0].getsockname()[1]}/duel"

    async def asyncTearDown(self):
        self.reaper.cancel()
        self.server.close()
        await self.server.wait_closed()

    async def _connect(self, command, **kwargs):
        sock = await connect(self.endpoint)
        self.addAsyncCleanup(sock.close)
        await sock.send(json.dumps(dict(v=2, t=command, **kwargs)))
        return sock, json.loads(await asyncio.wait_for(sock.recv(), 1))

    async def test_no_cross_room_routing_and_single_guest(self):
        host, room = await self._connect("host")
        guest, accepted = await self._connect("join", code=room["room"])
        self.assertEqual(accepted["t"], "paired")
        await host.recv()
        other_host, other = await self._connect("host")
        other_guest, _ = await self._connect("join", code=other["room"])
        await other_host.recv()
        _, rejected = await self._connect("join", code=room["room"])
        self.assertEqual(rejected, {"t": "error", "reason": "unavailable"})
        await guest.send(b"private-input")
        self.assertEqual(await asyncio.wait_for(host.recv(), 1), b"private-input")
        with self.assertRaises(asyncio.TimeoutError):
            await asyncio.wait_for(other_host.recv(), 0.05)
        await host.send('{"t":"leave"}')
        self.assertEqual(json.loads(await guest.recv())["t"], "ended")
        with self.assertRaises(ConnectionClosed):
            await asyncio.wait_for(guest.recv(), 1)
        _, ended = await self._connect("join", code=room["room"])
        self.assertEqual(ended, {"t": "error", "reason": "unavailable"})
        await other_guest.send(b"second-room")
        self.assertEqual(await asyncio.wait_for(other_host.recv(), 1), b"second-room")

    async def test_expired_room_rejects_join(self):
        _, room = await self._connect("host")
        duel_relay.rooms[room["room"]].expires = asyncio.get_running_loop().time() - 0.01
        _, rejected = await self._connect("join", code=room["room"])
        self.assertEqual(rejected["reason"], "unavailable")

    async def test_oversized_guest_action_does_not_reach_host(self):
        host, room = await self._connect("host")
        guest, _ = await self._connect("join", code=room["room"])
        await host.recv()
        await guest.send(b"x" * 193)
        self.assertEqual(json.loads(await guest.recv()), {"t": "error", "reason": "protocol"})
        self.assertEqual(json.loads(await host.recv())["t"], "ended")
        with self.assertRaises(ConnectionClosed):
            await asyncio.wait_for(host.recv(), 1)

    async def test_exact_seat_resume_extension_and_sync(self):
        host, room = await self._connect("host")
        guest, accepted = await self._connect("join", code=room["room"])
        await host.recv()
        await guest.close()
        paused = json.loads(await host.recv())
        self.assertEqual(paused["t"], "paused")
        self.assertTrue(paused["extend"])
        base_until = duel_relay.rooms[room["room"]].resume_until
        await host.send('{"t":"extend"}')
        extension = json.loads(await host.recv())
        self.assertEqual(extension["t"], "paused")
        self.assertFalse(extension["extend"])
        extended_until = duel_relay.rooms[room["room"]].resume_until
        self.assertAlmostEqual(extended_until - base_until, 60.0, delta=0.1)
        await host.send('{"t":"extend"}')
        await asyncio.sleep(.035)
        self.assertEqual(duel_relay.rooms[room["room"]].resume_until, extended_until)
        _, invalid = await self._connect("resume", code=room["room"], ticket=room["room"])
        self.assertEqual(invalid["reason"], "unavailable")
        guest2, reserved = await self._connect("resume", code=room["room"], ticket=accepted["ticket"])
        self.assertNotEqual(reserved["ticket"], accepted["ticket"])
        await guest2.send('{"t":"ticket_ack"}')
        self.assertEqual(json.loads(await host.recv())["t"], "sync")
        self.assertEqual(json.loads(await guest2.recv())["t"], "sync")
        await guest2.send(b"discard action while synchronizing")
        with self.assertRaises(asyncio.TimeoutError):
            await asyncio.wait_for(host.recv(), .03)
        await host.send(b"full authoritative state")
        self.assertEqual(await guest2.recv(), b"full authoritative state")
        await guest2.send('{"t":"sync_ack"}')
        self.assertEqual(json.loads(await host.recv())["t"], "paired")
        self.assertEqual(json.loads(await guest2.recv())["t"], "paired")
        _, expired = await self._connect("resume", code=room["room"], ticket=accepted["ticket"])
        self.assertEqual(expired["reason"], "unavailable")
        await guest2.send(b"valid action")
        self.assertEqual(await host.recv(), b"valid action")


if __name__ == "__main__":
    unittest.main()

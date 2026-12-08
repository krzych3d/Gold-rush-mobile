"""Ephemeral two-player relay. Run on loopback behind a configured TLS proxy."""
import asyncio
import json
import os
from http import HTTPStatus
import re
import secrets
from dataclasses import dataclass, field

from websockets.asyncio.server import ServerConnection, serve
from websockets.exceptions import ConnectionClosed

MAX_ROOMS = 250
MAX_CONNECTIONS = MAX_ROOMS * 2 + 20
IDLE_TTL = 10 * 60
MATCH_TTL = 60 * 60
RESUME_TTL = 60.0
EXTENSION_TTL = 60.0
ROOM_ID = re.compile(r"[0-9a-f]{32}\Z")
HANDSHAKE_TTL = 5
PATH = "/duel"


@dataclass
class Room:
    code: str
    sockets: dict = field(default_factory=dict)
    tokens: dict = field(default_factory=dict)
    previous_tokens: dict = field(default_factory=dict)
    expires: float = 0
    resume_until: float = 0
    matched: bool = False
    syncing: bool = False
    extension_used: bool = False


rooms: dict[str, Room] = {}
connections: set[ServerConnection] = set()


def now():
    return asyncio.get_running_loop().time()


async def send(ws, type_, **fields):
    await asyncio.wait_for(ws.send(json.dumps(dict(t=type_, **fields), separators=(",", ":"))), 3)


async def close_room(room, reason):
    if rooms.pop(room.code, None) is not room:
        return
    sockets = tuple(room.sockets.values())
    room.sockets.clear()
    await asyncio.gather(*(send_closed(ws, reason) for ws in sockets), return_exceptions=True)


async def send_closed(ws, reason):
    try:
        await send(ws, "ended", reason=reason)
    finally:
        await ws.close(4001, "room ended")


async def error(ws, reason):
    await send(ws, "error", reason=reason)
    await ws.close(1008)


def pause_msec(room):
    return max(0, round((room.resume_until - now()) * 1000))


async def notify_pair(room, command, **fields):
    await asyncio.gather(*(send(ws, command, **fields) for ws in tuple(room.sockets.values())),
                         return_exceptions=True)


async def ticket(room, role, ws, command):
    await send(ws, command, room=room.code, ticket=room.tokens[role],
               ms=pause_msec(room))


async def notify_paused(room):
    await notify_pair(room, "paused", ms=pause_msec(room),
                      extend=len(room.sockets) == 1 and not room.extension_used)


async def detach(room, role, ws):
    if rooms.get(room.code) is not room or room.sockets.get(role) is not ws:
        return
    del room.sockets[role]
    if not room.matched:
        await close_room(room, "left")
        return
    if room.resume_until == 0:
        room.resume_until = min(now() + RESUME_TTL, room.expires)
    room.syncing = False
    await notify_paused(room)


async def relay(ws: ServerConnection):
    room = None
    role = ""
    if len(connections) >= MAX_CONNECTIONS or ws.request.path != PATH:
        await ws.close(1008)
        return
    connections.add(ws)
    try:
        try:
            frame = await asyncio.wait_for(ws.recv(), HANDSHAKE_TTL)
            first = (json.loads(frame) if isinstance(frame, str) and len(frame) <= 144 else None)
        except (ValueError, asyncio.TimeoutError):
            first = None
        if not isinstance(first, dict) or first.get("v") != 2:
            await error(ws, "protocol")
            return
        command = first.get("t")
        if command == "host":
            if len(rooms) >= MAX_ROOMS:
                await error(ws, "capacity")
                return
            code = secrets.token_hex(16)
            room = Room(code, {"host": ws}, {"host": secrets.token_hex(16)},
                        expires=now() + IDLE_TTL)
            rooms[code] = room
            role = "host"
            await ticket(room, role, ws, "created")
        elif command in {"join", "resume"}:
            code = first.get("code")
            if not isinstance(code, str) or not ROOM_ID.fullmatch(code):
                await error(ws, "unavailable")
                return
            candidate = rooms.get(code)
            if candidate is None or candidate.expires <= now():
                await error(ws, "unavailable")
                return
            if command == "join":
                if candidate.matched or "host" not in candidate.sockets:
                    await error(ws, "unavailable")
                    return
                role = "guest"
                candidate.matched = True
                candidate.expires = now() + MATCH_TTL
                candidate.tokens[role] = secrets.token_hex(16)
            else:
                provided = first.get("ticket")
                if not isinstance(provided, str) or not ROOM_ID.fullmatch(provided) or not candidate.matched:
                    await error(ws, "unavailable")
                    return
                role = next((name for name, value in candidate.tokens.items()
                             if secrets.compare_digest(provided, value) or (
                                 name in candidate.previous_tokens
                                 and secrets.compare_digest(provided, candidate.previous_tokens[name]))), "")
                if not role or (candidate.resume_until and candidate.resume_until <= now()):
                    await error(ws, "unavailable")
                    return
                if role in candidate.sockets:
                    await error(ws, "retry")
                    return
                candidate.previous_tokens[role] = provided
                candidate.tokens[role] = secrets.token_hex(16)
            room = candidate
            room.sockets[role] = ws
            if command == "join":
                await ticket(room, role, ws, "paired")
                host = room.sockets.get("host")
                if host:
                    await send(host, "paired")
            else:
                await ticket(room, role, ws, "reserved")
                if len(room.sockets) == 2:
                    room.syncing = True
                    await notify_pair(room, "sync", ms=pause_msec(room))
                else:
                    await notify_paused(room)
        else:
            await error(ws, "protocol")
            return

        rate_start, rate_count = now(), 0
        while rooms.get(room.code) is room:
            try:
                frame = await asyncio.wait_for(ws.recv(), 1)
            except asyncio.TimeoutError:
                continue
            stamp = now()
            if stamp >= room.expires or (room.resume_until and stamp >= room.resume_until):
                await close_room(room, "timeout")
                break
            if stamp - rate_start >= 1:
                rate_start, rate_count = stamp, 0
            rate_count += 1
            invalid = rate_count > (40 if role == "host" else 20)
            peer = room.sockets.get("guest" if role == "host" else "host")
            if isinstance(frame, str) and len(frame) <= 96 and not invalid:
                if frame == '{"t":"ticket_ack"}':
                    room.previous_tokens.pop(role, None)
                elif frame == '{"t":"leave"}':
                    await close_room(room, "left")
                    break
                elif frame == '{"t":"sync_ack"}' and role == "guest" and room.syncing and peer:
                    room.syncing = False
                    room.resume_until = 0
                    room.extension_used = False
                    await notify_pair(room, "paired")
                elif frame == '{"t":"extend"}':
                    if room.resume_until and len(room.sockets) == 1 and not room.extension_used:
                        room.extension_used = True
                        room.resume_until = min(room.resume_until + EXTENSION_TTL, room.expires)
                        await notify_paused(room)
                elif frame == '{"t":"ping"}':
                    await send(ws, "pong")
                else:
                    invalid = True
            elif isinstance(frame, bytes) and not invalid and 1 <= len(frame) <= (24576 if role == "host" else 192):
                if peer and (not room.resume_until or (room.syncing and role == "host")):
                    try:
                        await asyncio.wait_for(peer.send(frame), 3)
                    except (ConnectionClosed, asyncio.TimeoutError):
                        await detach(room, "guest" if role == "host" else "host", peer)
            else:
                invalid = True
            if invalid:
                await error(ws, "protocol")
                await close_room(room, "protocol")
                break
    except (ConnectionClosed, asyncio.TimeoutError):
        pass
    finally:
        if room is not None:
            await detach(room, role, ws)
        connections.discard(ws)


async def reap_rooms():
    while True:
        await asyncio.sleep(.2)
        stamp = now()
        for room in tuple(rooms.values()):
            if room.expires <= stamp or (room.resume_until and room.resume_until <= stamp):
                await close_room(room, "timeout")


def process_request(connection, request):
    if request.path == "/health":
        return connection.respond(HTTPStatus.OK, "ok\n")
    if request.path != PATH:
        return connection.respond(HTTPStatus.NOT_FOUND, "not found\n")
    if len(connections) >= MAX_CONNECTIONS:
        return connection.respond(HTTPStatus.SERVICE_UNAVAILABLE, "busy\n")
    return None


async def main():
    bind = os.getenv("DUEL_BIND", "127.0.0.1")
    port = int(os.getenv("PORT", "8765"))
    async with serve(relay, bind, port, origins=[None], compression=None,
                     process_request=process_request, max_size=24576,
                     max_queue=8, ping_interval=3, ping_timeout=3, close_timeout=1):
        print(f"Relay ready on {bind}:{port}", flush=True)
        await reap_rooms()


if __name__ == "__main__":
    asyncio.run(main())

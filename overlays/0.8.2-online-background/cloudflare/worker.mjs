import { DurableObject } from "cloudflare:workers";

const MAX_ROOMS = 20;
const MAX_CONNECTIONS = MAX_ROOMS * 2 + 12;
const RESUME_MS = 60_000;
const EXTEND_MS = 60_000;
const WAITING_MS = 600_000;
// Unpaired invitations survive an app switch, but never outlive their original idle TTL.
const LOBBY_RESUME_MS = 120_000;
const MATCH_MS = 3_600_000;
const HANDSHAKE_MS = 5_000;
const HEX = /^[0-9a-f]{32}$/;
const PING = '{"t":"ping"}';
const PONG = '{"t":"pong"}';
const token = () => [...crypto.getRandomValues(new Uint8Array(16))]
  .map(byte => byte.toString(16).padStart(2, "0")).join("");
const isToken = (x) => typeof x === "string" && HEX.test(x);

export default {
  fetch(request, env) {
    const { pathname, search } = new URL(request.url);
    if (request.method !== "GET") return new Response("method\n", {status: 405});
    if (pathname === "/health" && !search) {
      return new Response("ok\n", {headers: {"Cache-Control": "no-store"}});
    }
    if (pathname !== "/duel" || search) return new Response("not found\n", {status: 404});
    if (request.headers.get("Upgrade")?.toLowerCase() !== "websocket") {
      return new Response("websocket required\n", {status: 426});
    }
    return env.RELAY.get(env.RELAY.idFromName("vault-wars-private-pilot-v2")).fetch(request);
  }
};

export class DuelRelay extends DurableObject {
  constructor(ctx, env) {
    super(ctx, env);
    this.ctx.setWebSocketAutoResponse(new WebSocketRequestResponsePair(PING, PONG));
    this.rooms = new Map(Array.from(this.ctx.storage.kv.list({prefix: "room:"}), ([, room]) => [room.code, room]));
    this.rates = new WeakMap();
  }

  alive(room, now = Date.now()) {
    return room && room.expires > now && (!room.deadline || room.deadline > now);
  }

  save(room) {
    this.rooms.set(room.code, room);
    this.ctx.storage.kv.put("room:" + room.code, room);
  }

  send(ws, t, data = {}) {
    try { ws.send(JSON.stringify({t, ...data})); } catch {}
  }

  close(ws, code, reason) {
    try { ws.close(code, reason); } catch {}
  }

  fail(ws, reason) {
    ws.serializeAttachment(null);
    this.send(ws, "error", {reason});
    this.close(ws, 1008, "request rejected");
  }

  end(room, reason) {
    if (!this.rooms.delete(room.code)) return;
    this.ctx.storage.kv.delete("room:" + room.code);
    for (const ws of this.peerList(room.code)) {
      ws.serializeAttachment(null);
      this.send(ws, "ended", {reason});
      this.close(ws, 4001, "room ended");
    }
  }

  started(room) {
    // Rooms already persisted by the previous Worker have no started flag.
    return room.started ?? room.matched;
  }

  lobbyWait(room) {
    const ms = Math.max(0, room.deadline - Date.now());
    for (const ws of this.peerList(room.code)) this.send(ws, "lobby_wait", {ms});
  }

  initialPair(room) {
    const peers = this.peerList(room.code);
    const host = peers.find(p => p.deserializeAttachment().role === "host");
    const guest = peers.find(p => p.deserializeAttachment().role === "guest");
    if (!host || !guest) return false;
    room.started = true;
    room.matched = true;
    room.expires = Date.now() + MATCH_MS;
    room.deadline = 0;
    room.syncing = false;
    room.extended = false;
    this.save(room);
    this.send(guest, "paired", {room: room.code, ticket: room.tickets.guest, ms: 0});
    this.send(host, "paired");
    return true;
  }

  lobbyTicket(ws, room, role) {
    this.send(ws, role === "host" ? "created" : "queued",
      {room: room.code, ticket: room.tickets[role], ms: Math.max(0, room.deadline-Date.now())});
  }

  pauseState(room, t) {
    const sockets = this.peerList(room.code);
    const ms = Math.max(0, room.deadline - Date.now());
    for (const ws of sockets) {
      this.send(ws, t, t === "paused" ? {ms, extend: sockets.length === 1 && !room.extended} : {ms});
    }
  }

  async schedule() {
    // All writes that can reduce the next deadline happen before the first
    // await. An obsolete earlier alarm is safe: alarm() computes it again.
    let next = Infinity;
    for (const ws of this.ctx.getWebSockets("socket")) {
      const a = ws.deserializeAttachment();
      if (a?.until) next = Math.min(next, a.until);
    }
    for (const r of this.rooms.values()) next = Math.min(next, r.expires, r.deadline || Infinity);
    if (next === Infinity) return;
    const pending = await this.ctx.storage.getAlarm();
    if (pending === null || pending > next) await this.ctx.storage.setAlarm(Math.max(Date.now() + 1, next));
  }

  sweepExpired(now = Date.now()) {
    for (const room of this.rooms.values()) if (!this.alive(room, now)) this.end(room, "timeout");
  }

  async fetch() {
    // Don't retain expired rooms if Cloudflare delivers the cleanup alarm late.
    this.sweepExpired();
    if (this.ctx.getWebSockets("socket").length >= MAX_CONNECTIONS) {
      return new Response("busy\n", {status: 503});
    }
    const pair = new WebSocketPair();
    const [client, server] = Object.values(pair);
    // Initial peers have no room tag yet. The 'socket' tag includes pending
    // sessions, ensuring the same capacity bound before and after handshake.
    this.ctx.acceptWebSocket(server, ["socket"]);
    server.serializeAttachment({until: Date.now() + HANDSHAKE_MS});
    await this.schedule();
    return new Response(null, {status: 101, webSocket: client});
  }

  peerList(code) {
    // Cloudflare socket tags are immutable. Scan the capacity-bounded list
    // after the handshake bound a socket to its room in its attachment.
    return this.ctx.getWebSockets("socket").filter(ws => ws.readyState === 1 && ws.deserializeAttachment()?.code === code);
  }

  start(ws, frame, until) {
    let m = null;
    if (Date.now() <= until && typeof frame === "string" && frame.length <= 144) {
      try { m = JSON.parse(frame); } catch {}
    }
    if (!m || m.v !== 2) return this.fail(ws, "protocol");
    if (m.t === "host") {
      if (this.rooms.size >= MAX_ROOMS) return this.fail(ws, "capacity");
      const code = token();
      const host = token();
      const room = {code, expires: Date.now() + WAITING_MS, deadline: 0, matched: false, started: false,
        syncing: false, extended: false, tickets: {host}, previous: {}};
      ws.serializeAttachment({code, role: "host"});
      this.save(room);
      this.send(ws, "created", {room: code, ticket: host, ms: 0});
      return;
    }
    if (!isToken(m.code)) return this.fail(ws, "unavailable");
    const room = this.rooms.get(m.code);
    if (!this.alive(room)) return this.fail(ws, "unavailable");
    const current = this.peerList(room.code);
    if (m.t === "join") {
      if (room.matched) return this.fail(ws, "unavailable");
      const hostPresent = current.some(p => p.deserializeAttachment().role === "host");
      // Older clients cannot display a pre-match reservation. They can still
      // join normally after the host returns, without occupying the guest seat.
      if (!hostPresent && m.lobby !== true) return this.fail(ws, "retry");
      room.matched = true;
      room.started = false;
      room.tickets.guest = token();
      ws.serializeAttachment({code: room.code, role: "guest"});
      if (!hostPresent) {
        if (!room.deadline) room.deadline = Math.min(Date.now() + LOBBY_RESUME_MS, room.expires);
        this.save(room);
        this.lobbyTicket(ws, room, "guest");
      } else {
        this.initialPair(room);
      }
    } else if (m.t === "resume" && isToken(m.ticket)) {
      const role = ["host", "guest"].find(key => this.sameToken(m.ticket, room.tickets[key]) ||
        this.sameToken(m.ticket, room.previous[key]));
      if (!role) return this.fail(ws, "unavailable");
      const started = this.started(room);
      if (started && !room.deadline) return this.fail(ws, "retry");
      const existing = current.find(p => p.deserializeAttachment().role === role);
      if (existing) {
        // A backgrounded mobile socket may remain "open" on Cloudflare. A
        // valid private ticket can replace that socket before the first pair;
        // invalidate its attachment before closing to ignore delayed callbacks.
        if (started || m.lobby !== true) return this.fail(ws, "retry");
        existing.serializeAttachment(null);
        this.close(existing, 4000, "lobby resumed");
      }
      room.started = started;
      room.previous[role] = m.ticket;
      room.tickets[role] = token();
      ws.serializeAttachment({code: room.code, role});
      if (!started) {
        if (!room.matched) {
          room.deadline = 0;
          room.extended = false;
        }
        room.syncing = false;
        this.save(room);
        this.lobbyTicket(ws, room, role);
        if (!this.initialPair(room) && room.deadline) this.lobbyWait(room);
      } else {
        room.syncing = this.peerList(room.code).length === 2;
        this.save(room);
        this.send(ws, "reserved", {room: room.code, ticket: room.tickets[role], ms: Math.max(1, room.deadline-Date.now())});
        this.pauseState(room, room.syncing ? "sync" : "paused");
      }
    } else {
      this.fail(ws, "unavailable");
    }
  }

  sameToken(a, b) {
    if (typeof b !== "string") return false;
    let diff = 0;
    for (let i = 0; i < 32; i++) diff |= a.charCodeAt(i) ^ b.charCodeAt(i);
    return diff === 0;
  }

  async webSocketMessage(ws, message) {
    const a = ws.deserializeAttachment();
    if (!a) return;
    if (a.until) {
      this.start(ws, message, a.until);
      await this.schedule();
      return;
    }
    const room = this.rooms.get(a.code);
    if (!room) return this.close(ws, 4001, "room ended");
    if (!this.alive(room)) return this.end(room, "timeout");
    const now = Date.now();
    let rate = this.rates.get(ws);
    if (!rate || now - rate.from >= 1000) rate = {from: now, count: 0};
    this.rates.set(ws, rate);
    if (++rate.count > (a.role === "host" ? 40 : 20)) return this.end(room, "protocol");
    const peer = this.peerList(room.code).find(p => p !== ws && p.deserializeAttachment().role !== a.role);
    if (message instanceof ArrayBuffer && message.byteLength > 0 &&
        message.byteLength <= (a.role === "host" ? 24576 : 192)) {
      if (this.started(room) && peer && (!room.deadline || (room.syncing && a.role === "host"))) {
        try { peer.send(message); } catch { await this.detached(peer); this.close(peer, 1011, "transport error"); }
      }
      return;
    }
    switch (message) {
      case '{"t":"ticket_ack"}':
        if (room.previous[a.role]) {
          delete room.previous[a.role];
          this.save(room);
        }
        break;
      case '{"t":"leave"}': this.end(room, "left"); break;
      case '{"t":"lobby_suspend"}':
        if (!this.started(room) && a.role === "host") {
          await this.detached(ws);
          this.close(ws, 1000, "lobby suspended");
        }
        break;
      case '{"t":"sync_ack"}':
        if (room.syncing && a.role === "guest" && peer) {
          room.deadline = 0; room.syncing = false; room.extended = false;
          this.save(room);
          this.send(ws, "paired"); this.send(peer, "paired");
        }
        break;
      case '{"t":"extend"}':
        if (this.started(room) && room.deadline && !peer && !room.extended) {
          room.deadline = Math.min(room.deadline + EXTEND_MS, room.expires);
          room.extended = true;
          this.save(room);
          this.pauseState(room, "paused");
          await this.schedule();
        }
        break;
      case '{"t":"deadline_check"}':
        // Unlike the cheap WebSocket heartbeat this reaches the room.
        // Expired rooms were already closed by the authoritative check above.
        if (room.deadline) {
          if (this.started(room)) this.pauseState(room, room.syncing ? "sync" : "paused");
          else this.lobbyWait(room);
        }
        break;
      case PING: this.send(ws, "pong"); break;
      default: this.end(room, "protocol");
    }
  }

  async detached(ws) {
    const a = ws.deserializeAttachment();
    ws.serializeAttachment(null);
    const room = a?.code && this.rooms.get(a.code);
    if (!room) return;
    if (!this.alive(room)) return this.end(room, "timeout");
    // Never let a delayed close for a superseded socket invalidate its seat.
    if (this.peerList(room.code).some(p => p.deserializeAttachment().role === a.role)) return;
    const started = this.started(room);
    if (!room.deadline) room.deadline = Math.min(Date.now() + (started ? RESUME_MS : LOBBY_RESUME_MS), room.expires);
    room.syncing = false;
    this.save(room);
    if (started) this.pauseState(room, "paused");
    else this.lobbyWait(room);
    await this.schedule();
  }

  async webSocketClose(ws) {
    await this.detached(ws);
    this.close(ws, 1000, "closed");
  }

  async webSocketError(ws) {
    await this.detached(ws);
    this.close(ws, 1011, "transport error");
  }

  async alarm() {
    const now = Date.now();
    this.sweepExpired(now);
    for (const ws of this.ctx.getWebSockets("socket")) {
      const a = ws.deserializeAttachment();
      if (a?.until && a.until <= now) this.fail(ws, "protocol");
    }
    await this.schedule();
  }
}

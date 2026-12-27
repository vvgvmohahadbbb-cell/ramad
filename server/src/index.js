// RAMAD online relay: one Worker, one Durable Object per room, one Budget object.
// The server never simulates the game; it relays and enforces limits (docs/ONLINE.md).

const PROTOCOL_VERSION = 1;
const MAX_PLAYERS = 4;
const CODE_ALPHABET = "0123456789ABCDEFGHJKMNPQRSTVWXYZ"; // Crockford base32, no I L O U

function randomCode(len = 6) {
  let out = "";
  const bytes = new Uint8Array(len);
  crypto.getRandomValues(bytes);
  for (let i = 0; i < len; i++) out += CODE_ALPHABET[bytes[i] % CODE_ALPHABET.length];
  return out;
}

function json(obj, status = 200) {
  return new Response(JSON.stringify(obj), {
    status,
    headers: { "content-type": "application/json", "access-control-allow-origin": "*" },
  });
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    if (url.pathname === "/health") {
      return json({ ok: true, version: PROTOCOL_VERSION, service: "ramad-online" });
    }
    if (url.pathname === "/room" && request.method === "POST") {
      const budget = env.BUDGET.get(env.BUDGET.idFromName("daily"));
      const allowed = await (await budget.fetch(new Request("https://budget/allow"))).json();
      if (!allowed.ok) return json({ error: allowed.reason }, 429);
      return json({ code: randomCode() });
    }
    if (url.pathname === "/budget/state") {
      const budget = env.BUDGET.get(env.BUDGET.idFromName("daily"));
      return await budget.fetch(new Request("https://budget/state"));
    }
    if (url.pathname === "/ws") {
      const code = (url.searchParams.get("room") || "").toUpperCase();
      if (code.length !== 6) return json({ error: "bad_room" }, 400);
      const room = env.ROOM.get(env.ROOM.idFromName(code));
      return room.fetch(request);
    }
    return json({ error: "not_found" }, 404);
  },
};

export class Budget {
  constructor(state, env) {
    this.state = state;
    this.env = env;
  }

  async load() {
    const day = new Date().toISOString().slice(0, 10);
    let data = await this.state.storage.get("day:v3");
    if (!data || data.date !== day) {
      data = { date: day, seconds: 0, requests: 0, live: [] };
      await this.state.storage.put("day:v3", data);
    }
    return data;
  }

  async fetch(request) {
    const url = new URL(request.url);
    const id = url.searchParams.get("id") || "";
    if (url.pathname === "/allow") return json(await this.allowRoom());
    if (url.pathname === "/state") {
      const data = await this.load();
      return json({ date: data.date, seconds: data.seconds, requests: data.requests, live: (data.live || []).length });
    }
    if (url.pathname === "/open") return json(await this.markRoom(id, true));
    if (url.pathname === "/close") return json(await this.markRoom(id, false));
    if (url.pathname === "/report") {
      await this.report(Number(url.searchParams.get("seconds") || 0), Number(url.searchParams.get("requests") || 0));
      return json({ ok: true });
    }
    return json({ ok: false, error: "unknown" }, 404);
  }

  async markRoom(id, open) {
    const data = await this.load();
    const rooms = new Map(data.live || []);
    if (open) rooms.set(id, Date.now());
    else rooms.delete(id);
    data.live = [...rooms.entries()];
    await this.state.storage.put("day:v3", data);
    return { ok: true, live: rooms.size };
  }

  async allowRoom() {
    const data = await this.load();
    // Guard well under the account's shared free-tier limits (DECISIONS D-07).
    const MAX_SECONDS = 4 * 3600;
    const MAX_REQUESTS = 50000;
    const MAX_ROOMS = 2;
    const now = Date.now();
    const live = new Map(data.live || []);
    for (const [id, at] of live) {
      // Drop stale leases and any lease that never carried a real room code.
      if (!id || id === "null" || id === "??????" || now - at > 10 * 60 * 1000) live.delete(id);
    }
    data.live = [...live.entries()];
    if (data.seconds >= MAX_SECONDS) return { ok: false, reason: "quota_seconds" };
    if (data.requests >= MAX_REQUESTS) return { ok: false, reason: "quota_requests" };
    if (live.size >= MAX_ROOMS) return { ok: false, reason: "busy" };
    await this.state.storage.put("day:v3", data);
    return { ok: true };
  }

  async report(seconds, requests) {
    const data = await this.load();
    data.seconds += Math.max(0, seconds | 0);
    data.requests += Math.max(0, requests | 0);
    await this.state.storage.put("day:v3", data);
  }
}

export class Room {
  constructor(state, env) {
    this.state = state;
    this.env = env;
    this.code = null;
    this.openedAt = Date.now();
    this.messages = 0;
    this.closed = false;
  }

  peers() {
    return this.state.getWebSockets().map((ws) => {
      const meta = ws.deserializeAttachment() || {};
      return { ws, id: meta.id, name: meta.name, host: !!meta.host };
    });
  }

  broadcast(obj, exceptId = null) {
    const payload = JSON.stringify(obj);
    for (const peer of this.peers()) {
      if (exceptId && peer.id === exceptId) continue;
      try {
        peer.ws.send(payload);
      } catch (_) {
        // a closed socket is handled by webSocketClose
      }
    }
  }

  async fetch(request) {
    if (request.headers.get("Upgrade") !== "websocket") {
      return new Response("expected websocket", { status: 400 });
    }
    const code = new URL(request.url).searchParams.get("room") || this.code || (await this.state.storage.get("code")) || "??????";
    if (this.code == null) {
      this.code = code;
      await this.state.storage.put("code", code);
    }
    const peers = this.peers();
    if (peers.length >= MAX_PLAYERS) {
      const pair = new WebSocketPair();
      pair[1].accept();
      pair[1].send(JSON.stringify({ t: "error", code: "full", msg: "الغرفة ممتلئة" }));
      pair[1].close(1000, "full");
      return new Response(null, { status: 101, webSocket: pair[0] });
    }
    const pair = new WebSocketPair();
    const client = pair[0];
    const server = pair[1];
    server.serializeAttachment({ id: "pending", name: "", host: peers.length === 0 });
    this.state.acceptWebSocket(server);
    server.send(JSON.stringify({ t: "hello", code, v: PROTOCOL_VERSION }));
    return new Response(null, { status: 101, webSocket: client });
  }

  async webSocketMessage(ws, raw) {
    this.messages++;
    let msg;
    try {
      msg = JSON.parse(typeof raw === "string" ? raw : new TextDecoder().decode(raw));
    } catch (_) {
      return;
    }
    const meta = ws.deserializeAttachment() || {};

    if (msg.t === "join") {
      if (msg.v !== PROTOCOL_VERSION) {
        ws.send(JSON.stringify({ t: "error", code: "version", msg: "حدّث اللعبة", need: PROTOCOL_VERSION }));
        ws.close(1008, "version");
        return;
      }
      const peers = this.peers().filter((p) => p.id !== "pending");
      const isHost = peers.length === 0;
      if (peers.length === 0) {
        const budget = this.env.BUDGET.get(this.env.BUDGET.idFromName("daily"));
        await budget.fetch(new Request(`https://budget/open?id=${this.code}`));
      }
      const id = "p" + Math.random().toString(36).slice(2, 8);
      ws.serializeAttachment({ id, name: String(msg.n || "").slice(0, 24), host: isHost });
      ws.send(JSON.stringify({
        t: "welcome",
        id,
        host: isHost,
        code: this.code,
        players: peers.map((p) => ({ id: p.id, n: p.name, host: p.host })).concat([{ id, n: String(msg.n || ""), host: isHost }]),
      }));
      this.broadcast({ t: "joined", id, n: String(msg.n || "") }, id);
      return;
    }

    if (!meta.id || meta.id === "pending") {
      ws.send(JSON.stringify({ t: "error", code: "not_joined", msg: "join first" }));
      return;
    }

    if (msg.t === "ping") {
      ws.send(JSON.stringify({ t: "pong", ts: msg.ts }));
      return;
    }

    // Relay everything else (state, snap, ev) to the other players.
    this.broadcast({ t: "peer", from: meta.id, m: msg }, meta.id);
  }

  async webSocketClose(ws) {
    const meta = ws.deserializeAttachment() || {};
    if (meta.id && meta.id !== "pending") {
      this.broadcast({ t: "left", id: meta.id });
      if (meta.host) this.broadcast({ t: "host_left" });
    }
    await this.settleIfEmpty(ws);
  }

  async webSocketError(ws) {
    await this.webSocketClose(ws);
  }

  async settleIfEmpty(closedSocket = null) {
    const remaining = this.state.getWebSockets().filter((socket) => {
      if (socket === closedSocket) return false;
      const meta = socket.deserializeAttachment() || {};
      return meta.id && meta.id !== "pending";
    }).length;
    if (remaining > 0 || this.closed) return;
    this.closed = true;
    const seconds = Math.max(0, Math.round((Date.now() - this.openedAt) / 1000));
    const code = this.code || (await this.state.storage.get("code")) || "unknown";
    const budget = this.env.BUDGET.get(this.env.BUDGET.idFromName("daily"));
    await budget.fetch(new Request(`https://budget/report?seconds=${seconds}&requests=${Math.ceil(this.messages / 20)}`));
    await budget.fetch(new Request(`https://budget/close?id=${code}`));
    await this.state.storage.put("closed_at", Date.now());
  }
}

// Two-client room test. Run against a local `wrangler dev` server:
//   node test/two-clients.mjs http://127.0.0.1:8787
const BASE = process.argv[2] || "http://127.0.0.1:8787";
const WS_BASE = BASE.replace(/^http/, "ws");

let checks = 0;
let failures = 0;

function ok(condition, what) {
  checks++;
  if (condition) console.log("  ok    " + what);
  else {
    failures++;
    console.error("  FAIL  " + what);
  }
}

function connect(code) {
  return new Promise((resolve, reject) => {
    const ws = new WebSocket(`${WS_BASE}/ws?room=${code}`);
    ws.inbox = [];
    ws.waiters = new Set();
    ws.waitFor = (match, timeoutMs = 4000) =>
      new Promise((res, rej) => {
        const existing = ws.inbox.find(match);
        if (existing) return res(existing);
        const waiter = { match, resolve: res };
        ws.waiters.add(waiter);
        setTimeout(() => {
          if (ws.waiters.delete(waiter)) rej(new Error("timeout waiting for message"));
        }, timeoutMs);
      });
    ws.onmessage = (event) => {
      const msg = JSON.parse(event.data);
      ws.inbox.push(msg);
      for (const waiter of [...ws.waiters]) {
        if (waiter.match(msg)) {
          ws.waiters.delete(waiter);
          waiter.resolve(msg);
        }
      }
    };
    ws.onopen = () => resolve(ws);
    ws.onerror = () => reject(new Error("websocket error"));
  });
}

async function main() {
  const health = await fetch(`${BASE}/health`).then((r) => r.json());
  ok(health.ok === true, "health endpoint responds");
  ok(health.version === 1, "protocol version is 1");

  const created = await fetch(`${BASE}/room`, { method: "POST" }).then((r) => r.json());
  ok(typeof created.code === "string" && created.code.length === 6, `room created (${created.code})`);
  const code = created.code;

  const host = await connect(code);
  host.send(JSON.stringify({ t: "join", v: 1, n: "host" }));
  const hostWelcome = await host.waitFor((m) => m.t === "welcome");
  ok(hostWelcome.host === true, "first player becomes host");
  ok(hostWelcome.code === code, "welcome carries the room code");

  const guest = await connect(code);
  guest.send(JSON.stringify({ t: "join", v: 1, n: "guest" }));
  const guestWelcome = await guest.waitFor((m) => m.t === "welcome");
  ok(guestWelcome.host === false, "second player is not host");
  ok(guestWelcome.players.length === 2, "guest sees two players in the roster");
  const joined = await host.waitFor((m) => m.t === "joined" && m.id === guestWelcome.id);
  ok(!!joined, "host is told a player joined");

  host.send(JSON.stringify({ t: "snap", z: [[1, 2, 3, 0.5, 60, "walker"]], k: [0, 1] }));
  const snap = await guest.waitFor((m) => m.t === "peer" && m.m && m.m.t === "snap");
  ok(snap.from === hostWelcome.id, "snapshot comes from the host id");
  ok(snap.m.z[0][5] === "walker", "snapshot payload arrives intact");

  guest.send(JSON.stringify({ t: "state", p: [1, 0, 2, 0, 0, 100, "pistol", 0] }));
  const state = await host.waitFor((m) => m.t === "peer" && m.m && m.m.t === "state");
  ok(state.from === guestWelcome.id, "guest state reaches the host");

  const pingStart = Date.now();
  guest.send(JSON.stringify({ t: "ping", ts: pingStart }));
  const pong = await guest.waitFor((m) => m.t === "pong");
  ok(pong.ts === pingStart, "ping is echoed as pong");

  const stale = await connect(code);
  stale.send(JSON.stringify({ t: "join", v: 99, n: "old" }));
  const staleErr = await stale.waitFor((m) => m.t === "error");
  ok(staleErr.code === "version", "a client on the wrong protocol version is refused");

  const extra = [];
  for (let i = 0; i < 2; i++) {
    const ws = await connect(code);
    ws.send(JSON.stringify({ t: "join", v: 1, n: "extra" + i }));
    extra.push(ws);
    await new Promise((r) => setTimeout(r, 150));
  }
  const fifth = await connect(code);
  const fifthErr = await fifth.waitFor((m) => m.t === "error", 4000).catch(() => null);
  ok(fifthErr && fifthErr.code === "full", "a fifth player is refused with error/full");

  host.close();
  await new Promise((r) => setTimeout(r, 300));
  const hostLeft = await guest.waitFor((m) => m.t === "host_left", 4000).catch(() => null);
  ok(!!hostLeft, "remaining players are told the host left");

  for (const ws of [guest, stale, fifth, ...extra]) ws.close();
  await new Promise((r) => setTimeout(r, 300));

  console.log("");
  if (failures === 0) {
    console.log(`ROOM TESTS PASSED (${checks} checks)`);
    process.exit(0);
  }
  console.error(`ROOM TESTS FAILED: ${failures} of ${checks}`);
  process.exit(1);
}

main().catch((err) => {
  console.error("test crashed:", err);
  process.exit(1);
});

# Online design (Phase 3)

Host-authoritative co-op over one Cloudflare Worker plus one Durable Object per room. The server is a
relay, never a simulator (DECISIONS D-06), and it must cost almost nothing when idle (D-07).

## Roles

| Party | Responsibility |
| --- | --- |
| Host (a player's phone) | Owns the world: zombie simulation, damage, loot, mission state. Sends snapshots at 10 Hz. |
| Clients | Send their own player state at 8 Hz, interpolate everything else, predict own movement. |
| Room (Durable Object) | Membership, relay, ordering, version gate, quota accounting. No game logic. |
| Budget (Durable Object) | One per account. Counts room-seconds and request-equivalents per UTC day; refuses new rooms past the guard. |

## Protocol (v1)

One JSON object per WebSocket text frame. Short keys; no field names inside arrays where a fixed
order is enough.

Client → server
- `{"t":"join","v":1,"n":"<display name>"}`
- `{"t":"state","p":[x,y,z, yaw, pitch, hp, weapon, anim]}`
- `{"t":"snap","z":[[id,x,y,z,rot,hp,type],...],"k":[kills,wave]}` — host only
- `{"t":"ev","e":"hit|kill|revive|down","d":{...}}` — host or client, relayed verbatim
- `{"t":"ping","ts":<ms>}`

Server → client
- `{"t":"welcome","id":"<peer id>","host":true|false,"players":[{"id","n","host"}],"code":"ABC123"}`
- `{"t":"peer","from":"<peer id>","m":{...original message...}}`
- `{"t":"joined","id","n"}` / `{"t":"left","id"}`
- `{"t":"host_left"}`
- `{"t":"error","code":"version|full|quota|bad_room","msg":"..."}`
- `{"t":"pong","ts":<echo>}`

Rules
- Protocol version is an integer constant in both the client and the server. A client whose `v` differs
  gets `error/version` and the socket closes; the game shows «حدّث اللعبة» with the download link.
- A room holds at most 4 players. A fifth gets `error/full`.
- The first player in a room is the host. If the host disconnects the room announces `host_left`; the
  session ends cleanly for the others with a prompt to host a new room (host promotion is out of scope
  for 1.0, recorded in DECISIONS D-17).
- Rooms are identified by a 6-character code (Crockford base32, no ambiguous characters) and vanish
  when the last player leaves.

## Message budget (why this fits the free plan)

Per hour of 4-player play: 10 Hz host snapshots + 3 × 8 Hz client state ≈ 34 messages/s ≈ 122k
messages ≈ 6,100 request-equivalents (incoming WebSocket messages bill at 20:1; outgoing is free), and
≈ 460 GB-s of duration. The binding limit is duration: about 9 room-hours/day on an account whose
Discord bot already uses ~8,750 of the 13,000 GB-s. The guard stops new rooms at **6 room-hours/day or
50,000 request-equivalents**, and at **2 concurrent rooms**.

## Idle cost

The Room object uses the WebSocket Hibernation API (`state.acceptWebSocket`), keeps no timers and no
per-tick storage writes, and writes only on room open/close. An empty or idle room costs no duration.
No D1 and no KV in this project, so the bot's D1 quota is untouched.

## Testing without deploying

`server/` runs under `wrangler dev --local`, and `server/test/two-clients.mjs` opens two WebSocket
clients into one room and asserts: both get `welcome`, the second sees `joined`, host snapshots reach
the client, client state reaches the host, the roster matches, a version mismatch is rejected, and a
fifth player is refused. That test is the Phase 3 success criterion.

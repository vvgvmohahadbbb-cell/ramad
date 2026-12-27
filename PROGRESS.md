# PROGRESS — read this first in every new session

**Current phase:** 2 — Game core. **Status: automated round verified, waiting on the owner to play 0.2.0 on his phone.**
**Open bug (next session, first thing):** on the guest's screen the teammate avatar is created and
receives state (`_remote_players` size 1, confirmed by a diagnostic print) but is **not visible in the
captured frame**. Suspects, in order: the avatar's node is being placed before `player` has settled,
the capsule/label are being culled, or the scenario teleport fights the lerp. Until a screenshot shows
a blue teammate with a name tag next to a green walker, the "players are distinguishable" requirement
is NOT met.

**Next concrete step:** Phase 3 — the lobby: create a room / join by code from the menu, show the
roster, and wire the «حدّث اللعبة» message for a protocol mismatch. Then reconnect within 30 s,
teammate health and names on the HUD, and a strict two-client assertion that both sides agree on the
zombie set. After that: run the room test in CI and ship 0.3.0 so the owner can actually play with a
friend.

**Phase 3 verified today (two real Godot instances, live relay):** host sees the guest's avatar;
guest sees the host's avatar *and* the host-driven zombies rendered from snapshots
(`tests/test_room.tscn`, 4/4 checks). Screenshot of the guest's screen: `/downloads/ramad-p3-guest.png`
(host avatar on the right, host zombie on the left).

Phase 3 relay is **deployed** at https://ramad-online.donya-block.workers.dev (health, room create,
relay, version gate, full-room refusal, host-left notice all verified live: 15/15 in the Node
two-client test, and the Godot client handshake 4/4 in `tests/test_net.tscn`).

Client side so far: `src/net/net.gd` (autoload `Net`): create a room over HTTPS, join over WSS, typed
signals for welcome/joined/left/host_left/peer_message/error, and a queued join so the message is not
lost while the socket is still connecting. Known server gotcha fixed today: `json()` ignored the HTTP
status, and room leases were taken at creation time, so two test rooms made the guard answer "busy"
for good; leases now open on first join, close when the room empties, and stale/invalid ones are
pruned (storage key `day:v2`).

Phase 3 state so far: `docs/ONLINE.md` (protocol v1, roles, budget math, idle-cost rules),
`server/src/index.js` (Worker + `Room` Durable Object with WebSocket Hibernation + `Budget` guard),
`server/test/two-clients.mjs` (two clients, roster, snapshot relay, version gate, full-room refusal,
host-left notice). `npm test` in `server/` after `npx wrangler dev --local` passes 15/15.

Phase 2 state so far: `src/main.tscn` (sandbox yard), `src/player/player.gd` (movement, look, health,
death), `src/enemies/zombie.gd` (walker that chases and hits), `src/weapons/weapon.gd` (data-driven
hitscan pistol from `data/weapons/pistol.json`), `src/ui/hud.gd` (health, ammo, kills, crosshair, hit
flash, game over), `src/ui/touch_controls.gd` (joystick, look drag, fire/reload/jump/sprint buttons),
`src/world/test_map.gd` (walled yard, spawn ring), `src/autoload/game.gd` (run stats + settings).
Screenshot tooling: `tests/screenshot_runner.tscn` with scenarios `zombie`, `shoot`, `death`.

Current APK (latest): https://github.com/vvgvmohahadbbb-cell/ramad/releases/download/v0.1.2/ramad-0.1.2.apk
Version flow: edit `VERSION` only; CI writes it into project.godot + the export preset and fails if the
packaged version, the manifest versionName and `VERSION` disagree (DECISIONS D-16).

Done so far in Phase 1: Godot 4.8 project (`project.godot`, Compatibility renderer), boot screen
(`src/ui/boot.tscn`) with the bundled Arabic font, headless test runner (12 checks, all green
locally), Android export preset, release keystore generated (secrets: `KEYSTORE_B64`,
`KEYSTORE_PASSWORD`, `KEYSTORE_ALIAS`), local release APK exported and verified (51.7 MB, signed,
package `com.vvgvmohahadbbb.ramad`, minSdk 24, targetSdk 36), CI workflow with a test job and an
APK+release job.

## Phase status

| Phase | Status |
| --- | --- |
| 0 Research and planning | done — docs/GDD.md, docs/PLAN.md, docs/DECISIONS.md |
| 1 Build pipeline | done — CI green, signed APKs published (v0.1.0, v0.1.1, v0.1.2) |
| 2 Game core | done — automated round test green (14 checks); owner's phone round pending |
| 3 Online | in progress — relay live; two-instance room test green (avatars + shared zombies); lobby and reconnect pending |
| 4 Combat | not started |
| 5 Maps and missions | not started |
| 6 Progression | not started |
| 7 Signature features and polish | not started |
| 8 Release 1.0 | not started |

## Known bugs
None known. The only build in the wild is the boot screen (v0.1.2).

## Verified build facts (do not re-derive)
- Release APK v0.1.2: 51,622,960 bytes (v0.1.0 was 51,684,013), signed, package `com.vvgvmohahadbbb.ramad`, versionCode 1,
  versionName 0.1.0, minSdk 24, targetSdk 36, arm64-v8a + armeabi-v7a, label `RAMAD`.
- CI: `.github/workflows/ci.yml` — job 1 headless tests, job 2 signed APK + GitHub Release.
- Signing keystore: repo secrets `KEYSTORE_B64` / `KEYSTORE_PASSWORD` / `KEYSTORE_ALIAS` (= ramad).
  Backup: Google Drive file `ramad-release.keystore` in the owner's own Drive, password in the vault
  entry "RAMAD keystore". Never regenerate this key — updates would stop installing over it.
- Local sandbox tools for future sessions: Godot 4.8 binary at `/tmp/dl/Godot_v4.8-stable_linux.x86_64`
  (re-download if gone), export templates in `~/.local/share/godot/export_templates/4.8.stable`,
  JDK 17 at `~/.local/share/godot/java-sdk-17`, Android SDK at `~/.local/share/godot/android-sdk`.
  Screenshot: `xvfb-run -a <godot> --path . --rendering-driver opengl3 --script res://tests/screenshot.gd -- <scene> <out.png>`

## Environment facts (so a new session does not rediscover them)
- Godot latest stable: 4.8-stable (2026-12-10). `barichello/godot-ci:4.8` image exists.
- GitHub: account `vvgvmohahadbbb-cell`, token available through the vault, full `repo` + `workflow`
  scopes. The GitHub tool integration alone is read-only — repo creation and pushes use the REST API
  with that token.
- Cloudflare free-plan numbers and the quota design: DECISIONS.md D-07. No D1. Hibernation only.
- Owner's phone: 720×1600, PowerVR Rogue GE8320, 3 GB RAM, no computer.

# PROGRESS — read this first in every new session

**Current phase:** 2 — Game core. **Status: automated round verified, waiting on the owner to play 0.2.0 on his phone.**
**Next concrete step:** Phase 3 — Godot client netcode: room create/join over the deployed Worker,
host snapshots at 10 Hz, remote player avatars with interpolation, teammate health names, reconnect
within 30 s, and the in-game "update the game" message on a protocol mismatch. Then a two-client test
driven from two headless Godot instances against the live relay.

Phase 3 relay is **deployed** at https://ramad-online.donya-block.workers.dev (health, room create,
relay and the version gate all verified live, 15/15 checks).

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
| 3 Online | in progress — relay deployed and verified live (15/15); Godot client netcode pending |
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

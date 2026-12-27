# PROGRESS — read this first in every new session

**Current phase:** 2 — Game core. **Status: in progress (code runs, not yet a playable round on the phone).**
**Next concrete step (Phase 2, in order):** (1) automated gameplay test (zombie chases, pistol
damages and kills it, reload refills the mag, player dies at 0 HP, scene restarts); (2) shrink/tune the
weapon view model for narrow screens; (3) bump to 0.2.0, push (no `[skip ci]`), verify the CI version
check and the release; (4) send the owner 4–5 fresh in-game screenshots and ask him to play one round.

Done since the WIP commit: weapon view model with bob + recoil, muzzle flash, health bar fill with
green→yellow→red ramp and captions (الذخيرة / القتلى), centred game-over panel with a real button that
hides HUD and touch controls, warm directional light with distinct ground/wall/sky colours, and a
primitive humanoid zombie (head tilted forward, torso, outstretched arms, legs) with a limp walk cycle
built from boxes in `src/enemies/zombie.gd::_build_body()`. The weapon view model sits low-centre at
45% scale so it clears the touch buttons.

Weapon placement rule (from the owner's feedback): about a quarter of the gun visible in the
bottom-right, big enough to read as "gun in hand", never touching the fire/reload/jump/sprint buttons.
Current values: `_view_model.position = Vector3(0.27, -0.29, -0.52)`, `scale 0.6`,
`rotation (-4, -16, -6)`. Tune only together with a screenshot check.

Known rough edges: the zombie reads dark from a distance (cloth/skin contrast still to tune), and the
eight enemy silhouettes (tall, wide, crawler, armoured...) belong to Phase 4.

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
| 2 Game core | in progress — code runs headless and renders; no gameplay test yet |
| 3 Online | not started |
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

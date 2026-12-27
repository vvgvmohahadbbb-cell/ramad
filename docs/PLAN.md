# RAMAD — Build Plan

Rules of the plan: one phase at a time, no moving on until the phase's success criterion is verified.
No waiting for owner approval between phases. The repo is the memory; PROGRESS.md is read first in
every new session.

## Repository layout (target)

```
ramad/
  project.godot
  export_presets.cfg            # no secrets inside
  src/
    autoload/                   # Game, Net, Save, Audio, Settings singletons
    player/  weapons/  enemies/  world/  ui/  net/  data/
  data/                         # weapons, enemies, maps, mods, i18n (CSV), crates
  assets/                       # CC0 models, textures, audio (CREDITS.md lists every file)
  tests/                        # headless GDScript test scenes + runner
  server/                       # Cloudflare Worker + Durable Object (JS)
  .github/workflows/            # test.yml, build-apk.yml
  docs/                         # GDD, PLAN, DECISIONS, PHASE_REPORTS
  PROGRESS.md  CHANGELOG.md  CREDITS.md  README.md
```

## Toolchain

- **Godot 4.8-stable** (released 2026-12-10), GDScript, Compatibility renderer.
  Fallback if 4.8 export misbehaves in CI: 4.7.2-stable. Decision recorded in DECISIONS D-02.
- **CI:** GitHub Actions on `ubuntu-latest`. Job 1 runs headless tests. Job 2 exports a signed APK
  (JDK 17, Android SDK command-line tools, Godot 4.8 export templates, debug+release keystore from
  secrets) and attaches it to a GitHub Release. Public repo, so anyone can download without an
  account.
- **Signing:** one release keystore generated once, base64 in `KEYSTORE_B64` + `KEYSTORE_PASSWORD`
  repo secrets, a backup delivered to the owner (Phase 1). Same key forever, so updates install over
  older versions.
- **Online:** Cloudflare Worker `ramad-online` + Durable Object `Room` (SQLite backend, WebSocket
  Hibernation). Deployed with wrangler using the owner's Cloudflare API token from the vault.
- **Testing:** headless Godot (`godot --headless --script tests/run_tests.gd`) for logic, damage,
  wave, save, adaptation and blackout tests; two-client room test against a local `wrangler dev`
  server for netcode. Screenshots: a `tests/screenshot.gd` scene renders the game under `xvfb-run`
  with the OpenGL3 driver and saves PNGs for visual inspection.

---

## Phase 0 — Research and planning  ← current

Tasks: research the reference game's loop and its players' complaints; research mobile-FPS control
practice; confirm the Cloudflare free-tier numbers against the live docs; choose the engine and CI
shape; pick three names; write GDD.md, PLAN.md, DECISIONS.md.

**Success criterion: GDD.md and PLAN.md exist in the repository.** (Both written and pushed.)

## Phase 1 — Build pipeline

Tasks: create the Godot project with a boot scene and a "RAMAD" splash; export presets for Android
(arm64 + armeabi-v7a, min SDK 24, target SDK 34); GitHub Actions: test job + APK job; release keystore
generated and stored in secrets; GitHub Release with the APK attached; APK installed and launched on
the owner's phone.

**Success criterion: a public download link whose APK installs and opens on the owner's phone.**

Verification: CI run green, release asset present, APK parsed locally (`aapt`-equivalent check via
zip listing + manifest dump in CI), and the owner's install report. Screenshot of the boot screen
from CI.

## Phase 2 — Game core

Tasks: touch controls (joystick, look, fire, reload, switch, sprint, jump); first-person camera;
player health/damage/death/respawn; one pistol; one walker zombie type with simple pathing; a test
map; HUD (health, ammo, crosshair); pause and settings skeleton; headless smoke test that boots the
game, spawns a zombie, kills the player, restarts.

**Success criterion: a full round from spawn to death to restart, played on the phone.**

## Phase 3 — Online

Tasks: Worker + DO room server with hibernation; 6-char room codes, quick play, lobby; host-authoritative
snapshot relay at 10 Hz; remote player rendering and animation; shared zombies; teammate revive;
disconnect and reconnect within 30 s; host-leaves handling; protocol version gate with a clear
message; daily quota guard; two-client automated test asserting both clients see the same zombie
positions and the same kill events.

**Success criterion: an automated two-client test in one room where what both clients see matches.**

## Phase 4 — Combat

Tasks: all 9 weapons with data-driven stats; 4 equipment items; 8 enemy types; wave director; elites
with random traits; damage types and resistances; hit markers, damage numbers, kill feedback; all of
it working online (server-relayed damage events, host authority).

**Success criterion: automated damage, wave and sync tests pass.**

## Phase 5 — Maps and missions

Tasks: 3 maps with art and lighting; 4 mission types; 3 bosses with 2 phases; elite placement; map
selection and difficulty tiers; extraction.

**Success criterion: an automated test proving every mission type can be completed on every map.**

## Phase 6 — Progression

Tasks: classes and skill trees; XP/levels; credits and shop; crates and rarity; weapon/armour mods
and installation; save/load with schema migration; inventory UI.

**Success criterion: save survives app close and an app update (migration test with an old save file).**

## Phase 7 — Signature features and polish

Tasks: adaptive enemy system end-to-end; blackout and flashlight with battery; flares; light-fearing
enemies; audio pass (weapons, enemies, stingers, blackout drone); first-run tutorial; settings
(language, gore, sensitivity, buttons, render scale, FPS, copy error log).

**Success criterion: both signature features verified solo and online.**

## Phase 8 — Release 1.0

Tasks: performance pass against §14 on the real phone (owner reports FPS); bug fixing from owner
reports; icon and store-style screenshots; final signed APK; FINAL_REPORT.md.

**Success criterion: all tests green, no known crash-level bugs.**

---

## After every phase (from Phase 1)

1. Run the automated tests and a boot test.
2. Capture screenshots through a virtual display and inspect them myself.
3. Fix what failed, re-run.
4. Update PROGRESS.md and CHANGELOG.md, bump the version, publish the APK.
5. Send the owner a short Arabic report: what was done, what to try on his phone, what was not tested.

## Continuity rules

- PROGRESS.md always states: current phase, next concrete step, known bugs, last green CI run.
- Every decision that changes design or tech is appended to DECISIONS.md with its reason.
- Nothing is claimed to work unless it was run and its output seen.

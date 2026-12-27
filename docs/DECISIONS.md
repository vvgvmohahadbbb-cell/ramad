# Decisions log

Newest last. Each entry: what was decided, why, and what it rules out.

## D-01 — Name is RAMAD (رَماد) — chosen by the owner
2026-12-27. Three candidates were drafted (RAMAD, SIRAJ, HISN, GDD §17). **The owner picked RAMAD**
(main relayed his choice the same morning: «صاحب اللعبة اختار الاسم: رَماد (RAMAD). ثبّته نهائياً»).
So the game name, the Android package id `com.vvgvmohahadbbb.ramad`, the repo name and the boot
screen all use RAMAD, and it is final. Rules out renaming later; the only strings that would move are
the ones already using it.

## D-02 — Godot 4.8-stable with GDScript, Compatibility renderer
2026-12-27. 4.8-stable was released 2026-12-10 (verified on the Godot releases API) and the
`barichello/godot-ci:4.8` image exists, so CI has a matching toolchain. GDScript because the brief
asks for a text-based project that can be built and tested from a command line. Compatibility
(GLES3) because the target GPU is a PowerVR Rogue GE8320, where Forward+ is not viable.
Fallback: 4.7.2-stable if 4.8's Android export proves broken in CI. Rules out C# (heavier build,
no need).

## D-03 — APK built in GitHub Actions, never locally
2026-12-27. Local Android export needs JDK 17 + Android SDK/NDK; the local sandbox has JDK 11 and no
SDK, and the owner has no computer, so the only reproducible build path is CI. Locally I run headless
Godot for logic tests and screenshots. Rules out "build the APK on my machine and attach it".

## D-04 — Public repository, APK as a GitHub Release asset
2026-12-27. The brief wants friends to download without an account, and the owner's earlier private
repos made release links 404 for his friends. Public repo, release assets attached by CI. Rules out
private repo + Drive-only distribution (Drive is nearly full and older links die).

## D-05 — Fixed release keystore from day one
2026-12-27. Android refuses to install an update signed with a different key, and the owner will
update often. One keystore, generated once in Phase 1, stored base64 in repo secrets, with a backup
copy handed to the owner. Rules out per-build debug keys.

## D-06 — Host-authoritative netcode, relay-only server
2026-12-27. The brief puts the zombie simulation on a player's device and the server as a relay.
That keeps the Durable Object's CPU per message tiny (free plan: 10 ms CPU per invocation) and avoids
simulating 40 zombies in a Worker. Clients interpolate; the host is the truth. Rules out
server-authoritative physics, which the free plan cannot afford.

## D-07 — Online stays inside the shared Cloudflare free quota (hibernation only, no D1)
2026-12-27. Verified against the live Cloudflare docs:
- Workers Free: 100,000 requests/day, 10 ms CPU per invocation.
- Durable Objects Free: 100,000 requests/day; **incoming WebSocket messages are billed at a 20:1
  ratio** (100 incoming messages = 5 requests); **outgoing WebSocket messages are free**;
  **duration 13,000 GB-s/day**; free plan allows SQLite-backed objects only; if the account's daily
  rows-read/rows-written limit is hit, objects cannot even start until 00:00 UTC.
- D1 Free: 5M rows read / 100k rows written per day.

Main reported the same account's real state: D1 reads already exhausted this week, and the Discord
bot already at ~19 hours/day of DO duration (~8,750 of the 13,000 GB-s). So **duration is the scarce
resource**, not messages.

Design consequences, all mandatory:
1. **WebSocket Hibernation API only.** The room object sleeps whenever no player is sending; no
   alarms, no polling loops, no per-tick storage writes. An empty or idle room must cost ~0.
2. **No D1, no KV polling.** Room state lives in the object's SQLite storage, written at room start
   and room end only. Nothing in this project touches the D1 quota the bot depends on.
3. **Budget math per hour of 4-player play:** inbound ≈ 34 msg/s (host snapshot 10 Hz + 3 clients at
   8 Hz) ≈ 122k messages/hour ≈ **6,100 request-equivalents**; outgoing free; duration 0.128 GB ×
   3,600 s ≈ **460 GB-s**. So the binding limit is roughly **9 room-hours/day** at most, and we
   guard far below it.
4. **Daily guard + concurrency cap:** a single Budget object tracks room-seconds and request
   equivalents per UTC day and refuses new rooms at **6 room-hours/day or 50,000 request-equivalents**,
   whichever comes first, with a clear Arabic message. Max **2 concurrent rooms**.
5. **Solo play is offline by default.** A solo online room costs the same duration as a 4-player one,
   so the game never opens a room for one player unless he explicitly hosts.
Rules out: server-side simulation, D1-backed accounts, matchmaking polling, and any always-on object.

## D-08 — No real-money systems, no ads, no timers
2026-12-27. The brief forbids real-money purchases, and the reference game's review complaints are
mostly about monetisation and grind. Crates are earned, mods are removable, the shop is deterministic.

## D-09 — Data-driven content (weapons, enemies, waves in `data/`)
2026-12-27. Balance passes should not touch code, and automated tests can drive content directly.
Rules out hard-coded stat tables in scripts.

## D-10 — Local save only in 1.0, schema-versioned
2026-12-27. Cloud saves would need accounts and storage quota the free plan does not have to spare.
The save file carries a `schema_version` and a migration function so updates never wipe progress.

## D-11 — Assets strictly CC0
2026-12-27. Quaternius (Zombie Apocalypse Kit, 50+ Low-Poly Guns) and Kenney packs are CC0 and
low-poly enough for the target GPU. Every file is listed in CREDITS.md with licence and URL. Rules
out rip-of-any-game assets, including "reference only" downloads.

## D-12 — CI export details that are not obvious (measured, not guessed)
2026-12-27. Verified by running a real export in the build sandbox before writing the workflow:
- Godot 4.8's Android exporter **refuses to export** unless it can find a Java SDK, the Android SDK
  package `platform-tools`, and **`build-tools/36.1.0`** specifically (35.0.0 is not enough), plus a
  debug keystore configured either in the editor settings or in the preset. So CI installs JDK 17,
  `platform-tools`, `build-tools;36.1.0`, `platforms;android-36`, and fills both debug and release
  keystore fields in the preset from secrets.
- Godot reads the SDK paths from `~/.config/godot/editor_settings-4.8.tres`
  (`export/android/java_sdk_path`, `export/android/android_sdk_path`), so the workflow runs the editor
  once to generate that file and then rewrites those two keys with the CI paths.
- Export uses the **prebuilt Android templates** (`gradle_build/use_gradle_build=false`), so no Gradle
  build runs in CI. Trade-off: no Android plugins, which nothing in the design needs (no native
  WebRTC, no ads, no billing). If a plugin ever becomes necessary, this decision has to be revisited.
- The templates download is 1.35 GB, so the workflow caches both the Godot binary and the extracted
  templates under one cache key.
- Verified locally: APK 51.7 MB, signed with the release key, package `com.vvgvmohahadbbb.ramad`,
  versionCode 1, versionName 0.1.0, minSdk 24, targetSdk 36, both `arm64-v8a` and `armeabi-v7a`.

## D-13 — Arabic font: Noto Naskh Arabic, and how Arabic rendering is verified
2026-12-27. Godot's default theme font has no Arabic glyphs, so Arabic labels render as boxes. The
first build bundled Noto Kufi Arabic. Its letterforms made «رَماد» look possibly reversed: in Kufi,
ر is a vertical stem with a bowl and د is a wedge, so the word reads strangely to anyone expecting
normal forms. Switched to **Noto Naskh Arabic** (SIL OFL), which is also Android's own Arabic style.
Verification method, kept for future font changes:
1. Render the same string with an independent shaper — Pillow + libraqm (HarfBuzz), which is what
   browsers use — from the same font file, and compare the two images side by side and by pixel diff.
2. Assert the codepoint sequence of the string in a test (reh, fatha, meem, alef, dal).
3. Assert the active text server is the shaping one ("ICU / HarfBuzz / Graphite"), because the
   Fallback server would silently render Arabic reversed and disconnected.
4. Render the reversed string as a contrast image: if the game ever matched *that*, it would be
   broken. It does not.
Phase 2 turns the per-label font override into a project theme.

## D-14 — Signing key backup lives with the owner, never only in CI
2026-12-27. The release keystore is in the repo secrets (`KEYSTORE_B64`), but if the repo or the
secrets are ever lost, every future update breaks for anyone who installed the game. So the keystore
file is also uploaded to the owner's own Google Drive (private, not shared) and its password is in a
vault login entry named "RAMAD keystore". The key is never regenerated; a new key would force every
player to uninstall and reinstall.

## D-15 — Two CI traps worth remembering
2026-12-27. Both cost a red run before they were found:
- `android-actions/setup-android@v3` fails on current runners (`sdkmanager tools` no longer exists).
  The workflow now uses the runner's preinstalled SDK at `$ANDROID_HOME` and calls its own
  `sdkmanager` directly.
- Godot's export-template directory is `4.8.stable` (dot), while the release tag is `4.8-stable`
  (dash). Using the tag verbatim puts the templates in a directory Godot never reads, and the export
  fails with "No export template found".

## D-16 — One source of truth for the version number
2026-12-27. The first 0.1.1 screenshot showed `v0.1.0` because the screen read
`application/config/version` from `project.godot`, which was maintained by hand, while the release
number came from `VERSION`. A wrong number on the first screen costs more trust than a crash, so:
`VERSION` is the only file anyone edits; the workflow writes it into `project.godot` and into the
export preset (`version/name`, `version/code`) before exporting, and then **fails the build** unless
the packaged `assets/project.binary`, the manifest `versionName` and `VERSION` all match. A unit test
also asserts project setting == `VERSION` file.

## D-17 — Host promotion is out of scope for 1.0
2026-12-27. When the host disconnects, the room tells everyone `host_left` and the session ends with a
prompt to start a new room. Promoting another player mid-mission means transferring the whole zombie
simulation state and re-basing every client's world, which is a large feature with its own bugs; the
co-op session is short (8–15 minutes) and re-hosting is cheap. Revisit only if the owner reports it as
a real annoyance.

## D-18 — The relay is deployed on the account that also runs the Discord bot
2026-12-27. Deployed: `https://ramad-online.donya-block.workers.dev` (Worker `ramad-online`, Durable
Object classes `Room` and `Budget`; no D1, no KV, no other resource touched). The owner's Cloudflare
API token in the vault belongs to that account, which is also the one whose Discord bot already uses
~8,750 of the 13,000 GB-s/day of Durable Object duration. Because of that the daily guard was lowered
from 6 to **4 room-hours** (≈1,840 GB-s) and stays at 50,000 request-equivalents and 2 live rooms, so
the worst case leaves the bot its current headroom. Verified end to end: the two-client test passes
15/15 against the live Worker, not only against `wrangler dev`.

## D-19 — Zombie state travels as snapshots, never as simulation commands
2026-12-27. Clients receive `snap` messages (id, position, rotation, hp, type) and interpolate. They
never run zombie AI, never resolve damage and never spawn zombies on their own; the host owns all of
it. This keeps client CPU free for rendering (the target phone is weak) and keeps one authoritative
truth, at the cost of a client that looks wrong for ~100 ms when a packet is late.


## D-24 — Enemy archetypes are built from primitives, not models (Phase 4)
Eight archetypes share one builder (`src/enemies/zombie_types.gd`). The silhouette is what the player
reads at 10 m, so the types differ in height, width, posture and limb count before colour is considered:
crawler flat to the ground, brute twice as wide, screamer with a long neck and raised arms, bloater a
barrel with stubby legs. The host builds the body for the simulation and the guest builds the same body
from the snapshot's archetype id, so both devices show the same enemy. Numbers live in the same table as
the parts, which keeps balance changes to one file.


## D-25 — Waves are paced by a director, not a spawn timer (Phase 4)
`src/world/wave_director.gd` owns the difficulty curve: `count_for(wave)`, `concurrent_for(wave)` capped
at 8 so a 3 GB phone is never buried, a 6 s breather between waves, and `mix_for(wave)` which unlocks the
heavier archetypes wave by wave. The director never creates a node; it returns an archetype id and main
spawns it. That keeps the curve testable headless and keeps the same code in charge of a solo run and a
host's authoritative match.

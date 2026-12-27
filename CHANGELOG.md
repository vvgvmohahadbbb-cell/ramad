# Changelog

## [0.6.0] — 2026-12-27
- Wave director (`src/world/wave_director.gd`): waves of 4, 6, 8 … walkers, at most 8 alive at once,
  a 6 s breather between waves, a 3 s breather before the first. The archetype mix opens with walkers
  and runners and unlocks crawlers, screamers, spitters, soldiers, brutes and bloaters wave by wave.
  The HUD shows the wave number.
- Archetype silhouettes pushed further apart and the palette cut to two skin and two cloth tones, so the
  types are told apart by SHAPE and not by colour: the brute is nearly twice a walker's width, the
  runner and screamer are clearly taller, the bloater is wider than tall.
- The crawler was rebuilt: it now reads as a man on his belly — flat torso, chest propped up on both
  arms, head raised and forward, legs dragging — instead of a small brown box.
- Tests: 29/29 headless (archetype silhouettes + wave curve), 14/14 gameplay.
- Still open in Phase 4: the nine weapons, four equipment items, elite traits, damage types and
  resistances, hit markers and damage numbers.

## [0.5.0] — 2026-12-27
- Phase 4, first slice: the eight enemy archetypes, each with its own silhouette, speed, health and
  damage — زاحف (baseline), عدّاء (tall thin runner, arms trailing), ضخم (wide brute with sunk head),
  زاحف أرضي (flat crawler), صارخ (long neck, jaw open, arms up), منتفخ (barrel belly, stubby legs),
  باصق (hunchback, one long arm), جندي (upright, helmet and shoulder pads).
- The spawn mix is weighted and the heavy types only become common after a few kills, so a fresh run
  does not open with a bloater.
- Online: the host's snapshot now carries the archetype, and a guest builds the same body, so both
  devices show the same silhouette.
- Tests: 22/22 headless (including "every archetype has a distinct height x width"), 14/14 gameplay,
  4/4 live relay.
- Still open in Phase 4: the nine weapons, four equipment items, the wave director, elite traits,
  damage types and resistances, hit markers and damage numbers.

## [0.4.1] — 2026-12-27
- Mid-match reconnect for guests: when the relay drops, the client keeps playing and retries the same
  room every 4 s for 30 s, then rebuilds the teammate list from the server's player list and says
  «رجعت للغرفة». If nothing comes back, the match restarts as a clean solo run instead of leaving the
  player in a world nobody simulates. A host that drops keeps its own match and is told so.
- Verified: headless 17/17, gameplay 14/14, two live instances in one room 4/4. The drop itself was
  not reproduced in a test yet.

## [0.4.0] — 2026-12-27
- Lobby redesigned on one colour system: the three buttons share a single dark slate style, the room
  code field reads as a field (darker fill, 2 px border, «أدخل الكود» placeholder that clears on
  typing), and the flat black background is now a grey-to-black smoke gradient with a faint warm glow
  behind the wordmark. The build version sits small at the bottom of the screen.
- Guest reconnect: a dropped client retries its room every 4 s inside a 30 s window before it gives up,
  and the in-game HUD says so when the connection ends mid-match.
- Protocol mismatch now shows «نسختك قديمة — حدّث اللعبة» plus the releases URL instead of a bare error.
- Verified: headless suite 17/17, live relay 4/4, screenshots at 720x1600 portrait.

## [0.3.0] — 2026-12-27
- Phase 3 online co-op, first playable version: a lobby to play solo, host a room, or join by code;
  teammates and host-driven zombies rendered on every device; players spawn apart; a teammate carries
  a name + health tag and a cyan marker so he can never be mistaken for a walker.
- Relay live at https://ramad-online.donya-block.workers.dev with a daily guard (4 room-hours, 50k
  request-equivalents, 2 live rooms) so the owner's Discord bot keeps its Cloudflare quota.
- Verified with two real Godot instances in one room on the live relay (4/4 checks) and a live
  screenshot of the guest's screen.
- Not yet in this build: reconnect within 30 s, the «حدّث اللعبة» message on a protocol mismatch, and
  a strict assertion that both clients agree on the exact zombie set.

## [0.3.0-dev] — 2026-12-27
- Phase 3 server: Cloudflare Worker `ramad-online` with a `Room` Durable Object (WebSocket Hibernation,
  relay only, 4-player cap, protocol version gate, host-left notice) and a `Budget` Durable Object that
  refuses new rooms past 6 room-hours or 50,000 request-equivalents a day, with at most 2 live rooms.
- Two-client automated test (15 checks) passing against a local `wrangler dev` and against the live
  deployment.
- Relay deployed: https://ramad-online.donya-block.workers.dev
- Godot side: `Net` autoload (create room over HTTPS, join over WSS, typed signals, queued join) and
  `tests/test_net.tscn`, which completes a real handshake against the live relay (4 checks).
- Client netplay wired into the game: each player broadcasts its own state at 8 Hz, the host sends
  zombie snapshots at 10 Hz, clients render remote avatars and ghost zombies with interpolation.
- Two real Godot instances in one room (live relay): host sees the guest's avatar, guest sees the
  host's avatar and the host's zombies. `tests/test_room.tscn`, 4/4 checks.
- Fixed a real gameplay bug the owner's screenshot review exposed: **clients were running their own
  zombie simulation** (main spawned walkers on every device), so a guest saw local zombies as well as
  the host's. Clients now never spawn zombies (D-19); they only render the host's snapshots.
- Teammate avatars are now deliberately unlike walkers (upright blue body, skin head, cyan marker,
  name + health tag) and hold their spawn until the first state arrives instead of sliding to the
  world origin. Ghost zombies now use the same humanoid silhouette as the host's walkers.
- Lobby scene (`src/ui/lobby.tscn`): play solo, host a room, or join by 6-character code.
- Fixed: online players spawned on the same spot, so a teammate's avatar sat inside your own camera and
  was invisible. Guests now spawn offset, and a teammate's name + health tag reads from across the map.
- Fixed three relay bugs found by testing: the JSON helper ignored HTTP statuses; room leases were
  taken at creation instead of on first join; and a woken (hibernated) room object forgot its room
  code, so it could never release its lease — that one left the guard answering "busy" until the
  lease expired. The code is now persisted in the object's storage, and `/budget/state` exposes the
  counters.

## [0.2.0] — 2026-12-27
- Phase 2, the game core: first-person player with touch controls (joystick, look drag, fire, reload,
  jump, sprint), a data-driven hitscan pistol, a walker that chases and hits, health/death/restart,
  a walled test yard, and an Arabic HUD (health with a colour ramp, ammo, kills, crosshair, hit flash,
  centred game-over panel).
- Visible weapon in hand with bob and recoil, muzzle flash, and a primitive humanoid walker with a
  limp walk cycle instead of a capsule.
- New automated gameplay test (14 checks): a walker spawns, closes distance, damages the player, dies
  to pistol fire, the kill counter rises, reload refills the magazine, the player dies at 0 HP, the
  game-over panel hides the HUD, and a restart comes up healthy with a reset counter.
- Fixed a real bug the test caught: the camera was never named, so the weapon's raycast could not find
  it and **no shot could ever hit anything**.

## [0.1.2] — 2026-12-27
- The version shown on screen is now derived from the `VERSION` file at build time (the workflow
  writes it into `project.godot` before export), so the screen, the manifest `versionName` and the
  release tag cannot drift apart.
- CI now fails the build if the version inside the packaged `project.binary`, the manifest
  `versionName`, and the `VERSION` file disagree.
- New test: the project's version setting must equal the `VERSION` file.

## [0.1.1] — 2026-12-27
- Switched the bundled Arabic font from Noto Kufi Arabic to Noto Naskh Arabic: in Kufi, ر is a
  vertical stem and د a wedge, so «رَماد» can read as if it were reversed. Naskh is Android's own
  Arabic style and reads unambiguously.
- New tests: the active text server must do bidi + shaping (HarfBuzz/ICU), the title's codepoint
  sequence is asserted, and both ر and د must exist in the bundled font.

## [0.1.0] — 2026-12-27
- Phase 1: Godot 4.8 project, boot screen with Arabic font, headless test suite (12 checks),
  Android export preset, signed APK build in GitHub Actions with a release per version.

## [0.0.0] — 2026-12-27
- Phase 0 complete: game design document, build plan, decisions log, credits, progress tracker.
- No playable build yet. First APK arrives with Phase 1.

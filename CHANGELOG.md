# Changelog

## [0.3.0-dev] — 2026-12-27
- Phase 3 server: Cloudflare Worker `ramad-online` with a `Room` Durable Object (WebSocket Hibernation,
  relay only, 4-player cap, protocol version gate, host-left notice) and a `Budget` Durable Object that
  refuses new rooms past 6 room-hours or 50,000 request-equivalents a day, with at most 2 live rooms.
- Two-client automated test (15 checks) passing against a local `wrangler dev`.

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

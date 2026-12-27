# Phase 0 report — research and planning

Date: 2026-12-27. Success criterion: GDD.md and PLAN.md in the repository. Met.

## What was done
- Researched the reference game's loop and its players' complaints, and mobile-FPS control practice
  (sources in CREDITS.md).
- Verified the live Cloudflare free-tier numbers (Workers requests, DO requests, the 20:1 WebSocket
  message ratio, DO duration, D1 limits) and wrote the quota design that keeps this game off the
  Discord bot's budget (DECISIONS D-07).
- Confirmed the current Godot stable release (4.8-stable, 2026-12-10) and that a matching CI image
  exists.
- Wrote GDD.md (vision, classes, 9 weapons, 8 enemies + elites + 3 bosses, 4 mission types, 3 maps,
  the two signature mechanics, progression, netcode, controls, performance budget, localisation,
  risks, naming) and PLAN.md (repo layout, toolchain, 9 phases with success criteria and test
  methods).

## Not done / not tested
- No code, no APK, no repo CI yet — that is Phase 1.
- Nothing measured on the real device; performance budgets are targets until the owner reports FPS.
- Name is a working title pending the owner's pick.

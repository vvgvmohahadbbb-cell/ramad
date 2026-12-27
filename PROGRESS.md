# PROGRESS — read this first in every new session

**Current phase:** 1 — Build pipeline. **Status: in progress.**
**Next concrete step:** get the first green CI run and a downloadable APK release, then have the owner
install it on his phone.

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
| 1 Build pipeline | in progress — project, preset, keystore, CI written; waiting on first green run |
| 2 Game core | not started |
| 3 Online | not started |
| 4 Combat | not started |
| 5 Maps and missions | not started |
| 6 Progression | not started |
| 7 Signature features and polish | not started |
| 8 Release 1.0 | not started |

## Known bugs
None yet — no gameplay code exists.

## Environment facts (so a new session does not rediscover them)
- Godot latest stable: 4.8-stable (2026-12-10). `barichello/godot-ci:4.8` image exists.
- GitHub: account `vvgvmohahadbbb-cell`, token available through the vault, full `repo` + `workflow`
  scopes. The GitHub tool integration alone is read-only — repo creation and pushes use the REST API
  with that token.
- Cloudflare free-plan numbers and the quota design: DECISIONS.md D-07. No D1. Hibernation only.
- Owner's phone: 720×1600, PowerVR Rogue GE8320, 3 GB RAM, no computer.

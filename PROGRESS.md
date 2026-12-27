# PROGRESS — read this first in every new session

**Current phase:** 0 — Research and planning. **Status: complete** (docs written, pushed).
**Next concrete step:** Phase 1 — create the Godot 4.8 project with a boot scene, Android export
presets, the test job and the APK job in GitHub Actions, generate the release keystore, and publish
the first APK release.

## Phase status

| Phase | Status |
| --- | --- |
| 0 Research and planning | done — docs/GDD.md, docs/PLAN.md, docs/DECISIONS.md |
| 1 Build pipeline | not started |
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

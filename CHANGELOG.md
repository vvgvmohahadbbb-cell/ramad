# Changelog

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

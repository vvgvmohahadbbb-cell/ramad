# Phase 1 report — build pipeline

Date: 2026-12-27. Success criterion: a public download link whose APK installs and opens on the
owner's phone. Link produced and verified; the install itself needs the owner's phone.

## What was built
- Godot 4.8 project (`project.godot`) with the Compatibility renderer, a boot screen
  (`src/ui/boot.tscn`) showing «رَماد» in a bundled Arabic font, the version, and a live FPS counter.
- Headless test suite (`tests/run_tests.gd`, 12 checks) covering project settings, the main scene,
  the font and its Arabic glyph, and the Android export preset. Green locally and in CI.
- `tests/screenshot.gd` renders any scene to a PNG under a virtual display, so builds can be checked
  visually without a device. The Phase 1 boot screen was rendered and inspected.
- Android export preset: package `com.vvgvmohahadbbb.ramad`, minSdk 24, targetSdk 36, arm64-v8a and
  armeabi-v7a, prebuilt templates (no Gradle).
- Release keystore generated once; stored in repo secrets and backed up to the owner's Drive with the
  password in the vault.
- CI: job 1 runs the tests; job 2 installs JDK 17 + Android SDK, exports a signed APK, verifies the
  signature and manifest with `apksigner`/`aapt2`, uploads the artifact and publishes a GitHub
  Release with the APK attached.

## Verified
- CI run green end to end (both jobs).
- Release asset downloads anonymously: 51,684,013 bytes, `application/vnd.android.package-archive`.
- Signature verified locally on the downloaded file: same certificate as the local build
  (SHA-256 32b29a6d…462b1), package/version/minSdk/targetSdk as above.
- Boot screen rendered at 1280x720 and inspected: title, Arabic name, version line, FPS line.

## Not verified
- The APK has not been installed or launched on the owner's phone. Nothing about real-device
  performance, touch behaviour, or Arabic rendering on his GPU has been measured.

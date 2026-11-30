# Build & release (plan)

## Build

- Gradle + Android SDK + NDK on Linux. The dev VM and `ubuntu-latest` runners can build APKs and run unit tests.
- Clone with submodules (`moonlight-common-c` → our fork). Record exact SDK/NDK/AGP/JDK versions here once phase 1
  is green.
- CI (`.github/workflows/build-android.yml`, to create): PRs and `master` build debug and release-unsigned APKs plus
  unit tests and lint; actions pinned to SHAs; minimal permissions; Gradle cache.

## Signing (phase 2, owner decision P3)

- Release keystore created once (key alias, strong passwords), stored as base64 secret(s) in a GitHub
  **environment `release`** with the owner as required reviewer. Owner keeps an offline backup.
- Tag builds: `build` (no secrets) → `sign` (environment `release`, waits for approval; apksigner v2+v3 scheme) →
  `publish` (APK + SHA256SUMS + signing certificate fingerprint in the notes).
- Publish the signing certificate's SHA-256 fingerprint in the README so users (and Obtainium/AppVerifier) can check
  it.

## Versioning (P5)

- Own line from `21.0.0` (Artemis is 20.x): `v21.0.0-rc.N` = GitHub pre-release (CI-verified, not human-tested);
  `v21.0.0` = stable after the owner's device test. `versionCode` strictly increasing.
- RC tags may be created by Claude when the owner asked for that release; stable needs the owner's OK.

## Updates (P4)

- In-app check of this repo's releases (stable channel by default, optional RC channel), download the APK,
  verify the signing certificate matches the installed app, then open the system installer (needs
  `REQUEST_INSTALL_PACKAGES`). Android requires the user's confirmation; no silent installs.
- Releases named and structured so Obtainium can track them.

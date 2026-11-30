# Build & release

## Build

Versions as of 2026-11-30. "CI log" means seen in a phase 1 CI run.

| Component | Version | Source |
|---|---|---|
| Runner | `ubuntu-24.04`, image `ubuntu24 20261122.23.1` (GitHub updates the image over time) | CI log |
| JDK | 17, Temurin (17.0.21.1+2 in CI) | workflow, CI log |
| Android Gradle Plugin | 8.13.0 | `build.gradle` |
| Gradle | 8.13 (wrapper) | `gradle-wrapper.properties`, CI log |
| compileSdk / targetSdk / minSdk | 36 / 34 / 21 | `app/build.gradle` |
| SDK build-tools | 35.0.0, the AGP 8.13 default per its [release notes](https://developer.android.com/build/releases/agp-8-13-0-release-notes) (not set in the repo, not printed by the build) | AGP docs |
| NDK | 27.0.12077973 (not in the runner image; the workflow installs it) | `app/build.gradle`, CI log |

- Flavors are `root` and `nonRoot_game`; this fork's CI builds only `nonRoot_game`.
- ABI splits give one APK per ABI (`arm64-v8a`, `armeabi-v7a`, `x86`, `x86_64`) and no universal APK.

### Building locally

Needs JDK 17, the Android SDK (platform 36, build-tools 35.0.0, NDK 27.0.12077973) and `ANDROID_HOME` (or
`sdk.dir` in `local.properties`).

```sh
git clone --recurse-submodules https://github.com/Adam4125-officiel/artemis-lts.git
cd artemis-lts
# In a clone made before the submodule moved to our fork:
#   git submodule sync --recursive && git submodule update --init --recursive
./gradlew assembleNonRoot_gameDebug assembleNonRoot_gameRelease
./gradlew testNonRoot_gameDebugUnitTest
./gradlew lintNonRoot_gameDebug
```

APKs land in `app/build/outputs/apk/nonRoot_game/{debug,release}/`. CI runs the same tasks (adding the mirror below
for tests and lint); a local build has not been tried. `gradle.properties` gives Gradle a 3 GB heap, so a machine
with under 4 GB of RAM is not expected to cope.

### CI

`.github/workflows/build-android.yml` runs on pull requests, pushes to `master` and manual dispatch. It has
read-only permissions, no secrets and no signing, pins every action to a commit SHA, cancels superseded PR runs and
times out after 60 minutes. Steps: recursive checkout, Gradle wrapper validation, JDK, NDK, Gradle cache
(`cache-provider: basic`, the open-source one), debug and release-unsigned APKs, unit tests, lint, job summary
(APK sizes, test and lint counts), artifacts kept 14 days (`apk-debug`, `apk-release-unsigned`, `reports`).

- **Unit tests block:** a failing test turns the job red. Lint, the job summary and the report upload still run.
- **A green job does not mean lint passed.** The lint step is non-blocking, and GitHub shows it as passed even when
  it fails, so new lint errors don't turn the job red either. Check the counts in the job summary.
- Phase 1 baseline (2026-11-30): 5 of 51 tests failed with app code unchanged. All 5 were test bugs and are fixed in
  the test code:
  - `LayoutInflationTest.allLayoutsInflateSuccessfully` inflated layouts with a plain AppCompat theme; it now uses
    the app's `AppTheme` and reports every layout that fails.
  - `SimpleStartupTest.testApplicationOnCreate` and `StartupTest.testApplicationStartup` called `onCreate` on an
    `ArtemisApplication` with no base context; they now use the one Robolectric creates.
  - `ProfilesNavigationTest.clickingProfileButton_launchesProfilesActivity` and `...FromAppView` cast the profiles
    button to `ImageButton`; it is an `ExtendedFloatingActionButton`.
- Lint baseline: **13 errors** (11 `NewApi`, 1 `MissingSuperCall`, 1 `StringFormatInvalid`) and 466 warnings.
  The errors have not been triaged for impact on devices.
- Maven Central answered HTTP 429 to the runner for a Robolectric jar (both attempts of one run). For the test and
  lint steps only, the workflow also adds Google's Maven Central mirror for `org.robolectric`. The APK build step
  doesn't use it.
- CI APKs still have Artemis's application IDs, names and version (20.2.6) until phase 2. They are for
  verification, not distribution. Release APKs are unsigned and can't be installed as is.

## Signing (phase 2, owner decision P3)

- Release keystore created once (key alias, strong passwords), stored as base64 secret(s) in a GitHub
  **environment `release`** with the owner as required reviewer. Owner keeps an offline backup.
- Tag builds: `build` (no secrets) → `sign` (environment `release`, waits for approval; apksigner v2+v3 scheme) →
  `publish` (APK + SHA256SUMS + signing certificate fingerprint in the notes).
- Publish the signing certificate's SHA-256 fingerprint in the README so users (and Obtainium/AppVerifier) can check
  it.

## Versioning (DECISIONS 7)

- Own line starting at `1.0.0`: `v1.0.0-rc.N` = GitHub pre-release (CI-verified, not human-tested); `v1.0.0` =
  stable after the owner's device test. `versionCode` strictly increasing; the scheme is set in phase 2.
- RC tags may be created by Claude when the owner asked for that release; stable needs the owner's OK.

## Updates (P4)

- In-app check of this repo's releases (stable channel by default, optional RC channel), download the APK,
  verify the signing certificate matches the installed app, then open the system installer (needs
  `REQUEST_INSTALL_PACKAGES`). Android requires the user's confirmation; no silent installs.
- Releases named and structured so Obtainium can track them.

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

## Native dependencies

`app/src/main/jni/moonlight-core/` bundles prebuilt static libraries, linked into `libmoonlight-core.so` by
`moonlight-core/Android.mk`. We take upstream Moonlight's binaries unchanged; we don't build them ourselves.

| Library | Version | Path | From upstream commit | Our commit |
|---|---|---|---|---|
| OpenSSL `libcrypto` (no `libssl`) | 4.0.2 | `openssl/<abi>/libcrypto.a`, `openssl/include/` | `moonlight-stream/moonlight-android@31b70030` | `38af2a14` (cherry-pick `-x`) |
| libopus | 1.6.1 | `opus/<abi>/libopus.a`, `opus/include/` | same | same |

Previously OpenSSL 1.1.1q (`libcrypto` + `libssl`) and libopus 1.5.2 (in `libopus/`).

**How upstream built them.** `cgutman/moonlight-mobile-deps@419349aa`, GitHub Actions run
[33597171234](https://github.com/cgutman/moonlight-mobile-deps/actions/runs/33597171234), job "Build Android
Dependencies" (`openssl-android.sh`, `opus-android.sh`, `archive-android.sh`):

- Sources are **git submodules**, not tarballs: `openssl` @ `f089acdf` (the commit tagged `openssl-4.0.2`) and
  `opus` @ `22244de5` (the commit tagged `v1.6.1`). Integrity rests on those pinned commit hashes. There is no tarball
  download, checksum or signature check. (The Apple job downloads an Opus tarball without a checksum; Android doesn't
  use it.)
- NDK `29.0.14206865`, `__ANDROID_API__=21` / `*-linux-android21` for all four ABIs. We link them with our NDK
  (27.0.12077973, `APP_PLATFORM := android-21`).
- OpenSSL options: `no-shared no-tests no-apps no-legacy no-dso`. Only `libcrypto.a` is shipped.
- Opus: autotools, `--disable-shared --enable-static --with-pic`.

**Stale files kept from upstream.** `moonlight-core/build-openssl.sh` (OpenSSL 1.1.1 era, API 16 for 32-bit ABIs,
builds `libssl`) and `moonlight-core/Build.txt` (says AppVeyor) did not produce these binaries. Upstream left them
unchanged, and so do we. The recipe above is the real one.

**What we verified** (2026-11-30):

- **Same as upstream:** the git tree hashes of `openssl/` (`c8f92fae…`) and `opus/` (`fba5caca…`) equal those in
  `31b70030`. Anyone can recheck with `git rev-parse <commit>:app/src/main/jni/moonlight-core/openssl` (and `opus`).
- **Same as upstream's CI output:** every `.a` and header is byte-identical to the run's `moonlight-android-deps.zip`.
  That artifact's SHA-256 digest is `354ad373cd160cb18a863e04222a16d13cfa49647c6c1fe3f3d5665ba03efbd8`, as recorded by
  GitHub and matched on download. The artifact expires 2026-12-01, so this check can't be repeated after that date;
  the tree-hash check above can. The zip also has 28 `*.h.in` templates that upstream didn't commit.
- **Headers match the release tags:** the 5 Opus headers are byte-identical to `v1.6.1`. 118 of the 146 OpenSSL
  headers are byte-identical to `openssl-4.0.2`; the other 28 are generated from `*.h.in` at build time.
- **Version strings:** each `libcrypto.a` contains `OpenSSL 4.0.2 25 Aug 2026`, and `opensslv.h` says `4.0.2`.
  **`libopus.a` reports `libopus unknown`**: upstream built from a git checkout without version info, so
  `opus_get_version_string()` returns "unknown" at runtime. The 1.6.1 version is established by the submodule
  commit (target of the `v1.6.1` tag, which GitHub shows as verified) and the header match. The binaries themselves
  don't say it.
- **Linked library (CI, PR #4):** `readelf` was run on `libmoonlight-core.so` from the release APKs, all 4 ABIs,
  comparing before and after. Findings:
  - `DT_NEEDED` is unchanged (`liblog`, `libdl`, `libc`, `libm`), with no `libssl`/`libcrypto`.
  - The 360 exported symbols are unchanged, and none come from OpenSSL or Opus (`--exclude-libs,ALL` works).
  - The Android note still says API 21, and 16 KB LOAD alignment is kept.
  - The new libc imports (`recvmmsg`/`sendmmsg`, `getauxval`, `__memset_chk`, stdio, pthread) all exist at API 21
    or lower. ndk-build links against the API-21 stubs with `--no-undefined`, so a strong import above 21 would have
    failed the build.
  - The only import above API 21 is `getentropy` (API 28). It is a **weak** reference, already present in the
    1.1.1q build, and OpenSSL checks it for NULL and falls back to the `getrandom` syscall (`rand_unix.c`).
- **Size:** `libmoonlight-core.so` roughly doubles (arm64 2.42 → 5.09 MB), because OpenSSL 3+ links more code into
  the EVP path. Release APKs grow 0.5–1.2 MB per ABI.
- **Not verified:** that the binaries correspond to those sources. A reproducible rebuild has not been tried.

SHA-256 of the committed static libraries:

```
d593ba8f576db9ff20d058bee7f0f154b4e000b447548533bc8f16eb95290b54  openssl/arm64-v8a/libcrypto.a
76abf9210207bb74d19c758e898090f5b4c45fdf1c9a9e8613431c7d9455d904  openssl/armeabi-v7a/libcrypto.a
88699686084a5cf6068be378b86b7e90f9ea646f6aca09b17303d8cdbe933aff  openssl/x86/libcrypto.a
8502529fe9992e4f67962a5c5d98139ec37cd9ccacac341622500bf399ad52ca  openssl/x86_64/libcrypto.a
d6c39b9135017ab76a42e364569f18622e6e3df691ac2d1d9d36ee4a02eb2e13  opus/arm64-v8a/libopus.a
3925fecb62e4a75095d658bcc1c4e309712a330699825b7790880cf21497719e  opus/armeabi-v7a/libopus.a
ed39b86eee0868d911516c4034e8395af31aaa7bfb8ac7e4415846b59ee28d1f  opus/x86/libopus.a
7d8214860fdab5a8bf0d15125a2ae7baf80169dc4e6ee1ffa2633bb2e7de7a8b  opus/x86_64/libopus.a
```

**Rebuilding ourselves (not done).** It is feasible and modest: a CI workflow that checks out OpenSSL and Opus at the
tag commits, verifies them (OpenSSL's signed tag or release tarball with its published SHA-256 and PGP signature;
the Opus tarball with its SHA-256), builds with upstream's three scripts, and commits the output. Expect about a day
of work, plus a decision on whether to keep upstream's binaries as the reference. Exact byte-for-byte reproduction of
upstream's archives is unlikely without matching build paths and timestamps, so a comparison would be functional,
not byte-level.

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

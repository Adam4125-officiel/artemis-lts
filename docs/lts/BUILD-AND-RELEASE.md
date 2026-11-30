# Build & release

## Build

Versions as of 2026-11-30 (phase 5: upstream Moonlight v12.2's platform level). "CI log" means seen in a CI run.

| Component | Version | Source |
|---|---|---|
| Runner | `ubuntu-24.04`, image `ubuntu24 20261122.23.1` (GitHub updates the image over time) | CI log |
| JDK | 17, Temurin (17.0.21.1+2 in CI). AGP 9.4 and Gradle 9.7 need 17 or later; upstream's own CI uses 25 | workflow, CI log |
| Android Gradle Plugin | 9.4.0 (was 8.13.0) | `build.gradle` |
| Gradle | 9.7.1 (wrapper; was 8.13) | `gradle-wrapper.properties`, CI log |
| compileSdk / targetSdk / minSdk | 37 / 36 / 21 (was 36 / 34 / 21) | `app/build.gradle` |
| Java source/target | 17 (was 11), core library desugaring on (`desugar_jdk_libs` 2.1.5) | `app/build.gradle` |
| SDK build-tools | 36.0.0 (was 35.0.0), the AGP 9.4 default and minimum per its [release notes](https://developer.android.com/build/releases/agp-9-4-0-release-notes) (not set in the repo). In the runner image; the setup action installs it if missing | AGP docs, CI log |
| NDK | 29.0.14206865 (was 27.0.12077973), in the runner image; the setup action installs it if missing | `app/build.gradle`, CI log |
| SDK platform | android-37 (AGP downloads it if the image lacks it) | `app/build.gradle` |

- Flavors are `root` and `nonRoot_game`; this fork's CI builds only `nonRoot_game`.
- ABI splits give one APK per ABI (`arm64-v8a`, `armeabi-v7a`, `x86`, `x86_64`) plus a universal APK with all four
  (`splits.abi.universalApk`, added in phase 2).
- Application IDs (DECISIONS 9): `com.limelight.noir.lts` (release), `com.limelight.noir.lts.debug` (debug); launcher
  labels "Artemis LTS" and "Artemis LTS (Debug)". The Java package/namespace stays `com.limelight`. The unshipped
  `root` flavor follows the same suffixes (`com.limelight.root.noir.lts`).
- Version: `-PltsVersionName` / `-PltsVersionCode` (set by the release workflow from the tag); without them,
  `1.0.0-dev` / `1`.

### Building locally

Needs JDK 17 or later, the Android SDK (platform 37, build-tools 36.0.0, NDK 29.0.14206865) and `ANDROID_HOME` (or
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
The setup steps (wrapper validation, JDK, NDK, Gradle) live in `.github/actions/setup-android-build`, shared with the
release workflow so both use the same pins.

Phase 2 added these checks, all without secrets:

- **Tag parsing:** `.github/scripts/test-version-from-tag.sh` (expected versionCodes, rejected malformed tags).
- **APK identity:** `.github/scripts/check-apk-identity.py` reads every debug and release APK with `aapt2`: package
  name, launcher label in every locale, versionCode/versionName, and every provider authority and declared
  permission must belong to our applicationId (no collision with an installed Artemis). It fails on any value naming
  Artemis's application IDs.
- **Version plumbing:** a last step builds the release manifest with `-PltsVersionName=9.9.9-rc.1
  -PltsVersionCode=9090901` and checks both values reach it.
- **Signing pipeline (`signing-test` job):** generates a throwaway PKCS12 key with `keytool` (fingerprint read with
  both keytool and openssl), signs the release-unsigned APKs with `.github/scripts/sign-apks.sh` against that key's
  fingerprint, re-verifies, checks identity, then requires failure for: the real release pin, signing with a
  non-matching key, a missing APK, an unsigned APK in the set, a malformed pin. It never uses the `release`
  environment or any secret; the throwaway key is deleted at the end and the signed APKs are not uploaded.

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
- Lint baseline: **13 errors** (11 `NewApi`, 1 `MissingSuperCall`, 1 `StringFormatInvalid`) and 466 warnings in
  phase 1 (453 warnings on `master` before phase 5). Phase 5 (AGP 9.4 lint, target 36): **10 errors** (8 `NewApi`,
  1 `MissingSuperCall`, 1 `StringFormatInvalid`) and 441 warnings; no new error types. The errors have not been
  triaged for impact on devices.
- Phase 5 build changes (upstream `9d8b073c`): release builds use `proguard-android-optimize.txt` (R8 optimizations
  on; AGP 9's `getDefaultProguardFile()` no longer accepts `proguard-android.txt`), and debug builds are no longer
  minified. So CI's debug APKs don't exercise R8; release APKs (and RCs) do. Sizes (CI, bytes): release arm64
  40,458,576 → 40,023,679, universal 104,225,559 → 103,795,926 (about 0.43 MB smaller per APK); debug arm64
  42,628,701 → 51,288,640 (no minify).
- Checked on the phase 5 release APK: every native library (`libmoonlight-core`, `libc++_shared`, OpenCV, LiteRT,
  LiteRT GPU) has 16 KB `PT_LOAD` alignment; the merged manifest has `appCategory="game"`/`isGame` and the
  back-callback attributes described in CHANGELOG; the only new permission is `CAPTURE_KEYBOARD`.
- Maven Central answered HTTP 429 to the runner for a Robolectric jar (both attempts of one run). For the test and
  lint steps only, the workflow also adds Google's Maven Central mirror for `org.robolectric`. The APK build step
  doesn't use it.
- CI APKs have this fork's application IDs and names and the dev version (`1.0.0-dev`, versionCode 1). They are
  for verification, not distribution. Release APKs from `build-android.yml` are unsigned and can't be installed as
  is.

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
- NDK `29.0.14206865`, `__ANDROID_API__=21` / `*-linux-android21` for all four ABIs. We link them with the same NDK
  since phase 5 (27.0.12077973 before), `APP_PLATFORM := android-21`.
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

## Signing (DECISIONS 5)

Release signing certificate SHA-256 (also in `README.md`, `release.yml` and every release's notes):

```
F2:7B:D1:2C:53:F2:D9:FA:29:9B:22:73:70:0D:13:D6:17:50:65:90:C3:67:E3:9C:0F:09:20:AB:40:DF:4D:7A
```

**Setup (done by the owner):** GitHub environment `release` with the owner as required reviewer and a deployment
rule allowing only `v*` tags. Environment secrets:

| Secret | Content |
|---|---|
| `ANDROID_KEYSTORE_BASE64` | the release keystore, base64 |
| `ANDROID_KEYSTORE_PASSWORD` | keystore password |
| `ANDROID_KEY_ALIAS` | key alias |
| `ANDROID_KEY_PASSWORD` | key password (for PKCS12, the same as the keystore password) |

The owner keeps an offline backup of the keystore. Losing it means installed users can never update again.

### Release workflow (`.github/workflows/release.yml`)

Runs on a push of a `v*` tag. Top-level `permissions: {}`; each job gets only what it needs. One concurrency group
per tag, never cancelled.

1. **build** (`contents: read`, no secrets): validates the tag (`.github/scripts/version-from-tag.sh`, see
   Versioning), checks the tagged commit is on `master` (GitHub compare API), builds
   `assembleNonRoot_gameRelease` with `-PltsVersionName`/`-PltsVersionCode` using the shared setup action with the
   Gradle cache **disabled**, checks identity and version of all five APKs with `aapt2`, uploads them
   (`release-unsigned`, 7 days).
2. **sign** (`environment: release`, `contents: read`): **waits for the owner's approval.** Checks out only
   `.github/scripts`; runs no Gradle or build code. Writes the keystore to `$RUNNER_TEMP` (umask 077) from the
   secret via an env var; passwords reach apksigner as `env:` references, never on a command line, never echoed.
   `.github/scripts/sign-apks.sh sign`: requires exactly the five expected APKs, then for each `zipalign -P 16 4`
   (16 KB pages) and `apksigner sign` with v1+v2+v3 (minSdk 21 needs v1; v4 off), output
   `ArtemisLTS-<version>-<abi|universal>.apk`; then verifies each: 16 KB alignment, verified with v1, v2 and v3,
   exactly one signer, certificate SHA-256 equal to the pinned value, else the job fails. The keystore is deleted
   in an `always()` step. Uploads `release-signed` (7 days).
3. **publish** (`contents: write`, no secrets): re-runs the verification and identity checks on the downloaded
   files, writes `SHA256SUMS`, creates the GitHub release with `gh release create --verify-tag` (pre-release for
   `-rc.N`, latest for stable). Assets: the five APKs and `SHA256SUMS`; notes: version, versionCode, which APK to
   pick, the certificate fingerprint and how to verify it.

Every action is pinned to a full commit SHA with a version comment.

**How the owner approves:** after the tag push, the run's `sign` job shows "Waiting for review". Open the run
(Actions → Release → the tag), click **Review deployments**, tick `release`, **Approve and deploy**. Rejecting
stops the run before anything is signed; nothing is published.

**Assets:** per-ABI APKs and a universal one. Artemis published a single APK per release
(`artemis-nonRoot_game-release.apk`, 12 MB for v20.2.6). Our current build is much larger (37–55 MB per ABI in CI,
and the universal APK carries all four ABIs' native libraries), so the smaller per-ABI files stay available next to
the universal one for simple installs. Names contain the ABI, which Obtainium can filter on.

**Not yet exercised:** a real tag run (approval flow, real key, release creation). The signing script is tested on
every PR with a throwaway key (see CI).

## Versioning (DECISIONS 7, 10)

- Own line starting at `1.0.0`: `v1.0.0-rc.N` = GitHub pre-release (CI-verified, not human-tested); `v1.0.0` =
  stable after the owner's device test.
- Tags: `vMAJOR.MINOR.PATCH` or `vMAJOR.MINOR.PATCH-rc.N`, no leading zeros, MAJOR 1..2099, MINOR and PATCH 0..99,
  N 1..98. Anything else fails the release run before building.
- `versionName` = the tag without `v`. `versionCode = MAJOR*1000000 + MINOR*10000 + PATCH*100 + (N for -rc.N, 99 for
  stable)`: `v1.0.0-rc.1` = 1000001, `v1.0.0-rc.2` = 1000002, `v1.0.0` = 1000099, `v1.0.1-rc.1` = 1000101. So every
  RC sorts after the previous stable and before its own stable, and codes strictly increase along the release line.
- Local and PR builds: `1.0.0-dev`, versionCode 1. Debug builds have their own applicationId, so they never
  conflict with an installed release.
- RC tags may be created by Claude when the owner asked for that release; stable needs the owner's OK.

## Updates (P4)

- In-app check of this repo's releases (stable channel by default, optional RC channel), download the APK,
  verify the signing certificate matches the installed app, then open the system installer (needs
  `REQUEST_INSTALL_PACKAGES`). Android requires the user's confirmation; no silent installs.
- Releases named and structured so Obtainium can track them.

# artemis-lts changelog

## Unreleased

- Known issue: Google Play Protect blocks installing `v1.0.0-rc.1` by tapping the APK; `adb install` works. Project paused pending an appeal ([PLAY-PROTECT.md](PLAY-PROTECT.md)).

- Docs: security review of the AI 3D mode ([REVIEW-3D-MODE.md](REVIEW-3D-MODE.md)); kept as-is, off by default (DECISIONS 11).

- Fork documentation and assessment (`CLAUDE.md`, `docs/lts/`).
- CI (`.github/workflows/build-android.yml`): builds the `nonRoot_game` debug and release-unsigned APKs and runs
  unit tests and lint. Lint (13 errors) is non-blocking. No signing.
- The `moonlight-common-c` submodule now points to our fork, at the same pinned commit (`c9994368`).
- Unit tests now block CI. The 5 tests that failed on the unmodified Artemis code (of 51) had test bugs (wrong
  theme, wrong view type, an `Application` built without a base context); only test code changed to fix them.
- Security (phase 3): `moonlight-common-c` moves from `c9994368` to `c51fc3b` in our fork. That brings in 21
  cherry-picked upstream commits from the Oct–Nov 2026 hardening: video frame reassembly bounds, RTSP parser rework
  and malformed-header handling, STUN response validation, ENet disconnect checks, the VideoDepacketizer lock,
  in-place control-stream encryption (removes a latent fixed-size stack buffer), PKCS7 padding, audio input
  validation, leak and double-close fixes, and the enet update. Artemis protocol extensions are
  unchanged and there are no public API changes. Details and the triage of all 107 upstream commits are in
  `SECURITY-BACKPORTS.md`. Not yet tested against a host.
- Security (phase 4): bundled OpenSSL moves from 1.1.1q (end-of-life since 2023-09) to 4.0.2, and libopus from
  1.5.2 to 1.6.1. This is upstream Moonlight's commit `31b70030`, cherry-picked unchanged: the binaries are the
  same as upstream's. Only `libcrypto` is bundled now (`libssl` was never used by the native code), and the Opus
  files move from `libopus/` to `opus/`. No source code changes. Not yet tested against a host or on a device.
- Identity (phase 2): applicationId `com.limelight.noir.lts` (debug: `com.limelight.noir.lts.debug`, was
  `com.limelight.noir` / `com.limelight.noirdebug`) and launcher name "Artemis LTS", so it installs alongside Artemis.
  The "software update" and Obtainium links in settings now point to this repo's releases instead of Artemis's.
  Provider authorities already derived from the applicationId; CI now checks every APK's package, label, authorities
  and declared permissions. A universal APK is built next to the per-ABI ones.
- Versioning (phase 2): version comes from the release tag (`vX.Y.Z[-rc.N]`, versionCode formula in
  BUILD-AND-RELEASE.md); local and PR builds are `1.0.0-dev` (versionCode 1). Was Artemis's 20.2.6 (57).
- Release pipeline (phase 2): `.github/workflows/release.yml` builds on a `v*` tag, signs (v1+v2+v3) in the
  approval-gated `release` environment, fails unless the certificate matches the pinned SHA-256, and publishes a
  GitHub release with the APKs, `SHA256SUMS` and the fingerprint. The signing script is tested on every PR with a
  throwaway key. Not yet run with a real tag.
- Platform (phase 5): same platform level as upstream Moonlight v12.2, by porting 21 of its 54 commits that Artemis
  lacked (`git cherry-pick -x`; triage of all 54 in UPSTREAM-SYNC.md). targetSdk 34 → 36, compileSdk 36 → 37,
  minSdk 21 unchanged; AGP 8.13.0 → 9.4.0, Gradle 8.13 → 9.7.1, NDK r27 → r29 (29.0.14206865), Java source/target
  11 → 17 (JDK 17 still builds), SDK build-tools 35.0.0 → 36.0.0, core library desugaring on.
  - Dependencies: OkHttp 4.12.0 → 5.5.0, BouncyCastle 1.81 → 1.85.2 / 1.85 (fixes CVE-2026-13506 and
    CVE-2026-5588 in the versions Artemis shipped), jMDNS 3.6.2 → 3.6.3. Details in SECURITY-BACKPORTS.md.
  - Fixes from upstream: controller LED crashes/ANRs, rumble on newer Android, Xbox Series X|S over the USB driver,
    SDL controller database sync, '+' key modifier, F13–F24 / Print / Screenshot keycodes, native keyboard capture on
    Android 16.1, Meta Quest crash in Game Mode handling, H.264 SPS patching disabled on Android 8+, lower-latency
    video surface on Android 17.
  - Release builds are shrunk with `proguard-android-optimize.txt` (R8 optimizations on; AGP 9 requires it), and
    debug builds are no longer minified (as upstream).
  - Target 35/36 behaviour changes:
    - Edge-to-edge (enforced at 35, no opt-out at 36): the screens upstream also handles (PC list, app list,
      shortcuts, add PC, profiles, edit profile) already pad themselves by the insets and are unchanged. New
      `UiHelper.applyLegacyContentInsets()` restores the pre-35 padding on Android 15+ for streaming settings, help,
      debug info, the stream (non-full-screen option, multi-window, and the display cutout unless "stretch" or a
      full-screen native resolution was chosen) and the external-display control screen (cutout only).
    - Predictive back (target 36): unchanged and same as upstream. The app opts out at application level
      (`enableOnBackInvokedCallback="false"`), the stream activity explicitly, so the stream still gets
      `onBackPressed()` and `KEYCODE_BACK` (gamepad B/back, TV remote, in-stream menu). Activities that already
      opted in on Android 13+ behave as before.
    - Android 16 large screens (orientation/resizability ignored on sw600dp+): the shipped `nonRoot_game` flavor
      declares `android:appCategory="game"` like upstream, which is exempt, so the stream's orientation lock still
      applies on tablets. TVs are below sw600dp.
    - Not applicable: foreground-service limits (no foreground services), BOOT_COMPLETED, JobScheduler/alarm quotas,
      `scheduleAtFixedRate`, `elegantTextHeight` (none used); background activity launch from PendingIntents (our
      only notification PendingIntent is a broadcast to our own receiver); safer intents / intent-filter matching
      (opt-in at 36); local network permission (not enforced yet; upstream's unused rationale string ported);
      Bluetooth bond-loss and health permissions (not used); 16 KB pages (already aligned).
  - Unit tests: two tests use `Shadow.extract()` instead of `Shadows.shadowOf()`, which no longer compiles against
    the SDK 37 `android.jar` (test code only).
  - Not yet tested on a device or against a host.

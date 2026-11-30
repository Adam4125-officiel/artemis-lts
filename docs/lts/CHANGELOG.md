# artemis-lts changelog

## Unreleased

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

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
  in-place control-stream encryption (no fixed-size stack buffer for long text input), PKCS7 padding, audio input
  validation, leak and double-close fixes, and the enet update. Artemis protocol extensions are
  unchanged and there are no public API changes. Details and the triage of all 107 upstream commits are in
  `SECURITY-BACKPORTS.md`. Not yet tested against a host.

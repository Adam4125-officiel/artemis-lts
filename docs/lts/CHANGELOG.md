# artemis-lts changelog

## Unreleased

- Fork documentation and assessment (`CLAUDE.md`, `docs/lts/`).
- CI (`.github/workflows/build-android.yml`): builds the `nonRoot_game` debug and release-unsigned APKs and runs
  unit tests and lint. Lint (13 errors) is non-blocking. No signing.
- The `moonlight-common-c` submodule now points to our fork, at the same pinned commit (`c9994368`).
- Unit tests now block CI. The 5 tests that failed on the unmodified Artemis code (of 51) had test bugs (wrong
  theme, wrong view type, an `Application` built without a base context); only test code changed to fix them.

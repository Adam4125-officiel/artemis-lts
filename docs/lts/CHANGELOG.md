# artemis-lts changelog

## Unreleased

- Fork documentation and assessment (`CLAUDE.md`, `docs/lts/`).
- CI (`.github/workflows/build-android.yml`): builds the `nonRoot_game` debug and release-unsigned APKs and runs
  unit tests and lint. Tests (5 of 51 fail) and lint (13 errors) are non-blocking. No signing.
- The `moonlight-common-c` submodule now points to our fork, at the same pinned commit (`c9994368`).

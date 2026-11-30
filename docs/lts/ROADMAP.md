# Roadmap

> **Paused (2026-11-30).** Google Play Protect blocks installing `v1.0.0-rc.1` the normal way. An appeal was filed;
> work resumes only if the block is lifted, otherwise the project stops at rc.1. See [PLAY-PROTECT.md](PLAY-PROTECT.md)
> and [DECISIONS](DECISIONS.md) row 12.

| Phase | Goal | Done when | Status |
|---|---|---|---|
| 0. Bootstrap | Repo with Artemis history, our `moonlight-common-c` fork, docs | Repo public, docs on `master` | done (2026-11-30) |
| 1. CI | GitHub Actions builds debug + release-unsigned APKs from unmodified Artemis, runs unit tests | Green run with APK artifacts | done (2026-11-30); 5 of 51 unit tests and lint failed with app code unchanged (both non-blocking then; the tests were fixed later and now block CI, lint is still non-blocking) |
| 2. Identity & signing | New applicationId, app name, release keystore in a protected environment, signed RC pipeline | Signed APK installs alongside Artemis | done in code (2026-11-30): applicationId `com.limelight.noir.lts`, "Artemis LTS", tag-derived versions, `release.yml` (build → approval-gated sign with certificate pin → publish), signing script tested in PR CI with a throwaway key. Pending: first real tag run (`v1.0.0-rc.1`, phase 6) and the owner's side-by-side install test |
| 3. Protocol-core security | Port the Oct–Nov 2026 `moonlight-common-c` hardening into our common-c fork | Tracker rows ported / n/a | done in code (2026-11-30): 11 tracker items ported, 2 n/a, plus 10 prerequisites / triage picks; 1 security item deferred (see SECURITY-BACKPORTS). Pending: owner streaming test against apollo-lts |
| 4. Native libs | OpenSSL 1.1.1q → current (as upstream did: 4.0.x), libopus update | Builds, streams, crypto unit tests pass | done in code (2026-11-30): upstream `31b70030` ported, binaries identical to upstream, CI builds all 4 ABIs. Crypto checked by a host round-trip test only (CI's unit tests don't load native code). Pending: owner streaming test against apollo-lts |
| 5. Platform | targetSdk 36, NDK/AGP/JDK as upstream v12.2, OkHttp 5, selected upstream fixes (controllers, keycodes, Android 16) | Owner test on real devices | done in code (2026-11-30): 21 of 54 upstream commits ported (triage in UPSTREAM-SYNC), target 36 / compile 37, AGP 9.4, NDK r29, OkHttp 5.5, BouncyCastle 1.85.x; edge-to-edge insets restored for the screens that relied on the framework; CI green. Pending: owner device test (TESTING.md section P) |
| 6. First release | `v1.0.0-rc.1` → stable after owner test | Stable published | rc.1 published (2026-11-30), signature verified. Normal install blocked by Google Play Protect, appeal filed; **paused** ([PLAY-PROTECT.md](PLAY-PROTECT.md)) |
| 7. Updates | In-app "update available" check + Obtainium-compatible releases | Owner decision pending | not started |

Priority: 3 and 4 are the security core; 5 keeps the app installable. Each phase ends with a report to the owner.

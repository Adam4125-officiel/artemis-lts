# Assessment: Artemis (Moonlight Noir) maintenance status

Checked 2026-11-30 via the GitHub API. Facts first, then interpretation.

## What Artemis is

- [ClassicOldSong/moonlight-android](https://github.com/ClassicOldSong/moonlight-android), default branch
  `moonlight-noir` (hence "Moonlight Noir"). An Android GameStream client forked from
  [moonlight-stream/moonlight-android](https://github.com/moonlight-stream/moonlight-android), built for
  [Apollo](https://github.com/ClassicOldSong/Apollo) (virtual display, clipboard, server commands, per-client
  permissions) and also usable with Sunshine.
- ~4.3k stars, ~400 forks, 228 open issues. GPL-3.0.
- Package: `applicationId com.limelight` with flavor suffixes (`.noir`, `.noirdebug`; `com.limelight.root` for
  the root flavor). `versionName 20.2.6`.

## Maintenance status

| | Artemis | Upstream Moonlight Android |
|---|---|---|
| Last stable release | **v20.2.6, 2025-08-08** | **v12.2, 2026-09-12** |
| Last pre-release | v20.3.0-experimental.9, 2025-08-30 | — |
| Last commit | 2026-09-09 (merged community PR: right-Alt mapping) | 2026-10-17 |
| Activity since 2025-10 | 2 small merged PRs, no release | v12.2 (dependency + platform refresh) |

**Interpretation:** same pattern as Apollo. Not archived, occasionally merges a PR, but no release in ~15 months.

## Divergence from upstream

- **Artemis vs upstream `moonlight-android`:** 555 commits ahead, **55 behind**. Merge base 2024-11-14.
  Missing upstream work includes all of v12.2:
  - target API 36, newer SDK/AGP 9.4, NDK r29, JDK 17;
  - **OpenSSL 4.0.2** and libopus 1.6.1 (Artemis: see below);
  - **OkHttp 5.5** (Artemis: 4.12.0), updated jmDNS and BouncyCastle;
  - Android 15/16 keycodes and keyboard capture, controller LED crash/ANR fixes, rumble fix, Xbox Series and 8BitDo
    controller support, Meta Quest UI fix, H.264 level/constraint handling change on Oreo+.
- **Protocol core (`moonlight-common-c`):** Artemis pins **its own fork** (`ClassicOldSong/moonlight-common-c`,
  pinned 2025-09-01): 6 commits ahead, **107 behind** upstream (merge base 2025-07-15).

## Security findings

### 1. Upstream protocol-core hardening missing (most important)

Upstream `moonlight-common-c` landed a hardening wave in **Oct–Nov 2026**. None of it is in Artemis. Most of these
protect the **client against a malicious or compromised host / network peer**. Relevant examples:

| Date | Upstream commit | Topic |
|---|---|---|
| 2026-11-11 | `bf712267` | bound video frame reassembly, reject missing SOF |
| 2026-10-23 | `970b0729` | use-after-free of queued controller packets |
| 2026-11-03 | `2e18599b` | validate STUN message length field |
| 2026-11-02 | `e80a786a` | handle ENet disconnects with short headers |
| 2026-10-14 | `aeba988e` | RTSP parser rework (spec compliance) |
| 2026-11-13 | `2b45ee9f` | PKCS7 padding for 16-byte-aligned blocks |
| 2026-11-13 | `e64327c8`, `a0262e78` | races in VideoDepacketizer / RTT info |
| 2026-11-11 | `4aa7ea4e`, `348d5d1e` | double-close of audio socket, leaks on queue shutdown |
| 2026-10-24 | `41cedb89` | only intercept ENet disconnects addressed to our peer |
| 2026-11-30 | `ff760406` | enet submodule update |

No GHSA was published for these. Each needs a "does it apply to the fork + port" pass.

### 2. Bundled OpenSSL is end-of-life

- Artemis bundles **OpenSSL 1.1.1q (2022-07-05)** prebuilt in `app/src/main/jni/moonlight-core/openssl/`.
  The 1.1.1 line is **EOL since 2023-09**. Upstream moved to **4.0.2** in 2026-09.
- Actual exposure depends on what native code uses: mainly symmetric crypto for stream encryption. HTTPS and
  pairing go through the Java side (OkHttp/BouncyCastle). Many 1.1.1 CVEs are in X.509/TLS paths that may not be
  reachable here. **To verify**, but upgrading is required regardless.

### 3. Published advisories

- `moonlight-common-c` 2023 (CVE-2023-42799/42800/42801, `strcpy` overflows in RTSP/version parsing):
  **fixed** in Artemis's pinned tree (no `strcpy` left in the affected files).
- `moonlight-qt` **CVE-2026-41210** (2026-10, heap overflow in the H.264 SPS fixup path): Qt-specific C++. Android does
  SPS fixup in Java (jcodec), which is memory-safe but could crash/ANR on crafted input. **To check.**
- No advisories published on `moonlight-android` or on Artemis itself.

### 4. Dependency and platform hygiene

- `targetSdk 34` (upstream: 36); `minSdk 21`; NDK 27.
- OkHttp 4.12.0 (upstream 5.5), BouncyCastle 1.81 (fairly recent), jcodec 0.2.5, gson 2.13.1.
- Artemis-only additions: **LiteRT 1.4.0 + LiteRT GPU, OpenCV 4.12.0** (used by the 3D mode,
  `Stereo3DRenderer`), plus MPAndroidChart and SearchPreference. These increase APK size and attack surface.
- `master` ships **one** depth-estimation model, `app/src/main/assets/midas-midas-v2-w8a8.tflite` (17.7 MB,
  "17 MB" elsewhere in these docs). It runs on **video frames coming from the host**, so the model loading/inference
  path is attack surface worth a look (DECISIONS 8).
- Larger models exist **only in git history**. Commit `87b65893` (2025-08-27) deleted four files, about 268 MB:
  `Depth-Anything.tflite`, `Depth-Anything-V2.tflite` (98.9 MB each) and `1.tflite` (3.6 MB), added 2025-08-25, and
  `depth_model.tflite` (66.3 MB), added 2025-07-23. A fifth, `Midas-V2.tflite` (66.3 MB, added 2025-07-23), was
  deleted on 2025-08-25. An earlier version of this page wrongly said that about 315 MB of models shipped in
  `app/src/main/assets/`.

## Practical implications for a fork

- **Signing:** our APK will be signed with a different key than Artemis's, so it **cannot update an existing
  Artemis install**. Either users uninstall Artemis (losing pairing and settings, then re-pair), or we use a **new
  applicationId** and install side by side (re-pair once, keep Artemis until confident).
- **Updates:** Android can't install updates silently without Play/F-Droid/root. Options: in-app "update available"
  check plus a system install prompt, and/or compatibility with Obtainium (GitHub releases), and/or an F-Droid repo.
- **Building is easier than apollo-lts:** Gradle + NDK on Linux. Ubuntu CI runners build the APKs and run the unit
  tests (see BUILD-AND-RELEASE.md); only on-device testing needs a phone.
- **Protocol compatibility:** Artemis extensions must keep working with Apollo and apollo-lts. Test against
  apollo-lts first.

# Security backports tracker

Status values: `todo` → `analyzing` → `n/a` (reason) | `ported` (PR merged) → `verified` (owner-tested).
Baseline (2026-11-30): Artemis pins `ClassicOldSong/moonlight-common-c` @ `c9994368` (2025-09-01), 107 commits behind
upstream `moonlight-stream/moonlight-common-c`; app 55 commits behind `moonlight-stream/moonlight-android`.

## Protocol core (`moonlight-common-c`): upstream hardening, Oct–Nov 2026

Ported in phase 3 by `git cherry-pick -x` into our common-c fork (branch `security/upstream-hardening-2026`). "Our
commit" is the SHA in `Adam4125-officiel/artemis-lts-common-c`. The "6 fork commits" the assessment counted are 2
Artemis commits (server commands / clipboard packet types, `LiSendEmptyPayload`) plus 4 upstream merges. Both are
kept, and `Limelight.h` is unchanged. Verified: host build (Debug/Release, `-Werror`), the app CI's NDK build for 4
ABIs, an ASan smoke test of the RTSP parser, and an ASan check of `342b106b`'s in-place encryption. **Not verified:** streaming against Apollo / apollo-lts (owner test).

| Upstream commit | Date | Topic | Status | Our commit | Notes |
|---|---|---|---|---|---|
| `bf712267` | 2026-11-11 | bound frame reassembly, reject missing SOF | ported | `c83718e` | conflict: assert line; kept the fork's `reassembleFrame()` (no LTR) |
| `970b0729` | 2026-10-23 | use-after-free of queued controller packets | n/a | | bug is in the enqueue-side batching (`e59a5f5`), not in the fork |
| `2e18599b` | 2026-11-03 | validate STUN message length | ported | `177dfd6` | needs `7bf16de8` |
| `134eee49` | 2026-11-03 | wait for a valid STUN response | ported | `5019e00` | |
| `e80a786a` | 2026-11-02 | ENet disconnects with short headers | ported | `c69a913` | |
| `41cedb89` | 2026-10-24 | only intercept ENet disconnects for our peer | ported | `d1041e2` | |
| `aeba988e` | 2026-10-14 | RTSP parser rework | ported | `f8d0de1` | clean after prerequisite `5ec83972`; the fork commits don't touch the parser |
| `2b45ee9f` | 2026-11-13 | PKCS7 padding, 16-byte-aligned blocks | ported | `d2a3cc1` | affects the pre-Gen7 AES-CBC input path |
| `e64327c8` | 2026-11-13 | races in VideoDepacketizer | ported | `9f401b3` | prerequisites `be438856`, `b0deb0a2`; fork signatures kept; lock audit in the commit message |
| `a0262e78` | 2026-11-13 | race in RTT info | n/a | | race comes from `20c05ed` (lock removed), not in the fork, which reads RTT under `enetMutex` |
| `4aa7ea4e` | 2026-11-11 | double-close of audio socket | ported | `44ed005` | |
| `348d5d1e` | 2026-11-11 | leaks on queue shutdown | ported | `239d4e0` | conflict: fork's RFI queue names; LTR hunk dropped |
| `ff760406` | 2026-11-30 | enet submodule update | ported | `c51fc3b` | enet `115a10b` → `dc2b340`: FreeBSD, NXDK/3DS/Windows fixes, source address only when wildcard-bound; no security fixes |

Also ported (prerequisites and security-relevant picks from the triage):

| Upstream commit | Topic | Our commit | Why |
|---|---|---|---|
| `7022b337` | `EMSGSIZE` on Win32 | `e134360` | prerequisite of `7b026e77` |
| `7b026e77` | RTSP: malformed Session header, response size cap | `e54a9ae` | security (malformed host input) |
| `be438856` | partially dropped IDR frame | `b577b9f` | prerequisite of `e64327c8` |
| `e2722dc8` | uninitialized stack bytes in the ping payload | `8b99bf0` | security (info leak to the network) |
| `5ec83972` | leak on duplicate RTSP options | `c9d1364` | prerequisite of `aeba988e` |
| `342b106b` | control-stream encryption in place | `8af9568` | security hardening (latent): removes a fixed-size stack buffer that only an assert guards; current callers stay below it (UTF-8 text is sent one code point at a time) |
| `7bf16de8` | verify STUN response source address | `87de7e1` | security; prerequisite of `2e18599b` |
| `ee160c91` | parse padded STUN attributes | `1efbaa1` | security (parsing untrusted input) |
| `b0deb0a2` | C11 atomics, termination race | `f63f2b0` | prerequisite of `e64327c8` |
| `18922a1b` | reject audio packets with no payload | `eb25011` | security (uninitialized read on host input) |

### Triage of the other upstream commits

Each of the 107 upstream commits (`c9994368`..upstream `ff760406`) is classified from its message and diffstat. The
diff was read when the message suggested memory safety, parsing, crypto, races or untrusted input.

| Class | Count | Commits |
|---|---|---|
| ported | 21 | the two tables above |
| n/a | 5 | `970b072`, `a0262e7` (above); `5d3c0ec` (sentinels already in the fork); `274ec03` (enqueue-side batching only); `518b244` (MbedTLS, Android uses OpenSSL) |
| subsumed by `ff760406` | 5 | `2d984f4`, `6250fa2`, `6268780`, `703a069`, `30b928f` (enet gitlink bumps) |
| security, deferred | 1 | `c7dff22` replay detection: changes decryption of every host→client control message, including Apollo's extensions, so it needs a streaming test first; upstream rates the impact low |
| bug, later candidate | 27 | next: `f0df33c` (motion type bounds), `ae6633e`, `0b4a44d`, `3387805`, `dc09c9f`, `d85371c`, `62e0663`; races: `a84a69a`, `eac4c46`, `7fd0f25`, `c3360b7`, `edb4e9e`, `e44e429`, `7d884fa`, `08ebedb`, `74a61b9`; leaks/misc: `0586f3d`, `435bc6a`, `3a377e7`, `305993b`, `07c32c8`, `2804982`, `f462147`; input batching (check applicability): `448b2c6`, `f1cca2d`, `421bd74`, `d5b38a3` |
| feature / API change, not ported | 27 | `82ee2d6`, `a3ebaaf`, `e356b2c`, `e59a5f5`, `2a5a1f3`, `de364b6`, `5551d29`, `a063522`, `b187204`, `1f76427`, `2ea4775`, `e41355e`, `6d0f73e`, `2600bea`, `874ac95`, `f900dd4`, `4a95eb3`, `0405384`, `4853e70`, `7d61e2d`, `3b6ee9d`, `541e396`, `a1aa0a1`, `0d92c94`, `b4ee1ce`, `b126e48`, `20c05ed` |
| skip (other platforms, CI, build, license text, cosmetic) | 21 | `fdd0265`, `1c86405`, `b6b95b6`, `1d0e91d`, `3872285`, `3fa9191`, `40d8731`, `47b4d33`, `1fddbcb`, `99c45d3`, `82e2514`, `5a26329`, `f050b13`, `41d6c1d`, `e6b1aaf`, `cf68e15`, `98210be`, `a879f89`, `67996ec`, `94c65fd`, `b618ef2` |

## Native libraries

Ported in phase 4 by `git cherry-pick -x` of upstream `moonlight-stream/moonlight-android@31b70030` ("Update to
libopus 1.6.1 and openssl 4.0.2"). It applied cleanly. Provenance, hashes and the build recipe are in
BUILD-AND-RELEASE.md → Native dependencies. **Not verified:** streaming against Apollo / apollo-lts and running on a
device (owner test). The native code is not exercised by CI: the unit tests run on the JVM and never load
`libmoonlight-core`.

| Item | Before | Now | Status | Our commit | Verified |
|---|---|---|---|---|---|
| OpenSSL | 1.1.1q (2022, EOL 2023-09), `libcrypto` + `libssl` | 4.0.2, `libcrypto` only | ported | `38af2a14` | binaries byte-identical to upstream's commit and CI artifact; `OpenSSL 4.0.2` string in all 4 ABIs; API audit below; CI build of 4 ABIs; linked `.so` imports only API ≤ 21 libc symbols (plus weak `getentropy`, null-checked); host round-trip test of the crypto code (see below) |
| libopus | 1.5.2 | 1.6.1 | ported | `38af2a14` | byte-identical to upstream; headers identical to tag `v1.6.1`; the binary reports `libopus unknown`, see BUILD-AND-RELEASE |

**OpenSSL API audit.** The only OpenSSL user is `moonlight-common-c` (`src/PlatformCrypto.c`; `ControlStream.c` only
uses the wrappers). Nothing in `app/src/main/jni` uses `libssl` or other OpenSSL APIs, and Java does not load the
library. The calls are `EVP_CIPHER_CTX_new/free/ctrl` (`EVP_CTRL_GCM_SET_IVLEN`, `GET_TAG`, `SET_TAG`),
`EVP_{Encrypt,Decrypt}{Init_ex,Update,Final_ex}`, `EVP_aes_128_gcm`, `EVP_aes_128_cbc` and `RAND_bytes`.

- None of them is removed or deprecated in 4.0. Both files compile against the 4.0.2 headers with
  `-Werror=deprecated-declarations -Werror=implicit-function-declaration`.
- The 4.0 removals (engines, SSLv3, custom `EVP_CIPHER` methods, `ERR_get_state`, …) and the 3.0 provider model
  don't touch this code. Upstream Moonlight 12.2 ships OpenSSL 4.0.2 with the same EVP calls, but its common-c
  (`874ac954`) predates the PKCS7 padding change we ported in phase 3 (`2b45ee9f`). Upstream has not shipped our
  CBC padding path with 4.0.2; only the host test below has exercised it.
- Host test: `PltEncryptMessage`/`PltDecryptMessage` against system OpenSSL 3.5.5, cross-checked with direct EVP
  calls. It covers GCM (IV change, IV-length change via `RESET_IV`, tampered tag and ciphertext rejected), CBC the
  way `InputStream.c` uses it (chained, manual PKCS7) and the way `AudioStream.c` uses it (`RESET_IV|FINISH`), and
  `RAND_bytes`: 30/30 checks passed. It ran against 3.5.5, not the bundled 4.0.2 Android binaries.
- Pre-existing, not changed: `PltGenerateRandomData` ignores `RAND_bytes`' return value (same upstream, in
  common-c). Candidate for a later common-c fix.

## Client-only features

| Item | Status | Notes |
|---|---|---|
| AI 3D mode (LiteRT 1.4.0, OpenCV 4.12.0, bundled MiDaS model) | reviewed 2026-11-30, kept as-is (DECISIONS 11) | Off by default; no host-exploitable path found (fixed 256×256 input, builtin fixed-shape ops, model only from APK assets, no network access in the libraries). OpenCV's bundled image decoders (libjpeg-turbo, libpng, libtiff, OpenEXR, …) are present but not applicable: the app never calls `imgcodecs`. Details: [REVIEW-3D-MODE.md](REVIEW-3D-MODE.md). |

## Published advisories

| Advisory | Component | Status | Notes |
|---|---|---|---|
| CVE-2023-42799 / 42800 / 42801 | moonlight-common-c | **fixed upstream, present** | no `strcpy` in the affected files at the pinned commit |
| CVE-2026-41210 (GHSA-5rvh-v25g-vrgv) | moonlight-qt H.264 SPS fixup | todo: check Android equivalent | Android fixes up SPS in Java (jcodec): memory-safe, but check for crash/ANR on crafted SPS |

## Java dependencies

Updated in phase 5 by porting upstream v12.2's commits (UPSTREAM-SYNC.md → Phase 5). Rule: take upstream's
version unless a known security fix needs more. "Latest" was checked on Maven Central on 2026-11-30, advisories in
the GitHub Advisory Database (Maven ecosystem) the same day. **Verified:** versions resolve and the app builds (CI);
version ranges compared against the advisories. **Not verified:** that the advisories' code paths are reachable
in this app, and runtime behaviour on a device (owner test).

| Dependency | Before (Artemis) | Now | Upstream v12.2 | Latest | Our commit | Notes |
|---|---|---|---|---|---|---|
| OkHttp | 4.12.0 | 5.5.0 | 5.5.0 | 5.5.1 | `6db8287b` (`98c12beb`) | fast fallback (Happy Eyeballs) off, as upstream. 5.5.1 only adds a blocklist of compromised eMudhra intermediate CAs; host connections use our own trust manager (the paired certificate), not the public CA store, so it isn't needed here. Artemis-only OkHttp code (clipboard POST: `RequestBody.create(String, MediaType)`, `MediaType.parse`) compiles unchanged. OkHttp 5's Android artifact adds an AndroidX Startup provider under our applicationId (`check-apk-identity.py` accepts it). No advisories for 4.12 or 5.x |
| BouncyCastle `bcprov-jdk18on` | 1.81 | 1.85.2 | 1.85.2 | 1.87 | `7af336fd` (`b3a7e32a`) | **security:** 1.81 is affected by CVE-2026-13506 / GHSA-qp49-qgx5-5m26 (ASN.1 nesting-depth guard, high; fixed in 1.85). No advisory needs a version after 1.85.2 |
| BouncyCastle `bcpkix-jdk18on` | 1.81 | 1.85 | 1.85 | 1.87 | same | **security:** 1.81 is affected by CVE-2026-5588 / GHSA-wg6q-6289-32hp (medium; fixed in 1.84) |
| jMDNS | 3.6.2 | 3.6.3 | 3.6.3 | 3.6.5 | same | used only below Android 14 (NsdManager from 14 on). 3.6.4/3.6.5 are bug fixes (VPN source binding, address families, unicast replies); no advisories |
| desugar_jdk_libs | none | 2.1.5 | 2.1.5 | 2.1.5 | `6f8a38fc` (`4eb24a8d`) | new: core library desugaring, which upstream added so jMDNS 3.6.3 works on older Android |
| targetSdk / compileSdk / minSdk | 34 / 36 / 21 | 36 / 37 / 21 | 36 / 37 / 21 | | `87eae84c`, `fb1e39e0` | behaviour changes: CHANGELOG.md, phase 5 |
| NDK | 27.0.12077973 | 29.0.14206865 | 29.0.14206865 | | `86a621a8` | |
| AGP / Gradle | 8.13.0 / 8.13 | 9.4.0 / 9.7.1 | 9.4.0 / 9.7.1 | | `fb1e39e0`, `e91a18eb` | release R8 now uses `proguard-android-optimize.txt` (AGP 9 no longer accepts `proguard-android.txt`) |

Artemis's other dependencies (AndroidX, Material, Gson, LiteRT, OpenCV, MPAndroidChart, SearchPreference) are not in
upstream and were not changed in phase 5.

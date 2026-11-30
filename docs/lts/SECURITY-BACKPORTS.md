# Security backports tracker

Status values: `todo` → `analyzing` → `n/a` (reason) | `ported` (PR merged) → `verified` (owner-tested).
Baseline (2026-11-30): Artemis pins `ClassicOldSong/moonlight-common-c` @ `c9994368` (2025-09-01), 107 commits behind
upstream `moonlight-stream/moonlight-common-c`; app 55 commits behind `moonlight-stream/moonlight-android`.

## Protocol core (`moonlight-common-c`): upstream hardening, Oct–Nov 2026

| Upstream commit | Date | Topic | Status | Our commit | Notes |
|---|---|---|---|---|---|
| `bf712267` | 2026-11-11 | bound frame reassembly, reject missing SOF | todo | | malicious host → client memory safety |
| `970b0729` | 2026-10-23 | use-after-free of queued controller packets | todo | | |
| `2e18599b` | 2026-11-03 | validate STUN message length | todo | | |
| `134eee49` | 2026-11-03 | wait for a valid STUN response | todo | | |
| `e80a786a` | 2026-11-02 | ENet disconnects with short headers | todo | | |
| `41cedb89` | 2026-10-24 | only intercept ENet disconnects for our peer | todo | | |
| `aeba988e` | 2026-10-14 | RTSP parser rework | todo | | large; check conflicts with Artemis's 6 fork commits |
| `2b45ee9f` | 2026-11-13 | PKCS7 padding, 16-byte-aligned blocks | todo | | crypto correctness |
| `e64327c8` / `a0262e78` | 2026-11-13 | races in VideoDepacketizer / RTT info | todo | | |
| `4aa7ea4e` / `348d5d1e` | 2026-11-11 | double-close audio socket / leaks on queue shutdown | todo | | |
| `ff760406` | 2026-11-30 | enet submodule update | todo | | review enet changes |
| (rest) | 2025-07 → 2026-11 | remaining ~90 upstream commits | todo | | triage: security / bug / skip |

## Native libraries

| Item | Current | Target | Status | Notes |
|---|---|---|---|---|
| OpenSSL | 1.1.1q (2022, EOL 2023-09) | current (upstream uses 4.0.2) | todo | verify which APIs the native code uses |
| libopus | (check) | 1.6.1 as upstream | todo | |

## Published advisories

| Advisory | Component | Status | Notes |
|---|---|---|---|
| CVE-2023-42799 / 42800 / 42801 | moonlight-common-c | **fixed upstream, present** | no `strcpy` in the affected files at the pinned commit |
| CVE-2026-41210 (GHSA-5rvh-v25g-vrgv) | moonlight-qt H.264 SPS fixup | todo: check Android equivalent | Android fixes up SPS in Java (jcodec): memory-safe, but check for crash/ANR on crafted SPS |

## Java dependencies

| Dependency | Current | Upstream v12.2 | Status |
|---|---|---|---|
| OkHttp | 4.12.0 | 5.5 | todo |
| BouncyCastle | 1.81 | (check) | todo |
| jmDNS | 3.6.2 | (check) | todo |
| targetSdk / NDK | 34 / 27 | 36 / r29 | todo |

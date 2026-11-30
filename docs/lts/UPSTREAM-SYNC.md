# Upstream sync

## Remotes

- App: `artemis` = ClassicOldSong/moonlight-android (`moonlight-noir`), `moonlight` = moonlight-stream/moonlight-android.
- Protocol core: our fork of `moonlight-common-c` with remotes `classic` = ClassicOldSong/moonlight-common-c and
  `upstream` = moonlight-stream/moonlight-common-c.

Never push to upstream remotes.

## Watch

- moonlight-common-c and moonlight-android commits and advisories; moonlight-qt advisories (shared protocol bugs
  often show up there first, e.g. CVE-2026-41210); Artemis commits (take its fixes too).
- Planned: weekly workflow like apollo-lts's `advisory-watch.yml`, opening an issue per new advisory.

## Porting

1. Add a tracker row first.
2. Check the code path exists in our tree (Artemis changed input, video and pairing paths).
3. `git cherry-pick -x` into the right repo (common-c fork or app), or port by hand with `Backport-of: <sha>`.
4. PR, CI green, tracker + changelog updated.

## Known hot spots

- `moonlight-common-c`: Artemis's 6 fork commits (e.g. "send empty payload") vs upstream RTSP parser rework.
- App: `MediaCodecDecoderRenderer` (video/SPS), input/controller drivers, pairing (OTP), preferences UI.

## App sync log

### Phase 5 (2026-11-30): upstream Moonlight Android up to v12.2

Baseline: `git log --no-merges HEAD..moonlight/master` on the Phase 4 `master` lists **54** upstream commits Artemis
lacks. `moonlight/master` is the `v12.2` tag (`b48494cb`), so all 54 are in v12.2. The merge base is `27ded2ad`
(2024-11-14); upstream commits from early 2024 (NDK r27, 16 KB pages, libopus 1.5.2, …) are already in Artemis's
history.

Summary: **21 ported** (`git cherry-pick -x`; 14 identical, 7 adapted: see "How"), **1 already ported** (phase 4),
**1 already in Artemis**, **31 skipped** (25 translations, 1 language list, 2 AppVeyor, the version bump, the
common-c bump, 1 refactor).

"Identical" means the added and removed lines are the same as upstream's (checked by comparing the `+`/`-` lines with
CR stripped); context may differ. Artemis converted many Java and XML files to CRLF line endings, which git cannot
merge with upstream's LF patches. Those picks were applied with the CRLF kept, either by `git am` of a CRLF-converted
upstream patch or by hand. Each adapted commit explains its resolution in the message.

| Upstream | Subject | Result | How |
|---|---|---|---|
| `d46f5d43`, `d44432ed`, `bcd8c8f7`, `74164777`, `325bc334`, `16b6cf6e`, `c122bcd4`, `d3eb327f`, `2a0ccb88`, `9484275a`, `5835fb83`, `f827e96e`, `54e1f2a1`, `8a8efc0d`, `9869f312`, `19dc67eb`, `a7a424cf`, `f51be309`, `73d3180d`, `a75104f1`, `30d234d7`, `7ffde1e8`, `9d265502`, `6e15cc5f`, `03bdf30d` | Weblate translations (25) | skipped | translations, not platform/security; Artemis's string set differs. Candidate for a later translation sync |
| `9d8b073c` | Update SDK and AGP | ported as `fb1e39e0` | adapted: compileSdk 36→37, AGP 9.3.2, Gradle 9.7.1, `resValues`, release `proguard-android-optimize.txt`, no debug minify; upstream's `android.useAndroidX=false` not taken (Artemis uses AndroidX) |
| `1fa0e2a0` | Update NDK to r29 | ported as `86a621a8` | identical; CI NDK version changed to match in `22985418` |
| `b3a7e32a` | Update jMDNS and BouncyCastle dependencies | ported as `7af336fd` | adapted: from Artemis's 1.81 / 3.6.2 (not upstream's 1.77 / 3.5.9); exclude added to the existing packaging block |
| `9221a0ca` | Update Java compatibility to JDK 17 | ported as `22da4ead` | identical |
| `0dc4c4fe` | Update moonlight-common-c | skipped | protocol core comes from our own common-c fork (SECURITY-BACKPORTS.md); needs common-c API changes (µs timestamps, nanors, `LI_CTYPE_STEAM`) that the fork doesn't have |
| `c2e224eb` | Sync SDL joystick code with upstream | ported as `3b44bdd0` | adapted: Steam controller case dropped (`LI_CTYPE_STEAM` needs `0dc4c4fe`); Steam controllers stay "unknown" as before |
| `4b2221d3` | Target API level 36 | ported as `87eae84c` | identical; behaviour changes handled in `888f37c0`, see below |
| `3f114ac7` | Update AppVeyor config | skipped | AppVeyor CI, we use GitHub Actions |
| `583f662a` | Add Vendor 8BitDo to XboxOneController (#1461) | already in Artemis | Artemis already lists vendor `0x2dc8` |
| `3c6a0d12` | Fix rumble not working due to deprecated API call (#1454) | ported as `a354279c` | identical (CRLF) |
| `b9c5eddd` | Fix missing shift modifier for plus key (#1582) | ported as `4d74476f` | identical |
| `0711e236` | Update UI helper to not fail on Meta Quest devices (#1516) | ported as `69b4e248` | adapted: try/catch added around Artemis's existing null check |
| `280454fd` | Added Xbox Series S/X controller to Xbox One controller driver (#1478) | ported as `316b1d7f` | adapted: Artemis already had `0x02fe` and `0x0b12`; only `0x0b05`, `0x0b13` added (no duplicate init packets) |
| `578f38f6` | Fix AppVeyor CI | skipped | AppVeyor CI |
| `8d720748` | Fix Lint error | ported as `da7628c5` | identical (CRLF) |
| `3df0103a` | Remove unused code paths for < API 21 | skipped | refactor of the decoder (a known hot spot), not needed by the later picks |
| `68adf9ec` | Disable H.264 constraint and level_idc modifications on Oreo and later | ported as `0189326b` | identical lines, applied by hand (CRLF) |
| `6d4c64a5` | Disable producer throttling on the video surface | ported as `c7ac07e8` | identical |
| `8974dcda` | Add support for newer keycodes from Android 15 and 16 | ported as `d2e1b4e9` | identical lines, applied by hand (CRLF, different context) |
| `ad861490` | Suppress Lint warnings for using newer constants | ported as `eca337a5` | identical lines, applied by hand; annotation on Artemis's 3-argument `translate()` |
| `abde6021` | Fix crashes and ANRs in controller LED handling | ported as `c1fca5b3` | identical (CRLF) |
| `ddb674a9` | Add support for Android 16.1 keyboard capture | ported as `5a7317f3` | adapted: Artemis's merged catch blocks kept as one multi-catch |
| `31b70030` | Update to libopus 1.6.1 and openssl 4.0.2 | already ported | phase 4, `38af2a14` |
| `b55b4b6d` | Add entries for new languages | skipped | goes with the skipped translations |
| `5c0c2390` | Add (currently unused) justification for LNP | ported as `af14a5fa` | identical; string unused until local network permission is enforced |
| `4eb24a8d` | Enable core library desugaring to fix jmDNS on older Android versions | ported as `6f8a38fc` | adapted: dependency-list conflict only |
| `801dba1b` | Update to AGP 9.4.0 | ported as `e91a18eb` | identical |
| `98c12beb` | Update to OkHttp 5.5 | ported as `6db8287b` | identical |
| `b48494cb` | Version 12.2 | skipped | upstream's version number and store changelog; we have our own versions (DECISIONS 7) |

Our own commits in the same PR: `888f37c0` (edge-to-edge insets, see CHANGELOG), `22985418` (CI NDK/build-tools),
`1a3ac5e0` (unit tests compile against SDK 37).

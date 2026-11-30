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

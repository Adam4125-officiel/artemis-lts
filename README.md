# artemis-lts

**An unofficial, narrowly scoped maintenance fork of [Artemis](https://github.com/ClassicOldSong/moonlight-android)
("Moonlight Noir")**, the Android game-streaming client for [Apollo](https://github.com/ClassicOldSong/Apollo).

Artemis's last release (v20.2.6) dates from August 2025. Since then, upstream Moonlight has shipped a round of
protocol hardening and platform updates that Artemis doesn't have, and Artemis still bundles an end-of-life
OpenSSL 1.1.1. `artemis-lts` keeps Artemis's features and brings in:

1. **Security fixes** from upstream Moonlight (`moonlight-common-c` hardening, current OpenSSL and dependencies),
   tracked in [docs/lts/SECURITY-BACKPORTS.md](docs/lts/SECURITY-BACKPORTS.md).
2. **Platform updates** so it keeps installing and running on current Android versions.

Sister project: [apollo-lts](https://github.com/Adam4125-officiel/apollo-lts), the matching host.

> [!IMPORTANT]
> Not affiliated with or endorsed by ClassicOldSong (Artemis/Apollo) or the Moonlight project.
> **Status: paused (2026-11-30).** `v1.0.0-rc.1` is published, but Google Play Protect blocks installing it the
> normal way. See [docs/lts/PLAY-PROTECT.md](docs/lts/PLAY-PROTECT.md).

## Install

> [!CAUTION]
> Google Play Protect currently blocks installing Artemis LTS by tapping the APK ("App not installed" or "App
> blocked to protect your device"). Installing with `adb install` works. Details and status:
> The project is paused until then. If the block isn't lifted, the project stops at rc.1, with no stable release.
> [docs/lts/PLAY-PROTECT.md](docs/lts/PLAY-PROTECT.md).

Signed APKs are on this repo's [Releases page](https://github.com/Adam4125-officiel/artemis-lts/releases):
`ArtemisLTS-<version>-universal.apk` (any device, largest) or one per ABI (`arm64-v8a` for most phones,
`armeabi-v7a` for older/32-bit devices and many TV boxes). `-rc.N` versions are pre-releases.

Artemis LTS is a separate app (`com.limelight.noir.lts`, launcher name "Artemis LTS") signed with a different key
than Artemis, so it installs **alongside** Artemis and can't update it. Pair it once with your host.

**Signing certificate SHA-256** (every release APK is signed with this certificate):

```
F2:7B:D1:2C:53:F2:D9:FA:29:9B:22:73:70:0D:13:D6:17:50:65:90:C3:67:E3:9C:0F:09:20:AB:40:DF:4D:7A
```

To check an APK before installing, run `apksigner verify --print-certs ArtemisLTS-<version>-<abi>.apk` (Android SDK
build-tools): the `certificate SHA-256 digest` line must be this value (apksigner prints it in lower case, without
colons). On the device, [AppVerifier](https://github.com/soupslurpr/AppVerifier) can compare an installed app with
this fingerprint. `sha256sum -c SHA256SUMS` checks the downloaded files against the list in each release.

**Updates with [Obtainium](https://github.com/ImranR98/Obtainium):** add
`https://github.com/Adam4125-officiel/artemis-lts` as a GitHub source. Leave "include prereleases" off to get stable
releases only.

## Why this fork

See [docs/lts/ASSESSMENT.md](docs/lts/ASSESSMENT.md) for the maintenance and security assessment it's based on.

## Credits & license

All credit for Artemis goes to [ClassicOldSong](https://github.com/ClassicOldSong) and contributors, and for
Moonlight to the [Moonlight](https://github.com/moonlight-stream) team. Licensed under the GNU GPL v3, same as
upstream.

Artemis's original README: [docs/lts/UPSTREAM-README.md](docs/lts/UPSTREAM-README.md).

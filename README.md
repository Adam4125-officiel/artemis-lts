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
> **Status: planning.** No release yet; see [docs/lts/ROADMAP.md](docs/lts/ROADMAP.md).

## Install

_Not available yet._ Planned: signed APKs on this repo's Releases page. This build is signed with a different
key than Artemis, so it installs **alongside** Artemis (separate app). You pair it once with your host.

## Why this fork

See [docs/lts/ASSESSMENT.md](docs/lts/ASSESSMENT.md) for the maintenance and security assessment it's based on.

## Credits & license

All credit for Artemis goes to [ClassicOldSong](https://github.com/ClassicOldSong) and contributors, and for
Moonlight to the [Moonlight](https://github.com/moonlight-stream) team. Licensed under the GNU GPL v3, same as
upstream.

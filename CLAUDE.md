# CLAUDE.md — artemis-lts

Rules for any Claude session working in this repository. Read this fully, then `docs/lts/ROADMAP.md` (current
phase) and `docs/lts/DECISIONS.md` (don't reopen settled questions). `AGENTS.md` points here for other tools.

> **Status (2026-11-30): paused.** Waiting on a Google Play Protect appeal for `v1.0.0-rc.1`
> ([docs/lts/PLAY-PROTECT.md](docs/lts/PLAY-PROTECT.md)). Don't start new work unless the owner resumes the project.

## What this repo is

`artemis-lts` is an **unofficial, narrowly scoped maintenance fork** of
[Artemis](https://github.com/ClassicOldSong/moonlight-android) (branch `moonlight-noir`, "Moonlight Noir"), the
Android client for [Apollo](https://github.com/ClassicOldSong/Apollo), itself a fork of
[Moonlight Android](https://github.com/moonlight-stream/moonlight-android). Sister project of
[apollo-lts](https://github.com/Adam4125-officiel/apollo-lts) (the host side).

Goals, in priority order:
1. **Security:** bring in upstream Moonlight hardening (`moonlight-common-c`, Moonlight Android) and replace
   end-of-life native libraries (OpenSSL 1.1.1).
2. **Platform currency:** target SDK, NDK, AGP and dependencies kept current enough to install and run on new
   Android versions.
3. **Compatibility:** keep every Artemis feature working with Apollo and apollo-lts.

Everything else (new features, UI changes, refactors) needs the owner's explicit OK.

## Scope rules

- **No wholesale merges.** Port specific upstream commits; record each in `docs/lts/SECURITY-BACKPORTS.md` or
  `docs/lts/CHANGELOG.md`. Artemis is 555 commits ahead of upstream: a full merge is out of scope.
- **Protocol core:** the `moonlight-common-c` submodule points to our own fork of it. Upstream fixes are cherry-picked
  there (`git cherry-pick -x`), never by editing files in the submodule from the app repo.
- Keep diffs small; mark changes to upstream files with `// artemis-lts:` (Java/C) or `<!-- artemis-lts: -->` (XML).

## Compatibility rules (must never break)

- Artemis protocol extensions used by Apollo/apollo-lts (virtual display request, clipboard, server commands,
  permissions, OTP pairing) must keep working. Test against **apollo-lts** first.
- Never change the applicationId, the signing key or the data/pairing storage format after the first public
  release (DECISIONS). Changing them strands existing installs.

## Security rules

- Track every upstream fix and advisory in `docs/lts/SECURITY-BACKPORTS.md`, including "not applicable" with the
  reason. Never write "fixed" without saying what was verified.
- No exploit details in commits/issues/docs; link public advisories or commits.
- **APK signing key:** the release keystore exists only as a GitHub Actions secret in a protected `release`
  environment (owner = required reviewer) plus the owner's offline backup. Never generate, copy, print or store it
  outside an owner-requested setup or rotation. Losing it means installed users can never update again.

## The owner's devices are off-limits

Claude builds APKs (VM / CI) and writes test notes. The owner installs and tests on their devices. Never use adb on
the owner's devices unless explicitly asked for that session.

## Public repo hygiene

This repository is **public**. Never commit or paste personal data (names, emails, hostnames, device names, IPs,
tailnet names), secrets (keystores, passwords, tokens, pairing certificates), or **any personal context such as who
uses the app**. Describe test hardware generically ("Android 14 phone", "Android TV box").

## Git, CI and releases

- Remotes: `origin` = this repo, `artemis` = ClassicOldSong/moonlight-android, `moonlight` = moonlight-stream/
  moonlight-android. Never push to upstream remotes; never contact upstream without the owner's OK.
- Branch per change, PR into `master`, CI green before merge. The orchestrating session reviews security-relevant
  diffs before merging. Scan for leftover conflict markers before every push.
- Versions and releases: see `docs/lts/BUILD-AND-RELEASE.md` (RC pre-releases vs owner-tested stable, approval-gated
  signing).
- Follow the commit/PR attribution trailers your harness specifies.

## Docs must stay current

Every PR updates what it touches: `SECURITY-BACKPORTS.md`, `CHANGELOG.md`, `ROADMAP.md`, `DECISIONS.md`.
Fork docs live in `docs/lts/` only.

## Talking to the owner

English, concise, a recommendation rather than a survey. Ask before anything risky, irreversible or
outward-facing. Report failures and unverified assumptions plainly.

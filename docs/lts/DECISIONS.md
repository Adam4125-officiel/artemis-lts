# Decisions log

Newest last. Add a superseding entry instead of editing old ones.

| # | Date | Decision | Why |
|---|---|---|---|
| 1 | 2026-11-30 | Maintain a narrowly scoped fork of Artemis (`moonlight-noir`), same model as apollo-lts. | No Artemis release since 2025-08; missing upstream protocol hardening (Oct–Nov 2026) and still on EOL OpenSSL 1.1.1. See ASSESSMENT.md. |
| 2 | 2026-11-30 | No wholesale merges; port specific upstream commits. `moonlight-common-c` via our own fork of ClassicOldSong's fork. | Artemis is 555 commits ahead of upstream; the common-c fork is 6 ahead / 107 behind. |
| 3 | 2026-11-30 | Repos `artemis-lts` (app) and `artemis-lts-common-c` (our `moonlight-common-c` fork), both **public**, standalone (not GitHub forks) with full upstream history. | GPL, free CI; standalone repos avoid accidental PRs to upstream. |
| 4 | 2026-11-30 | **Side-by-side install:** new applicationId (`com.limelight.noir.lts`, final value set in phase 2) and app name "Artemis LTS". Never changed after the first public release. | Different signing key than Artemis, so in-place updates are impossible; side by side keeps Artemis usable while testing. Pair once. |
| 5 | 2026-11-30 | **Signing:** release keystore only as a secret in a GitHub `release` environment (owner = required reviewer) plus the owner's offline backup. | Same model as apollo-lts; losing the key strands every install. |
| 6 | 2026-11-30 | **Updates:** in-app check → download → verify signing certificate → system install prompt; releases also structured for Obtainium. | Android can't update silently without a store or root. |

## Proposed, pending owner decision

- **P5. Versioning:** own line starting at `21.0.0` (Artemis is 20.x), `-rc.N` pre-releases → owner-tested stable.
- **P6. AI depth features (LiteRT, OpenCV, ~315 MB of bundled depth models):** keep as-is for now, or make them an
  optional download / separate flavor to cut APK size and attack surface. Review what they process first.

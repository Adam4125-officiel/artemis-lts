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
| 7 | 2026-11-30 | **Versioning** (resolves P5): own version line starting at `v1.0.0`; `-rc.N` pre-releases, then owner-tested stable, same model as apollo-lts. | New applicationId, so no upgrade-path conflict with Artemis 20.x; consistent with apollo-lts. |
| 8 | 2026-11-30 | **3D mode** (resolves P6): keep it and its bundled 17 MB model for now. Before the first stable release, review the path from host video frames to the model, then decide. | The bundled model is only 17 MB, not the ~315 MB the assessment first reported, and keeping Artemis features is a goal. |

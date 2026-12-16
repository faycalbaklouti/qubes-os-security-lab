# Verification of the revised PR #15 (16 Dec 2026)

The record for the tree that ships, `b6937a1` (commit `b13bab7`), is the proof folder `proof-for-publish/QubesOS__qubes-builder-gentoo__15-detached-signature/`: README, 17 logs, 12 scripts and image layers. All its runs were made on that tree, on `main` `c668a71`, and on the fix reverted on top (`ece80e5`, script identical to `main`).

| Run | Tree | Result |
|---|---|---|
| B1 forged `.DIGESTS` | `main` | dummy extracted |
| B2 no `.asc` | fix | wget exits 8, nothing extracted |
| B3 forged `.DIGESTS` as `.asc` | fix | `not a detached signature`, nothing extracted |
| B4 real Gentoo `.asc` | fix | `BAD signature`, nothing extracted |
| B5 forged `.DIGESTS` | fix reverted | dummy extracted |
| B6, B7 stage3 named `-h`, `--help` | fix | `BAD signature`, nothing extracted |
| A1, A2 new container | `main`, fix | `No public key`, nothing extracted |
| qb prep, root GnuPG home exists | `main`, fix | real stage3 verified and extracted, stop at the Portage step |
| qb prep, new container | `main`, fix | `No public key`, nothing extracted |
| mirror gentoo.osuosl.org | fix | real stage3 verified and extracted, stop at the Portage step |

Earlier runs, kept in the lane only (`tmp/work/e2e/logs*`, `tmp/work/qb/*-prep-*.log` on aws2):

- First rewrite, tree `3d495b3`: the same arms passed. But runs D3 and D4 showed a stage3 named `-h` or `--help` bypassing it: gpg printed its help and exited 0. Shape round 1 caught it, and it is fixed in `b6937a1`.
- Harness mistakes are listed in NOTES.md.

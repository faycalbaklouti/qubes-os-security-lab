# RESUBMIT-V3-builder-gentoo: lane notes

WORKING: RESUBMIT-V3-builder-gentoo - investigation, code, proof, councils (PR #15)

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-16T03:48:07Z
guide read: qubes-builder-gentoo has no guide under qubes-code-quality/references/repos/ (none on the lab host's STYLE-*/repos/ either). Read instead: families/build-ci.md and the closest sibling guide, repos/qubes-builder-archlinux.md, 2026-12-16T03:48:07Z
writer model: Claude Opus 5.5 (anthropic/claude-opus-5-5; PI_MODEL=claude-opus-5-5, PI_PROVIDER=anthropic). The writer gate moved this lane off Fable 5.2 (family.note 2026-12-16T03:30:16Z). No context compaction so far.
PR head read: 5c2610a7e874e20bcc5ab2759721cc1f8283ed2c (GITHUB-SNAPSHOT taken_at 2026-12-16T03:03:15Z), base main c668a7141f33dcf48314ce69541f9b95260cad68 (fresh clone 03:36 UTC: main unchanged)

## Owner and duplication (C1.2, C3.7)

- Owner: the stage3 block of `prepare-chroot-base` (download, check, extraction as root).
- `gpg $GPG_OPTS --verify`: 3 places on base, 3 on head. Hash parsing (`awk`/`sha512sum`): 1 on base, 0 on head.
- Changed non-test lines: 8 (2 added, 6 removed). `style-check --kind shape`: 0 failures, 0 warnings.

## Size (C3.8, C6.4)

- Old PR head `5c2610a` against `main`: `2 files changed, 13 insertions(+), 5 deletions(-)`.
- Plan round 1 to patch round 2: the code was written in between (one commit, `1 file changed, 2 insertions(+), 6 deletions(-)`).
- Patch round 2 to the shape round: unchanged (commit message reworded only; tree `3d495b31614cbbc18c0e59f12e6aa3ce526c0b1c` throughout).

## Triage of findings (C3.8)

- Round 1 (plan), 3 blocking points: (a) the entry point and verification plan, changed in the plan and run; (a) no run with modified code counts, applied; (a) two fold tiers, applied in FACTS.md. Non-blocking: HTTPS dropped, as (c), a tracker note; the rest (a) or agreed.
- Round 2 (patch): clean; message-only rewording, (a).
- Found while verifying: the keyboxd fail-closed in new builderv2 containers, as (c): also on `main`, tracker note `PR-15/tracker-notes/gpg-keyboxd-fresh-home.md`, not folded in. The Portage listing failure, as (c): also on `main`, tracker note.

## Harness mistakes, not results (not published)

- First attack batch (5 runs): the web-server reader in `attack-run.sh` lost its pipe, and the runs had no GnuPG home; superseded by A1-A2 and B1-B5.
- Live runs L1 and L2 without `--privileged`: tar couldn't create the device nodes of a real stage3; replaced by the qb runs through the real entry point. L3 rerun with `--privileged`.
- First GnuPG-home layer: it froze keyboxd's lock files into the image, so both trees failed at the key import; rebuilt with `gpgconf --kill keyboxd`, and both trees rerun. Logs kept in the lane dir as `*-stalelock.log`.

## Lab hygiene

- No VM or qube used. Podman containers of my images: all removed (`--rm`; one leftover removed by hand). Loop devices left by `prepare-image` after failed runs: detached by `prep-runs.sh` after each run (two from the first pair detached by hand). None of mine attached at the end.

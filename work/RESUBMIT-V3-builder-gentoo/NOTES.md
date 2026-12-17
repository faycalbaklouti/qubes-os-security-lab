# RESUBMIT-V3-builder-gentoo: lane notes

WORKING: RESUBMIT-V3-builder-gentoo - investigation, code, proof, councils (PR #15)

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-16T03:48:07Z
guide read: qubes-builder-gentoo has no guide under qubes-code-quality/references/repos/ (none on the lab host's STYLE-*/repos/ either). Read instead: families/build-ci.md and the closest sibling guide, repos/qubes-builder-archlinux.md, 2026-12-16T03:48:07Z
writer model: Claude Opus 5.5 (anthropic/claude-opus-5-5; PI_MODEL=claude-opus-5-5, PI_PROVIDER=anthropic). The writer gate moved this lane off Fable 5.2 (family.note 2026-12-16T03:30:16Z). No context compaction so far.
PR head read: 5c2610a7e874e20bcc5ab2759721cc1f8283ed2c (GITHUB-SNAPSHOT taken_at 2026-12-16T03:03:15Z), base main c668a7141f33dcf48314ce69541f9b95260cad68 (fresh clone 03:36 UTC: main unchanged)

## Owner and duplication (C1.2, C3.7)

- Owner: the stage3 block of `prepare-chroot-base` (download, check, extraction as root).
- `gpg $GPG_OPTS --verify`: 3 places on base, 3 on head. Hash parsing (`awk`/`sha512sum`): 1 on base, 0 on head. `pushd`/`popd` pairs: 2 on base, 1 on head (Portage keeps its own for `md5sum -c`).
- Changed non-test lines: 10 (2 added, 8 removed). `style-check --kind shape`: 0 failures, 0 warnings.

## Size (C3.8, C6.4)

| Point | `git diff --shortstat` against `main` |
|---|---|
| Old PR head `5c2610a` (Gemini) | 2 files changed, 13 insertions(+), 5 deletions(-) |
| First rewrite `5ef679a`/`e8f26a1`, tree `3d495b3` (patch round 2 clean, shape round 1 shrink) | 1 file changed, 2 insertions(+), 6 deletions(-) |
| Final `b13bab7`, tree `b6937a1` | 1 file changed, 2 insertions(+), 8 deletions(-) |

The step from the first rewrite to the final tree adds no line: the two extra deleted lines are `pushd`/`popd`.

## Triage of findings (C3.8)

- Plan round 1, 3 blocking points, each (a): the entry point and verification plan were changed in the plan and run; no run with modified code counts, applied; two fold tiers, applied in FACTS.md. Non-blocking: HTTPS dropped, as (c), a tracker note; the rest (a) or agreed.
- Patch round 2: clean; message-only rewording, (a).
- Shape round 1, 1 blocking point (Gemini 4 Neon): bare file names after `pushd` let a stage3 named `-h` or `--help` in the unverified list bypass the check, because gpg printed its help and exited 0. Reproduced before the change (lane logs D3, D4). (a): fixed in the owner with full paths, `pushd`/`popd` removed, no new branch. Its non-blocking point (say why in the commit message), (a). GPT 6.3 Astra returned an empty answer: not counted.
- Found while verifying: the keyboxd fail-closed in new builderv2 containers, as (c): also on `main`, tracker note `PR-15/tracker-notes/gpg-keyboxd-fresh-home.md`, not folded in. The Portage listing failure, as (c): also on `main`, tracker note.

## Harness mistakes, not results (not published)

- First attack batch (5 runs): the web-server reader in `attack-run.sh` lost its pipe, and the runs had no GnuPG home; superseded.
- Live runs L1 and L2 without `--privileged`: tar couldn't create the device nodes of a real stage3; replaced by the qb runs through the real entry point. The mirror run was rerun with `--privileged`.
- First GnuPG-home layer: it froze keyboxd's lock files into the image, so both trees failed at the key import; rebuilt with `gpgconf --kill keyboxd`, and both trees rerun.
- All published runs were redone on the final tree with role-named worktrees (`final-runs.sh`).

## Lab hygiene

- No VM or qube used; no private nested lab booted. Podman containers of my images: all removed (`--rm`; one leftover removed by hand). Loop devices left by `prepare-image` after failed runs: detached by `prep-runs.sh` after each run (two from the first pair detached by hand); none of mine attached at the end (`final-runs.sh`: "loop devices left: 0").
- Local podman images built by this lane: `localhost/qubes-builder-fedora:12fc331` (failed build, dangling layers), `localhost/qubes-builder-fedora-gentoo:12fc331`, `-sudofix`, `-sudofix-gnupghome`; removed at the end of the lane.


# Run of 17 Dec 2026: switch to sqv (DemiMarie, 17 Dec 00:15 UTC)

WORKING: RESUBMIT-V3-builder-gentoo - plan, code, proof, councils (PR #15 to sqv, qubes-builderv2 image PR, reply)

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council, qubes-maintainer-review (skimmed for posting rules) 2026-12-17T00:47:20Z
guide read: qubes-builderv2 (references/repos/qubes-builderv2.md) and families/build-ci.md 2026-12-17T00:47:20Z; qubes-builder-gentoo still has no guide (none under references/repos/ or STYLE-*/repos/), so the family guide's template-content notes apply
writer model: Claude Opus 5.5 (PI_MODEL=claude-opus-5-5, PI_PROVIDER=anthropic). No context compaction so far.
PR head read: b5756abc3267641322f100f8f8ea9de3ed593229 (tree b6937a1, the 16 Dec revision, pushed and signed by the judge), base main c668a71 (unchanged since 2023-11-01). Thread read live (anonymous API, 00:2x UTC): DemiMarie 14 Dec 16:53, ours 14 Dec 19:20, ours 16 Dec 09:11, DemiMarie 17 Dec 00:15 ("`sequoia-sqv` in the images is a good idea."). No comment without a disclosure line from our account, so the user posted nothing by hand.
builderv2 main read: a2cc57b (2026-12-16, merge of PR 276), lab clone fetched 2026-12-17T00:47:20Z.

## Duplicate search (before any code)
- qubes-builderv2: search "sqv" -> #97, #107 (closed); "sequoia" -> #97, #103, #107, #165, #230 (all closed, about fetch/verify-file). Open PRs (6): #272 (ours, sign_rpm), #271 (Arch devtools), #245 (Guix), #218 (podman host deps, adds sqv to new host lists only), #209 (Gentoo CI, example config + a key), #193. None adds sqv to an executor image.
- qubes-issues: "sqv" (10 hits) and org-wide "sequoia-sqv" (12 hits): nothing about the executor images.
- Our records: docs/submissions.md lists #15 and builderv2 #272-#274 only; judge queue: only the done #15 items and REPLY-GENTOO-15.
- Result: no duplicate; the builderv2 change is new.


## Owner, duplication and size (17 Dec; C1.2, C3.7, C3.8, C6.4)
- Owner: the stage3 and Portage blocks of `prepare-chroot-base`. One key path variable `GENTOO_KEYRING`, used by both `sqv` calls.
- `gpg $GPG_OPTS --verify`: 3 places on main, 1 on the head (binhost). `sqv --keyring`: 0 on main, 2 on the head. GnuPG import of the Gentoo keys: 1 on main, 0 on the head. Hash parsing: 1 on main, 0 on the head.
- `git diff --shortstat main`: 16 Dec head 1 file +2 -8; this revision 3 files +317 -432 (script +4 -11, against the 16 Dec head +3 -4; the rest is the key file). Unchanged through rounds 2 and 3 (message-only edits). builderv2: 3 files +3, unchanged through its rounds.
- ShellCheck (-e SC1117): main 9 findings, commit 1 9, commit 2 6 (3 fewer SC2086, no new kind).

## Triage of council findings (C3.8: a fixed in the owner, b new branch only if reproduced, c tracker item, d rejected)
- Plan round 1 (Gemini 4 Neon, 5 blocking): builderv2 tag feat:low (a); two commits instead of three (a); GnuPG home per arm named, arm F1 added (a); DSA-1024 probe run, sqv refuses it (a); trailer order and fold layout (a). Non-blocking: readlink -f rejected (d: no caller passes a relative path); "--" added (a); title updated (a); expiry sentence fixed (a); T2/T3, shellcheck, symlinks (a); wording (a).
- #15 patch round 2 (GPT 6.3 Astra, 3 blocking): claim scope (a, message); Manifest object (a, message); end-to-end results (a, runs done). Non-blocking wording (a), the rest agreed.
- #15 patch round 3 (GPT 6.3 Astra, clean): line wrapping rejected (d: the file has no continuation lines, 18 lines over 80 columns, up to 139); message wording (a); provenance note (a); test limits into FACTS (a).
- #15 shape round 1 (GPT 6.3 Astra): ship on tree 0178146, nothing to remove.
- builderv2 patch round 1 (GPT 6.3 Astra, 1 blocking): mock image, Qubes executor list and a normal Gentoo run (a, runs done); wording (a).
- builderv2 patch round 2 (Gemini 4 Neon, clean): one wording point (a). Shape round 1 (Gemini 4 Neon): ship on tree c73edfb.
- Prose rounds: cut-only, clean; #15 needed one restoration (the "I showed this" security-grounds sentence that a cut removed).

## Harness mistakes this run (not results)
- A monitor with a 90-minute deadline was refused (the cap is 60 minutes), so no arm ran then; restarted with 60 minutes.
- The first `sed` of the test-only listing commit lost the backslashes; amended to the tracker note's exact line before any qb run.
- The first DSA-1024 probe was refused for its SHA-1 self-signature, not the DSA rule; redone with SHA-512 throughout.
- My fact sheet first said "nothing was extracted" for all refused files, which is false for the Portage arm (the real stage3 is extracted there); corrected, and the cut round removed the clause from the chosen draft.

## Lab hygiene (17 Dec)
- No VM or qube left. The disposable on perf3bm (default-dvm) was removed by qvm-run ("qubes left over: none"), and the payload copied to that dom0 was deleted. No package swap, so no LOCK.
- All podman containers ran with --rm; the qb runner removed the two executor containers and detached two loop devices; none left (losetup: 0).
- Images built here and removed: qb-fedora-sqvtest:a2cc57b-stock, :5cfbced-sqv, :5cfbced-sqv-sudofix, qb-fedora-mock-sqvtest:5cfbced-sqv; the pulled fedora:43 removed too. Scratch under tmp/work: 36 MB.

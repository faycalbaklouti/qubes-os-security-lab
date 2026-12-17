# RESUBMIT-V3-builder-gentoo: summary of the 17 Dec 2026 run

This run answers DemiMarie on QubesOS/qubes-builder-gentoo#15 (17 Dec 00:15 UTC: "`sequoia-sqv` in the images is a good idea.") with a qubes-builderv2 companion PR, a revision of #15 that moves its checks to `sqv`, and one short reply. It ran from 00:19 to 02:00 UTC on Claude Opus 5.5 (`anthropic/claude-opus-5-5`). Nothing was pushed, posted or mailed. The 16 Dec run's summary is `SUMMARY.prev-20261216.md`.

| PR | Keep or rewrite | Commits | Diff against the base, before and after | Tests | Proof | Queue item |
|---|---|---|---|---|---|---|
| [QubesOS/qubes-builder-gentoo#15](https://github.com/QubesOS/qubes-builder-gentoo/pull/15) `[sec:low]` | rewrite, as the maintainer side asked: `sqv` with current Gentoo keys | 2, unsigned: `6ae2679` keys (tree `0aada69`), `70ce1fc` check (tree `0178146`) | 1 file +2 -8 (16 Dec head `b5756ab`) to 3 files +317 -432 (script +4 -11, the rest the key file) | No test suite or lint job in the repository, so no test commits. 17 container arms, 2 `qb template prep` runs, ShellCheck 9 to 6 | `proof-for-publish/QubesOS__qubes-builder-gentoo__15-sqv/` | `JUDGE-QUEUE/items/RESUBMIT-V3-builder-gentoo-PR-15-sqv.json` (pr-revision, `depends_on` the builderv2 PR, `fill_links`) |
| new: [QubesOS/qubes-builderv2](https://github.com/QubesOS/qubes-builderv2) `[feat:low]`, "Install 'sequoia-sqv' in build container" | new companion PR | 1, unsigned: `3cc7817` (tree `c73edfb`) on `main` `a2cc57b` | none to 3 files +3 | stock, patched and mock image builds; the executor list in Fedora 43; `sqv` in a Qubes OS 4.3.2 disposable; the qb runs | same folder | `JUDGE-QUEUE/items/RESUBMIT-V3-builder-gentoo-builderv2-sqv-pr.json` (new-pr, branch `install-sequoia-sqv`) |
| reply on #15 to DemiMarie | n/a | n/a | n/a | n/a | n/a | `JUDGE-QUEUE/items/RESUBMIT-V3-builder-gentoo-PR-15-sqv-reply.json` (comment, `depends_on` both, `fill_links`) |

All three items carry `"priority": "maintainer"`. The apply order is the builderv2 PR, then the #15 revision, then the reply. `links_step.py` fills `BUILDERV2_PR_URL` in the last two from the first item's done marker.

## What changes, and why

- qubes-builderv2: `sequoia-sqv` goes into `dockerfiles/fedora.Dockerfile`, `dockerfiles/fedora-mock.Dockerfile` and `dependencies-fedora-qubes-executor.txt`, which the two ansible roles read through symlinks. These are the files of marmarek's `3691fd8` ("Install 'hostname' in build container"). The host lists already had `sqv`, and `fetch/scripts/verify-file` runs on the host, so no executor image carried it.
- #15, commit 1: `keys/gentoo-release.asc.20200704` (version 20200704 of Gentoo's `sec-keys/openpgp-keys-gentoo-release` file, fepitre's `4ca299e`; its four keys expired in 2020 and 2022) becomes version 20260125, byte for byte, with the keys expiring on 2028-07-01. The SHA512 of the distfile matches the Gentoo Manifest, from two Gentoo hosts. The fingerprints match Gentoo's list and keyserver.ubuntu.com.
- #15, commit 2: the stage3 is verified against its detached `.asc` (the #11386 fix), and both checks use `sqv --keyring <file> -- <sig> <file>`. The Gentoo keys are no longer imported into GnuPG. The binhost check keeps gpg: its key has SHA-1 self-signatures, which Fedora's `sqv` policy refuses, and nobody asked for it.
- Duplicate search: none (NOTES.md). The pushed gpg commit `b5756ab` is replaced, not kept under the new ones (plan round 1).

## Verification (proof README, all on the final trees)

| Run | Tree | Result |
|---|---|---|
| A1 forged `.DIGESTS`, root GnuPG home created before the build | `main` | dummy extracted (`Good signature ... [expired]`) |
| A2 to A5: real `.asc`, no `.asc`, forged file as `.asc`, stage3 named `--help` | final | refused, nothing extracted |
| A6 forged `.DIGESTS` | fix reverted | dummy extracted again |
| A7 real files, stock image | final | `sqv: command not found`, nothing extracted |
| T1, T2, T3: tampered stage3, tampered snapshot, wrong `.gpgsig` | final | refused (`Message has been manipulated`); the refused file is not extracted |
| F1 real files, new container | `main` | `No public key` (keyboxd), nothing extracted |
| R1, C1 real files, home created before | `main`, commit 1 | gpg verifies both (R1 with `[expired]`), both extracted |
| R2 real files, new container | final | `sqv` verifies both, both extracted |
| R3 real files with the 2020 key file | final | `Expired on 2022-01-01`, nothing extracted |
| L1, L2 live distfiles.gentoo.org and gentoo.osuosl.org | final | stage3 verified and extracted, then the separate listing bug stops at Portage |
| `qb -t gentoo-minimal template prep` (test-only listing fix) | `main`, final | `main`: `No public key` after 10 s; final: both verified and extracted, `emerge-webrsync`, stopped at `>>> Emerging (1 of 31)` after 95 s |
| images | builderv2 | stock without `sqv`; patched and mock with `sequoia-sqv-1.3.0-6.fc42`; the Fedora 43 list resolves (35 packages); in a Qubes disposable, `sqv` 1.5.0 verifies and refuses a tampered copy |
| DSA-1024 | image | `sqv` refuses a DSA-1024 signature, gpg accepts it; `sq inspect` marks Gentoo's DSA key invalid |

Environment: podman 4.9.3 on aws2, KSM on (nothing depends on timing or memory). aws3, aws4 and e2e1 didn't answer on SSH. The Qubes disposable ran on perf3bm (Qubes OS 4.3.2, default-dvm on fedora-44-xfce, no net qube, so the RPM was copied in). Not tested: a full template build, and a build with the Qubes executor.

## Council record (lab host `COUNCIL/`; every round has SUMMARY.md and RESPONSES.md)

| Round | Kind | Artifact | Critic (actual model) | Result |
|---|---|---|---|---|
| `RESUBMIT-V3-builder-gentoo-PR-15-sqv/round-1` | plan (both PRs and the reply) | PLAN.md | Gemini 4 Neon (GPT 6.3 Astra empty, not counted) | blocking, 5 points, answered |
| `...-PR-15-sqv/round-2` | patch | #15 diff and messages | GPT 6.3 Astra | blocking, 3 points, answered |
| `...-PR-15-sqv/round-3` | patch | the same, with results | GPT 6.3 Astra | clean |
| `...-PR-15-sqv-shape/round-1` | shape | tree `017814670ccb40beff6083983e95e02f91ef5033` | GPT 6.3 Astra | ship, `TREE` recorded |
| `...-builderv2-sqv/round-1` | patch | builderv2 diff and message | GPT 6.3 Astra | blocking, 1 point (evidence), answered |
| `...-builderv2-sqv/round-2` | patch | the same, with results | Gemini 4 Neon (GPT failed) | clean |
| `...-builderv2-sqv-shape/round-1` | shape | tree `c73edfb3137a0aaf46b981693fb4743871b6f672` | Gemini 4 Neon (GPT failed) | ship, `TREE` recorded |
| `...-builderv2-sqv-prose/round-1` | prose, cut-only | body and title | GPT 6.3 Astra | clean; the cut text is taken as is |
| `...-PR-15-sqv-prose/round-1` | prose, cut-only | body and title | GPT 6.3 Astra | clean; the cut text plus one restored security-grounds sentence |
| `...-PR-15-sqv-reply/round-1` | reply, cut-only | reply | GPT 6.3 Astra | clean; the cut text, with the disclosure line reworded afterwards |

## Style check (every WARN answered)

- #15 body (`--kind pr-body`, with the title): 0 failures, 2 warnings. T6 on "The fix needs ...", the writer's wording, which the cut round kept (rewording is no cut). S6 on the disclosure sentence, which must name who found, wrote, reviewed and tested. 300 visible words, long for this repository (information only).
- builderv2 body: 0 failures, 2 warnings. The lead names `sqv` because the PR is about that one package. S6 on the disclosure sentence, as above. 125 visible words.
- Reply (`--kind reply`): 0 failures, 1 warning. W12 on two possessives in the cut sentence about the binary host key, kept for the same reason.
- Commit messages (3) and both branches (`--kind shape`): 0 failures, 0 warnings. Proof README (`--kind issue`): 0 failures, 0 warnings.

## Models per step (this session's transcript: all 150+ assistant messages `anthropic/claude-opus-5-5`; council and writer records)

| Step | Model |
|---|---|
| Finding | unknown (attribution record: the 9 to 12 Dec audit passes) |
| Verification | Claude Opus 5.5 (L8, 12 Dec); Claude Fable 5.2 (14 Dec sqv probe); Claude Opus 5.5 (this lane, 16 and 17 Dec, every run on the proof page) |
| Code (both PRs, commit messages) | Claude Opus 5.5 (this lane; commit 2 keeps the approach of the 16 Dec commit by Claude Opus 5.5 in this lane, whose session file has 190 assistant messages, all Opus 5.5) |
| Plan, DECISION, FACTS, proof page, RESPONSES, this file | Claude Opus 5.5 |
| Texts | #15 body: prose_writer.py on Claude Opus 5.5 (third of four drafts), cut by GPT 6.3 Astra. builderv2 body: prose_writer.py on Claude Fable 5.1 and Claude Opus 5.5, cut by GPT 6.3 Astra. Reply: prose_writer.py on Claude Opus 5.5, cut by GPT 6.3 Astra. Disclosure sentences: Claude Opus 5.5 |
| Reviews | Gemini 4 Neon (plan, builderv2 patch round 2 and shape); GPT 6.3 Astra (#15 patch rounds 2 and 3, #15 shape, builderv2 patch round 1, all prose and reply rounds) |
| Kind judgement | #15 `sec:low` as before (SEC-KIND-SWEEP sec:mid by GPT 6.3 Astra with the Gemini 4 Neon fallback; SEC-KIND-XFAM sec:low by Claude Opus 5.5; kept by this lane); builderv2 `feat:low` (Gemini 4 Neon in plan round 1, accepted by Claude Opus 5.5) |

## For the judge and the orchestrator

- Publish the proof folder once; the permalink replaces `PROOF_URL` in both bodies. All 48 files pass the tracker's `git check-ignore`. The pipeline adds the model table from the items' `models` fields.
- Pacing: the builderv2 PR is `[feat:low]`, and our QubesOS/qubes-builderv2#272 is open without a maintainer reply. This PR is the dependency of the security fix in #15 that DemiMarie asked for, and the resume note asked for it. The item says so; the judge decides.
- Queue IDs: the #15 item is `RESUBMIT-V3-builder-gentoo-PR-15-sqv`, because `RESUBMIT-V3-builder-gentoo-PR-15` has a done marker from 16 Dec and the executors skip done IDs.
- No `reply_file` in the revision item: the reply is its own item, so it can link the builderv2 PR after both are applied. It uses the parenthesised disclosure, which `style-check --kind reply` requires (the colon form in the brief fails there).
- Follow-up, not queued here: our QubesOS/qubes-issues#11386 still says "Fix: QubesOS/qubes-builder-gentoo#15 downloads over HTTPS and reads hashes only from verified signed output. At 5c2610a, ...". That describes the head replaced on 16 Dec. After this push it should say that #15 verifies the stage3 and the Portage snapshot against Gentoo's detached signatures with `sqv` and needs the qubes-builderv2 PR. That's text of the issues lane.
- Known separate bug, tracker note `PR-15/tracker-notes/portage-snapshot-listing.md`: every Gentoo build stops at the Portage snapshot download, `main` included. The qb runs carried its one-line fix as a test-only commit, named in the body.

## Deviations and weak points

- The #15 body took four writer runs. Draft 1 named code in its lead and failed the attacker check. Draft 2 dropped who is affected. Draft 4 failed the "what was shown" check and was ambiguous. Draft 3 is used. My fact sheet had one imprecise clause ("nothing was extracted"), which the cut round removed after a fact-check note.
- The #15 body is 300 visible words, long for this repository.
- The patch councils ran on commit messages that were reworded between rounds; the trees never changed after the first patch round.
- The tests ran in podman on aws2, where KSM is on, because the KVM hosts didn't answer. The Qubes executor check is a disposable with an offline RPM install, not a builderv2 build.
- The qb runs used two test-only changes, the sudo setting and the listing fix. Both are named on the proof page.

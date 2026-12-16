# QubesOS/qubes-gentoo#41: Portage builds an older signed release under the requested version

Portage builds an older Qubes-signed release under the requested version when the Git server points the requested tag at that release. This page holds the tests for the fix in QubesOS/qubes-gentoo#41, for the bug in QubesOS/qubes-issues#11387.

On `release4.2` the overlay's signature check accepts such a moved tag, and Portage installs the older code. With the fix, the build stops in `src_prepare`. Reverting the fix brings the old behaviour back. The fix is one commit with tree `3a34d48e68638974edfc95607c21bf510a1679ee`.

## What ran

Each case ran Portage on `app-emulation/qubes-gui-common-4.2.5`, the smallest Qubes package in the overlay. Its ebuild runs the signature check from `src_prepare`, like the other 13 ebuilds. The two releases used:

| Tag | Tag object | Commit |
|---|---|---|
| `v4.2.5` | `57e2db2e` | `d15181d0` |
| `v4.2.2` | `bd280d23` | `21fab27f` |

Three overlay versions, each a plain export of its tree (`make-arms.sh`):

| Version | Tree | Eclass sha256 |
|---|---|---|
| stock | `release4.2` at `b166e17` | `8ef7f0dc...` |
| fix | `3a34d48e`, from commit `10ff3f4` | `06c2f7c7...` |
| reverted | the fix and its `git revert`, which is the stock tree | `8ef7f0dc...` |

The final commit has the same tree as `10ff3f4`. Only its message changed.

Git sources for `v4.2.5`, each with the full upstream history:

| Source | What it serves |
|---|---|
| `genuine` | github.com/QubesOS/qubes-gui-common unmodified, or a mirror clone of it |
| `lw` | `v4.2.5` as a lightweight tag on the `v4.2.2` commit |
| `obj` | `v4.2.5` pointing at the signed `v4.2.2` tag object |
| `unsigned` | an unsigned annotated tag named `v4.2.5` on the `v4.2.2` commit |
| `live-signed` | the default branch at the `v4.2.5` commit, for a live ebuild |
| `live-unsigned` | the default branch at an unsigned commit on top of `v4.2.5` |

The live cases used a local `-9999` copy of the ebuild. Such an ebuild verifies the branch head instead of a release tag. Each run set its source with git-r3's `EGIT_MIRROR_URI` and used its own `EGIT3_STORE_DIR`. Every log shows where git-r3 fetched from and which object it checked out.

The same script (`run-arms.sh`) ran on two Gentoo systems:

- A qube from the `gentoo-minimal` community template on bare-metal Qubes OS 4.3.2. The template was imported on 12 Dec from `qubes-template-gentoo-minimal-4.2.0-202311241320`. The template has Portage 3.0.51, git 2.41.0 and GnuPG 2.2.41 on the 17.1 systemd profile. The qube had no network, so its unmodified source was the mirror clone. Logs: `template-run.log` and `template-runs/`.
- A current Gentoo stage3 container with the Portage tree of 15 Dec 2026. The container has Portage 3.0.83, git 2.56.1 and GnuPG 2.5.24 on the 23.0 profile. The container fetched the unmodified source from github.com. Logs: `stage3-run.log` and `stage3-runs/`.

## Results

Both systems gave the same result in every case. "Accepted" means `ebuild ... clean prepare` printed `>>> Source prepared.` with rc=0. "Refused" means it stopped with `Signature verification failed!` and rc=1.

| Case | stock | fix | reverted |
|---|---|---|---|
| `genuine` | accepted | accepted | |
| `lw` | accepted | refused | accepted |
| `obj` | accepted | refused | accepted |
| `unsigned` | refused | refused | |
| `genuine`, commit override to the `v4.2.2` commit | accepted | refused | |
| `live-signed` | accepted | accepted | |
| `live-unsigned` | refused | refused | |

The commit override set `EGIT_OVERRIDE_COMMIT_QUBESOS_QUBES_GUI_COMMON` to the `v4.2.2` commit.

Three cases also ran a full `emerge --oneshot =app-emulation/qubes-gui-common-4.2.5`. After each, a small program compiled against the installed `qubes-gui-protocol.h` printed its protocol version. The 4.2.2 header says 1.6, and the 4.2.5 header says 1.7.

| Full emerge | Result |
|---|---|
| stock, `lw` | installed `qubes-gui-common-4.2.5` with protocol 1.6, the 4.2.2 code |
| fix, `lw` | stopped in `src_prepare`, nothing installed |
| fix, `genuine` | installed `qubes-gui-common-4.2.5` with protocol 1.7 |

The other cases stopped after `src_prepare`, the phase that runs the check.

The server can't get past the check with a tag it signed itself: the `unsigned` case is refused with and without the fix. So it can only pick among releases the Qubes developers signed.

## The reproducer from QubesOS/qubes-issues#11387

`issue-repro.sh` runs the issue's steps on qubes-core-agent-linux with both eclass versions. Its output is in `issue-repro.log`.

| Steps | stock | fix |
|---|---|---|
| moved `v4.2.38`, default branch checked out, as the issue does | rc=0 | `die: Signature verification failed!` |
| moved `v4.2.38` checked out, as git-r3 does | rc=0 | `die: Signature verification failed!` |
| upstream `v4.2.38` checked out | rc=0 | rc=0 |

The fixed check looks at the checked-out commit, because Portage builds that commit. With the default branch checked out, it also refuses the upstream tag, as the first section of `issue-repro.log` shows. Portage always runs the check in the checkout of the requested tag.

## Must keep working

- An unmodified release still builds and installs, from github.com and from a mirror.
- Live ebuilds give the same result as stock for a signed and an unsigned branch head.
- The other 13 ebuilds call the same function in the same way, from `src_prepare`.

## Not covered

- I built only `qubes-gui-common`, not the other 13 packages.
- The qube fetched over `file://` from mirror clones, since it had no network. The container fetched from github.com.
- I didn't build a template with qubes-builder-gentoo.
- All runs used git-r3's default clone type, `single`.
- The template's November 2023 Portage tree prints `Invalid implementation in PYTHON_COMPAT: python3_13` for qubes-db during dependency calculation. The message appears for stock and fix alike and is unrelated to this change.

## Gentoo templates in the Qubes OS repositories

The log `template-repos-r4.3.log` lists every template package in the four R4.3 template repositories on 16 Dec 2026: community and ITL, each stable and testing. None of them is a Gentoo template. Only Portage builds from this overlay run the check, so only people who build or update a Gentoo template are affected.

## Files

| File | What it is |
|---|---|
| `make-arms.sh`, `make-arms.log` | how the overlay versions and Git sources were made |
| `run-arms.sh` | the Portage runs: `run-arms.sh <dir> <log dir>`, with `GENUINE=genuine` on a system without network |
| `template-run.log`, `template-runs/` | the `gentoo-minimal` qube on Qubes OS 4.3.2 |
| `stage3-run.log`, `stage3-runs/` | the Gentoo stage3 container |
| `issue-repro.sh`, `issue-repro.log` | the issue's steps with both eclass versions |
| `template-repos-r4.3.log` | the R4.3 template repository listings |

The published logs show the working directory as `.` or `/srv/proof`. The test qube appears under its role name, `gentoo-build`. I removed colour codes and changed nothing else.

Written with AI assistance: an AI agent wrote the fix, ran these tests and wrote this page, and no person checked them by hand.

<!-- models: QubesOS/qubes-gentoo#41 -->
## Models used for each step of QubesOS/qubes-gentoo#41

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Gemini 4 Carbon (audit session 'Carbon audit stubdom-legacy+wayland+gentoo+pkgs' [ses_d9bc181d0ffegaqNAT100egSWs], 11 Dec 09:10 UTC), taken from RESUBMIT-ATTRIB/attribution.json (after DEEP-ATTRIB) for QubesOS/qubes-issues#11387, the issue this PR fixes; the PR's own entry says unknown because GitHub has no closing link between the two |
| verification | Claude Opus 5.5 (lane L8-e2e-build-boot, 12 Dec, proofs/QubesOS__qubes-gentoo__41 on the earlier head e122cb9; attribution.json); Claude Opus 5.5 (this lane, 16 Dec, tree 3a34d48e: Portage runs in a gentoo-minimal qube on Qubes OS 4.3.2 and a Gentoo stage3 container with stock, fix and reverted arms, regression checks and the issue reproducer; transcript /srv/lanes/RESUBMIT-V3-gentoo/out.jsonl on aws2, all claude-opus-5-5) |
| code | Claude Opus 5.5 (this lane, 16 Dec: the eclass change and its commit message written in this session on b166e17; writer gate pick while Fable 5.2 access is constrained; transcript /srv/lanes/RESUBMIT-V3-gentoo/out.jsonl on aws2, 0 fallback messages). Not reused: the earlier code (6a364048, then 3d77a01, e5176ef and e122cb9) was written by Gemini 4 Carbon (attribution.json patch step; lane L8-e2e-build-boot) |
| tests | none added: the repository has no tests and no CI |
| review | unknown before 16 Dec (attribution.json: no record names a pre-posting review of #41), GPT 6.3 Astra: plan round 1, 16 Dec (blocking, 4 points answered), GPT 6.3 Astra: patch round 2, 16 Dec (clean), GPT 6.3 Astra: shape round 3, 16 Dec, VERDICT ship, tree 3a34d48e, GPT 6.3 Astra: prose round 1 on body and title, 16 Dec (cuts and reader, clean) |
| text | Claude Fable 5.1 (prose_writer.py in a clean context, second run; the first draft failed the security-grounds check), cut-only edits by GPT 6.3 Astra, two restored facts, one deleted sentence, one cut clause and the disclosure sentence by Claude Opus 5.5 (this lane). Earlier bodies were replaced in full: Gemini 4 Neon (original, 11 Dec), Gemini 4 Carbon (L8, 12 Dec) and the grounds paragraph by Claude Opus 5.5 (SEC-KIND-XFAM, 14 Dec) |
| proof page | Claude Opus 5.5 (this lane, 16 Dec: proof-for-publish/QubesOS__qubes-gentoo__41-tagcheck-20261216/README.md) |
| kind judgement | GPT 6.3 Astra and its refusal fallback Gemini 4 Neon (SEC-KIND-SWEEP-20261214, proposed sec:low; transcript: 120 Astra and 215 Neon messages); Claude Opus 5.5 (SEC-KIND-XFAM, confirmed sec:low, 14 Dec; transcript all claude-opus-5-5); Claude Opus 5.5 (this lane, 16 Dec: unchanged, since the narrowed PR is only the security part) |
<!-- /models: QubesOS/qubes-gentoo#41 -->

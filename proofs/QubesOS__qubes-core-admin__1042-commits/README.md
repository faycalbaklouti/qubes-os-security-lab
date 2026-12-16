# qubes-core-admin#1042: the fix and its tests as two commits, tested one by one

[QubesOS/qubes-core-admin#1042](https://github.com/QubesOS/qubes-core-admin/pull/1042) makes qubesd replace a qube's firewall rules in its old net qube with drop-all rules when the qube shuts down or changes its net qube. The live test of the fix is on [its own page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0a6f3771ae9c2db42aa18239c4da698ec317a71c/proofs/QubesOS__qubes-core-admin__stale-firewall-rules/README.md). This page covers the split of the PR into two commits on 16 Dec 2026.

## The commits

| Commit | What it changes |
|---|---|
| `Block a qube's address in the netvm it leaves` | The fix in `qubes/vm/mix/net.py`, unchanged from the PR's earlier single commit. |
| `tests: check the rules left in a qube's old netvm` | The two new tests. They fail without the fix. |

After the second commit the tree is `4477a14e58ac02753aea19fa88c1c6c8ccb3b155`, the same tree as the earlier single commit `167f7fd1`. The base is `main` at `fb2b66d8`.

The live test used qubes-core-dom0 4.3.53 rebuilt with the fix. Applying the fix commit of this branch to tag v4.3.53 gives a `qubes/vm/mix/net.py` with sha256 `e2c678b9578fb2aae6a6ac452583565b1feb261fceb059e98e839bc80f9c6e38`. The live test recorded the same sha256 for the installed file.

## Each commit with the repository's CI commands

The commands are the ones the repository's CI file runs: the unit tests, then pylint, mypy and black. They ran on 16 Dec 2026 in a Fedora 41 container with Python 3.13.9, pytest 8.3.4, pylint 4.2.0, mypy 1.16.0 and black 26.12.0, one run at a time.

| Run | Unit tests | pylint, mypy, black |
|---|---|---|
| `main` fb2b66d8 | 14 failed, 1072 passed, 126 skipped, 3 xfailed, 36 errors | all pass |
| the fix commit | 14 failed, 1072 passed, 126 skipped, 3 xfailed, 36 errors | all pass |
| the tests commit | 14 failed, 1074 passed, 126 skipped, 3 xfailed, 36 errors | all pass |

The failures and errors are the same 50 test IDs in all three runs (`ci/*/failed-ids.txt`). They are storage and pool tests that need `mkfs` tools, loop devices or LVM, which the container lacks.

An earlier attempt ran the three jobs side by side. The shared host then ran out of inotify instances, and some storage tests failed with `EMFILE` in a different way in each run. Those runs are not used here.

## The new tests fail without the fix

Only `qubes/tests/vm/mix/net.py` ran:

| Arm | Code | Result |
|---|---|---|
| 1 | the code of `main` with the final tests | 2 failed, 13 passed |
| 2 | the final tree | 15 passed |
| 3 | the final tree with the fix commit reverted | 2 failed, 13 passed |

Arm 2 ran as `5eb05350`, the same tree as the tests commit with an earlier message. Arms 1 and 3 fail on the two new tests, `test_147_netvm_change_firewall` and `test_181_shutdown_firewall`. Each arm also had 1 skipped test.

## Files

Each folder in `ci/` holds one run:

- `env.txt` has the commit and tree, the time of the run and the container image.
- `exit-codes.txt` has the exit code of each command.
- `tests-summary.txt` has the short test summary of a whole-suite run.
- `tests.log` has the full output of an arm run.
- `failed-ids.txt` lists the tests that failed or errored.
- `versions.txt` lists the tool versions.
- Three more files hold the output of pylint, mypy and black.

Written with AI assistance: AI models found the bug, wrote the patch and this page and ran the tests, with no check by hand.

<!-- models: QubesOS/qubes-core-admin#1042 -->
## Models used for each step of QubesOS/qubes-core-admin#1042

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Claude Opus 5.5 and Gemini 4 Neon (lane EXP-11352-F2-FABLE item record) |
| verification | Gemini 4 Neon, Claude Fable 5.2 and Claude Opus 5.5 (lane EXP-11352-F2-FABLE: live runs of 15 Dec on bare-metal Qubes OS 4.3.2); Claude Opus 5.5 (this lane: CI commands on each commit and unit arms, 16 Dec) |
| code | Claude Fable 5.2 (the patch, attempt 6 of lane EXP-11352-F2-FABLE) and Claude Opus 5.5 (the docstring, the test fixture, the paused sub-test and the commit message, attempts 7 to 14); no Gemini or GPT model edited the two files; Claude Opus 5.5 (this lane: the split into two commits and the tests commit's message) |
| review | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5 (16 council rounds of lane EXP-11352-F2-FABLE), GPT 6.3 Astra (this lane: plan round 1, shape round 1 on tree 4477a14e, prose round 1 cuts and reader test) |
| text | Claude Fable 5.1 (prose_writer.py in a clean context); cuts by GPT 6.3 Astra; the disclosure sentence by Claude Opus 5.5 (this lane) |
| kind judgement | sec:low as tagged; the four grounds checked again by Claude Opus 5.5 in this lane |
| proof readme | Claude Opus 5.5 (this lane) |
| decision facts push item | Claude Opus 5.5 (this lane) |
<!-- /models: QubesOS/qubes-core-admin#1042 -->

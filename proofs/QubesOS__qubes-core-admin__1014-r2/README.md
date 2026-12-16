# qubes-core-admin#1014: disposables keep the tag of the default GUI or audio qube (live test and per-commit tests)

[QubesOS/qubes-core-admin#1014](https://github.com/QubesOS/qubes-core-admin/pull/1014) fixes [QubesOS/qubes-issues#11371](https://github.com/QubesOS/qubes-issues/issues/11371). A new disposable keeps the `guivm-*` or `audiovm-*` tag of the system default when its disposable template uses another GUI or audio qube, or none. Policy rules written for that tag then match the disposable. This page replaces the [earlier page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/993fe4e6dd64e6ed3c707462d633b4b54454e0e1/proofs/QubesOS__qubes-core-admin__1014/README.md), which describes an older commit.

## Result

Without the fix, a GUI qube that is the system default could list a disposable whose disposable template the user had set to dom0's GUI or to no GUI qube. With the fix the same call was refused. The disposables carried only the tags of their own GUI and audio qube with the fix, and the default's tags next to them without it. The third run, without the fix again, gave the tags and answers of the first.

## What ran

Three packages were installed in turn on a Qubes OS 4.3.2 dom0, and the same script ran after each one (`scripts/run-1014.sh`).

| Run | Package | Log |
|---|---|---|
| 1 | `qubes-core-dom0-4.4.1-1.base.fc41`, built from `main` at `d6f47cb4` | `raw/01-base.log` |
| 2 | `qubes-core-dom0-4.4.1-1.pr1014.fc41`, the same with commit `cd7808ed` | `raw/02-with-commit.log` |
| 3 | the base package again | `raw/03-base-again.log` |

Commit `cd7808ed` has tree `6481b6cfc5c12111088e94703c57c7fae01bc475`. The PR branch now has the same tree in two commits: `01382c70` with the two changed source files, then `083173d3` with the tests. Each run log starts with the sha256 of the two installed files:

| File | Without the fix (runs 1 and 3) | With the fix (run 2) |
|---|---|---|
| `qubes/ext/gui.py` | `16becaf73f4c7e42...` | `0f324ec126b9cb7e...` |
| `qubes/ext/audio.py` | `1462ef58e7056a81...` | `d12ff9ff8beb7241...` |

The files of runs 1 and 3 are the files of both `d6f47cb4` and today's base `54618967`. The files of run 2 are the files of the final tree. Both checks were made in this lane with `git show <commit>:<path> | sha256sum`.

The script sets the GUI and audio qube of the disposable template `test-dvm`. It then creates an unnamed disposable, as `qvm-run --dispvm` does, and a named one, and lists their tags. In cases 3 and 4 the qube `test-gui` is the system default GUI qube. One policy line lets it list the qubes that carry its tag (`raw/00-setup.log`):

```text
admin.vm.List  *  test-gui  @tag:guivm-test-gui  allow target=dom0
```

The GUI domain setup ships the same line for its GUI qube ([qubes-mgmt-salt-dom0-virtual-machines, `qvm/template-gui.jinja`](https://github.com/QubesOS/qubes-mgmt-salt-dom0-virtual-machines/blob/e0836d5424d984fa4e3ba69509889efd44bb7dfe/qvm/template-gui.jinja#L40)).

## Tags and answers

The unnamed and the named disposable had the same tags in every case.

| Case | System default | `test-dvm` | Tags without the fix | Tags with the fix |
|---|---|---|---|---|
| 1 | dom0 for both | `test-gui` for both | `audiovm-dom0 audiovm-test-gui guivm-dom0 guivm-test-gui` | `audiovm-test-gui guivm-test-gui` |
| 2 | dom0 for both | none for both | `audiovm-dom0 guivm-dom0` | none |
| 3 | GUI: `test-gui` | dom0 for both | `audiovm-dom0 guivm-dom0 guivm-test-gui` | `audiovm-dom0 guivm-dom0` |
| 4 | GUI: `test-gui` | GUI none, audio dom0 | `audiovm-dom0 guivm-test-gui` | `audiovm-dom0` |

In cases 3 and 4, `test-gui` called `admin.vm.List` on each new disposable. Without the fix the call was answered, for example in run 1:

```text
    in test-gui: qrexec-client-vm disp4124 admin.vm.List -> 0|disp4124 class=DispVM state=Halted uuid=19ddb2a5-6df3-4998-aa80-6ca074439432  [exit 0] (try 3)
```

With the fix it was refused:

```text
    in test-gui: qrexec-client-vm disp3149 admin.vm.List -> Request refused  [exit 126] (try 3)
```

The script repeats a call that times out, and the logs show the number of tries. `raw/01-base-first-attempt.log` is an earlier start of run 1. In it both calls of case 3 timed out right after `test-gui` became the system default.

## Normal use

These checks gave the same result in all three runs:

- A disposable template on the system default GUI qube: its disposables carry that qube's tag, and the call from that qube is answered.
- Everything on dom0: the disposables carry `audiovm-dom0 guivm-dom0`.
- `qvm-run --dispvm=test-dvm` starts a disposable and runs a command.
- The qubesd journal has no "unhandled exception" line.

## Tests of each commit

On 16 Dec the commands of the repository's CI file ran on the base and on each commit, in a Fedora 41 container: the unit tests, pylint, mypy and black (`ci/`).

| Run | Unit tests | pylint, mypy, black |
|---|---|---|
| `main` 54618967 | 14 failed, 1072 passed, 126 skipped, 3 xfailed, 36 errors | all pass |
| the fix commit | 14 failed, 1072 passed, 126 skipped, 3 xfailed, 36 errors | all pass |
| the tests commit | 14 failed, 1074 passed, 126 skipped, 3 xfailed, 36 errors | all pass |

The failures and errors are the same 50 test IDs in all three runs: storage and pool tests that need `mkfs` tools, loop devices or LVM, which the container lacks. The tests commit ran as `45f79a67`, the same tree as `083173d3` with an earlier commit message.

The two new unit tests fail with the code of `main`, pass on the final tree, and fail again with the fix commit reverted (`ci/arm*`).

## Environment

- Qubes OS 4.3.2 with Xen 4.19.6 and dom0 kernel 6.18.64-1, in a KVM guest. KSM was on in the KVM host and off in dom0. The test doesn't depend on timing or memory. `raw/environment-same-dom0-boot.txt` was recorded for another test in the same dom0 boot (the same `boot_id`).
- The stock packages were qubes-core-dom0 4.3.53-1, python3-qubesadmin 4.3.36 and qubes-core-qrexec-dom0 4.3.15.
- The test packages were built with `rpmbuild` from the repository's spec in a Fedora 41 container (`scripts/build-core-dom0.sh`).
- `raw/package-swaps.txt` records every package change with checksums. The swaps to `pr1017` belong to a test of another PR that ran in the same session. After the test the signed stock package was put back. `rpm -V qubes-core-dom0` then reported only the mode of `/var/run/qubes`, as before the test.

## Not covered

- `test-gui` was an ordinary qube, not a GUI domain, and windows and sound weren't exercised. The test checks the tags qubesd sets and one policy decision that depends on them.
- The GUI domain setup grants its GUI qube more calls for the qubes that carry its tag, among them `qubes.StartApp` and clipboard copy and paste. Those calls weren't tested.
- The live test used the base of the PR when it was opened, `d6f47cb4`, not today's `main`. The two changed files are the same on both.

## Files

- `raw/`: the setup log, the three run logs, the first attempt of run 1, the package swaps, and the environment record.
- Three more files in `raw/` hold the unit, CI and `release4.3` checks of commit `cd7808ed`, made on 14 Dec.
- `scripts/`: the scripts as they ran, with the working directories and the build container given neutral names.
- `ci/`: the per-commit runs of 16 Dec. Each folder holds the commit and tree, the exit codes, the test summary or the full log, the failing test IDs, the lint logs and the tool versions.

Written with AI assistance: AI models found the bug, wrote the patch and this page and ran the tests, with no check by hand.

<!-- models: QubesOS/qubes-core-admin#1014 -->
## Models used for each step of QubesOS/qubes-core-admin#1014

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (RESUBMIT-ATTRIB/attribution.json names no session for the finding) |
| verification | Claude Opus 5.5 (live run of 12 Dec on the old commit, lane L1-e2e-dom0; attribution.json); Claude Fable 5.2 (live run of 14 Dec on this tree and unit arms, lane RESUBMIT-CODE-core-admin-w2b); Claude Opus 5.5 (this lane: CI commands on each commit and unit arms, 16 Dec) |
| code | Claude Opus 5.5 (the two handlers and the audio filter entry, the PR's commit, session 'Opus prep 2 core-admin Adv49 PRs+CI'; attribution.json); Claude Fable 5.2 (the reworded comments, the smaller tests and the fix commit's message, lane RESUBMIT-CODE-core-admin-w2b; the Gemini 4 Neon fallback there only swapped files for test arms); Claude Opus 5.5 (this lane: the split into two commits and the tests commit's message) |
| review | unknown (no earlier review recorded in attribution.json), GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5 (council RCW2B-1014, rounds 1-4, 14 Dec), GPT 6.3 Astra (this lane: plan rounds 1 and 2 with the kind question, shape round 1 on tree 6481b6cf, prose round 1 on body and title) |
| text | Claude Fable 5.1 (prose_writer.py in a clean context); cuts by GPT 6.3 Astra; the disclosure sentence by Claude Opus 5.5 (this lane) |
| kind judgement | sec:low, changed from bug:mid: Claude Opus 5.5 (this lane) from the live result of 14 Dec and the shipped GUI-domain policy; GPT 6.3 Astra chose the same in plan round 2 |
| proof readme | Claude Opus 5.5 (this lane, written from the raw logs of 14 Dec) |
| decision facts push item | Claude Opus 5.5 (this lane) |
<!-- /models: QubesOS/qubes-core-admin#1014 -->

<!-- models: QubesOS/qubes-issues#11371 -->
## Models used for each step of QubesOS/qubes-issues#11371

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (RESUBMIT-ATTRIB/attribution.json names no session for the finding) |
| verification | Claude Opus 5.5 (live run of 12 Dec, lane L1-e2e-dom0; attribution.json); Claude Fable 5.2 (policy and tag run of 14 Dec, lane RESUBMIT-CODE-core-admin-w2b); Claude Opus 5.5 (the issue's steps on stock 4.3.53, 16 Dec, lane RESUBMIT-V3-ISSUES-qi-6); Claude Opus 5.5 (this lane: case 3 lines matched to raw/01-base.log and raw/02-with-commit.log, boot_id ab8a79d7) |
| review | unknown (earlier reviews of the issue; attribution.json), GPT 6.3 Astra (lane RESUBMIT-V3-ISSUES-qi-6, council rounds 1-4 on the [bug:mid] text this edit starts from), GPT 6.3 Astra (this lane: plan round 1, issue round 2 with cuts on body and title) |
| text | Claude Opus 5.5 (the [bug:mid] base text, prose_writer.py in a clean context, lane RESUBMIT-V3-ISSUES-qi-6); Claude Opus 5.5 (this lane: security-grounds paragraph, the policy-test paragraph, the combined fold, title and disclosure); cuts by GPT 6.3 Astra (round 2, taken as is) |
| kind judgement | sec:low, changed from bug:mid to match PR #1014: Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-3) from the live result of 14 Dec; GPT 6.3 Astra chose the same in PR-1014 plan round 2 and confirmed it for the issue in this item's plan round 1 |
<!-- /models: QubesOS/qubes-issues#11371 -->

# qubes-core-admin#1016: dom0 stops waiting for a clockvm that never answers

[QubesOS/qubes-core-admin#1016](https://github.com/QubesOS/qubes-core-admin/pull/1016) makes dom0's `qubes.GetDate` and `qvm-sync-clock` kill the clockvm call after 20 seconds and exit 1. Before, a clockvm that accepted a time request and never answered kept each call and its `qrexec-client` in dom0 until the calling qube gave up, and `qvm-sync-clock` never finished. This page has the live test of 14 and 15 Dec 2026 and the checks of the two commits of 16 Dec.

## The commits

| Commit | What it changes |
|---|---|
| `Stop waiting for a clockvm that never answers` | `qubes-rpc/qubes.GetDate` and `qvm-tools/qvm-sync-clock` |
| `tests: check that qubes.GetDate and qvm-sync-clock time out` | the new `qubes/tests/rpc_getdate.py`, its `load_tests` line and its `%files` line |

The base is `main` at `54618967`; the branch merges into `main` at `fb2b66d8` without a conflict. After the second commit the tree is `8e99ab47c6b7a3ba9fb8089619dd075f93744a87`.

## What ran live

Two packages were installed in turn in dom0 of a Qubes OS 4.3.2 test system, and the same cases ran after each one (`raw/package-swaps.txt`):

| Run | Package |
|---|---|
| 1 and 3 | `qubes-core-dom0-4.3.53-1.fc41`, the signed stock package |
| 2 | `qubes-core-dom0-4.3.53-1.pr1016.fc41`, v4.3.53 rebuilt with the change |

The installed scripts of run 2 have the sha256 of this tree's files (`raw/02-with-commit.log`, lines 2 and 3):

```text
ab7230183c936412cf2b823d359f38440edb54bf6db007041fe47ccc47235f35  /etc/qubes-rpc/qubes.GetDate
901a552256aab5c64240b7358ee459b67e9cd8cfc1ae4a67076045e1edde818c  /usr/bin/qvm-sync-clock
```

A test qube, `test-clock`, was set as `clockvm`. Its `qubes.GetDate` was wrapped so that it answers normally, never answers, sends a date 120 s ahead and then stalls, or sends that date and 200000 more bytes (`raw/00-setup.log`). A second qube made the calls through dom0, each with a 90 s limit on its side.

## Results

| Case | Stock 4.3.53 | With the change |
|---|---|---|
| Silent clockvm, one call from a qube | ends only at the caller's 90 s limit; one `qrexec-client` stays in dom0 | ends after 20 s with exit 1; none stays |
| Silent clockvm, six calls at once | 6 clients in dom0 after 30 s; all six end at 90 s | 0 clients after 30 s; all six end after about 20 s with exit 1 |
| Silent clockvm, `qvm-sync-clock` | still running after 45 s | "ClockVM test-clock timed out, aborting!", exit 1 after 20 s |
| A date 120 s ahead, then a stall, `qvm-sync-clock` | still running after 45 s; dom0's clock within 1 s of the caller's | exit 1 after 20 s; dom0's clock within 1 s of the caller's |
| A date 120 s ahead, then 200000 bytes, `qvm-sync-clock` | exit 0 after about 1 s; dom0's clock 120 and 119 s ahead | exit 1 after 20 s; dom0's clock within 1 s of the caller's |
| 36 calls while the clockvm is silent for 30 s, then 24 calls 55 s after the first | 29 clients in dom0 at 10, 28 and 54 s and afterwards; 22 and 19 of the 24 later calls got the time | 29 at 10 s, 0 at 28 and 54 s and afterwards; 20 of the 24 later calls got the time |

The first three rows come from runs 1 to 3 (`raw/01-stock.log`, `raw/02-with-commit.log`, `raw/03-stock-again.log`, cases 4 to 6). The two rows with a date come from runs 21 to 23, which repeated cases 7 and 7b away from minute 0 of the hour (`raw/21-*` to `raw/23-*`), because in run 2 dom0's hourly `qvm-sync-clock` ran during that case (`raw/probe-cron-during-run-2.log`). The last row comes from runs 31 to 33 (`raw/31-*` to `raw/33-*`).

The fifth row is the one behaviour that changes beyond the hang. `qvm-sync-clock` now waits for the call to end before it reads the date, so a clockvm that sends more than a pipe buffer after its date runs into the limit. On stock the read comes first and the pipe is closed afterwards. The clockvm's own `qubes.GetDate` prints one line.

## Must keep working

These gave the same result on both packages in runs 1 to 3:

- One call without and one with `+nanoseconds`: both answered in about 0.5 s (case 1).
- `qvm-sync-clock` after dom0's clock was set 90 s ahead: exit 0 within about 1 s (case 2).
- `clockvm` unset: the call gets an empty answer with exit 0 (case 8).
- `clockvm` halted: dom0 answers with its own time, and `qvm-sync-clock` says "ClockVM test-clock is not running, aborting!" (case 9).
- `clockvm` paused: `qrexec-client` gives up by itself after its 10 s connection timeout, before the new limit (case 10, about 10.1 s on both).

24 calls at once to a clockvm that answers normally were also run on a bare-metal Qubes OS 4.3.2, with only `/etc/qubes-rpc/qubes.GetDate` swapped (`raw/bm-01-bursts.log`):

| 24 calls at once, three bursts | Calls that got the time |
|---|---|
| stock | 20, 24, 24 |
| with the change | 20, 24, 24 |
| stock again | 22, 22, 18 |

Every failed call ended within 0.4 s with exit 1 on both packages, and no script or client was left in dom0. The host was restored afterwards: the stock script with its original mtime, `rpm -V qubes-core-dom0` with the same output as before, and `clockvm` back at its default (`raw/bm-02-cleanup.log` to `raw/bm-04-clockvm-fix.log`).

## Each commit with the repository's CI commands

The commands are the ones the repository's CI file runs: the unit tests, then pylint, mypy and black. They ran on 16 Dec 2026 in a Fedora 41 container, one run at a time.

| Run | Unit tests | pylint, mypy, black |
|---|---|---|
| `main` 54618967 (`ci/base-54618967`) | 14 failed, 1072 passed, 126 skipped, 3 xfailed, 36 errors | all pass |
| `1c64fea5` Stop waiting for a clockvm that never answers (`ci/1016-c1`) | 14 failed, 1072 passed, 126 skipped, 3 xfailed, 36 errors | all pass |
| `6fdc4cb8` tests: check that qubes.GetDate and qvm-sync-clock time out (`ci/1016-c2`) | 14 failed, 1074 passed, 126 skipped, 3 xfailed, 36 errors | all pass |

The failures and errors are the same 50 test IDs in every run (`ci/*/failed-ids.txt`). They are storage and pool tests (42 in `qubes/tests/storage_reflink.py`, 4 in `storage_file.py`, 4 initial-pool tests in `app.py`) that make ext4, xfs or btrfs file systems, and the container has no `mkfs` for them (`ci/*/tests.log`).

## The new tests fail without the fix

Only `qubes/tests/rpc_getdate.py` ran:

| Arm | Code | Result |
|---|---|---|
| 1 | the code of `main` with the final tests (`ci/1016-arm1`) | 2 failed |
| 2 | the final tree (`ci/1016-arm2b`) | 2 passed |
| 3 | the final tree with the fix commit reverted (`ci/1016-arm3`) | 2 failed |
| 4 | the branch merged into `main` fb2b66d8 (`ci/1016-merge-main`) | 2 passed |

## Environment

- Test system: Qubes OS 4.3.2 in a KVM guest with 6 vCPUs, Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41, 4080 MiB for dom0; qubes-core-dom0 4.3.53, python3-qubesadmin 4.3.36, qubes-core-qrexec-dom0 4.3.15 (`raw/environment.txt`). The cases measure whether a call ends, not its timing, so KSM (off in dom0, on in the KVM host) can't change the results.
- Bare metal: Qubes OS 4.3.2 with the same qubes-core-dom0 version (`raw/bm-01-bursts.log`, line 2), so the burst timing was free of KSM (off in dom0).
- After the test the signed stock package was put back, `clockvm` was set to its earlier value and the test qubes were removed (`raw/restore.txt`).
- CI commands: a Fedora 41 container with the repository's test and lint tools, one run at a time (`ci/*/env.txt`, `ci/*/versions.txt`).

## Not covered

- A real suspend and resume, after which every qube asks for the time at once. The bursts stand in for it.
- How many calls dom0 can hold at once: the change bounds how long each call lasts. QubesOS/qubes-issues#11373 is about the rest.
- `clockvm` set to dom0: the call fails in qubesadmin, with and without the change.

## Files

- `raw/`: the live runs as listed above, the package swaps, the bare-metal check and its restore, and the earlier lane's unit and CI runs of the same tree (`raw/unit-arms.txt`, `raw/ci.txt`).
- `scripts/`: the scripts that ran. The published copies use role names for the test qubes and neutral names for working directories.
- `ci/`: one folder per run of the CI commands or the unit arms: `env.txt` (commit, tree, time, image), `exit-codes.txt`, `tests.log`, `failed-ids.txt`, and for whole-suite runs `versions.txt`, `pylint.log`, `mypy.log` and `black.log`.

Written with AI assistance: AI models found the bug in a code audit, wrote the patch and this page, and ran the tests on Qubes OS 4.3.2 and in a container, with no check by hand.

<!-- models: QubesOS/qubes-core-admin#1016 -->
## Models used for each step of QubesOS/qubes-core-admin#1016

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (attribution.json: found in the 9-12 Dec expansion passes; no lane or record names the finder) |
| verification | Claude Fable 5.2 (first live set, unit arms and CI, 14 Dec, lane RESUBMIT-CODE-core-admin-w2b); Claude Opus 5.5 (later live sets, bare-metal bursts and probes, 15 Dec, same lane); Claude Opus 5.5 (this lane: CI on main and each commit, unit arms, tests on the merge with main) |
| code | Claude Fable 5.2 (the time limit in both scripts, the tests, the load_tests and %files lines, lane RESUBMIT-CODE-core-admin-w2b, 14 Dec); Claude Opus 5.5 (the tests' skip condition and the fix commit's message, same lane, 15 Dec); Claude Opus 5.5 (this lane: the split into two commits and the tests commit's message). It replaces the PR's commits, which Gemini 4 Carbon wrote |
| review | Claude Fable 5.2 and Gemini 4 Carbon (reviews of the first version, C1-review-fable and C2-review-carbon; attribution.json), GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5 (council RCW2B-1016, rounds 1-10, 14-15 Dec; last shape round clean), GPT 6.3 Astra (this lane: plan round 1, shape round 2, prose cut and reader round 1 on body and title) |
| text | Claude Opus 5.5 (prose_writer.py in a clean context; its writer gate chose Opus 5.5 because Fable access is constrained, MODEL.txt); cuts by GPT 6.3 Astra; the disclosure sentence and one whitespace fix after the cut by Claude Opus 5.5 (this lane) |
| kind judgement | bug:mid kept: Claude Opus 5.5 (this lane); GPT 6.3 Astra agreed in plan round 1 |
| proof readme | Claude Opus 5.5 (this lane, written from the raw logs; the earlier README is not used) |
| decision facts push item | Claude Opus 5.5 (this lane) |
<!-- /models: QubesOS/qubes-core-admin#1016 -->

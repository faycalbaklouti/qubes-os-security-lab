# Fill empty power state caches from admin.vm.List

Proof for [QubesOS/qubes-core-admin-client#541](https://github.com/QubesOS/qubes-core-admin-client/pull/541), tested on 17 Dec 2026.

qvm-start-daemon and the domains widget read the power state of the qubes they handle each time they connect or reconnect to qubesd. Without the change, each read is one `admin.vm.CurrentState` call, although the `admin.vm.List` reply both tools fetch first already has each qube's state. The change fills an existing VM object's empty power state cache from that reply. A state already in the cache stays, because events can put it ahead of the list.

## Where it ran

A bare-metal Qubes OS 4.3.2 machine (Xen 4.19.6, kernel 6.18.64) with 19 qubes, 5 of them running. The change depends on the power events in qubes-core-admin `main`, so dom0 ran the 4.4 development packages:

- qubes-core-dom0 built from qubes-core-admin `main` d6f47cb4;
- python3-qubesadmin and qubes-core-admin-client 4.4.3, built from `main` 5045a7b, which has [#445](https://github.com/QubesOS/qubes-core-admin-client/pull/445), and from this branch, 6ae22af ([logs/build-client-rpms.txt](logs/build-client-rpms.txt)).

Three arms: `main`, this branch, `main` again. In each arm the domains widget and `qvm-start-daemon --all --watch` ran on that library, and qubesd logged every dom0 call it received (`QUBES_LOG_DOM0_CALL=1`). The script then counted the calls in two windows: 15 s after both tools started, and 30 s after `systemctl restart qubesd`. Afterwards the signed stock packages (qubes-core-dom0 4.3.53, client 4.3.36) were reinstalled, and the logging override and the test qube were removed. The full output is in [logs/run.log](logs/run.log).

## Results

Counts are totals for dom0 from qubesd's log. qubesd doesn't log the calling process, so they aren't split per tool. No qube was created or started in any of the windows.

| | `main` | this branch | `main` again |
|---|---|---|---|
| `admin.vm.CurrentState` calls, 30 s after `systemctl restart qubesd` | 39 | 0 | 39 |
| all dom0 calls in those 30 s | 130 | 91 | 130 |
| `admin.vm.CurrentState` calls, 15 s after both tools start | 39 | 0 | 39 |
| all dom0 calls in those 15 s | 327 | 288 | 327 |

Normal use was checked in every arm. A test qube was running before qvm-start-daemon started, and the daemon started its qubes-guid when it connected. The qube's qubes-guid was then stopped and qubesd restarted, and the daemon started qubes-guid again after reconnecting. That path takes the qube's state from the cache this change fills. The daemon also started qubes-guid when the qube was started again later. `qvm-ls` showed the right states, and both tools kept running. The user's journal had the same single error in every arm, `main` included: `ProtocolError: no such method: 'admin.vm.device.webcam.Attached'`.

The script reads the journal by cursor. Other tests on this machine move the dom0 clock, so the journal's timestamps aren't in order there. A first run at 03:27 UTC selected the windows by time and counted no call at all, `main` included. Its daemon checks passed in every arm ([logs/run1-timefilter.log](logs/run1-timefilter.log)). The run above, from 03:32 to 03:36 UTC, takes a journal cursor at the start of each window and keeps the same 15 s and 30 s windows ([scripts/run541.sh](scripts/run541.sh)).

## Unit tests and CI

The two new tests ran as `gitlab-runner` in a copy of the CI image ([scripts/Containerfile](scripts/Containerfile)). That image is `qubesos-ci` plus the packages the CI jobs install. The log is [logs/unit-arms-gitlab-runner.log](logs/unit-arms-gitlab-runner.log).

| code under test | `test_019_refresh_keeps_cached_power_state` | `test_020_refresh_fills_power_state_cache` |
|---|---|---|
| `main` without the fix | passes | fails: unexpected `admin.vm.CurrentState` call |
| this branch | passes | passes |
| this branch with the fix reverted | passes | fails: unexpected `admin.vm.CurrentState` call |
| this branch, fill also overwrites a cached state | fails: `'Running' != 'Halting'` | passes |

Both CI jobs, pylint and the full test suite, ran on `main` and on each of the three commits. They used the commands and settings of the repository's CI ([scripts/ci_job.sh](scripts/ci_job.sh)). [scripts/ci_chain.sh](scripts/ci_chain.sh) ran them one after the other. The logs are [logs/ci-main-5045a7b.log](logs/ci-main-5045a7b.log) for `main` and [logs/ci-c1-test-711a7df.log](logs/ci-c1-test-711a7df.log), [logs/ci-c2-fix-456f758.log](logs/ci-c2-fix-456f758.log) and [logs/ci-c3-test-6ae22af.log](logs/ci-c3-test-6ae22af.log) for the three commits. pylint rated the code 10.00/10 everywhere. The suite had the same 2 errors everywhere: `test_300_r4_no_space` mounts a tmpfs with `sudo mount`, which the container can't do.

## Not tested

Qube Manager didn't run. Release 4.3 isn't changed: it makes the same calls, but its `VMCollection` and power events differ, so this change is for `main` only.

## Commits and trees

| commit in the logs | tree | subject |
|---|---|---|
| 711a7df | d9b0fc2620241f9b882ca61e5cd6f099b6397182 | `tests: keep a power state set by an event across a refresh` |
| 456f758 | 036b9df796b13a0965370e1694b5de08069020cf | `Fill empty power state caches from admin.vm.List` |
| 6ae22af | 63b99eb1cc0b9277092e34c03a778c45aaed54f1 | `tests: fill power state of existing qubes from admin.vm.List` |

Signing changes the commit IDs but not the trees. The PR's previous head, 3e3dbeb, conflicts with `main` in `qubesadmin/app.py` and its tests. This branch merges cleanly ([logs/merge-tree-main.txt](logs/merge-tree-main.txt)).

## What isn't here

The raw qubesd journals, the daemon logs and the screen captures of the widget menu name other tests' qubes and windows on this shared machine, so they aren't published. The per-method counts from those journals are in the run log.

Test qubes, paths and package release tags carry neutral names here, such as `test-qube` and `t541`. Boot IDs read `<boot-id>`.

Written with AI assistance: AI agents found the problem, wrote the change, the tests and this page, and ran every test here without a check by hand.

<!-- models: QubesOS/qubes-core-admin-client#541 -->
## Models used for each step of QubesOS/qubes-core-admin-client#541

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (RESUBMIT-ATTRIB with DEEP-ATTRIB: found in the 9-12 Dec expansion passes; no record ties it to a session) |
| verification | Claude Opus 5.5 (L1-e2e-dom0, the 12 Dec bare-metal run, per RESUBMIT-ATTRIB); Claude Opus 5.5 (this lane, 16 and 17 Dec: unit arms and CI jobs in the CI image, live runs on bare-metal Qubes OS 4.3.2) |
| code | Claude Opus 5.5 (this lane wrote every line of 711a7df, 456f758 and 6ae22af on 17 Dec, rebasing its own 16 Dec commits 023aca0, 16c5b57 and 3e3dbeb onto main 5045a7b; the first posted 873d64a was Claude Opus 5.5, per RESUBMIT-ATTRIB with DEEP-ATTRIB) |
| review | Claude Opus 5.5 (judge JQ2-L1, 12 Dec, per RESUBMIT-ATTRIB), GPT 6.3 Astra (this lane's council: plan round 1, patch rounds 2 and 3 and shape round 1 on tree c92aa706 on 16 Dec; shape round 2 on tree 63b99eb1 on 17 Dec; prose rounds 1 to 3, cuts and reader tests) |
| text | Claude Fable 5.1 (PR body of 16 Dec, written by prose_writer.py), shortened by cut-only prose rounds (cuts by GPT 6.3 Astra); Claude Opus 5.5 (17 Dec edits for the rebase, commit messages, FACTS.md, the disclosure sentence and the proof README); the models clause of the disclosure came from the MODELS-SENTENCE-20261216 lane |
| kind judgement | unknown for the original [perf:low] (RESUBMIT-ATTRIB records no kind step); this lane, Claude Opus 5.5, kept it: fewer Admin API calls at connect and reconnect, no functional change |
<!-- /models: QubesOS/qubes-core-admin-client#541 -->

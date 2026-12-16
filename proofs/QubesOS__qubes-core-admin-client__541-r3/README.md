# Fill empty power state caches from admin.vm.List

Proof for [QubesOS/qubes-core-admin-client#541](https://github.com/QubesOS/qubes-core-admin-client/pull/541), tested on 16 Dec 2026.

qvm-start-daemon and the domains widget read the power state of the qubes they handle each time they connect or reconnect to qubesd. Without the change, each read is one `admin.vm.CurrentState` call, although the `admin.vm.List` reply both tools fetch first already has each qube's state. The change fills an existing VM object's empty power-state cache from that reply. A state already in the cache stays, because events can put it ahead of the list.

## Where it ran

A bare-metal Qubes OS 4.3.2 machine (Xen 4.19.6, kernel 6.18.64) with 24 qubes, 8 of them running. The change depends on the power events in qubes-core-admin `main`, so dom0 ran the 4.4 development packages:

- qubes-core-dom0 built from qubes-core-admin `main` d6f47cb4;
- python3-qubesadmin and qubes-core-admin-client 4.4.3, built from `main` e0746d6 and from this branch, 39e87cb ([logs/build-client-rpms.txt](logs/build-client-rpms.txt)).

Three arms: `main`, this branch, `main` again. In each arm the domains widget and `qvm-start-daemon --all --watch` ran on that library, and qubesd logged every dom0 call it received (`QUBES_LOG_DOM0_CALL=1`). The script then counted the calls in two windows: 15 s after both tools started, and 30 s after `systemctl restart qubesd`. Afterwards the signed stock packages (qubes-core-dom0 4.3.53, client 4.3.36) were reinstalled, and the logging override and the test qube were removed. The full output is in [logs/run.log](logs/run.log).

## Results

Counts are totals for dom0 from qubesd's log. qubesd doesn't log the calling process, so they aren't split per tool. No qube was created or started in any of the windows.

| | `main` | this branch | `main` again |
|---|---|---|---|
| `admin.vm.CurrentState` calls, 30 s after `systemctl restart qubesd` | 49 | 0 | 49 |
| all dom0 calls in those 30 s | 169 | 127 | 176 |
| `admin.vm.CurrentState` calls, 15 s after both tools start | 51 | 1 | 50 |
| all dom0 calls in those 15 s | 447 | 386 | 450 |

The one call with the branch was for the test qube, which was started just before the tools.

Normal use was checked in every arm. A test qube was running before qvm-start-daemon started, and the daemon started its qubes-guid when it connected. The qube's qubes-guid was then stopped and qubesd restarted, and the daemon started qubes-guid again after reconnecting. That path takes the qube's state from the cache this change fills. The daemon also started qubes-guid when the qube was started again later. `qvm-ls` showed the right states, and both tools kept running. The user's journal had the same single error in every arm, `main` included: `ProtocolError: no such method: 'admin.vm.device.webcam.Attached'`.

## Unit tests and CI

The two new tests in `TC_00_VMCollection` ran in a copy of the CI image: `qubesos-ci` plus the packages the CI jobs install, with Python 3.15.2 ([scripts/Containerfile](scripts/Containerfile)). They ran as `gitlab-runner` and as root, with the same results both ways. The logs are [logs/unit-arms-gitlab-runner.log](logs/unit-arms-gitlab-runner.log) and [logs/unit-arms-root.log](logs/unit-arms-root.log).

| code under test | `test_013_refresh_keeps_cached_power_state` | `test_014_refresh_fills_power_state_cache` |
|---|---|---|
| `main` without the fix | passes | fails: unexpected `admin.vm.CurrentState` call |
| this branch | passes | passes |
| this branch with the fix reverted | passes | fails: unexpected `admin.vm.CurrentState` call |
| this branch, fill also overwrites a cached state | fails: `'Running' != 'Halting'` | passes |

Both CI jobs, pylint and the full test suite, ran on `main` and on each of the three commits, with the commands and settings of the repository's CI ([scripts/ci_job.sh](scripts/ci_job.sh)). The logs are `logs/ci-*.log`. pylint rated the code 10.00/10 everywhere. The suite had the same 2 errors everywhere: `test_300_r4_no_space` mounts a tmpfs with `sudo mount`, which the container can't do. One run of the fix commit also errored in `test_071_validators`, which asks the X server about colour names, while two other CI containers ran at the same time ([logs/ci-541-c2-fix.log](logs/ci-541-c2-fix.log)). Run alone, that commit shows only the 2 errors `main` has ([logs/ci-541-c2-fix-solo.log](logs/ci-541-c2-fix-solo.log)).

## Not tested

Qube Manager didn't run. Release 4.3 isn't changed: it makes the same calls, but its `VMCollection` and power events differ, so this change is for `main` only.

## Commits and trees

| commit in the logs | tree | subject |
|---|---|---|
| 84517bc | bbbd38a2b426b830254be274d1bb8baa6d942307 | `tests: keep a power state set by an event across a refresh` |
| ed67ba4 | 0e469d886bc9733a17a49537cd9c8281aea31076 | `Fill empty power state caches from admin.vm.List` |
| 39e87cb | c92aa706dd6e84cd215114b7b726b371d6523960 | `tests: fill power state of existing qubes from admin.vm.List` |

Signing changes the commit IDs but not the trees.

## Overlap with #445

Draft [#445](https://github.com/QubesOS/qubes-core-admin-client/pull/445) also rewrites `refresh_cache()`. Merging its head (ebffe8c) into this branch conflicts in `qubesadmin/app.py` and `qubesadmin/tests/app.py`. On its own it conflicts with `main` only in `qubesadmin/tools/qvm_template.py` ([logs/merge-tree-445.txt](logs/merge-tree-445.txt)).

## What isn't here

The raw qubesd journals, the daemon logs and the screen captures of the widget menu name other tests' qubes and windows on this shared machine, so they aren't published. The per-method counts from those journals are in the run log. The captures showed the test qube in the widget's menu after the reconnect, and gone from it after its shutdown, in all three arms.

Test qubes, paths and package release tags carry neutral names here, such as `test-qube` and `t541`. Boot IDs read `<boot-id>`.

Written with AI assistance: AI agents found the problem, wrote the change, the tests and this page, and ran every test here without a check by hand.

<!-- models: QubesOS/qubes-core-admin-client#541 -->
## Models used for each step of QubesOS/qubes-core-admin-client#541

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (RESUBMIT-ATTRIB: found in the 9-12 Dec expansion passes; no record ties it to a session) |
| verification | Claude Opus 5.5 (L1-e2e-dom0, the 12 Dec bare-metal run, per RESUBMIT-ATTRIB); Claude Opus 5.5 (this lane: unit arms and CI jobs in the CI image, live run on bare-metal Qubes OS 4.3.2) |
| code | Claude Opus 5.5 (this lane wrote every line of 84517bc, ed67ba4 and 39e87cb; the posted 873d64a was Claude Opus 5.5, per RESUBMIT-ATTRIB) |
| review | Claude Opus 5.5 (judge JQ2-L1, 12 Dec, per RESUBMIT-ATTRIB), GPT 6.3 Astra (this council: plan round 1, patch rounds 2 and 3, shape round on tree c92aa706, prose cut and reader test) |
| text | Claude Fable 5.1 (PR body, written by prose_writer.py from FACTS.md, the final patches and three maintainer PR bodies), shortened by the cut-only prose round (cuts by GPT 6.3 Astra); Claude Opus 5.5 (commit messages, which give the title, FACTS.md, the disclosure sentence and the proof README) |
| kind judgement | unknown for the original [perf:low] (RESUBMIT-ATTRIB records no kind step); this lane, Claude Opus 5.5, kept it: fewer Admin API calls at reconnect, no functional change |
<!-- /models: QubesOS/qubes-core-admin-client#541 -->

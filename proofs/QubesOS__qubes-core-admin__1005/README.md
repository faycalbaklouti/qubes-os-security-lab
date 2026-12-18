# qubes-core-admin#1005: a failed disposable start leaves a halted qube behind (merged, with a fix this test found)

On Qubes OS 4.3.2, a failed start left an unnamed disposable halted on the system. Both heads of the pull request remove it. This test also found a hang in the first head: a normal `qvm-run --dispvm` ran its command but never returned. The second head fixed the hang and was merged on 12 December 2026. The runs were on bare metal, and the logs are [`raw/run-1005-origHEAD-d2474612.log`](raw/run-1005-origHEAD-d2474612.log) and [`raw/run-1005fix.log`](raw/run-1005fix.log).

The pull request is [QubesOS/qubes-core-admin#1005](https://github.com/QubesOS/qubes-core-admin/pull/1005), "dispvm: delete halted auto_cleanup qubes on failed start", against `release4.3`. This record tested the original head `d247461289972cf23bca90ef45eabba0ba09e836` and the second head `5e6c1d25d1143e5cedf4159cce5392c4e7f24d0d`, which was pushed on 12 December 2026 at 12:22 UTC after the first test. marmarek merged `5e6c1d25` the same day at 18:13 UTC. The tested build of the second head has the same tree, `8f47b737`, as the merged commit ([`traces/01-build-how-the-tested-packages-were-made.txt`](traces/01-build-how-the-tested-packages-were-made.txt)).

## Result

The failing template is a disposable template with `memory` and `maxmem` set to 40000 MiB on a 32 GiB host, so every start of its disposables fails with "Not enough memory". In the logs their names end in `-dvmf` and `-dvm`. Stock is 4.3.53, the original head is `d2474612`, and the second head is `5e6c1d25`.

With the failing template:

| Package | Unnamed disposable | Named disposable |
|---|---|---|
| Stock | left behind, halted | kept, halted |
| Original head | removed | kept, halted |
| Second head | removed | kept, halted |

With the normal template:

| Package | Unnamed disposable | Named disposable |
|---|---|---|
| Stock | runs, removed | starts, stops, stays |
| Original head | runs, then hangs | starts, stops, stays |
| Second head | runs, removed | stays |

Cases 1 and 2 are the unnamed and the named disposable of the failing template, and case 3 is the unnamed disposable of the normal template. The commands were `qvm-run --dispvm=<failing template> -- true` for case 1, `qvm-start` of the named disposable for case 2, and `qvm-run -p --dispvm=<normal template> -- 'echo ...'` for case 3. With the original head case 3 runs its command, and then `qvm-run` hangs in the cleanup. After about 6 minutes the disposable `disp257` was still there, and the original record says `qvm-run` was then killed by hand.

The stock rows come from the clean stock arm in [`raw/run-1005-origHEAD-d2474612.log`](raw/run-1005-origHEAD-d2474612.log). In [`raw/run-1005fix.log`](raw/run-1005fix.log) another test on the same machine disturbed the stock arm: the log shows `Got empty response from qubesd`. The original record names the cause: a policy file with an invalid name in `/etc/qubes/policy.d/`. For about 15 s it made `admin.vm.Kill` in qubesd fail with `AccessDenied: invalid filename`. The arm with the second head ran after that file was gone. In that arm the two named disposables already existed from the disturbed stock arm (`VM ... already exists` in the log). So for the second head the log shows the failing named disposable halted after its failed start, and the normal named disposable halted at the end, but not its start and stop.

<details><summary>Original head: the failed unnamed disposable is removed, and the normal one is still there 6 minutes later</summary>

From [`raw/run-1005-origHEAD-d2474612.log`](raw/run-1005-origHEAD-d2474612.log), lines 78 to 87:

```text
qubesadmin.exc.QubesVMNotFoundError: No such domain: 'disp2696'
[10:37:24] [after] qvm-run rc=1
[10:37:28] [after] DispVMs of e2e-l1-dvmf after failed start: []
[10:37:28] [after] case 2: named disposable e2e-l1-ndispf, qvm-start
Error: Not enough memory to start domain 'e2e-l1-ndispf'
[10:37:29] [after] qvm-start rc=1
[10:37:31] [after] after failed start: e2e-l1-ndispf|DispVM|Halted
[10:37:31] [after] case 3 (regression): normal unnamed disposable from e2e-l1-dvm
ran-in-disp257
[10:43:48] [after] DispVMs of e2e-l1-dvm left: [disp257|DispVM|e2e-l1-dvm ]
```

The same log, stock arm, lines 39 to 41: the failed unnamed disposable `disp769` is left behind.

```text
qubesadmin.exc.QubesVMNotStartedError: Domain is powered off: 'disp769'
[10:36:17] [before] qvm-run rc=1
[10:36:20] [before] DispVMs of e2e-l1-dvmf after failed start: [disp769|DispVM|Halted|e2e-l1-dvmf ]
```

</details>

<details><summary>Second head: the normal unnamed disposable runs and is removed</summary>

From [`raw/run-1005fix.log`](raw/run-1005fix.log), lines 84 to 86. `disp7031` is the one that the disturbed stock arm left behind.

```text
[12:09:35] [after] case 3 (regression): normal unnamed disposable from e2e-l1-dvm
ran-in-disp2698
[12:09:49] [after] DispVMs of e2e-l1-dvm left: [disp7031|DispVM|e2e-l1-dvm e2e-l1-ndisp|DispVM|e2e-l1-dvm ]
```

</details>

## Why the original head hangs

After the command, `qvm-run` asks qubesd to kill the disposable. The kill fires `domain-shutdown`, and its handler `DispVM.on_domain_shutdown()` called `_delete_domain()`, which waited for `_domain_stopped_future`.

Event handlers run in their own task, because `fire_event_async` uses `asyncio.create_task`. So in the handler the guard `current_task() is not _domain_stopped_future` was always true, and the handler waited for the very future that was waiting for it.

The second head skips that wait in the `domain-shutdown` handler, with `_delete_domain(wait_for_stop=False)`. Other callers still wait. `test_028` now fires `domain-shutdown` through `fire_event_async` inside a pending `_domain_stopped_future`, with a 10 s timeout. It fails with `TimeoutError` on the original code and passes with the fix. In `qubes.tests.vm.dispvm` the fix gives 22 tests, OK with 1 skipped ([`raw/unit-current-head.log`](raw/unit-current-head.log)). The original code with the new test gives 1 error ([`raw/unit-original-code-new-test.log`](raw/unit-original-code-new-test.log)).

## How it was tested

The RPMs were built from the PR branch on `release4.3`, which is 4.3.53 plus pylint adjustments. Stock is the signed `qubes-core-dom0-4.3.53-1.fc41`. KSM was off in dom0 (`run=0` in [`raw/run-1005fix.log`](raw/run-1005fix.log)).

| Item | Version |
|---|---|
| Machine | bare-metal Qubes OS 4.3.2 test machine, 32 GiB |
| Xen | 4.19.6 |
| dom0 kernel | 6.18.64-1.qubes.fc41 |
| `qubes-core-dom0` | 4.3.53-1.fc41, stock |
| `python3-qubesadmin`, `qubes-core-admin-client` | 4.3.36 |
| `qubes-core-qrexec-dom0` | 4.3.15 |
| Test qubes | based on fedora-44-xfce |

After each run the signed `qubes-core-dom0-4.3.53-1.fc41` was reinstalled, and `rpm -V` was clean apart from the pre-existing `/var/run/qubes` note. The logs show the cleanup of most test qubes but list `disp257` and `disp7031` as left over. The original record says all test disposables were removed afterwards.

## Not covered

- Preloaded disposables with a failing start were not exercised.
- pylint was not run locally on the fix, and black was clean.

## Files

| File | What it holds |
|---|---|
| [raw/run-1005-origHEAD-d2474612.log](raw/run-1005-origHEAD-d2474612.log) | the clean stock arm and the original head |
| [raw/run-1005fix.log](raw/run-1005fix.log) | the disturbed stock arm and the second head |
| [raw/unit-current-head.log](raw/unit-current-head.log), [raw/unit-original-code-new-test.log](raw/unit-original-code-new-test.log) | the unit tests with the fix, and the original code with the new test |
| [traces.md](traces.md), [traces/](traces/) | the runs as folds, and the same steps as separate text files |
| [tested-paragraph.md](tested-paragraph.md) | the test summary written for the PR description |

Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra.

Written with AI assistance.

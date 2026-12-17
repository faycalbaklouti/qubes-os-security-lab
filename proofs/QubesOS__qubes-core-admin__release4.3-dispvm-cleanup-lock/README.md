# A preloaded disposable outlives its deletion on release4.3 (qubes-core-dom0 4.3.55)

On release4.3, qubesd can delete a preloaded disposable while the disposable is still starting. The preload code
calls `DispVM.cleanup()` when it drops a preload, for example when `preload-dispvm-max` goes down. `kill()`
reports a qube that is still starting as not running, so `cleanup()` removes it from qubesd's list right away.
Removing its volumes then fails because they are in use. The start finishes anyway, so the qube runs while qubesd
no longer tracks it. In the openQA run of 17 Dec (build 2026121704-4.3), `system_tests_dispvm` failed from
`test_016_preload_race_less` on for this reason: the leaked qube fails the teardown of every later test.

This page is the test record for a two-commit patch on `release4.3` that makes `cleanup()` wait for a start in
progress. ben asked for a fix of this regression instead of a revert of #1005.

| | |
|---|---|
| Commits | `b52143a5` "Wait for a start in progress in DispVM.cleanup()" and `056b4248` "tests: check that cleanup() waits for a start in progress" on `release4.3` `d092db8b` (4.3.55); tree `23f57aaf`; [patches](patches/) |
| Changed | `qubes/vm/dispvm.py` (the body of `cleanup()` moves under `async with self.startup_lock:`, 9 lines in, 8 out), `qubes/tests/vm/dispvm.py` (one test, 28 lines) |
| Cause | the backport in QubesOS/qubes-core-admin#1005 of "Skip cleanup of named disposables" from #867, without "Cancel startup on request for domain to stop"; first in qubes-core-dom0 4.3.55 (the merge comes after "version 4.3.54") |
| Tested on | bare-metal Qubes OS 4.3.2, Xen 4.19.6-9, dom0 kernel 6.18.66-2, KSM off in dom0 so it doesn't change the timing |

## What the openQA run shows

From the [test log](https://openqa.qubes-os.org/tests/209536/file/system_tests-tests-qubes.tests.integ.dispvm.log)
of job 209536 (`disp3745` is the preload, still starting when the maximum drops):

```text
INFO:vm.disp3745:Starting qube disp3745
INFO:vm.test-inst-dvm:Removing excess qube(s) from preloaded list because there may be absent qubes: 'disp3745'
INFO:vm.disp3745:Setting Qubes DB info for the qube
INFO:vm.disp3745:Activating qube
ERROR:asyncio:Task exception was never retrieved
future: <Task finished name='Task-32087' coro=<DispVM.cleanup() done, ...> exception=StoragePoolException('  Logical volume qubes_dom0/vm-disp3745-private-snap in use.')>
  File "/usr/lib/python3.13/site-packages/qubes/vm/dispvm.py", line 982, in cleanup
    await self.kill()
qubes.exc.QubesVMNotStartedError: Domain is powered off: 'disp3745'
  File "/usr/lib/python3.13/site-packages/qubes/vm/dispvm.py", line 985, in cleanup
    await self._delete_domain()
qubes.exc.StoragePoolException:   Logical volume qubes_dom0/vm-disp3745-private-snap in use.
```

The teardown of `test_016` then times out waiting for libvirt events, with `libvirt event impl drain timeout`. It
also finds the qube object still alive, so `assert not leaked` fails. The
[object graph](https://openqa.qubes-os.org/tests/209536/file/system_tests-objgraphs-qubes.tests.integ.dispvm.tar.gz)
shows `disp3745` held by its QubesDB watch (`Handle LocalVM._qdb_watch_reader()`). The timed-out wait leaves
libvirtaio's drain state set, so every later teardown in the same test process fails at once on
`assert self._finished is None` (libvirtaio.py line 345). That is 30 tests from `test_016` on, 61 failures in 40
tests.

## Why this patch and not the cherry-picks from main

On main, `kill()` first cancels a start in progress ("Cancel startup on request for domain to stop"). I cherry-picked
that commit with "Shield start cleanup from cancellation", "Add tests for async_shield" and "Skip halted exception
on kill if cancelled start" onto release4.3. I tested that build (`4.3.55-1.B1t`) on the same machine. Every
kill or shutdown during a start cancelled the start, and then `qvm-start` got no answer: it was still waiting when
the test stopped it after 150 s. An external destroy during `qvm-run --dispvm` hung the same way, and the disposable
was still listed after qubesd was restarted to recover. Signed 4.3.55 returned in all of these cases.

| Scenario | signed 4.3.55 | cherry-picks (`4.3.55-1.B1t`) |
|---|---|---|
| `qvm-kill` during `qvm-start`, early | kill has no effect yet, the start completes | "Cancelling domain startup"; `qvm-start` no answer in 150 s; qube Halted with six LVs named after it (three after a normal shutdown) |
| `qvm-shutdown` during `qvm-start`, early | the start completes | the same hang, six LVs |
| `qvm-kill` during `qvm-start`, second try | the start fails at once with "Cannot connect to qrexec agent", qube Halted | the same hang, six LVs (the kill came 68 ms into the start in this run) |
| `qvm-shutdown` during `qvm-start`, after "Activating qube" | the start completes | the same hang; the qube keeps running |
| domain destroyed with `xl destroy` during `qvm-run --dispvm` | `qvm-run` fails at once with "Cannot connect to qrexec agent", disposable removed | `qvm-run` no answer in 150 s; disposable still listed, also right after a qubesd restart |

The cancelled task is the handler of `admin.vm.Start` itself, because `start()` records the task it runs in.
On release4.3 the Admin API closes the connection only from the exception handlers and the success branch of
`respond()`. A cancelled handler raises `CancelledError`, which none of those handlers catches. So the client gets neither an answer nor a closed
connection. main has ben's "Clean return logic on transport success or failure" (from #751, not on release4.3),
which moves the close into `finally:`. An in-process check with the real Admin API protocol, the real
`admin.vm.Start` handler and the real `cancel_start()`, with a stub qube in place of the start, shows the difference
([script](scripts/cancel_reply_check.py), [run](scripts/cancel-check-run.sh), [log](unit/cancel-check.log)). On
main, and on release4.3 with the cherry-picks plus that `respond()` change
([diff](patches/respond-finally-on-release4.3-check.diff)), the client gets EOF, which the client library reports as
an error. On release4.3 with the cherry-picks alone it gets nothing within 3 s. No build with that `respond()` change
ran on the test machine.

The destroy case hangs through a lock cycle. The domain-stopped handler holds its lock while it waits for the
cancelled start, and the start's cleanup waits for that handler before it removes the disposable. On release4.3 it
first waits for the stop future that the follow-up commit of #1005 added to `_delete_domain()`. On main the same
cleanup would wait for the handler's lock in `remove_from_disk()`. That is from reading the code, not from a test
on main. A second build without the cancel in the domain-stopped handler (`4.3.55-1.B2`) didn't hang there, but
still hung in all four kill and shutdown cases. It also left a qube Paused after a late shutdown. And after a client
was killed during a start that was also starting the net qube, the net qube stayed Paused and qrexec to it failed.

## Live test of this patch

The packages were the signed 4.3.55 from current-testing and this patch built as an RPM in Fedora 41. The patch
build is `qubes-core-dom0-4.3.55-1.C2.fc41`, from head `056b4248` with tree `23f57aaf`. A rebuild of `release4.3` itself
has the same file digests as the signed 4.3.55 apart from compiled bytecode and one gzipped man page
([comparison](rpm-build/digests-signed-vs-rebuild.log)). Throwaway qubes were based on `fedora-44-xfce`. After the
runs the signed `qubes-core-dom0-4.3.53-1.fc41` that was installed before was put back, with `rpm -V` output the same
as before ([package state](live/package-state.log)).

| Scenario | signed 4.3.55 | this patch |
|---|---|---|
| `preload-dispvm-max` 1, then `''` while the preload waits for its halted net qube to start (twice) | both times the preload starts anyway and keeps running while `qvm-ls` no longer lists it; its three volumes and its libvirt definition stay | both times the start finishes, then the disposable is killed and removed within 7 s; no domain, volume or libvirt definition left |
| all of TC_21 (qubesd stopped) | 9 of 10 pass, `test_016_preload_race_less` among them; `test_021` fails (see below) | the same 9 pass, the same `test_021` failure |
| TC_10 and TC_04 (qubesd stopped) | not run here; openQA job 209536 shows all 6 passing on 4.3.55 | 6 of 6 pass |
| TC_20 on fedora-44-xfce with the dom0 display (qubesd stopped) | `test_010`, `test_013_preload_gui` and `test_014_preload_nogui` pass; `test_080_gui_app` errors (`TimeoutError`) and `test_090_edit_file` fails (see below); `test_100` didn't start within the 25 min limit | the same |
| `preload-dispvm-max` 1, then `''` while the preload is listed, starting or activating (twice each) | removed, no untracked domain, no volumes left; but both "starting" cases left a libvirt definition of the deleted qube | removed, nothing left |
| domain destroyed with `xl destroy` during `qvm-run --dispvm` | `qvm-run` fails at once with "Cannot connect to qrexec agent", disposable removed | the same |
| `qvm-kill` or `qvm-shutdown` during `qvm-start`, early and after "Activating qube" | as in the table above | the same |
| a qube whose start fails late (`qrexec_timeout` 1) | start fails, qube Halted | the same |
| `qvm-kill` of a client while its start also starts its net qube | both run, qrexec to the net qube works, a second client starts | the same |
| plain disposable, named disposable, disposable whose start fails (40000 MiB), preload use, refill and drop, AppVM start and shutdown | all pass, nothing left behind | the same |

The net qube scenario shows the outcome that breaks the job, a running qube that qubesd no longer tracks, at user
level. It doesn't reproduce the exact "in use" exception. The openQA log above is the evidence for that. In
release4.3 `QubesVM.start()` waits for a halted net qube to start before it starts the disposable's own volumes, and
the preload code can drop the preload during that wait.

In that scenario, with the patch, the cleanup step of the script still found the QubesDB daemon of the removed
disposable running about 1 s after the removal. That is the normal exit delay. For an ordinary disposable on the
signed 4.3.53, both daemons of the qube went away about 10 s after it left the list of qubes, three times out of
three ([daemon-lag.log](live/daemon-lag.log)).

Two GUI tests of TC_20 fail the same way with both packages. In `test_080_gui_app` the xterm window appears and
gets its key press, but the shell of the disposable doesn't exit within 30 s. In `test_090_edit_file` the file comes
back as `test1` instead of `Test test 2` and `test1`, so the text typed into the editor didn't reach it.

`test_021_preload_discard_outdated_setting` fails with both packages because this machine has no net qube.
The test removes the net qube of the disposable template to make the preload outdated, but there was none.

The test harness also fails in its own cleanup on a machine without a net qube. Its `remove_vms()` reads
`self.app.default_netvm.name` and raises `AttributeError: 'NoneType' object has no attribute 'name'`. A first
integration run on both packages failed that way in every test, so it shows nothing about this patch
([signed 4.3.55](live/s7.B0v2.log), [this patch](live/s7.C.log)). The runs in the table use the installed harness
with that one line changed to `getattr(self.app.default_netvm, "name", "")`, the same for both packages. The
reinstall at the end restored the file.

## test_016 itself on this machine

A disposable starts too quickly on this machine for `test_016` to hit the race with either package. The test drops
the maximum about a second after the preload appears, and by then the preload has its domain. I ran `test_016`
alone on signed 4.3.55 with the test process under a systemd CPU limit of 50, 30, 20 and 10 %. The question was
whether a slower test process moves the drop into openQA's window. The [calibration](live/session6/session6-calibration.log),
the [logs](live/session6/) and the [script](scripts/run-session6.sh) are in this folder. The test passed all four
times, and the drop never landed where openQA's did. At 50 % it came 79 ms after the preload's "Starting qube": `cleanup()` deleted the
preload, and its start then failed in libxl, another result of the same deletion.

```text
2026-12-17 21:17:17,940 vm.disp6745[847698]: Starting qube disp6745
2026-12-17 21:17:18,019 vm.test-inst-dvm[847698]: Removing excess qube(s) from preloaded list because there may be absent qubes: 'disp6745'
2026-12-17 21:17:21,665 vm.disp6745[847698]: Start failed: internal error: libxenlight failed to create new domain 'disp6745'
```

At 30 % and below the drop came before the preload's start. These runs are with 4.3.55 only. The same session was
stopped before the runs with this patch, because other work started on the machine while qubesd was stopped for
the tests. Nothing else from it is used here.

## Unit tests

Fedora 41 with Python 3.13, as in dom0, running `qubes.tests.run` on the modules init, vm.dispvm, vm.qubesvm,
vm.mix.dvmtemplate, vm.adminvm, vm.init and api_admin ([summary](unit/summary.log)):

| Tree | Result | `test_029_cleanup_waits_for_start` |
|---|---|---|
| `release4.3` (4.3.55) | 479 tests, 34 failures | not present |
| test commit only | 480 tests, 35 failures | FAIL: `Expected 'kill' to not have been called. Called 1 times.` |
| fix commit only | 479 tests, the same 34 failures | not present |
| both commits | 480 tests, the same 34 failures | ok |

The 34 failures are `api_admin` device tests that fail the same way on the untouched base in this container. black
(`-l80`) is clean, pylint rates both files 10.00, and mypy prints the same 3 errors as on the base
([lint](unit/)).

## Not covered

The `system_tests_dispvm` job wasn't run as a whole on this branch, and the patch wasn't run in openQA. TC_20 ran on
`fedora-44-xfce` only, not on the Debian and Whonix templates, and its two GUI tests fail on this machine with both
packages. `test_100` didn't run. TC_04 and TC_10 ran with the patch only. main wasn't tested: it has the
cancellation from #867 instead.

## Files

| File | What it holds |
|---|---|
| `live/arm-B0z.log`, `live/arm-Cz.log` | the net qube scenario with the signed 4.3.55 and with this patch |
| `live/arm-setup8.log`, `live/arm-teardown8.log` | creating and removing the two throwaway qubes of that scenario |
| `live/arm-B0v2.log`, `live/arm-C.log` | the other scenarios with the signed 4.3.55 and with this patch |
| `live/arm-B1t.log`, `live/arm-B1tv2.log`, `live/arm-B2.log` | the same scenarios with the cherry-picks, and with the domain-stopped change |
| `live/arm-B0.log` | a first pass with the signed 4.3.55 |
| `live/s7.B0y-tc21.log`, `live/s7.Cy-tc21.log` | TC_21 with both packages |
| `live/s7.Cy-tc10-tc04.log` | TC_10 and TC_04 with this patch |
| `live/s7.B0w-tc20.log`, `live/s7.Cw-tc20.log` | TC_20 with the dom0 display, with both packages |
| `live/s7.Cy-tc20.log` | a first TC_20 run without the dom0 display, stopped in `test_080_gui_app` |
| `live/s7.B0v2.log`, `live/s7.C.log` | the first integration run, which failed in the harness |
| `live/session6/` | `test_016` alone on signed 4.3.55 under a CPU limit: the session lines, the runner output and the test log of each run |
| `live/session3.log`, `live/session4.log`, `live/session5.log`, `live/daemon-lag.log` | the run order and the daemon exit check |
| `live/swap-log-lines.log`, `live/package-state.log` | the package swap record |
| `scripts/` | the scenario scripts, the session script of the CPU-limited runs and the in-process check |
| `rpm-build/` | the build script, the container file, the source commits and the digest comparison |
| `unit/` | the unit and lint logs, the in-process check log and the shape check of the branch |
| `patches/` | the two commits as `git format-patch` files, and the `respond()` change used only for the in-process check |

Each arm log starts with its `rpm -q` and boot_id line. Lines about webcam device listings for unrelated qubes on the
machine were removed from the arm logs with `grep -v webcam.Attached`. Four dying domains without a name (0 MiB)
stayed on the machine after the integration runs with both packages, and `xl destroy` doesn't remove them.

Models used: Claude Opus 5.5 for the triage, code, tests, builds, test runs and this page. GPT 6.3 Astra for the review of the plan, the patch, the final tree, the choice between this patch and the backport after ben's request (two rounds) and the PR text.

Written with AI assistance: AI models traced the failure, wrote the patch and this page and ran the tests on a bare-metal Qubes OS 4.3.2 machine, with no check by hand.

A preloaded disposable can be deleted while it is still starting. When the preload limit goes down, the preload code calls `DispVM.cleanup()` on a preload that hasn't created its domain yet. `kill()` then reports it as not running, so `cleanup()` deletes it at once, and the start goes on with a qube that qubesd no longer tracks. Its volumes can't be removed while the new domain uses them. In openQA this breaks `system_tests_dispvm` from `test_016_preload_race_less` on.

As ben asked in the [status room](https://matrix.to/#/#qubes-audit-status:matrix.org/$qiYSW947nmGtbULpR639GB6ozuGr80HTRy121KF_iAA), this fixes the regression that #1005 brought to release4.3 in qubes-core-dom0 4.3.55, instead of reverting it. #1005 took "Skip cleanup of named disposables" from #867 but not the commits that make `kill()` cancel a start in progress first. Here `cleanup()` takes the qube's startup lock instead, as `admin.vm.Remove` does. So it waits until the start is done before it checks whether the qube still exists.

The whole `system_tests_dispvm` job hasn't run on this branch. Please run it in openQA.

<details><summary><strong>Testing and verification</strong></summary>

In the failed openQA job on 4.3.55 ([job 209536](https://openqa.qubes-os.org/tests/209536)), dropping the preload `disp3745` during its start makes `cleanup()` fail with "Logical volume qubes_dom0/vm-disp3745-private-snap in use". The leaked qube then fails the teardown of every later test.

I tested on a bare-metal Qubes OS 4.3.2 machine, comparing the signed `qubes-core-dom0` 4.3.55 from current-testing with this branch built as an RPM. A disposable starts too quickly there for `test_016` to hit the race with either package. To reproduce it, I halted the disposable template's net qube and lowered the preload limit while the preload waited for it. In both 4.3.55 runs, the preload vanished from `qvm-ls` but kept running with its volumes. In both patched runs, it was killed and removed after its start.

TC_21 and TC_20 on `fedora-44-xfce` give the same results with both packages. TC_21's `test_021` fails on both because the machine has no net qube, and TC_20's two GUI tests fail on both with the same errors. TC_10 and TC_04 pass with this branch. I changed one line in the installed test harness for both packages, because its cleanup reads `default_netvm.name`. Kill and shutdown during a start, failed starts, and plain, named and preloaded disposables behave as on 4.3.55. The new unit test fails without the fix and passes with it.

Also not tested: TC_20 on the Debian and Whonix templates and its `test_100`, and main. Full logs, and why this doesn't backport the cancellation from main: PROOF_URL

</details>

<details><summary>openQA, 4.3.55: the race in test_016_preload_race_less</summary>

```text
INFO:vm.disp3745:Starting qube disp3745
INFO:vm.test-inst-dvm:Removing excess qube(s) from preloaded list because there may be absent qubes: 'disp3745'
INFO:vm.disp3745:Setting Qubes DB info for the qube
INFO:vm.disp3745:Activating qube
ERROR:asyncio:Task exception was never retrieved
future: <Task finished name='Task-32087' coro=<DispVM.cleanup() done, ...> exception=StoragePoolException('  Logical volume qubes_dom0/vm-disp3745-private-snap in use.')>
qubes.exc.QubesVMNotStartedError: Domain is powered off: 'disp3745'
qubes.exc.StoragePoolException:   Logical volume qubes_dom0/vm-disp3745-private-snap in use.
```

</details>

<details><summary>Preload dropped while its net qube starts</summary>

`qvm-features <template> preload-dispvm-max 1`, then `''` once qubesd logs "Starting qube" for the halted net qube; the status line counts the qube in `xl list`, in `qvm-ls` and its volumes 60 s later.

Signed 4.3.55:

```text
[2026-12-17T17:20:53.080Z] S8.1 net qube starting, preload 'disp8763' xl=0 qvm-ls=1, dropping the maximum
[2026-12-17T17:21:00.930Z] S8.1 disp8763 reached 'Activating qube'
[2026-12-17T17:22:02.235Z] disp8763: xl=1 qvm-ls=0 lvs=3 state=
```

This branch:

```text
[2026-12-17T17:23:27.148Z] S8.1 net qube starting, preload 'disp9736' xl=0 qvm-ls=1, dropping the maximum
[2026-12-17T17:23:35.044Z] S8.1 disp9736 reached 'Activating qube'
[2026-12-17T17:23:41.611Z] disp9736: xl=0 qvm-ls=0 lvs=0 state=
```

</details>

<details><summary>Integration tests</summary>

```text
TC_21, signed 4.3.55:  Ran 10 tests in 568.509s  FAILED (failures=1)  test_021_preload_discard_outdated_setting
TC_21, this branch:    Ran 10 tests in 565.912s  FAILED (failures=1)  test_021_preload_discard_outdated_setting
TC_10 and TC_04, this branch:  Ran 6 tests in 135.132s  OK
TC_20 on fedora-44-xfce, signed 4.3.55:  Ran 5 tests in 1502.763s  FAILED (failures=1, errors=1)  test_080_gui_app, test_090_edit_file
TC_20 on fedora-44-xfce, this branch:    Ran 5 tests in 1503.118s  FAILED (failures=1, errors=1)  test_080_gui_app, test_090_edit_file
```

</details>

<details><summary>Unit tests (qubes.tests.vm.dispvm and neighbours)</summary>

```text
release4.3:            Ran 479 tests  FAILED (failures=20, errors=14)
test commit only:      Ran 480 tests  FAILED (failures=21, errors=14)
  FAIL: test_029_cleanup_waits_for_start: Expected 'kill' to not have been called. Called 1 times.
fix commit only:       Ran 479 tests  FAILED (failures=20, errors=14)
both commits:          Ran 480 tests  FAILED (failures=20, errors=14)
  test_029_cleanup_waits_for_start ... ok
(the same 34 failures in every run: api_admin device tests that fail on release4.3 in this container)
```

</details>

Written with AI assistance: AI models traced the failure, wrote the patch and this text and ran the tests, with no check by hand (written by Claude Opus 5.5, reviewed by GPT 6.3 Astra).

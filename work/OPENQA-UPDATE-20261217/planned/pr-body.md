A preloaded disposable can finish starting after qubesd stops tracking it. Lowering `preload-dispvm-max` can drop a starting preload and call `DispVM.cleanup()`. `kill()` reports the qube as not running, so `cleanup()` deletes it but cannot remove its volumes while they're in use. This breaks openQA's `system_tests_dispvm` from `test_016_preload_race_less` onward.

The deletion comes from #1005, which brought "Skip cleanup of named disposables" to release4.3. On main, `kill()` first cancels any pending start. On release4.3, backporting that change made `qvm-start` hang if the qube was killed during startup. Instead, `cleanup()` waits for startup to finish under the qube's startup lock, which `admin.vm.Remove` also takes.

<details><summary><strong>Testing and verification</strong></summary>

In the failed 4.3.55 openQA job, dropping `disp3745` during startup makes `cleanup()` fail with "Logical volume qubes_dom0/vm-disp3745-private-snap in use".

I tested on a bare-metal Qubes OS 4.3.2 machine (Xen 4.19.6-9, dom0 kernel 6.18.66-2), comparing the signed `qubes-core-dom0` 4.3.55 from current-testing with this branch built as an RPM. A disposable starts quickly there, and `test_016` passes with both packages. To widen the startup window, I halted the disposable template's net qube and lowered the preload limit while the preload waited for it. In both 4.3.55 runs, the preload vanished from `qvm-ls` but kept running with its volumes intact. In both patched runs, it was killed and removed after startup.

Both packages fail TC_21's `test_021` because the machine has no net qube. Both fail TC_20's two GUI tests with the same errors. TC_10 and TC_04 pass with this branch. I changed one line in the installed integration harness because its cleanup reads `default_netvm.name`.

Preload drops, `qvm-kill` and `qvm-shutdown` during a start, a start that fails, starting a client together with its net qube, and plain, named and preloaded disposables behave as on 4.3.55. With #867's cancellation commits, `qvm-start` got no answer within 150 s when the qube was killed or shut down during startup. The new unit test fails without the fix and passes with it.

Not tested: TC_20 on the Debian and Whonix templates, its `test_100`, and openQA itself. Full logs: PROOF_URL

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

<details><summary>Cancellation commits cherry-picked: qvm-kill during qvm-start</summary>

`timeout 150 qvm-start app` in the background, then `qvm-kill app` as soon as qubesd logs "Starting qube app" (test qube renamed to its role):

```text
[2026-12-17T15:47:28.603Z] S3 kill early rc=0
2026-12-17T15:47:28.588638+00:00 dom0 qubesd[55110]: INFO: vm.app: Cancelling domain startup
[2026-12-17T15:49:58.331Z] S3 kill early: S3 qvm-start rc=124
[2026-12-17T15:50:03.597Z] app: xl=0 qvm-ls=1 lvs=6 state=Halted
```

Signed 4.3.55, the same steps:

```text
[2026-12-17T15:41:26.480Z] S3 kill early rc=0
[2026-12-17T15:41:32.521Z] S3 kill early: S3 qvm-start rc=0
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

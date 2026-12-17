On 4.3.55, `cleanup()` deletes a preloaded disposable that is still starting, and the start then finishes on a qube that qubesd no longer tracks. The first failing case is `TC_21_DispVM_Preload.test_016_preload_race_less` ([test log](https://openqa.qubes-os.org/tests/209536/file/system_tests-tests-qubes.tests.integ.dispvm.log)). It sets `preload-dispvm-max` to 1, and a second later to an empty value, while the new preload `disp3745` is still starting and has no domain yet. dom0 drops it from the preload list and calls `cleanup()`. `kill()` finds no domain and raises "Domain is powered off", so `cleanup()` removes the qube from qubesd's list and then its volumes. But the start goes on and creates the domain, so the volumes are in use and the qube keeps running:

```
INFO:vm.disp3745:Starting qube disp3745
INFO:vm.test-inst-dvm:Removing excess qube(s) from preloaded list because there may be absent qubes: 'disp3745'
INFO:vm.disp3745:Setting Qubes DB info for the qube
INFO:vm.disp3745:Activating qube
qubes.exc.QubesVMNotStartedError: Domain is powered off: 'disp3745'
qubes.exc.StoragePoolException:   Logical volume qubes_dom0/vm-disp3745-private-snap in use.
```

Every later test fails because of that qube. The teardown of test_016 timed out waiting for libvirt events with "libvirt event impl drain timeout". It also found `disp3745` still in memory, held by its Qubes DB watch, so "assert not leaked" failed. After that timeout libvirtaio's drain stays marked as running, so each later teardown in the same test process fails at once on `assert self._finished is None`. That's all 29 later tests, 61 failures in 40 tests.

Our backport qubes-core-admin#1005 took "Give insightful name to domain removal method" and "Skip cleanup of named disposables" from your qubes-core-admin#867. It left out "Cancel startup on request for domain to stop", "Shield start cleanup from cancellation" and "Skip halted exception on kill if cancelled start". On main, `kill()` cancels the start first, so `cleanup()` can't delete a qube that is still starting.

Those three commits made `qvm-start` hang on 4.3 because 4.3 also lacks your "Clean return logic on transport success or failure" from qubes-core-admin#751. A kill cancels the task the start runs in, and for `qvm-start` that task is the Admin API handler of the call. Without that commit, the Admin API neither answers nor closes the connection when its handler is cancelled. So `qvm-start` got no answer within 150 s when the qube was killed or shut down during its start. With the commit, the connection is closed and the client gets an error instead, as on main.

A second hang came when the domain of a starting disposable was destroyed from outside. The domain-stopped handler holds its lock while it waits for the cancelled start, and the start's cleanup waits for that handler before it removes the disposable. In my runs with the cancellation commits, a start cancelled by `qvm-kill` also left behind the volumes it had created. When I killed a qube while its start was also starting its net qube, the net qube stayed paused. Main has the same code for these, so I think it behaves the same, but I haven't tested main.

So for the fix I'd keep #1005 and add one commit to release4.3, with its test in a second one. In it, `cleanup()` takes the qube's startup lock, as `admin.vm.Remove` does, and so waits until the start is done. On a 4.3 test machine it removes the qube once its start is done, where 4.3.55 left it running untracked, and the dispvm tests show no new failures. I'll link the PR here.

Written with AI assistance (log analysis, tests and text by Claude Opus 5.5, reviewed by GPT 6.3 Astra).

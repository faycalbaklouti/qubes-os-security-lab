On 4.3.55, `cleanup()` deletes a preloaded disposable mid-startup. It finishes starting untracked by qubesd. The first failing case is `TC_21_DispVM_Preload.test_016_preload_race_less` ([test log](https://openqa.qubes-os.org/tests/209536/file/system_tests-tests-qubes.tests.integ.dispvm.log)). It sets `preload-dispvm-max` to 1, then to `''` a second later while `disp3745` is starting but has no domain yet. dom0 drops it from the preload list and calls `cleanup()`. `kill()` finds no domain and raises "Domain is powered off", so `cleanup()` removes the qube from qubesd's list and then its volumes. But startup creates the domain, keeping the volumes in use and the qube running:

```
INFO:vm.disp3745:Starting qube disp3745
INFO:vm.test-inst-dvm:Removing excess qube(s) from preloaded list because there may be absent qubes: 'disp3745'
INFO:vm.disp3745:Setting Qubes DB info for the qube
INFO:vm.disp3745:Activating qube
qubes.exc.QubesVMNotStartedError: Domain is powered off: 'disp3745'
qubes.exc.StoragePoolException:   Logical volume qubes_dom0/vm-disp3745-private-snap in use.
```

 The test_016 teardown timed out waiting for libvirt events with "libvirt event impl drain timeout". It also found `disp3745` still in memory, held by its Qubes DB watch, so "assert not leaked" failed. The timeout leaves libvirtaio's drain marked as running. All 29 later teardowns in that process fail immediately on `assert self._finished is None`. The run had 61 failures in 40 tests.

Our backport qubes-core-admin#1005 took "Give insightful name to domain removal method" and "Skip cleanup of named disposables" from your qubes-core-admin#867. It left out "Cancel startup on request for domain to stop", "Shield start cleanup from cancellation" and "Skip halted exception on kill if cancelled start". On main, `kill()` cancels the start first, so `cleanup()` can't delete a qube that is still starting.

Those three commits made `qvm-start` hang on 4.3 because 4.3 also lacks your "Clean return logic on transport success or failure" from qubes-core-admin#751. A kill cancels the startup task, which for `qvm-start` is the Admin API handler. Without that commit, the Admin API neither answers nor closes the connection when its handler is cancelled. Killing or shutting down the qube during startup left `qvm-start` waiting for 150 s. With the commit, the connection closes and the client gets an error, as on main.

Destroying a disposable's domain externally during startup caused a second hang. The domain-stopped handler holds its lock while it waits for the cancelled start, and the start's cleanup waits for that handler before it removes the disposable. In my tests with the cancellation commits, `qvm-kill` also left volumes created during the cancelled start. Killing a qube while it was starting its net qube left the net qube paused. Main has the same code for these, so I think it behaves the same, but I haven't tested main.

I'd keep #1005 and add separate fix and test commits to release4.3. Like `admin.vm.Remove`, `cleanup()` takes the startup lock and waits for startup to finish. On a 4.3 test machine the fix removed the qube after startup. 4.3.55 left it running untracked. The dispvm tests showed no new failures. I'll link the PR here.

Written with AI assistance (log analysis, tests and text by Claude Opus 5.5, reviewed by GPT 6.3 Astra).

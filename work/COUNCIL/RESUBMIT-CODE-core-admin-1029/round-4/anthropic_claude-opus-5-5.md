1. The smallest fix is to raise `QubesVMNotHaltedError` in `on_property_pre_set_netvm()` when the running qube's stubdomain still has an entry under `device/vif`. On its own, that new refusal would break `default_netvm` changes. Running qubes that come earlier in `self.domains` would be detached before the HVM raised, and the property would keep the old value. On `main` the only refusal in this handler, `QubesVMNotStartedError`, depends only on `newvalue`. So the first running qube raises before anything is detached. The patch closes that gap with a check pass before the detach pass (`qubes/app.py:2050-2052`). arm4-no-first-pass shows `test_210` failing with "Called 2 times" without it. The diff does only these two things. `git diff -w` on `qubes/app.py` is 9 added and 2 removed lines, and the rest is the existing loop body re-indented.

2. `NetVMMixin.check_emulated_nic_netvm_change()` owns the decision (`qubes/vm/mix/net.py:596-616`). It has two callers: `qubes/vm/mix/net.py:622`, inside the `property-pre-set:netvm` handler, and `qubes/app.py:2052`, in the `default_netvm` pre-pass. The same thing is computed in these places:
   - **Called twice per qube:** for every qube that follows the default, the check runs once at `app.py:2052` and again through the handler at `net.py:622`. It gives the same answer both times. You can't remove either call: the handler serves direct sets, resets and `apply_deferred_netvm`.
   - **Running state checked twice:** `net.py:605` (`and self.is_running()`) repeats a test that `stubdom_xid` already does (`qubes/vm/qubesvm.py:1129-1152` returns -1 when the qube isn't HVM or isn't running). The cached value is reset when the domain stops (`qubesvm.py:1965`, and `property-reset:stubdom_xid` at 2018).
   - **Filter not copied:** the filter `hasattr(vm, "netvm") and vm.property_is_default("netvm")` is now written once in this handler (`app.py:2045-2049`). It was there before too, and it also appears at `app.py:997-1001` and `app.py:2073` on `main`. The diff adds no new copy.

3. I searched `qubes/` for `stubdom_xid`, `xs.ls(`, `xs.read(`, `device/vif`, `QubesVMNotHaltedError` and `property-pre-set:netvm`. The patch reuses what exists:
   - **Stubdomain id:** `stubdom_xid` (`qubesvm.py:1129`).
   - **xenstore access:** the existing `self.app.vmm.xs.read("", path)` style, applied with `ls` the same way `qubes/ext/pci.py:124` does it.
   - **Error and message:** `qubes.exc.QubesVMNotHaltedError`, with a `{!s}` message like the neighbouring "Cannot dynamically attach to stopped qube {!s}".
   - **Tests:** the existing `TC_00_NetVMMixin` fixtures (`get_vm`, `setup_netvms`) and `TC_90_Qubes`.

   No helper lists a stubdomain's vifs, and libvirt XML can't tell whether PV drivers have unplugged the card. The patch duplicates no helper.

4. I'd delete nothing that blocks shipping. Two pieces of test code exercise a guard or existing wiring rather than a behaviour:
   - **`test_147`, `qubes/tests/vm/mix/net.py:356-358` ("once the qube is shut down"):** this step patches `is_running` to False while the mock keeps `_stubdom_xid` cached at 5. qubesd never gets into that state, because a stop resets the cache (`qubesvm.py:1965`). So the step only shows the guard at `net.py:605`. arm5-no-running-check fails only because of this stale cache, in `test_147` and in `test_210`'s cleanup line.
   - **`test_210`, `qubes/tests/app.py:1532-1533` (`del self.app.default_netvm` under `assertRaises`):** the reset goes into the same handler with `newvalue=None`, the case the set-to-`None` line just above already tests. `test_209_default_netvm_reset` (`qubes/tests/app.py:1471-1495`) already covers the reset wiring on `main`.

   The other steps test behaviours the commit message claims: refusal for another netvm and for none, no detach, setting the netvm the qube already has, the unplugged card, and the atomic `default_netvm` change.

5. Nothing changes in operators, defaults or existing tests, and no existing test is edited. The public behaviour change is the refusal itself, which the project lead asked for as a temporary measure (andrewdavidwong, 13 Jan 2026, https://github.com/QubesOS/qubes-issues/issues/10459). The PR text should name two consequences of it:
   - **`default_netvm` blocked globally:** one running HVM that follows the default and still has its emulated card now blocks every `default_netvm` change, for all qubes.
   - **Paused HVMs:** a paused HVM with a stubdomain vif is now refused at once instead of having the change deferred. The check runs before the paused branch at `net.py:637-642`.

BLOCKING: none

NON-BLOCKING:
- `qubes/vm/mix/net.py:605` `and self.is_running()` repeats the running check inside `stubdom_xid` (`qubesvm.py:1136-1137`, cache reset at 1965). Its only observed effect is in a mocked state qubesd never reaches (arm5). | Optional: remove line 605, the step at `qubes/tests/vm/mix/net.py:356-358`, and `test_210`'s trailing cleanup `self.app.default_netvm = None`. If kept, the code still behaves correctly.
- `qubes/tests/app.py:1532-1533` repeats the set-to-`None` case through the same handler, and `test_209` already covers the reset wiring. | Delete those 2 lines.
- The global `default_netvm` refusal and the immediate refusal for paused HVMs are visible behaviour changes. | Name both in one clause of the PR text (description skill D2.3). No code change.
- The check runs twice for each qube that follows the default (`app.py:2052` and `net.py:622`). | Keep it. Neither call can go, and the second call is a read-only xenstore lookup.

CHOICE: n/a
VERDICT: ship

# Lead: a guest-requested reboot hits an undefined method in qubesd, and the domain is never destroyed

Repository: QubesOS/qubes-core-admin, main at e4f81ba169bc. Commits: 56b3b9414f65, 465ea49ca823, 7b50ef36ef9c and 0958ccbcef7a (QubesOS/qubes-core-admin#810 and #1028, merged 13 and 14 Dec 2026).

## What it is

On current main, when a qube asks Xen for a reboot, qubesd's stop handler calls `self._check_reboot_counter()`. No such method exists. The same series changed `<on_reboot>` from `destroy` to `preserve` for every qube, so libxl no longer removes the domain and qubesd never gets to its own `destroy()` call. The domain stays in Xen as a shut-down domain, the `domain-stopped` and `domain-shutdown` events never fire, and qubesd's cached state says the qube is Halted.

Any qube can do this, also one with `allowed_reboots` at its default of 0, because the common libvirt template now says `preserve` for all of them.

## Status and evidence

Unconfirmed on a live system. The evidence is the source at e4f81ba1 and a scratch test on the repository's own unit-test helpers. Nothing ran on Xen.

No security impact is shown or expected. The effect stays with the qube that triggers it and with dom0's bookkeeping for that qube. Under the Qubes threat model this is a functional regression, not a security issue.

Affected: builds of qubes-core-admin main from e4f81ba1 on, together with qubes-core-libvirt 12.8.0-2 or newer (which adds `VIR_DOMAIN_EVENT_STOPPED_REBOOT`). That is the R4.4 development line. R4.3 is not affected: `release4.3` at d092db8b still has `<on_reboot>destroy</on_reboot>` (`templates/libvirt/xen.xml:114` there), has no `allowed_reboots`, and its libvirt branch (10.5.0-3) lacks the constant.

## Code

All in `qubes/vm/qubesvm.py` at e4f81ba1 unless noted.

```
1848  elif event == libvirt.VIR_DOMAIN_EVENT_STOPPED:
1849      self.on_libvirt_domain_stopped(detail=detail)

1921  def on_libvirt_domain_stopped(self, detail):
1927      self._is_running = False
1928      self._power_state = "Halted"
1937      asyncio.ensure_future(self._domain_stopped_coro(detail=detail))

1939  async def _domain_stopped_coro(self, detail):
1948      self._domain_stopped_event_handled = True
1950      try:
1951          if detail == libvirt.VIR_DOMAIN_EVENT_STOPPED_REBOOT:
1952              self._check_reboot_counter()          # not defined anywhere
1958          if self._start_requested:
1959              await self.save_mem()
1960              self.libvirt_domain.destroy()
1961          elif detail == libvirt.VIR_DOMAIN_EVENT_STOPPED_REBOOT:
1962              self.libvirt_domain.destroy()
1964          self._id = -1
1970          await self.fire_event_async("domain-stopped")
1971          await self.fire_event_async("domain-shutdown")
1979      except Exception as e:
1980          self.end_lifecycle_waiter(event="STOPPED", exc=e)
1981          raise

1983  def _check_and_increment_reboot_counter(self) -> None:   # the only definition
```

`git grep _check_reboot_counter e4f81ba169bc` finds line 1952 and nothing else.

`templates/libvirt/xen.xml:114` is `<on_reboot>preserve</on_reboot>`, inside the block every qube uses.

qubes-core-libvirt main, `0020-libxl-Propagate-reboot-stopped-reason.patch`: for a guest reboot the libxl driver now emits `VIR_DOMAIN_EVENT_STOPPED` with detail `VIR_DOMAIN_EVENT_STOPPED_REBOOT` (value 8). With `preserve` the driver does nothing else.

The call and the definition were both added by 56b3b9414f65 with different names. 465ea49ca823 moved the call under the REBOOT detail. 7b50ef36ef9c added `preserve` and the `destroy()` calls. 0958ccbcef7a moved the check inside the `try`.

## What the unit harness shows

`raw/aws2/scripts/scratch/scratch_reboot_path.py` builds a `QubesVM` with the repository's `QubesVMTestsMixin`, replaces the libvirt domain and event firing with mocks, and calls `on_libvirt_domain_stopped()`. Output at e4f81ba1 (`raw/aws2/logs/tests/scratch-tip.log`):

```
[3] libvirt module WITH the constant (=8), detail=REBOOT, code as merged:
  result=[AttributeError("'QubesVM' object has no attribute '_check_reboot_counter'")] fired=[] destroy_calls=0 _id=42 ...
[4] control: constant present, detail=SHUTDOWN:
  result=[None] fired=['domain-stopped', 'domain-shutdown'] destroy_calls=0 _id=-1 ...
[5] method name aliased to the defined one, allowed_reboots default (0), detail=REBOOT:
  result=[None] fired=['domain-stopped', 'domain-shutdown'] destroy_calls=1 _id=-1 ...
[6] method name aliased, allowed_reboots=1, two REBOOT stops in a row:
  ... destroy_calls=1 ... save_mem=1 start=1
  ... destroy_calls=2 ... save_mem=1 start=1
```

So with the call renamed to the method that exists, the path behaves as the PR describes. The repository's unit tests never enter this branch: `test-packages/libvirt.py` has no `VIR_DOMAIN_EVENT_STOPPED_REBOOT`, and no test passes a REBOOT detail. Upstream's Codecov status on e4f81ba1 reports 29.56% of the diff covered.

Case [2] in the same log is the known one: with a libvirt Python module that lacks the constant, every stop raises AttributeError inside the `try` and also skips both events. marmarek and ben discussed this on #810 and #1028 and accepted it for the upgrade window.

## Threat-model placement

The trigger is in the hands of any qube whose kernel or root user is controlled by an attacker: a reboot request is one hypercall (`SCHEDOP_shutdown` with reason reboot), or `reboot` in a shell. The code that reacts is qubesd in dom0.

What the qube gets out of it is limited to itself. Its domain lingers with its memory and devices until someone destroys it in dom0. A disposable is not cleaned up. Storage is not stopped for that qube. A shut-down domain runs no code, so nothing here lets it read or change another qube. A qube that is allowed to start disposables (the default policy allows it) could leave several such domains behind, but it can already hold the same memory by keeping those disposables running.

That is why this is filed as a bug with a guest-side trigger, not as a security finding.

## Expected behaviour on an affected system (to be verified)

These are predictions from the code, not observations.

1. After `sudo reboot` in a test qube, the journal shows the AttributeError from `_domain_stopped_coro`.
2. `xl list` still shows the domain, in shutdown state.
3. `qvm-ls` shows the qube as Halted, because `_is_running` and `_power_state` are cached at lines 1927-1928.
4. `qvm-kill` refuses with "not started" (`kill()` checks the cached state at line 2119). `qvm-start` fails, either in `storage.start()` because the old domain still holds the volumes, or in libvirt because the domain is still active.
5. A disposable that reboots stays in `qvm-ls`.
6. `xl destroy <domid>` followed by a qubesd restart recovers the qube.

## Weak spots on the same path

They matter for whoever writes or reviews a fix. None is a security issue by itself.

`preserve` is unconditional. Teardown after a guest reboot now depends on qubesd reaching line 1960 or 1962. Rendering `preserve` only for qubes whose `allowed_reboots` is not 0 would keep libxl's own teardown for everyone else, and a `finally` around the destroy would cover the rest.

Other exits before `destroy()`: `save_mem()` re-raises an IOError when qmemman can't be reached (lines 1758-1759, only `QubesMemoryError` is caught at 1786). The assert at line 1941 fires when `start()` or `remove_from_disk()` ran `_ensure_shutdown_handled()` first; before this series `start()` cancelled the pending coroutine through `_domain_stopped_future`, which is no longer set (lines 1292 and 1493-1498 are what is left of it).

The cached xid is reset at line 1964, after the points that can raise. At d6f47cb4 it was reset when the event arrived. After a failed handler `vm.xid` keeps returning the old domid (lines 1095-1096) until a later stop succeeds.

qmemman's `save_mem()` can't succeed as merged: `qubes/qmemman/systemstate.py:99` compares `info[0]["domid"]` (int) with the domid string that `qubes/tools/qmemmand.py:236` passes, and line 102 indexes the list with a string. `raw/aws2/scripts/scratch/scratch_qmemman_save.py` shows `save_mem('12') -> False` and `save_mem(12) raised: TypeError`.

`qubes/app.py:2087` fires `property-reset:allowed_reboots` with `name="netvm"`.

## Verification plan for a separate lane

Check upstream first. If main already renames the call or openQA has flagged it, record that and stop.

Environment: a throwaway nested Qubes system whose dom0 runs qubes-core-admin built from e4f81ba1 and qubes-core-libvirt 12.8.0-2, built the way they ship (qubes-builderv2). Restart qubesd after the libvirt Python package is installed, or the run measures case [2] instead. Record `rpm -q qubes-core-dom0 libvirt-python3 libvirt-daemon-xen`, `xl info` and the boot_id. No timing or memory figure is needed, so KSM doesn't matter; say whether it was on.

Baseline arm, on the build as it is: start an AppVM and a disposable, run `sudo reboot` in each, and capture the journal, `xl list`, `qvm-ls`, the result of `qvm-kill` and `qvm-start`, and the cleanup steps needed. Repeat with `allowed_reboots=1` on the AppVM.

Patched arm: the same build with line 1952 calling `_check_and_increment_reboot_counter()`. Expect the domain gone from `xl list`, both events in the qubesd log, the disposable removed, and with `allowed_reboots=1` exactly one restart.

Revert arm: back to the baseline package, same result as the baseline.

Must keep working in the patched arm: `qvm-shutdown --wait`, `qvm-kill`, `poweroff` inside a qube, disposable cleanup after a normal exit, start after stop, and upstream's three tests in `qubes/tests/integ/misc.py:129-136`.

A different agent than the one that writes a patch runs the baseline arm.

## Duplicate check and recommendation

On 14 Dec about 05:50Z a GitHub search for `_check_reboot_counter` across the QubesOS organisation found nothing, and no core-admin PR opened after #810 touches these lines. Related open upstream work: QubesOS/qubes-core-admin-client#506 (documentation of the reboot properties), QubesOS/qubes-core-admin#921 and #901 by ben-grande, which rework the same stop path.

Upstream will very likely see this without us. #810 added integration tests that restart a qube from inside, and marmarek wrote on #810 after the merge that he would schedule a full openQA run.

Recommendation: keep it in the tracker for now. It is a non-security bug found by reading code, we already have 20 PRs open in this repository, and the maintainers asked us to put user-reported problems first. If a later check shows main still has it after upstream's openQA run, a judge can decide whether a one-line PR with the live before and after is worth a maintainer's time. It should not go into the #810 thread.

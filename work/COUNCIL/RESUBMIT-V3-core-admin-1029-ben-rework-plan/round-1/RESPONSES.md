# Responses to plan round 1 (critic: GPT 6.3 Astra), by Claude Opus 5.5

## Blocking

1. Failed detach after the property write. Accepted in part.
   - Exercised it: a scratch test in the unit fixture (`vm.netvm = netvm2` with `detach_network()` raising `libvirtError`, not committed; work/scratch_detach_fail.py and work/unit-arms.txt). On `main` the exception comes from `pre-set`: netvm stays netvm1, attach not called. With M1 it comes from `set`: netvm is netvm2 in memory, the old vif stays, attach not called, and `admin.property.Set` doesn't save. A failure in the `default_netvm` loop also stops the qubes after it.
   - How likely: libxl falls back to a forced remove when a vif removal times out (`tools/libs/light/libxl_device.c:1186-1188`, "Timeout reached, initiating forced remove"), so this needs a libvirt-level error, not a stuck backend.
   - Not changed in code: `qubes.property.__set__` stores the value before `property-set` fires, and a set handler can't restore the old value without firing the netvm events again. `main` already has the same post-write failure for `attach_network()` in this handler. ben asked for exactly this move ("`pre_event` handlers should really avoid writing things").
   - Put to ben: the new PR states the trade-off in one visible sentence, and the reply in the app.py thread asks whether it is acceptable. Rejected only the "before submitting" timing: the PR with the code in front of him is the concrete form of his "Can you try...", and nothing merges before his review.
2. Windows. Accepted. T1 stays as Linux coverage. The reply in the net.py thread asks ben directly whether a Windows test should check which net qube the Windows HVM's vif uses, even when Windows loses its address, or whether the Linux tests plus the Windows run on the proof page are enough. The Windows part stays open until he answers. The Windows clone also runs with the #231/#78 builds before the reply reports a patched result.
3. Installed package. Accepted.
   - `test_211` now has a paused qube that passes validation before the refusing qube; it asserts no detach, the old default and no `deferred-netvm-original`. Three arms (work/unit-arms.txt): fails on `main` with the tests, passes with M1 (17 passed), fails with M1 reverted (same content tree as `main` + tests, dda7f278).
   - Build `qubes-core-dom0` from v4.3.53 (installed on perf3bm) plus M1, install it under LOCK, and run `qubes-prefs default_netvm <same value>` with a running qube that uses the default: stock, patched, stock again, checking the qube's vif and a ping. With the patched package also: netvm change of running PVH and HVM qubes, netvm none, a paused qube's deferred change.

## Non-blocking

- A versus B/C: agreed, no change.
- T1 design: accepted. One helper for the switch sequence, connectivity checked before the switch, `test0 down` asserted, `ping_deadline_ip` reused, and each test now asserts which path the HVM uses through the stubdomain's `device/vif` (empty after the PV driver unplugged the card; present with the emulated card).
- M1 details: accepted. The old netvm's running state is computed once and used for the detach and for `reload_connected_ips()`; the stale comment about a missing oldvalue is gone; `property-set` is fired for netvm none; the detach happens before the early return; existing paused, reset and provider-restart tests are kept and pass.
- Commits and dependencies: accepted. `tests:` subject, the unplug-at-boot explanation in the body, a bare `QubesOS/qubes-issues#6829` line (related, not closing), `Requires:` lines for #231 and #78 in the PR body, fix and its tests in separate commits, the guide's lint and unit checks on both trees.
- Wording: all four accepted. "Automatic template discovery excludes Windows, and the QWT jobs don't run these tests"; "the Windows qube lost its address after the switch on stock packages" (patched result reported only after it runs); "an address reachable only through the new net qube"; the Windows question asked directly in the net.py thread, and the handler thread answered separately with the new PR's link.
- PR presentation: accepted; the bodies follow D2.6 (behaviour first, bold Testing and verification spoiler, decisive trace folds, disclosure).

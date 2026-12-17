# PLAN: rework QubesOS/qubes-core-admin#1029 after ben-grande's answers of 17 Dec

Written 17 Dec 2026 by Claude Opus 5.5, revised after plan rounds 1 and 2 (round-N/RESPONSES.md) (lane RESUBMIT-V3-core-admin-1029), from PR head 5d9c809f, `main` fb2b66d8, QubesOS/qubes-vmm-xen#231 (13c2c99c) and QubesOS/qubes-vmm-xen-stubdom-linux#78 (3d6d8ac7).

## Problem

ben answered both threads: regression tests are "worth it" even after #231 and #78 merge (r4959710479, on net.py:622), and moving `detach_network()` to `property-set:netvm` is "worth it ... Even if it is a PR separate from this one", because "`pre_event` handlers should really avoid writing things" (r4959664519, on app.py:2052). The refusal #1029 adds would block the switch #231 and #78 make work, so it goes.

## Facts the plan rests on (perf3bm, stock packages, boot_id 7824a2b8)

- `main` already reads the vif to detach from the live libvirt XML; only a guard needs `self.netvm`. `pre-set` also writes `deferred-netvm-original` for paused qubes.
- On `main`, `qubes-prefs default_netvm <same value>` detaches every running qube using it: `pre-set` detaches, then `on_property_reset_netvm()` returns early because new equals old, so nothing reattaches (`_property_set` has no equality check). The move fixes this too.
- Automatic template discovery skips `os=Windows` templates (e6edbabf, marmarek, 2018; `QUBES_TEST_TEMPLATES` bypasses it), and openQA's QWT jobs don't run these tests (`system_tests.pm` loads before `windows_install.pm`).
- A Windows qube with Qubes Windows Tools (clone of another lane's qube) unplugs the emulated card at boot and uses "Xen PV Network Device #0". After `qvm-prefs netvm` while it runs, on stock packages, its adapter has only 169.254.25.67 and no reply in 120 s, with no stubdomain vif involved. QWT's `network-setup.exe` is started from the registry's `Autostart` list and adds the address with `AddIPAddress`. The patched result is reported only after it runs.
- The unit test makes libvirt report a detach failure; a timeout alone triggers forced removal in libxl. On `main` the change is then refused; with the move the new value is set and the old vif kept. A retry repairs a direct change to another net qube, but not a change to none or a `default_netvm` change (work/retry-results.txt).

## Options: shape of the PRs

A. #1029 becomes the HVM regression tests (its topic, QubesOS/qubes-issues#6829, needs #231/#78 to pass); the handler move is a new PR that doesn't depend on the Xen fixes and stays a draft until the failed-detach handling is decided. Chosen.
B. Both in #1029: two unrelated changes with different merge dependencies (tests wait for vmm-xen, the move doesn't); our C1.6 rule says one problem per PR.
C. #1029 becomes the move, tests a new PR: the 622 thread asked for the tests on #1029, and #1029's title and tag belong to #6829.

## Options: the tests

T1. In `VmNetworkingMixin` (qubes/tests/integ/network.py, next to test_110/test_111): a normal HVM from the template, and an HVM kept on its emulated card with the issue's reproducer options (`xen_emul_unplug=ide-disks module_blacklist=xen_netfront`), the path Windows without the PV network driver takes. Ping an address reachable only through the new net qube (take `test0` down in the old one), with the existing `ping_deadline_ip`; assert which path each HVM uses from the stubdomain's `device/vif`. Chosen.
T2. Add a Windows test that looks up an `os=Windows` template: new lookup code, never runs in openQA, and the stock run lost the address for a QWT reason. Not now: the net.py reply asks ben whether a Windows test should check which net qube the vif uses even when Windows loses its address, or whether the Linux tests plus the Windows run on the proof page are enough.
T3. An openQA Perl test in the QWT jobs: another repository, same QWT failure. Left for the maintainers' answer.

## Options: the move

M1. `pre-set` keeps only the `QubesVMNotStartedError` check; `set` writes the deferred feature (paused) or detaches (running, old netvm running, or a deferred change pending) before attaching; `apply_deferred_netvm()` fires `property-set` also for netvm none; `detach_network()` drops its netvm guard. Chosen: it is what ben asked, and pre-set no longer writes. Because of the two cases a retry doesn't repair, the new PR opens as a draft: its body states them and asks how a failed detach in `property-set:netvm` should be handled, and the app.py reply asks the same. Deciding the detach from the live interface was tried and rejected (it breaks `test_145`/`test_209`, which test behaviour).
M2. Move only `detach_network()`, keep the feature write in `pre-set`: still writes in a pre-event, against ben's reason.

## Maintainers' preference (evidence)

- ben, r4959664519 and r4959710479 (above); marmarek, core-admin#859: write the failing test first; core-admin#1006: tests in their own commits.
- Repository idiom: HVM integration tests set `virt_mode = "hvm"` on a test qube (devices_pci.py, misc.py); dynamic netvm tests ping in a bounded loop (test_110, test_111).
- core-admin guide: subjects under 60 characters, `tests:` prefix for test commits, a `Requires:` line for companion PRs.

## Commits

- #1029 (branch fix/hvm-stubdom-netvm-change, force-pushed): `tests: change netvm of a running HVM`. The body says a PV network driver unplugs the emulated card at boot (ben, 4947973959) and that the emulated-card test needs #231 and #78.
- New draft PR (branch netvm-detach-on-set): `Detach the old netvm in property-set:netvm`, then `tests: keep qubes connected if default_netvm doesn't change` with two TC_90_Qubes tests (same default_netvm value; a change refused after a running and a paused qube passed), both failing on `main` and with the fix reverted.

## Proof

perf3bm under LOCK. Tests: qubesd stopped, tree on PYTHONPATH (as PERF-855-BEN did): the new tests on stock xen/stubdomain packages (emulated card fails), with the #231/#78 builds (both pass), stock again (fails). Move: `qubes-core-dom0` 4.3.53 plus M1 built as an RPM and installed: `qubes-prefs default_netvm <same>` with a running qube on the default, stock, patched, stock again; with the patched package also netvm changes of running PVH and HVM qubes, netvm none, a paused qube; existing network tests 000, 001_*, 110, 111, 112, 113, 114 with the move on PYTHONPATH. Windows: the clone with the #231/#78 builds too, and re-running `network-setup.exe` after the switch.

## Choice

A + T1 + M1, the M1 PR as a draft until ben says how a failed detach should be handled. Plan council: round 1 blocking (3 points), round 2 blocking (1 point), round 3 clean; every point answered in round-N/RESPONSES.md.

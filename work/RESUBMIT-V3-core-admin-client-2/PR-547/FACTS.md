# Facts: QubesOS/qubes-core-admin-client#547 (vm: fix klass of dom0 without a cached class [bug:low])

## Symptom
qvm-remove crashes with an AssertionError traceback, instead of saying where a qube is used, when it removes one qube and a later one in the same command is still in use (QubesOS/qubes-issues#10926, reported by a user).

## Who and when
Anyone running `qvm-remove A B` in dom0 where removing A works and B is still in use (for example B is default_template or the template of another qube). Removing B alone prints the dependency list as expected.

## Cause
admin.vm.List called on dom0 lists all the qubes, but QubesVM.klass asserted that the reply has exactly one line. This matters only for a dom0 object whose class is not cached yet: in qvm-remove, the first removal clears the qube list cache, vm_dependencies() gets a new dom0 object as the value of default_guivm, and the next refresh_cache() reads its klass.

## The change
klass takes the qube's own line from the admin.vm.List reply (a dict by qube name), so the class of dom0 comes from dom0's line. For other qubes nothing changes (their reply has one line). Two commits: the fix, then a test (test_021_klass_dom0 in TC_01_SpecialCases, reply with test-vm first and dom0 second).

## Why this design
klass is the only place that parses admin.vm.List for one qube's class; the fix parses the reply the way refresh_cache() does (name, then properties) and adds no Admin API call. A dom0-only branch or a workaround in qvm-remove would be a second place doing the same parse.

## Verification
- Live (12-13 Dec, earlier run, code identical): Qubes OS 4.3.2 in a nested lab, stock qubes-core-admin-client 4.3.36 vs 4.3.36 plus this fix built and installed as RPMs (the main branch does not install on R4.3, so the 4.3.36 backport was used; the code change is identical). `qvm-remove e2e-if1-t1 e2e-if1-t2` with t2 as default_template: stock removed t1 then printed the AssertionError traceback; with the fix it removed t1 then printed "VM e2e-if1-t2 cannot be removed. It is in use as: - global property default_template". The one-line reproducer `get_blind("dom0").klass` gave AssertionError before and AdminVM after. A normal-use set (create and remove an unused qube, remove a single in-use qube, klass of an AppVM, a DispVM and a missing qube, qvm-ls, qvm-prefs dom0 klass) gave the same output on both.
- Unit tests (this revision, CI image from GitLab's qubesos-ci): test_021_klass_dom0 fails on main e0746d6, passes on the branch, fails with the fix reverted.
- CI jobs (pylint, full run-tests with ENABLE_SLOW_TESTS=1) on main and on each commit: pylint 10.00/10 on each; run-tests gives the same errors on main and on each commit (test_300_r4_no_space twice, which needs a tmpfs mount the container doesn't allow, and Xlib connection resets in qvm_start_daemon tests under xvfb).
- Not covered: a management qube or GUI qube whose policy hides dom0 from admin.vm.List; there klass on dom0 now raises KeyError where it raised AssertionError. Not run on bare metal; main (4.4) tested by unit tests only.
- Proof: PROOF_URL

## References
Fixes QubesOS/qubes-issues#10926

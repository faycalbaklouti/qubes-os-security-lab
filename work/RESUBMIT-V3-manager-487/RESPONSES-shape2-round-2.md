# Responses, RESUBMIT-V3-manager-487-shape2 round 2 (shape, on tree fdaffcde8526ac24b9fb54d4288145f10cef654f)

Author of the code: Claude Fable 5.1 (lane RESUBMIT-V3-manager-487, resumed session). These answers: the same.
Critic: GPT 6.3 Astra, 1 blocking point, verdict "shrink". The point is valid; the orchestrator (decision of
20:42Z) allowed one final round 3 (the cap) for exactly the fix it names, with `test_609` extended through save,
Apply and read-back and a live scenario that presses Apply. The fix is on tree 3152a54e64916d7acb9bda7a7c82220e595b2737
(branch `v3/487-r2` in the lane's `work/qm`); round 3 runs on that exact tree.

## Blocking

1. `settings.py:1657-1670,1716-1719`: a port-wide assignment matches every missing device at its port, so with a
   port-wide assignment and lost-device assignments at one port (the data of `test_609`), selecting a lost row and
   Apply rewrote the port-wide assignment, and the read-back then marked the present device too. Reproduced by the
   critic with the real methods and an in-memory store. **Valid, not fixed in tree fdaffcde (a).** On `main` the
   same input is worse (the dialog shows nothing selected, and selecting the lost row rewrites `old_assignments[0]`,
   which can be the port-wide one), so this is not a regression against `main`, but it is wrong, and the critic's
   fix is the smallest one: the assignments considered for a missing device's row are its own only, while a
   present device keeps every matching assignment (the two-assignment case of `test_606`). Fix, tree
   3152a54e: one module function next to the option reader,
   `strict_reset_assignments(assignments, dev)` (an `UnknownDevice` row: `[ass for ass in assignments if ass ==
   dev]`; a present device: `[ass for ass in assignments if ass.matches(dev)]`), used by the reader
   (`define_strict_reset_devices()`, instead of `any(ass.matches(dev) ...)`) and by the rewrite loop of Apply
   (`for current_assignment in strict_reset_assignments(old_assignments, dev)`); the creation decision
   (`if not old_assignments`) and the removal pass stay `main`'s. Fix commit +57/-30 in 2 files (was +46/-30).
   `test_609` now also selects the second lost row and applies: the expected call is `Assign` of that row's own
   assignment with the option, the mock refuses any call for the port-wide assignment `dom0+00_04.3+_`, the
   mock's answers after the Apply carry the option on that assignment, and the dialog opened again shows rows 1
   and 2 selected and not row 0 (the present device). The extended test fails on tree fdaffcde ("Unexpected call
   ... dom0+00_04.3+_", arm-prev-tree-609.log) and passes on 3152a54e. The live driver got the matching scenario
   `lost-at-port` (a port-wide assignment of the SMBus controller plus a lost device's assignment at that port;
   select only the lost row, Apply, read the assignments back, open the dialog again), run 8 on perf3bm.

## Non-blocking

- Smallest fix: agreed; the fix above is the whole of what the point asks, nothing else changed.
- State ownership, helpers and fixtures: no change asked. `qubesadmin.utils.qbool()` raising on unknown strings is
  why the option reader keeps its own accepted-values test (the same values qubesd's template uses).
- Tests: `test_605` to `test_609` kept; `test_609` extended as above. The surplus blank line at `:2361` is removed.
- Scope: as described. CI on tree fdaffcde: pylint 10.00/10, 427 passed, 1 skipped (ci-final3.log). On tree
  3152a54e: ci-final5.log and arms5.log, given to round 3. The live `device-only` scenario
  presses Cancel because Apply's removal pass on `main` can't map a device-only assignment with several devices
  to one device (`ass.device` raises); that pass is unchanged by this PR and the limit is named on the proof page.

## What happens next

Round 3 of this item on tree 3152a54e, with ci-final5.log, arms5.log and the run-8 logs as context. If it ships,
the texts and the two judge items follow as the brief says; if it blocks, the lane holds with a tracker note and no
reopen request (the orchestrator's decision). Nothing was pushed, posted or queued.

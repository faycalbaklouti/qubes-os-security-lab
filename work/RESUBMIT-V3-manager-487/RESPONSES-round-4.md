# Responses, RESUBMIT-V3-manager-487 round 4 (shape, on tree 03259baa)

Author of the code: Claude Fable 5.1 (lane RESUBMIT-V3-manager-487). These answers: Claude Fable 5.1 (resumed lane
session). Critic: GPT 6.3 Astra, 2 blocking points, verdict "shrink". Round 4 was the orchestrator's grant
(GRANT-ROUND-4); the code was not changed after it, as the resume note asks. The item is held again.

Both points were confirmed by reading the methods on tree 03259baa8a04fe0b58290c3e47a224298d271055
(`git show HEAD:qubesmanager/settings.py`). The critic reproduced both with the client classes and an in-memory
assignment collection. I did not run a scratch reproduction or the GUI for them.

## Blocking

1. Apply rewrites only the first matching assignment (`settings.py:1667-1671`, `old_assignments[0]`). The reader
   (`define_strict_reset_devices()`, `:1730-1733`) marks a row when any matching assignment has the option. Take a
   port-wide assignment without the option, listed first, and a device-specific assignment with it, both matching
   one present device (the daemon accepts both, `qubes/devices.py:501-510`). Clearing that row rewrites the
   port-wide one, which is already off. The device-specific one keeps the option, so the row reads as selected
   again after Apply. **Valid, not fixed in this tree.** Fix for the next tree, in the owner: the toggle branch
   rewrites every assignment in `old_assignments` not yet in `rewritten` whose option differs from the row's new
   choice, not only `[0]`. It keeps one Unassign/Assign pair per assignment. Test: `test_608` (or a new case next
   to it) with both assignments at one device, clearing the row must remove the option from the device-specific
   one, and a mutant that keeps `[0]` must fail.
2. The removal pass undoes an assignment created in the same Apply (`:1683-1685`). It iterates over a fresh
   `get_assigned_devices()`, so it sees assignments the loop above just made. Re-adding the row of a missing device
   at an empty port creates a port-wide assignment (device id `*`, `:1659-1666`). `assignment_has_row()` (`:67-73`)
   compares a missing row by exact identity, so that assignment has no row, and it is unassigned right after it
   was assigned. Apply reports success with nothing stored; on `main` the assignment stays. **Valid, not fixed in
   this tree.** Fix for the next tree, in the owner: the removal pass iterates over `old_devs` (the assignments
   stored before this Apply) instead of reading them again, so additions made by this Apply are never removed.
   Test: the critic's sequence (remove the missing row, Apply, add it back, Apply) must end with an assignment at
   that port, and a mutant that reads `get_assigned_devices()` again must fail.

## Non-blocking

- Smallest fix / removal change: accepted as context for point 2. The shared rule `assignment_has_row()` stays for
  matching rows; point 2's fix limits removal to assignments that existed before the Apply.
- State ownership, helpers: no change asked; the repeated widget traversal stays (the critic agrees it serves
  distinct operations).
- Tests: none deleted. `test_605` and `test_608` supply the stored state before Apply, so their read-back
  assertions alone don't prove persistence. The next tree's tests should check the Unassign/Assign calls (and the
  options they carry) for both new cases, not only the read-back.
- Scope and evidence: no answer needed; CI 426 passed, 1 skipped on this tree stands.

## What happens next

The two judge items stay in `/srv/lanes/RESUBMIT-V3-manager-487/out/queue-ready/` and are not queued. A new tree
needs an implementation lane (Claude writes the code), its own CI, arms and live run, then a shape review the
orchestrator grants (round 5). Because the diff would change, body.md, reply.txt and the proof README must be
written again from the new diff.

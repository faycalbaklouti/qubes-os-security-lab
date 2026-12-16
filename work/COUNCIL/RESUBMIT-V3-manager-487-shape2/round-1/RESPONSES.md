# Responses, RESUBMIT-V3-manager-487-shape2 round 1 (shape, on tree 50328dfe375887401acb708d9e81d9994bb2f337)

Author of the code: Claude Fable 5.1 (lane RESUBMIT-V3-manager-487, resumed session). These answers: the same.
Critic: GPT 6.3 Astra, 2 blocking points, verdict "shrink". The orchestrator's instruction for this round was
"if it blocks, record the points in SUMMARY.md and STATUS and stop", so the code is not changed here; both points
are triaged below with the fix in words for the next implementation round, and the lane holds.

## Blocking

1. Re-adding a missing device's row creates a port-wide assignment that the row never matches again
   (`settings.py:1658-1673`, the creation branch, with the exact-identity rule at `:67-73`). Reproduced by the
   critic with the manager's own methods and an in-memory store: on this tree a third save tries to `Assign`
   `dom0+00_06.0+_` again (qubesd rejects a duplicate), and an option chosen for the re-added row is written to the
   port-wide assignment but the read-back cannot map it to the row, so the dialog shows the row unselected.
   **Valid, not fixed in this tree (a). Fix in the owner, next tree:** the creation branch builds the new
   assignment from the row's identity: a present device gets a port-wide assignment as today (`device_id` left at
   its default), and a missing device's row gets its own assignment back (`device_id=dev.device_id`, the port and
   device id the row was built from), so later saves find it under the exact rule and the option chosen for it is
   read back. One conditional in the `DeviceAssignment.new(...)` call. With that, nothing an Apply creates can be
   without a row, so the removal pass can keep `main`'s fresh read of the assignments (the `old_devs` snapshot of
   this tree becomes unnecessary and is dropped to keep the diff small); the critic's round-4 ask ("do not undo
   additions made during the same Apply") is met by the identity instead. Test, next tree: `test_610` becomes the
   realistic case the live host allows, a lost device at a port where another device sits (qubesd refuses an
   assignment at a port that does not exist on the host: libvirt `virNodeDeviceLookupByName() failed`, seen in
   run 6): remove the row and Apply, add it back with the option chosen and Apply (expected: `Assign` of the
   row's own identity with `_no-strict-reset='True'`, and the dialog shows the row selected after the read-back),
   then Apply once more with nothing changed (expected: no further `Assign` or `Unassign`). A mutant that creates
   the port-wide assignment fails it at the second Apply (unexpected `Assign dom0+00_04.3+_`).
2. The live coverage claim for the added-back case. **Valid (a).** In run 6 the scenario's setup command
   (`qvm-device pci assign` for a lost device at a port that does not exist on the host) got an empty answer from
   qubesd in all three arms (dom0 journal: `libvirt.libvirtError: Node device not found: no node device with
   matching name 'pci_0000_00_1d_0'`), so the driver ran on an empty list and nothing was verified. The claim is
   withdrawn from SHAPE-CONTEXT.md and will not appear in the body or the proof page unless a run shows it. The
   corrected scenario (a lost device at the SMBus controller's port, which qubesd accepts, as the `replace`
   scenario already uses) is prepared in the lane's `run-sc.sh` and `t02.py` and runs with the next tree's package;
   it will also do the third Apply and the option-on-re-add check of point 1. The queued run 7 on this tree was
   cancelled before it started (no package swap, lock not taken), because the tree will change.

## Non-blocking

- Smallest fix: agreed; with the identity fix the removal pass goes back to `main`'s shape (fresh read, new
  predicate only), so the diff changes creation only for missing rows and no longer changes removal semantics.
- State ownership, helpers and fixtures: no change asked; the row rule (`assignment_has_row`) and the option
  parser (`no_strict_reset`) stay where they are, each with its callers.
- Deletions: the two surplus blank lines before `_set_assigned` (`test_vm_settings.py:2361-2362`) go in the next
  tree (two blank lines between top-level definitions, as the file does elsewhere). No test is deleted; `test_610`
  is rewritten as described in point 1 so that it checks the next save.
- Scope: as described; CI 427 passed, 1 skipped, pylint 10/10 on this tree stands; the next tree gets its own CI,
  arms and live run.

## What happens next

Held for the orchestrator (see SUMMARY.md and STATUS in the lane): a Claude implementation round for point 1 and
the test, CI, arms, the live run with the corrected scenarios, then a shape round 2 of this item on the new tree.
The judge items stay in `out/queue-ready/` (they still point at tree 03259baa's texts and must be rewritten from
the final diff before they are queued).

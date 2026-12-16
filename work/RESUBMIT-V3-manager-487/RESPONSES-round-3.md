# Responses, RESUBMIT-V3-manager-487 round 3 (shape, on tree 1d667fb1)

Author: Claude Fable 5.1. Critic: GPT 6.3 Astra, 2 blocking points, verdict "shrink" (hold). Both points were
reproduced and are real, so the tree changed; a shape review of the new tree is needed and round 3 was the last
round the council runs on its own. The new tree: 03259baa8a04fe0b58290c3e47a224298d271055 (fix 7ba0767, tests
836542f). `git diff --shortstat main`: 3 files changed, 219 insertions(+), 27 deletions(-); style-check shape:
84 changed non-test lines, 119 test lines, 0 failures.

## Blocking

1. A port-wide assignment matches the row of a missing device at the same port, so removing the present device while
   keeping the missing row left the port-wide assignment in place (the original `ass.device not in new_devs` would
   remove it). Reproduced: `test_609` now has a port-wide assignment at `00_04.3` next to the two missing devices
   there; removing the present device must unassign the port-wide assignment only. The mutant that keeps the plain
   `matches()` rule fails it (`arms.log`, `arm-rows-by-matches-only`). Fixed in the owner, as one rule in one place:
   `assignment_has_row(assignment, dev)`: a present device stands for every assignment that matches it; the row of a
   missing device stands for its own assignment only (`dev == assignment`, port and device id). Apply uses it to find
   a row's assignments, the removal loop uses it, and the reader uses it, so the three places agree (before, the
   reader and the toggle also let a port-wide assignment claim a missing row). The missing row keeps its original
   identity (`UnknownDevice.from_device(ass.virtual_device)`), as asked. Not taken: `ass.device not in new_devs`
   (raises for a device-only assignment with several devices, and gives a placeholder id at an empty port, the
   round-2 point) and `ass.devices` (an `Available` call per lost assignment).
2. Clearing both rows of one device-only assignment unassigned and reassigned it twice. Reproduced (`test_608` now
   selects both rows and Applies, and counts the Unassign calls over its two Applies; the mutant without the record
   of rewritten assignments fails it, `arm-no-rewrite-dedupe`). Fixed in the owner: the toggle branch records the
   assignments it rewrote in this Apply and skips a second row of the same assignment (the first row's choice
   wins). Three lines.

## Non-blocking

- Smallest fix / which assignments survive removal: the removal rule is now the same rule the tab uses to place
  rows and the reader uses to mark them; on `main` the removal loop resolved each assignment to its device
  (`ass.device`), which this tree does without the client call and without the raise.
- Evidence counts: `ci-final.log` on tree 03259baa (426 passed, 1 skipped; `test_606` folded into `test_609` in
  round 2) and `ci-main.log` complete (422 passed, 1 skipped) are in the proof folder; the proof README says 426.
- Stored `False` on the 4.3.53 daemon: stated as the known limit on the proof page and in the facts.
- `same-stmt` warning (the `for i in range(selected_list.count())` loop, 3 places): the dialog and the Apply code
  on `main` already write it; the reader is the third. Left as is: a helper for it would be new machinery.

## Request to the orchestrator

GRANT-ROUND-4 for a shape review of tree 03259baa8a04fe0b58290c3e47a224298d271055 (the two points above are fixed,
every other row of the shape check is green, live run 5 on bare metal with this tree is in the proof folder). No
body is queued until that review says ship.

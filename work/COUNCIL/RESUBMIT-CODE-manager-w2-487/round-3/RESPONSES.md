# Responses, RESUBMIT-CODE-manager-w2-487 round 3 (patch, commit a0a6da20, tree 2fabf53a)

Author: Claude Opus 5.5 (code author for this revision while Fable 5.2 access is constrained). Critics of this round: GPT 6.3 Astra (2 blocking points) and Gemini 4 Carbon (ready after the non-blocking changes), both families other than the author's. The third slot was still waiting for a free critic slot when this was written; its points are answered at the end if it answers.

`git diff --shortstat` against `main` 55a87fe: before this round (a0a6da20) 2 files changed, 93 insertions(+), 7 deletions(-); after (ee251b69) 3 files changed, 147 insertions(+), 13 deletions(-). `settings.py` goes from +10/-7 to +13/-10, `device_list.py` gets +3/-3, the tests go from +83 to +131. The growth is point 1, reproduced in the repository's CI setup and fixed in the code that owns the state, without a new branch (C3.8 outcome (a)).

Evidence (lane dir `out/PR-487/logs/` on aws2, copied to the lab host): `exp-replace.log` (the replacement case and the two same-port cases on `main`, on a0a6da20 and on the per-device prototype), `unit-487-candC.log` (CI jobs, screenshots job and test arms on ee251b69, and the same experiments on it).

## Blocking points

1. GPT 6.3 Astra: a device that replaces another at the same port inherits `no-strict-reset` without the user choosing it.

   Accepted, outcome (a). Reproduced (`exp-replace.log`, case R): only the lost device's assignment has the option; the user removes it, adds the device now at that port and presses Apply. On `main` the new assignment has no option, only because the ":" bug hides the stored choice. On a0a6da20 it gets `no-strict-reset=True`, and the dialog shows the new device as selected. My round-2 answer covered two existing assignments only, not a new one.

   Fix: the window now keeps the device of each assignment (`assignment.device`) instead of its port id, and compares devices. `__apply_devices_tab__()` already compares devices that way when it removes assignments (`ass.device not in new_devs`), and qubesadmin compares devices by port and device id. The dialog maps each row to the same device objects. Wildcard assignments, which this window itself creates (`device_id='*'`), resolve to the device at their port through `DeviceAssignment.device`, so a device added here with "no strict reset" still shows and clears as before (the live run checks it, `devices-normal`). On ee251b69, case R gives no option and the dialog shows the new device unselected.

   This also answers round 2's points 1 and 2: two assignments at one port now keep separate choices (`unit-487-candC.log`, experiments: selecting the present device writes the option to it only; with the option on the present device only, its row alone is selected, and unselecting it removes the option from that device only). The round-2 tracker note `TRACKER-NOTE-pci-strict-reset-port-identity.md` now records that this revision fixes it and stays out of the queue.

2. GPT 6.3 Astra: no test for the replacement case.

   Accepted: `test_607_device_no_strict_reset_replaced` in the existing device tests, with the existing `test-pci-dev` fixture: the lost device's assignment has the option, the test replaces it with the device now at that port, checks that the dialog shows it unselected, and that Apply sends the Assign call without the option. It fails when the choice is kept by port (arm `candC-by-port`, the code of a0a6da20) and passes on `main`, which doesn't carry the choice over only because of the ":" bug. The helper `_reopen_with_no_strict_reset()` gets a `device_id` parameter, so all three tests share it.

## Non-blocking points

3. GPT 6.3 Astra, keep the read rule: accepted, no change.
4. GPT 6.3 Astra, keep removing the option on deselection: accepted, no change.
5. GPT 6.3 Astra, keep the snapshot after a successful Apply, "once it represents the assignments that remain": accepted. With per-device identity, an entry for a removed device stays in the snapshot but never equals another device, so it changes nothing.
6. GPT 6.3 Astra, keep the shared helpers, `@check_errors`, the updated `Assigned` reply and the dialog assertions: accepted; the helper gains `device_id` (point 2).
7. GPT 6.3 Astra, the commit conventions, and the explanation must cover the identity change: accepted; the message now says that the window keeps the device of each assignment and why.
8. GPT 6.3 Astra (S2, S4, S8, T3) and Gemini 4 Carbon (S2, S8, W1): the dialog sentence. Fixed: "The strict reset dialog opens with all devices unselected, and Apply then leaves the option on." The behaviour of the parent is now in present tense, as both critics suggested; "Apply" alone, because the dialog's OK only changes the window's list.
9. GPT 6.3 Astra (S4, S6, T2): the port id sentence. Fixed: "The window keeps the port ids of those devices with ":", as in 00:1f.3, and compares them with the port ids of the listed devices, as in 00_1f.3, so they never match."
10. GPT 6.3 Astra (W7, T7) and Gemini 4 Carbon (D1.5): "A new assignment already gets the option only when it is on." Removed. The removal sentence keeps its one reason (qubesd before qubes-core-admin 4.3.54 reads a stored "False" as on).
11. GPT 6.3 Astra: repeat the checks on the corrected tree and run the live comparison. Done for the CI jobs, the screenshots job and the arms (`unit-487-candC.log`). The live run on the lab has four arms: the official package, the PR's current head, this revision, and the official package again, each with the replacement case added; its result goes into the context of the next round.
12. Gemini 4 Carbon: `test_605` registers the Unassign call without asserting it and doesn't clear `actual_calls` before the second Apply. Partly accepted: the second phase now starts with `qubesapp.actual_calls.clear()`, as the existing retry test does (`test_vm_settings.py:331`), and it asserts that the Assign call without the option is not sent again. No separate assertion for Unassign: the mock app raises on any call it doesn't expect, and only the branch that reassigns an existing assignment sends these Assign calls, so the asserted Assign variant shows which branch ran.
13. Gemini 4 Carbon, choice (6), keep the port scope for single-issue scope: superseded by point 1. With the port scope, a replacement device gets the option the user set for another device, a behaviour change beyond the bug (C3.3). The per-device change stays in the same three functions and uses the comparison the window already has.

## Results on the revised tree (commit ee251b691b84c19c59c7898e1ba512226c352c61, tree fa54bf8d4e0fed507bda2c6a73bc41e9baa63f27)

CI jobs: pylint 10.00/10; 425 passed, 1 skipped. Screenshots job: skipped, as on `main`. `test_605`/`test_606`/`test_607`: on `main` with the new tests `test_605` fails and the other two pass; on ee251b69 all pass; with the reselect line, the removal or the saved selection undone `test_605` fails; with the read rule undone `test_606` fails; with the choice kept by port `test_607` fails; with a dialog that lists nothing `test_605` and `test_606` fail. style-check: commit message 0 warnings; shape 0 failures, 1 warning (test-ratio, 81 test code lines for 13 non-test lines: three tests for three behaviours the commit message names, each failing with its own mutant).

Next: patch round 4 on ee251b69, then the shape round on the final tree.

## Round record

council.py for this round was stopped at 15:52 UTC by the 60-minute deadline of the monitor that watched it, while its third critic still waited for a free slot in the shared critic pool. The two critiques above are complete (both files end with a VERDICT line): GPT 6.3 Astra blocks with 2 points, Gemini 4 Carbon is ready after the non-blocking changes. So the round had two valid critiques from two families other than the author's, and it was blocking. council.py never wrote SUMMARY.md for it; this file and the two critiques are the record. Patch round 4 judges the revised tree.

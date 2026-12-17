# Round 3 responses (shape), EXP-U50-01-FIX

Author: Claude Opus 5.5. Critic: GPT 6.3 Astra, verdict shrink, 2 blocking points. Round 3 is the last round council.py runs without a grant, so the item is held for the orchestrator; both points are fixed below, and the fixed tree needs a shape round 4 (GRANT-ROUND-4) before it can be queued.

`git diff --shortstat origin/main` of the tree round 3 judged (ceb0e83b): 8 files, +318 -6. After the fixes: see SUMMARY.md of the lane (the agent grows by the helper `_read_events()` and loses the `list()`; the tests gain two cases).

## Blocking

1. Unbounded drains: accepted, fixed in the owner (`FocusStealingHelper`). `_read_events()` reads at most 100 events per dispatch, and both reads in `_check_cover()` use it. Events beyond that stay in xcb's queue; the idle callback that `_check_cover()` already schedules when events are left carries on in later dispatches, so GTK handles input in between. `can_confirm()` still refuses while events are left. New test `test_qube_window_after_many_events`: 150 dom0 windows are mapped next to the prompt (300 events), then a qube popup over it; ordinary GTK iterations reach the popup through the deferred batches, and the wait restarts.
2. Final stacking applied to earlier events: accepted, fixed in the owner. The transient check no longer filters by the stack at the time of the check: a qube window mapped or moved over the prompt counts even if it is below the prompt by then. The stacking filter stays for the current cover only. New test `test_qube_window_lowered_below_prompt`: a popup mapped over the prompt and lowered below it before the next check restarts the wait; with round 3's tree this test fails (the popup was filtered out as below).

## Non-blocking

- Refusing confirmation while any events are unread: kept. Events arrive within the few milliseconds of the synchronous check only rarely, and telling whether they matter would mean processing them, which the bound now defers. Refusing then is the safe direction: a second Enter finds them read.
- State ownership and existing helpers: agreed, no change.
- `list()` around `self._windows`: accepted, removed.
- Tests: kept as they are; the helper tests check the focus gate, and the confirmation-window test checks the approval callback (the mock's Cancel path only checks that Cancel isn't gated by the cover).
- Scope: the X connection in `setUp()` stays (round 2 asked for one shared setup; one connection per test is cheap under Xvfb). The delay for an overlapping window destroyed before its owner can be read is the documented conservative case, in the commit message.

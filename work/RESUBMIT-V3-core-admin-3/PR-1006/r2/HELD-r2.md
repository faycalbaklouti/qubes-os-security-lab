# QubesOS/qubes-core-admin#1006: held after patch round r2

Lane RESUBMIT-V3-core-admin-3, Claude Opus 5.5 (`anthropic/claude-opus-5-5`), 16 Dec 2026, 09:04-09:30 UTC. Nothing was pushed, posted or queued. No dom0 was touched and no qube was created.

## What the orchestrator asked (07:44Z), and what was done

| Asked before the patch round | Done |
|---|---|
| The worker test fails within a bounded wait if the due-time clear is removed | Yes. `TC_20.test_000` patches `qmemmand.time`. `monotonic()` answers six times, once per expected pass, then raises `AssertionError` outside the loop's `try`. With the clear removed, the test fails in 0.29 s; on the tree it passes. |
| Follow the file's except pattern or say why not | Kept the bare `except` with the reason (the same `do_balance()` call as qmemmand.py:137 and :167 on main). The critic prefers `except Exception`; RESPONSES.md proposes switching in the next revision. |
| Record the changed-maximum-under-pressure behaviour for the body | Scratch run on the TC_10 fixture, six qubes with 150 MiB free and one maximum raised by 64 MiB: the branch writes all six targets again and main's code writes none, with the same target for the raised qube (2112310693). In the round context and RESPONSES.md. |

New tree `cc4fcced1632ce7305a6054d1bd3169906a6c2e7`, commits 6f2210d7 (tests that pass on main), df4598b0 (the change), 209fa47d (tests that need it; only the test changed against the held 7f575eee). Bundle: `PR-1006/r2/r2-1006.bundle` (needs main fb2b66d8). CI for 209fa47d (.gitlab-ci.yml commands, Fedora 41 container): 1079 passed, the same 50 failing IDs as main (no loop devices), pylint, mypy and black exit 0. 6f2210d7 and df4598b0 are unchanged, so their earlier runs still hold (1076 passed each, the same IDs). style-check: shape 0 failures (WARN size 127, same-stmt for the bare except, old-tests for `test_250`), commit-msg 0 failures and 0 warnings on all three.

## Why it is held

Patch round r2 (`COUNCIL/RESUBMIT-V3-core-admin-3-PR-1006-r2-patch/round-1`, GPT 6.3 Astra) blocks on two points. Both were checked and accepted:

1. `do_balance()` records `balanced_max` after the donor-wait loop, and that loop's `refresh_mem_actual()` can change `mem_max`. A maximum lowered during the wait is marked as balanced while the target still comes from the old maximum, and the small correction stays under the transfer threshold. The critic reproduced it with mocked Xen; the code path is confirmed at systemstate.py:661 and :686 on the tree.
2. No test reaches the worker's timed wait with a future deadline, so a worker waiting forever on an idle host would pass.

The orchestrator's decision says to stop and hold if either round blocks, so the shape round, the bare-metal run, the body, the tracker note and the queue item weren't started.

## If the orchestrator keeps the PR

Both fixes stay in the code that owns the state and shouldn't grow the change outside tests (RESPONSES.md has the details):
- Snapshot `balanced_max` and `balanced_used` for the domains in `memset_reqs` before the donor-wait loop, next to `prev_mem_actual`. Add one `TC_10` test that lowers the maximum during a wait.
- Give `TC_20.test_000` a future deadline: check the timeout passed to `wait()`, advance the clock, and expect one balance without a notify.
- The accepted non-blocking points go in the same revision: `except Exception`, one comment at the XSWatcher check (ben's thread), `patch.dict` for `sys.modules`, target values instead of write counts in `test_000` and `test_001`, and the commit wording.

Then a new patch round and a shape round, the KSM-free run (`run6.sh` is staged in this lane: stock, main, branch, main and branch counts, plus growth and regression arms; core package swaps only, under `/root/e2e/LOCK`), the body, the tracker note on main's `save_mem()` and the queue item. Neither perf3bm nor perf2bm had a holder on `/root/e2e/LOCK` at 09:14Z, and KSM was off on both.

## Models

Every step in this pass (test change, CI, scratch runs, responses, this record): Claude Opus 5.5. Critic: GPT 6.3 Astra.

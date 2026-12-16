Context for patch round r2, round 3, on QubesOS/qubes-core-admin#1006 (written by Claude Opus 5.5, lane RESUBMIT-V3-core-admin-3, 16 Dec 2026). This is the last patch round the orchestrator allows.

Branch r1006v8 on main fb2b66d8, the two commits ben-grande asked for on the PR (https://github.com/QubesOS/qubes-core-admin/pull/1006#issuecomment-7596718178: "one for the tests before your change", "one for the changes you made, including relevant tests"):
- 80e22790 tests: check when qmemman balances at once (same tree as round 2's ce53466b, passes on main; only its message changed)
- 43a97eab Do not rebalance surplus memory on every meminfo update
Final tree 8bfe8b2ba2beb3809550e531f1adc7306977870a. git diff --shortstat fb2b66d8: 5 files, +368 -25 (round 2 input c53cff10: +295 -21). Of the growth, 4 lines are the code change for point 1 below and the rest are the two tests round 2 asked for.

Round 2 (GPT 6.3 Astra) blocked on two points; both were accepted and are fixed:

1. The donor-timeout branch of do_balance() returned before recording balanced_used and balanced_max. Reproduced in the CI container with the critic's numbers: qube 1 at maxmem 2936 MiB using 2900 MiB, qube 2 at 2000 MiB using 100 MiB, 1000 MiB free; after a first balance, maxmem 1 is raised to 3000 MiB and put back to 2936 MiB during the donor wait, the donor keeps its memory. Without the fix the timeout target is 2942.3 MiB and stays there on the next balance; with it the next balance sets 2936 MiB. Fix in the owner, without a second copy of the recording: the timeout branch now computes its target into `mem` and breaks out of the wait loop, so it goes through the same mem_set() and the same two recording lines as every other target, then returns (`if ntries <= 0: return`; ntries only reaches 0 in that branch, the paused break happens before the decrement). Test: TC_10.test_004_max_restored_while_donor_stuck (five sleeps, then the next balance keeps the target at or below 2936 MiB).

2. No test showed that a watcher event wakes an idle worker. New TC_20.test_001_watcher_wakes_idle_worker runs the real deferred_balance_loop() in a thread with the real GLOBAL_LOCK and DEFERRED_BALANCE, for both callbacks (meminfo_changed() and domain_list_changed()). Explicit synchronization, no sleeps: the mocked time.monotonic() sets an event when the worker is about to wait with no balance due; the callback then blocks on GLOBAL_LOCK until the worker's wait releases it, postpones a balance (the mocked refresh_meminfo() or do_balance() sets the due time to 0.0) and notifies. The worker must then balance (event, bounded 5 s wait) and stop (monotonic() raises StopIteration after the balance, caught in the thread). Removing either DEFERRED_BALANCE.notify() fails this test in about 5 s.

The due-time wakeup without any meminfo event stays covered by TC_20.test_000 (first wait gets 4.0, then one balance without a notify).

Round-2 non-blocking points, all applied:
- Comment at the has_unknown_domains() caller, in the critic's wording: "A new domain may already hold memory that XSWatcher hasn't accounted for. Let XSWatcher balance after registering it."
- test_003 no longer pins the 3000 MiB intermediate target: it checks that the wait happened (sleep called) and that the next balance sets the lowered 2936 MiB.
- Commit 1: the fixture sentence is gone; it starts "Check that qmemman redistributes freed memory at once under memory pressure."
- Commit 2: "When memory is plentiful, count only changes to the targets." and "Wait at least five seconds between surplus balances. A worker runs the postponed balance even if no further report arrives."; the test inventory is gone; the bare QubesOS/qubes-issues#11121 line stays last (the change doesn't resolve the whole issue).
- Kept as the critic advised: ownership and the single significance loop, mem_info() passed through balance(), the surplus policy and symmetric maxmem check, one condition-driven worker, the avail-mem file update on skipped balances, the fixtures. Why 5 s and 300 MiB fit, and the cost of the extra avail-mem file writes, go into the PR body with the bare-metal numbers.

Mutation checks (pytest qubes/tests/qmemman.py in the CI container; each arm is the final tree with one change):
- timeout branch as in round 2 (returns before recording): test_004 fails (1 failed, 15 passed).
- no notify in meminfo_changed(): TC_20.test_001 fails (1 failed, 15 passed, 6.3 s).
- no notify in domain_list_changed(): TC_20.test_001 fails (1 failed, 15 passed, 6.2 s).
- worker waits with None instead of the remaining time: TC_20.test_000 fails.
- balanced_max = dom.mem_max (no snapshot): test_003 and test_004 fail.
- main's production code with the final tests: 7 failed, 9 passed (test_250 for the balance() signature, test_003, test_004, test_010, test_011, TC_20.test_000, TC_20.test_001).
- final tree: 16 passed.

CI per commit (.gitlab-ci.yml commands in the Fedora 41 container; no loop devices, so the same 50 storage test IDs fail on main and on every commit): 80e22790 has the tree of round 2's ce53466b (14 failed, 1075 passed, run 1006v7b-c1); 43a97eab (tree 8bfe8b2b): 14 failed, 1081 passed, failing IDs identical to main's, none in qmemman; pylint 10.00/10, mypy, black exit 0.

style-check: commit-msg 0 failures and 0 warnings on both; shape 0 failures, WARN size (140 lines: the significance rule, the worker thread and its notifies, passing mem_info() through, the mem_max copy, the timeout path through the common mem_set()), WARN old-tests (test_250's call and comment follow the changed balance() signature); test-ratio INFO 184 test lines for 76 non-test lines.

Known and out of scope, for its own tracker note: main's save_mem() compares an int domid with str domids and indexes a list as a dict, so reservations never work on main. Once someone fixes it, releasing an unclaimed reservation on an idle host needs a scheduled balance, because this change makes balances rarer.

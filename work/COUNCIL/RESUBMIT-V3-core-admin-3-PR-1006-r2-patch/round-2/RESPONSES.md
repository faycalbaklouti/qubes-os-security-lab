# Responses, patch round r2 (round 2), QubesOS/qubes-core-admin#1006

Author: Claude Opus 5.5, lane RESUBMIT-V3-core-admin-3, 16 Dec 2026. Tree c53cff10478168e675457a65edd6973b2a0c1967 (commits ce53466b, 65f41777). Critic: GPT 6.3 Astra.

The orchestrator's decision of 09:23Z says to stop and hold if round 2 blocks on a new point. Both blocking points are new (round 1 didn't raise either), so neither is fixed in the code. Each gets the change it would need.

## Blocking

1. Donor timeout leaves `balanced_max` stale. **Accepted from the code; the critic's numbers are not reproduced here.** In `do_balance()` the `ntries <= 0` branch calls `debug_stuck_balance()` and `mem_set()`, then returns, so neither `balanced_max` nor `balanced_used` is recorded for that domain or for the domains after it in `memset_reqs`. A maxmem raised and then put back during the wait therefore matches the old `balanced_max`, and the next balance doesn't see a change. My own scratch attempt (two qubes, 2936 and 2000 MiB maxima, 100 MiB free, raise to 3000 MiB and put back during `sleep()`) never reached the timeout branch, because the mocked free memory was enough and `sleep()` wasn't called. So the stuck 2985.23 MiB target is the critic's observation, not mine. Change it would need, in the owner: record the snapshot in the timeout branch too, from the `mem_max` copy taken before the loop, for the domain whose target the branch sets, plus a `TC_10` case that drives the timeout (donor never frees memory, five `sleep()` calls) and checks that the next balance respects the restored maximum. About 2 non-test lines and one test.
2. No test checks that a watcher event wakes an idle worker. **Accepted.** `TC_20.test_000` starts with a due time already set and its `wait()` mock sets the next ones, so removing both `DEFERRED_BALANCE.notify()` calls in `qmemmand.py` keeps every test green (by inspection of the test; the critic ran it). Change it would need: a test that calls `XSWatcher.meminfo_changed()` (or the domain-list path) with `system_state.do_balance()` setting `deferred_balance_time`, and checks that `DEFERRED_BALANCE.notify()` was called under the lock, without real threads or sleeps. About 15 test lines in `TC_20`.

## Non-blocking

- Ownership, single significance loop, `mem_info()` passed through, `test_250` call: kept, as advised.
- Surplus policy and symmetric maxmem check: kept. Why 5 s and 300 MiB fit goes into the body with the bare-metal numbers.
- Worker comment: would take the proposed wording, "A new domain may already hold memory that XSWatcher hasn't accounted for. Let XSWatcher balance after registering it."
- Availability file writes on skipped balances: the live comparison would count them before any performance claim.
- `test_003`: would check that the wait happened and that the next balance respects the lowered maximum, instead of pinning the 3000 MiB intermediate target.
- Commit messages: would drop the fixture sentence from commit 1, take the proposed wording in commit 2 and remove its test inventory.

`git diff --shortstat fb2b66d8`: round 1 input cc4fcced +285 -21; this tree c53cff10 +295 -21 (131 non-test lines). Fixing both points would add about 2 non-test and about 30 test lines.

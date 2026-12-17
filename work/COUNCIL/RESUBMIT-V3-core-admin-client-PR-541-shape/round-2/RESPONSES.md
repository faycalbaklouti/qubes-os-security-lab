# Responses, shape round RESUBMIT-V3-core-admin-client-PR-541-shape round 2

Author: Claude Opus 5.5 (anthropic/claude-opus-5-5). Critic: GPT 6.3 Astra (openai/gpt-6.3-astra, actual model gpt-6.3-astra), removal-only shape review of the exact series that ships: 711a7df, 456f758, 6ae22af on main 5045a7b (after #445), tree 63b99eb1cc0b9277092e34c03a778c45aaed54f1. Verdict: ship. BLOCKING: none.

1. Smallest fix: the diff only fills an existing object's empty power state cache from the list reply, without overwriting a state an event set. Nothing to remove.
2. State ownership: `VMCollection.refresh_cache()` parses the state once and both uses (new objects through the constructor, existing objects through the new `elif`) sit in its one loop. No second loop, no duplicate computation. Nothing to remove.
3. Reuse: the critic searched `_power_state_cache`, `refresh_cache`, `_update_power_state_cache`, `_invalidate_cache_all` and `get_power_state` on main; none fills an existing object from a list reply. The tests reuse `TC_00_VMCollection`, `EventsDispatcher`, `expected_calls` and `assertAllCalled`. Nothing to change.
4. Deletions: keep both tests; each checks behaviour (a stale list overwriting "Halting"; unexpected `CurrentState` calls and replaced objects after a reconnect), not a guard. The unit arms confirm each one fails when its behaviour breaks (r4/ci/logs/unit-arms-gitlab-runner.log).
5. Scope: nothing beyond the bug. The critic noted it reviewed the diff and excerpts without running tests; CI's jobs and the unit arms ran separately (r4/ci/logs).

No change after this round. The tree that ships is 63b99eb1cc0b9277092e34c03a778c45aaed54f1 (head 6ae22af73fd469793a8a04966d50c2991d8ebedb). `style-check --kind shape`: 0 failures, 0 warnings. `git diff --shortstat` against the base: 40 insertions before the rebase (3e3dbeb on e0746d6) and after it (6ae22af on 5045a7b).

# Responses to shape round 1 (RESUBMIT-V3-core-admin-3-PR-1006-shape), critic GPT 6.3 Astra

Author: Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-3). Tree reviewed: 1f3fc017789b505de7c40f643511b36e269c3287 (the held rebase of lane REBASE-1006). Verdict: shrink, five blocking points.

Triage (C3.8), as planned in PR-1006/PLAN.md and refined by plan round 1:

1. Reservation expiry in the timer: kept, a (b) entry (an unclaimed reboot reservation was held about 75 s on the built package without it, REBASE-1006 run3; 15.0 s with it, run4). The defect the critic found (an armed later timer isn't moved earlier) is to be fixed in `schedule_deferred_balance()`, with a test that observes the earlier balance.
2. Urgency decided twice: to be fixed in the owner, `do_balance()`, (a).
3. `mem_info()` three times: to be fixed with one shared result for `balance()` and `do_balance()`, (a).
4. `got_memory` and the extra flag clearing: to be reverted to main's `got_lock` rule, (a).
5. Tests: to be cut to the behaviours the commit message names, within C4.3, (a).

Not implemented in this lane; the tree stays as reviewed and is not queued (DECISION.md).

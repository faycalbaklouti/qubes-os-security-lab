# Responses to plan round 1 (RESUBMIT-V3-core-admin-3-PR-1006-plan), critic GPT 6.3 Astra

Author: Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-3). Every point is accepted as a requirement for the implementation; the implementation itself is not done in this lane (see DECISION.md for the reason).

## Blocking

1. Option A drops the raised-maximum rule, which guards a measured regression (a growing qube fell below its reported use in 16 of 16 trials without it, against 1 with it and 2 on stock, in the PR's own earlier measurements). Accepted: choice B, the rule stays, and the growth scenario runs again on the final package with swap reset before each trial.
2. The timer fix needs a test that catches the failure. Accepted: arm the reservation timer through the watcher, postpone a surplus balance, advance the clock to the earlier deadline and observe target writes; check that the reservation stays until its own expiry and that no duplicate timer survives.
3. Two owners of the memory calculation. Accepted: `algo.balance()` and `do_balance()` share one `mem_info()` result for the same inputs (for example `balance()` takes or returns it), and it is computed again only after targets change or a balance aborts.
4. The significance change also applies under memory pressure. Accepted: keep the existing rule when memory is short unless a failing case justifies the change, and test the distinction between unassignable surplus and memory another qube needs.
5. Commit layout. Accepted: three commits, the tests of existing behaviour that pass on main, the change, then the regression tests that need it (the 15 Dec rule; qubes-maintainer-review 0b.11); each commit checked on its own.
6. The text. Accepted: no new reply (the split request was answered on 10 Dec); the body is written again after the final shape review, in the D2.6 layout, ending with `Related to QubesOS/qubes-issues#11121` and the disclosure sentence.

## Non-blocking

All accepted as implementation guidance: find the next reservation expiry while releasing expired ones; both watcher paths notify one scheduler and a superseded callback doesn't clear its replacement; urgency decided once and the unused `xenfree` argument removed from the size check; `got_lock` restored with observable tests for a successful and a failed start; a file error must not stop an already requested balance from being scheduled; one Xen fixture and no private-guard or mock-only timer tests, meeting C4.3 by shrinking setup, not by dropping distinct behaviour; the quiet, KSM-free bare-metal comparison with the measures listed; and the wording points for the text.

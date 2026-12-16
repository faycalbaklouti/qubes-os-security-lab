# Responses, RESUBMIT-V3-core-admin-5-PR-1011 round 1 (plan)

Author: Claude Opus 5.5.

BLOCKING
- What ran live: accepted. FACTS.md says the live run used qubes-core-dom0 4.3.53 rebuilt with the change as of
  commit e5169248, whose handler has the same `ast.dump` as the final one (link to the equivalence log), that a
  build of main did not run live, and that main is covered by the unit test and CI's commands only. The split
  keeps tree `1639582a` (checked).
- Refused disposables, preload refill: accepted. FACTS.md has "This also prevents a second disposable from using
  the same manually set IP, including the refill of a preloaded disposable", and in the spoiler that on 4.3.53 a
  refused disposable stays behind halted (and in the preload list for a refill).
- Evidence layout and the prediction: accepted. Spoiler first, then plain folds per run (stock, with the commit,
  stock again, unit and CI). FACTS.md reports the 14 failures and 36 errors in storage tests that occur on main
  and on the branch alike in the container, separately from the focused modules. The prediction is replaced by
  a result: on the fix commit alone, black, pylint, mypy exit 0 and `qubes/tests/vm/mix/net.py` with
  `qubes/tests/vm/qubesvm.py` give 117 passed, 8 skipped, as on main (checks-1011-c1-3173299f.log).
- Our 11 Dec statement on #11365: accepted as owed. Recorded in SUMMARY.md for the orchestrator as a correction
  to post after the push, with its own review; unman's answered comment stays untouched. No queue item for it
  exists (checked the queue: only a done title edit). FACTS.md says in the visible limits that the check runs at
  start only.

NON-BLOCKING
- Ownership, scope, test, commit structure: agreed; no change.
- Opening and cause wording, "net qube" in prose, the limits sentence, halted qubes may share, 4.3 affected:
  accepted into FACTS.md.
- Title, Fixes line, disclosure, proof model list: agreed; the pipeline writes the model table.

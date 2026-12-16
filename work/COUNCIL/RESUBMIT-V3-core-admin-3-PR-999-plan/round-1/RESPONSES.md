# Responses to plan round 1 (RESUBMIT-V3-core-admin-3-PR-999-plan), critic GPT 6.3 Astra

Author: Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-3).

## Blocking

1. Option b loses the in-memory assertion of `test_006`. Accepted, fixed in the test commits. On main the timer callback reloads `firewall.xml`, so the saved file loses the expired rule while `fw.rules` keeps it: a check of the file alone would pass with a callback that leaves the list stale. The first `tests:` commit now checks the saved rules (passes on main and with the fix). The last `tests:` commit changes that line back to `self.assertEqual(fw.rules, rules)`, which fails without the fix. With that, the final tree is byte for byte the tree of 31f22512 (66e8a93b), which the 14 Dec shape rounds and the live runs used. The three arms are recorded per commit.
2. One trace fold leaves out half the fix. Accepted in part. The before fold and the after fold each quote both cases (restart and disposable), a few decisive lines each. The regression checks and the unit arms go into the sentences of the bold Testing fold with the proof link, not into folds of full logs: the user's rule of 15 Dec keeps the testing part to three to five sentences and at most the decisive lines, with the full logs on the proof page ("Decisive lines only").
3. The earlier shape reviews cover another tree. Accepted. A new shape round runs on the final tree, with its `git rev-parse HEAD^{tree}` recorded, and `style-check --kind shape` and `--kind commit-msg` run before the body is written. The body is written from that reviewed diff and the proof README.

## Non-blocking

1. Keep the shared scheduler and the unconditional domain-load hook. Agreed; that is choice 1. No reply goes with the push.
2. Explain the broad `except`. Accepted for FACTS.md: one sentence in the body says that a `firewall.xml` qubesd can't load gives a warning at start and that using that qube's firewall still fails. The code comment at the handler already says why.
3. The attribution of the commit layout overstated ben-grande's request. Accepted; PLAN.md now says that ben-grande asked for the tests that pass before the change to come first (#1006), and that the rule of 15 Dec (C4.7) puts the new regression tests in a separate commit.
4. The limits of the live proof. Accepted; PLAN.md and FACTS.md say that the live runs tested the backport to 4.3.53 built as an RPM, whose two production files have the same lines as this commit (backport-equivalence.txt), that main was not run live, and that 4.3 needs the fix.
5. Tighten option A. Accepted as input for FACTS.md: the lead says that a compromised qube keeps an expired, opt-in accept rule; the reason for the changed `test_006` goes into the Testing fold. The writer writes the wording.

## Choice

1 (keep the production code), b (three commits, corrected as above) and A (the body).

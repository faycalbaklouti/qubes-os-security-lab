# Responses to plan round 1 (RESUBMIT-V3-core-admin-3-PR-1042-plan), critic GPT 6.3 Astra

Author: Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-3).

## Blocking

1. Verification in the visible description. Accepted. The visible security grounds keep one short clause of what was shown, without counts or the test setup ("on Qubes OS 4.3.2, blocked packets left the net qube with the stock package and none with the fix"). The counts, the cases and the environment go into the bold Testing fold.
2. One combined trace fold. Accepted in part. The body gets a plain fold for the stock run and one for the run with the fix, each with the few lines of the case where the user tightened the rules of a halted qube (named in words, not "F2-4"), and a fold with the three unit arms. The regression checks stay a sentence of the Testing fold with the proof link: the user's rule of 15 Dec keeps the testing part to three to five sentences and at most the decisive lines, with the full logs on the proof page ("Decisive lines only").

## Non-blocking

1. Code ownership and reuse: agreed, option 1.
2. Address sharing and error handling: agreed; FACTS.md states the failed QubesDB write as a limit (the drop-all rules aren't published then; qubesd logs it and goes on).
3. The two `if newvalue != self.netvm:` checks: kept, with the reason in NOTES.md (C3.7): one is in the branch for a paused qube, which returns early; the other runs after `detach_network()` in the normal path, and only there can a failed detach still raise before the rules change. Merging them would need a control-flow rewrite of `on_property_pre_set_netvm()`.
4. Commit order: agreed (fix, then tests). The reason in PLAN.md now reads: both tests check that the old net qube gets the drop-all rules, which only the fix writes. The unit arms record the failing assertions on the base and with the fix reverted.
5. Title and commit wording. The title and the fix subject stay as they are: `qubes/vm/mix/net.py` has 20 subjects that say "netvm" in its own history (`git log --format=%s -- qubes/vm/mix/net.py`), for example "Fix deferred netvm detachment" and "Set deferred netvm for paused clients on shutdown", and the body says "net qube". The tests commit gets a new message in the critic's spirit: "tests: check the rules left in a qube's old netvm", with a body of two sentences.
6. Security grounds wording: taken as guidance for FACTS.md; the attacker is software in the qube, malicious or not, which controls only its own traffic.
7. Reusing the live proof: agreed and checked. The final tree 4477a14e is the tree of 167f7fd1 and of shape round 15 in lane EXP-11352-F2-FABLE. The live package was v4.3.53 plus the commit; its installed `qubes/vm/mix/net.py` had sha256 e2c678b9... (published README), and applying this branch's fix commit to v4.3.53 gives the same sha256 (checked in this lane). The per-commit CI runs and the unit arms of this lane go on the new proof page, apart from the earlier live runs.
8. References, disclosure, reply: agreed.

## Choice

Code 1, commits a, text A with the changes above.

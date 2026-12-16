# RESPONSES: RESUBMIT-V3-core-admin-PR-1000-attrib round 1 (critic GPT 6.3 Astra)

Author: Claude Opus 5.5.

## Blocking

1. "The live test ran on tree f8a23152". Fixed. The page now says the 14 Dec live test used the earlier form of commit 1 (the package was the 4.3 branch plus that change, as the page already says further down). It gives both forms of the line and says the equivalence comes from the source, not from a new live run. Rejected: a new live run. The two lines call the same method: Firewall.__eq__ returns self.rules == other.rules for a Firewall and NotImplemented otherwise (qubes/firewall.py:460-463 at the base 54618967, read today). Both operands are Firewall objects, so `a != b` and `a.rules != b.rules` give the same result for every input. The new unit test test_034 runs the line that ships and passes on commit 2 (ci.md). The pre-judge of 14:32Z accepted that the r3 live proof holds because the behaviour is the same (its check 5). That judgment matches the code, so a lab run would only repeat it.
2. "Firewall.__eq__ ... so behaviour is the same" is an inference. Fixed. The sentence links the method at the base commit (https://github.com/QubesOS/qubes-core-admin/blob/54618967645f712a6cab3f412b29584d8a2a75d1/qubes/firewall.py#L460-L463). It says the claim comes from the source, kept apart from the observed results.
3. arms.txt and the merge claim. Fixed. arms.txt is labelled as covering the earlier form of commit 1. Its arms without the fix (base plus test, fix reverted) are the same tree for both forms because the tests commit is unchanged. The merge claim was re-run today on the commits that ship: `git merge-tree --write-tree fb2b66d8 9c1a42fd` exits 0 (current upstream main is still fb2b66d8). The two test modules on the merged tree gave 89 passed and test_024 failing, against 88 passed with the same test_024 failure on main alone, outside the container. The new file merge-tests.txt holds this, and the page links it.
4. Final artifacts were not checked. Fixed where it is in my hands. The final README went through style-check --kind issue with 0 failures and 0 warnings, and round 2 gets it as context. The per-step table is added by the pipeline (models_step.py) after publication, from the item's models record. I built it with that script's own functions to check the result (15 rows, one per step). The embedded copy failed style-check's model-name rule, which applies to the lane copy, so I removed it and the pipeline adds the table. The body is unchanged except for its proof link, which the pipeline replaces (PROOF_URL). Its testing text is already in the bold Testing and verification fold, as the 06:30Z verdict approved.

## Non-blocking

- Duplicate "Models used" line. Taken: the line is removed. The table that models_step.py adds is the only model list, and the page ends with the single disclosure sentence.
- Original and current authorship kept apart. Taken: the models record has separate keys for the finding, verification, replaced first commit and replaced first PR text, and for the current patch, text, tests and reviews. It names no sessions or lanes.
- "They read the body, not the page". Taken: the plan no longer assumes that.
- Title, code and commits unchanged. Agreed: nothing outside the page, the models record and the body's link changes.

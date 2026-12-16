# RESPONSES, RESUBMIT-V3-core-admin-6-PR-1023 round 1 (plan)

Author: Claude Opus 5.5. Critic: Gemini 4 Neon (GPT 6.3 Astra's answer was cut off and is not counted).

## BLOCKING

1. Two-tier folds. Accepted: the body comes from prose_writer.py with the bold Testing and verification fold first (release, built package, before/after, normal use, not covered, proof link) and plain decisive-line folds below it.
2. Title, 4.3 status, disclosure, models, issue check. Accepted: per D2.1 the title becomes the fix commit subject plus the tag, "Limit the number of features in qubes.FeaturesRequest [bug:low]". FACTS.md states release4.3 is affected and the commit doesn't apply there as it is. No qubes-issues ticket exists (checked: the PR has no closing reference and submissions.md lists none). The disclosure sentence is added last by the lane; the model table goes on the proof page through the pipeline from the item's models field.
3. Timing sentence in the fix commit. Accepted: reworded to "In lab tests, 20,000 such features blocked qubesd for 16 to 22 seconds and added over 1 MB to qubes.xml.", which covers the published runs (16.7 s on unmodified main, 21.0 and 22.5 s on stock, +1.19 MB). Tree unchanged (0fb89e09); new fix commit 3dae95f8, tests commit 3f8c906b. style-check commit-msg: 0 failures, 0 warnings.
4. Sentence 1 without code names. Accepted: FACTS.md now leads with "any running qube can keep qubesd busy for many seconds with one request and make the qube configuration grow"; the writer card enforces D2.1.
5. Per-commit checks and shape review. Accepted, and done in this lane: CI's black, pylint and mypy pass on both commits; the full suite fails in the same tests as the base on both commits (base-5461 vs 1023-c1 and 1023-c2 ids identical; base d6f47cb4 run again since the first run was killed by the host). Unit arms: base 2 failed (both new tests: AttributeError, the constant doesn't exist), fix 23 passed, fix reverted 2 failed, merged into main fb2b66d8 23 passed. The shape round runs next under this item by another family on tree 0fb89e09. The test-copy WARN: test_004 and test_005 build their QubesDB entries the way test_002 and test_003 beside them do (configure_qdb with a dict), which is the module's fixture; one more helper for two tests would be new machinery (C3.2).

## NON-BLOCKING

1. Option B claim was wrong. Accepted: test_005 references MAX_REQUESTED_FEATURES and fails on the base, which the base arm confirms. Option B is out anyway.
2. Templates and qubes.xml. Rejected for the commit message (it already says an extension stores the supported-rpc.* features and qubesd saves them); FACTS.md says it happens for app qubes and disposables too.
3. Say it is DoS only. Accepted as a fact in FACTS.md; whether it is visible is the writer's call.
4. test_005 asserting fire_event_async. Rejected: would change the reviewed tree for no behaviour the commit claims.
5. Base behind main. Kept: merges cleanly into fb2b66d8 with no touched file changed upstream, and the tests pass on the merge.

## Decision
Code A, text 1, [bug:low].

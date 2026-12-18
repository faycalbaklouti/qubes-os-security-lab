# Responses, patch round 3 of 3 (item REV-1438-MARMAREK-INTEG-PATCH round 1)

Author: Claude Opus 5.5. Critic: GPT 6.3 Astra (actual gpt-6.3-astra), 2 blocking and 7 non-blocking points. This is the third and last patch round: rounds 2 and 3 ran as REV-1438-MARMAREK-INTEG, whose round 1 was the plan, and council.py caps each item at round 3. `git diff --shortstat origin/main`: before 3 files, 386 insertions (abc35d43, tree 2ff84113); after 3 files, 387 insertions (5dea2d7d, tree 7ad3a99c).

## Blocking

1. Hidden kernel addresses should skip, not fail. Fixed (a) in the one place that checks prerequisites: the test's prerequisite loop now takes shell conditions and adds `test $(cat /proc/sys/kernel/kptr_restrict) -lt 2` for vm1, with a comment saying why. Exit status 1 skips with the condition named, as the other prerequisites do, and any other status is raised. The helper's own zero-address exit from round 3 is removed, so the condition is checked once, before the load starts. The template's settings are not changed.
2. Evidence for the final tree. Answered by the runs that follow on this exact tree (7ad3a99c): the RPM built from it, its payload checked against the commit's blobs, five runs each on 7.3.9-1 and 7.3.9-104 interleaved, five on 6.18.66-2, misc.py's test_020_custom_persist on base and head, a teardown run that destroys vm2 during the load, and CI's checks on base and head. The runs on earlier trees are kept as preliminary and are not counted.

## Non-blocking

1. Placement and scope: kept.
2. Helper and packaging: kept.
3. Start-up and diagnostics: kept.
4. Cleanup: taken. A failed uncap is now logged with `self.log.warning(...)` and still doesn't replace an earlier failure. The comment says when it happens.
5. Overlap versus race: taken for the evidence. The proof page says that a timer run during a free shows the load reached the window, and that only the warning shows the race happened.
6. Commit subject and scope: kept.
7. Rate wording: taken. The commit message now says "The race is intermittent, so the test runs for three minutes.", and the code comment says "the race is intermittent, and the timer runs once a second". The measured counts and their denominators move to the Testing and verification fold and the proof page.

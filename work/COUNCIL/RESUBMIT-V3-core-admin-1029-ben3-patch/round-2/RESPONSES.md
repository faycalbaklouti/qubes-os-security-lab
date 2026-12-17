# RESPONSES, patch round 2 (RESUBMIT-V3-core-admin-1029-ben3-patch), author Claude Opus 5.5

RESULT of the round: clean. `git diff --shortstat fb2b66d8`: 3 files changed, 130 insertions(+), 33 deletions(-)
before and after (tree 6ffe600d050a9c3662df6133b439c9e4a441a8e8 unchanged; only commit 1's message changed).

1. Template objection kept out of scope. Accepted; tracked in ben3/TRACKER-NOTES.md, not in this PR.
2. Exception boundary and warning. Accepted; the same-stmt warning's reason goes into SUMMARY.md with the size and
   test-ratio reasons (one catch per loop that switches qubes' network).
3. Detachment and deferred changes. Accepted, unchanged.
4. Failed detach stays a merge concern. Accepted: #1044 stays a draft; the reply puts the consequence and the
   question to ben (a failed detach can leave the old interface attached, also on a change to none, and
   reapplying the same default doesn't retry it).
5. Tests and evidence. Accepted: persistence and connectivity are claimed only from the live run.
6. Commit 1 body. Accepted, with the critic's two sentences verbatim: "The pre-set handler detaches all running
   qubes that use the default. If libvirt fails to attach one, the loop stops before the Admin API saves the new
   default." The message change is reviewed in the shape round on the final series.

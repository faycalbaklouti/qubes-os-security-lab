# Responses, RESUBMIT-V3-manager-PR-487 round 1 (plan)

Author: Claude Opus 5.5. Critic: GPT 6.3 Astra, 5 blocking points, 7 non-blocking. `git diff --shortstat origin/main`:
before 2 files, +87/-7 (PR head 54f38f00); after 2 files, +89/-7 (e9e7703, tree a481f96a). The two lines are comment
lines; settings.py and test_vm_settings.py compile to the same code objects as the PR head (samecode.py, Python 3.13.9).

## Blocking

1. Reopening condition ("with an actual person"). Rejected as a lane decision, recorded for the orchestrator. The user
   decided on 15 Dec for the repositories Marta maintains: "Goal is that marta can read things fine even if you generate
   them entirely", and the lane brief says to prepare closed PRs as pr-keep, applied only if the PR is reopened. The
   queue item quotes marmarta's full sentence, so whoever decides about a reopen sees her condition. Nothing is pushed.
2. The comment overstated qubesd's rule. Accepted, fixed: "the option is a string ("False" is truthy): read it the way
   qubesd reads it since qubes-core-admin 4.3.54". The test comment now says "a stored "False" means off, as qubesd
   4.3.54 and later read it".
3. Existing stored "False" on qubesd 4.3.53. Accepted as a limitation, no code. qubesd up to 4.3.53 reads any stored
   value as on (QubesOS/qubes-issues#11357, fixed in 4.3.54); with such a qubesd, a device that already has "False"
   stored shows unselected while qubesd applies the option, and Apply without a change leaves it. Only Salt or
   qvm-device write "False"; this window never does (it removes the option). FACTS.md scopes the claim to qubesd 4.3.54
   and later and names this case.
4. What the published proof covers. Accepted. The code is unchanged, so the live runs of proof 8f6adc3b (official,
   with the commit, official again: shown selected, cleared, second Apply; plus adding a device with the option, removing
   it, and another setting) apply. The same-port replacement case was run live on the PR head on 15 Dec
   (RESUBMIT-CODE-manager-w2 live/2a-pr-head.log: the new assignment got no-strict-reset=True, and the dialog showed the
   device selected); it goes into the new proof folder with the CI jobs and arms of the two new commits.
5. Fold structure. Accepted: bold spoiler first, plain trace folds below, then Fixes and the disclosure.

## Non-blocking

1. Owner and tuple: kept. qubesadmin.utils.qbool raises on values qubesd takes as off and isn't in release4.3's
   qubesadmin (checked by lane RESUBMIT-CODE-manager-w2), so the tuple stays.
2. Test 606 checks the list, not the dialog: rejected for now; changing the test would change the proven code, and the
   list is what the dialog reads (device_list.py marks a row selected when its port id is in it).
3. Docstring: accepted ("Return the window and the assignment without the option.").
4. Split and subjects: accepted.
5. Commit explanation: accepted ("The window converts the port ids of those devices from 00_1f.3 to 00:1f.3, so they
   never match the port ids of the listed devices.").
6. Opening and limitation wording: accepted for FACTS.md.
7. Keep the closed thread quiet: accepted, no reply.

## Decision

Option A. Next: the shape round on tree a481f96a, then FACTS.md and the body.

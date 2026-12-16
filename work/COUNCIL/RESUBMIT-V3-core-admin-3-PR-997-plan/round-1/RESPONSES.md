# Responses to plan round 1 (RESUBMIT-V3-core-admin-3-PR-997-plan), critic GPT 6.3 Astra

Author: Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-3).

## Blocking

1. The ordering rule. Rejected in its proposed form. The file's own header says "Do not modify this file, create a new policy file with a lower number in the filename instead. For example `30-user.policy`." and "Note that policy parsing stops at the first match." So an administrator's rule for the service belongs in a policy file numbered below 90; telling them to put it before the deny inside `90-default.policy` would have them edit a file the package owns. The second half is accepted: the deny also wins over a later rule for this service, not only over wildcards, and FACTS.md says so ("a later allow or ask rule for the service no longer matches between qubes").
2. Trace folds. Accepted in part: a plain fold for the late wildcard rule with the stock package and one with the commit (the call and its answer), plus a fold with the CI results. The example's rule and `qvm-connect-tcp` stay a sentence of the Testing fold with the proof link (user's rule of 15 Dec: decisive lines only).
3. The tested companion revision. Accepted and answered. qrexec in dom0 evaluates the policy before any guest code runs, so the result depends only on the service name and its argument. #703 at its current head 47c7d183 (GitHub snapshot of 16 Dec 03:03 UTC) still installs the service as `qubes.ConnectUDP`, called with the port as argument (`qubes.ConnectUDP+PORT`; its diff, lines 336, 377 and 526). The guest packages of the live run were built from #703 (release tag `l4pr703`); the proof doesn't record which #703 head, and FACTS.md says so.
4. The classification premise. Accepted: `[feat:mid]` because the commit supplies the default policy for a new service; a call that matches no rule is already refused, the access shown needs an administrator's matching allow, and no applicable deny is bypassed.

## Non-blocking

1. Keep the single hunk; link 9cc6050e in full: agreed.
2. dom0 scope: agreed; the body doesn't claim a dom0 deny.
3. A policy-only commit without a test: precedent 4b5ce64f by marmarek, "Add default policy for qubes.Notifications service" (one file, four added lines, no test).
4. The lead wording: guidance for FACTS.md.
5. The testing summary names the packages and the observed answers: guidance for FACTS.md.
6. `For:` stays: the policy can land without #703 (a deny for a service that isn't installed changes nothing).
7. No reply: agreed; the thread was re-read in the snapshot of 16 Dec 03:03 UTC.

## Choice

Code 1, text A with the changes above.

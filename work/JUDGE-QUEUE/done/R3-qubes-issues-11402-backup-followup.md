# R3-qubes-issues-11402-backup-followup: done

Posted 2026-12-12T23:55:22Z by judge worker JQ-W1A (did not write the draft), as a top-level comment.

URL: https://github.com/QubesOS/qubes-issues/issues/11402#issuecomment-7662363461

## Posted text

````
I opened three PRs for the backup issues listed above. QubesOS/qubes-core-admin#1024 fixes #9739, and QubesOS/qubes-core-admin#1026 fixes #8481. QubesOS/qubes-core-admin#1025 fixes #9963 and #8618, plus the `KeyError` that's still left in #9256.

For #10558 and #8867 I posted a diagnosis instead: `--ignore-missing` has nothing to fall back on when `default_template` is unset, and the dom0 backup's `chown -R` fails on immutable files in the home directory. Both fixes would change what users see, so I'd like a maintainer's view in those threads before opening PRs. I didn't take on #4493, since that thread points to a hardware-specific problem rather than the backup code.

Written with AI assistance.
````

## Live state checked right before posting (23:47-23:55Z)

#11402 open, 3 comments; the last is ben-grande at 17:59:15Z: "Diagnose and PR to the mentioned issues are welcome." No activity since.

QubesOS/qubes-core-admin#1024: open, "Fixes QubesOS/qubes-issues#9739", checks pass (maintainer-tag pending). #1025: open, "Fixes #8618", "Fixes #9963", "Related to #9256"; its body says the client already skips these tags since core-admin-client@5856be34fb and commit 1 fixes the KeyError left in qubesd. #1026: open, "Fixes #8481". On #1025 and #1026 the only red check is codecov/project (a project-coverage delta; codecov reports all modified lines covered); the other checks pass. No reviews or human comments on any of the three, and none links back to #11402.

Diagnosis comments exist under our account with no replies since: #10558 (issuecomment-7659662820, 20:53:51Z, `--ignore-missing` has no default to fall back on when default_template is unset) and #8867 (issuecomment-7659663119, 20:53:52Z, the backup's `chown -R` fails on immutable files in dom0's home). #10558's comment says a PR waits on core-admin-client#545 and a UX decision; #8867's offers a PR if maintainers want warn-and-continue.

#4493 thread: andrewdavidwong (2023-03) "this issue seems to be hardware-specific"; joetretter found scrypt's own test suite failing on an AMD Ryzen 7 1700; DemiMarie suggested memory corruption or Xen mishandling an instruction, then a vendor firmware update; label "hardware support". Nothing in it traces the errors to "microcode corruption".

## Judgement

Posted: ben invited diagnoses and PRs in this thread, the resulting PRs and comments landed elsewhere, and none points back here. One short index where he asked closes the loop and spares him piecing it together from eight separate notifications. It went out 6 h after his comment, so not an instant reply.

Changes to the draft:
- "#1025 for #9963, #8618, and #9256" overstated #9256 (the PR only says "Related to"). Now "fixes #9963 and #8618, plus the KeyError that's still left in #9256", which also stays consistent with our 17:43Z comment that client commit 5856be34fb may already fix #9256.
- "those seven backup issues" was followed by eight numbers (#8618 was not in the list of seven). Now "the backup issues listed above".
- "the thread already traced those scrypt errors to hardware or microcode corruption" overstated the thread. Now "that thread points to a hardware-specific problem rather than the backup code".
- Added one sentence saying why #10558 and #8867 have no PR yet (both fixes change user-visible behaviour, and those comments already ask), so the obvious "why no PR?" is answered.
- Split the long sentences.

Priority/title: not applicable (reply only).

## Verification

GET /repos/QubesOS/qubes-issues/issues/comments/7662363461 (application/vnd.github.full+json): body byte-identical to the posted text; body_html has 11 links, resolving to qubes-core-admin pulls 1024, 1026 and 1025 and qubes-issues 9739, 8481, 9963, 8618, 9256, 10558, 8867 and 4493; disclosure line last. Logged in ACTIONS.md (JQ-W1A, 23:55 UTC).

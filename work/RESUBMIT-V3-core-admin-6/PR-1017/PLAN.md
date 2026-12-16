# PLAN: QubesOS/qubes-core-admin#1017, answer to the pre-judge hold of 16 Dec (round 3)

Author of this plan: Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-6). The earlier plan (round 1) is PLAN.r1.md. Code is unchanged: tree f2dd29ee47c9d58b83cb3c1a2d1b3641d6c2f415, shape round 2 said ship on this tree.

## The hold, and what is already settled
1. Kind. The issue QubesOS/qubes-issues#11374 was edited to [bug:low] while this PR says [sec:low]. The orchestrator decided [sec:low] for both (priority verdict of 16 Dec 09:07Z); the issue edit belongs to an issue lane, not to this lane. The verdict's judge was Claude Opus 5.5, the same family as this lane, so it is not a second-family check. Critic: please judge the kind yourself from the logs given as context (00-setup.log has the policy, 01-base.log and 03-base-again.log the result without the fix, 02-with-commit.log with it): does "+test-secret" refused and "+test-secret+x" returning the secret, on a qubes-core-dom0 built from main and installed in a Qubes OS 4.3.2 dom0, meet [sec:*] (a demonstrated crossing of dom0's Admin API policy), and is low right given that only unreleased main has the code and only hand-written per-feature deny rules are exposed?
2. References. The body cites c62902d2 (where the parser came from), release4.3 (not affected) and vm_shutdown (the existing enforce() pattern), and the proof page didn't show them.

## Options for point 2
A. Show them on the proof page: a short section "Which branches have the bug" with two decisive git lines, and a raw file with the full commands and output (git branch -r --contains c62902d2; merge-base on release4.3; no _get_template_feature_options on release4.3; both release4.3 handlers passing self.arg whole; the main parser; vm_shutdown's enforce()). The body text stays as the last prose round left it.
B. Cut the three references from the body. Loses the precondition "release4.3 isn't affected" (a required security ground, D4.1: which releases are exposed), and loses the reason for the design (same pattern as vm_shutdown), which a maintainer would otherwise ask about.
Preferred: A. The facts are true (raw file attached), a maintainer can check them in the repository, and the security grounds need the 4.3 precondition.

## Text
- Body: unchanged from prose round 2 of RESUBMIT-V3-core-admin-6-PR-1017-body (its cut text plus the one recorded restoration). The proof link goes back to PROOF_URL, so the publisher links the new proof commit. No new prose round, since no word of the body or title changes.
- Proof README: the new section (attached). style-check --kind issue: 0 failures; the 2 warnings are the existing Files list, which has to name the files.
- FACTS.md: the date of c62902d2 was wrong (Aug 2026); it is 15 Oct 2026.

## Out of scope
- QubesOS/qubes-issues#11374 body and tag: issue lane (follow-up in the item's notes).

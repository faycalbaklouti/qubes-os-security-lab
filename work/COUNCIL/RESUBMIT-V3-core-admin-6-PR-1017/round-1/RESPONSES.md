# RESPONSES, RESUBMIT-V3-core-admin-6-PR-1017 round 1 (plan)

Author: Claude Opus 5.5. Critic: GPT 6.3 Astra.

## BLOCKING

1. Kind. Accepted: [sec:low]. The live run of 14 Dec (raw/01-base.log, 02-with-commit.log, 03-base-again.log) shows the read the policy denies: with "+test-secret" refused (exit 126), "+test-secret+x", "+test-secret+" and "+test-secret+deferred+x" return "secret-from-active-template" without the fix and ProtocolError with it. D4.1a: release coverage and the custom policy lower the priority, not the kind. The body opens with the four grounds: the attacker is a qube that a policy allows to call either method on a target qube; it reads a feature value that a deny rule for "+NAME" in dom0's qrexec policy is meant to withhold; precondition: a custom policy of that form (none shipped) and the 4.4 development branch (4.3 lacks the parser); shown on a main build installed in a Qubes OS 4.3.2 dom0. Title becomes "Reject unknown CheckWithTemplate options [sec:low]". Follow-up for the orchestrator: our issue QubesOS/qubes-issues#11374 needs the same tag and the 4.3 correction (D4.1a, D4.9); recorded in SUMMARY.md, not posted by this lane.
2. Limitation. Accepted: FACTS.md carries "the methods now accept only +NAME and +NAME+deferred, so a policy that denies a feature must name both forms" as a visible fact.
3. 4.3 statement. Accepted: FACTS.md says the bug is only on main (option parser added in c62902d2, Aug 2026); release4.3 doesn't have it. The "there is none" wording goes; the body says "no shipped policy has such a rule".
4. Proof validity. Partly rejected. The tree is byte-identical to the held rework's (f2dd29ee), and the qubes/api/admin.py installed in run 2 has sha256 4042e0e4..., the same as the file at the new fix commit 787840e7 (checked in this lane with git show | sha256sum; base file c89eefce... equals d6f47cb4 and 54618967). The 15 Dec brief says a commit split alone needs no new end-to-end run. The proof page keeps the run's real revision and date. Accepted: this lane re-runs the unit test in three arms on the new commits (base, fix, fix reverted), the module on the merge into today's main fb2b66d8, and CI's black, pylint, mypy and full suite on both commits and the base; the results go on the new proof page. Caller-visible answer and the daemon log line are kept apart there.
5. Body shape. Accepted: the body comes from prose_writer.py with the bold Testing and verification fold first, plain decisive-line folds per run, "Fixes QubesOS/qubes-issues#11374" and the one-sentence disclosure last; the model table goes on the proof page through the pipeline.

## NON-BLOCKING

1. Keep the check in _get_template_feature_options(). Agreed, unchanged.
2. ProtocolError with "Option must match: deferred". Agreed, unchanged.
3. Test fixture and the unsuffixed lookup. Checked: test_310 and test_311 assert the plain lookup on the qube and on its template, but with the template also active; test_313 sets a distinct active template and asserts only the deferred value and the refusal. So the plain lookup with a distinct active template has no assertion. Rejected for this PR (C3.8 d): the commit doesn't change how a plain argument is handled (the `else` branch is untouched, and `active = False` stays inside the `+` branch), adding the assertion changes the live-tested tree, and the gap exists on main without this PR.
4. Fix first, test second. Agreed; done.
5. Simplify the commit explanation. Rejected for the commit: the fix commit message was written by the code author and passed style-check with 0 warnings; rewording it buys nothing. The body is written separately.
6. Contributor median as a reference only. Agreed; the choice of text 2 now rests on the kind.

## Decision
Code A (tree f2dd29ee split into fix and tests). Text 2: security grounds first, then cause and fix, testing in the folds. [sec:low].

# Round 1 (plan) responses: RESUBMIT-V3-ISSUES-qi-9-qubes-issues-11374
Critic: GPT 6.3 Astra. Author: Claude Opus 5.5.

## Blocking
1. Fold copies lab names. Accepted: the fold quotes two result lines (the plain lookup and +bogus) with role names test-mgmt, test-a and test-feat, says that names were replaced, and links the log; the other cases stay on the proof page.
2. Disclosure and model list. Accepted: one sentence last; the per-step model table is written into the proof page by the pipeline from the queue item's models field, and the body's proof link is pointed at that commit.

## Non-blocking
3. Release field. Accepted: "R4.4 development: qubes-core-dom0 4.4.1 built from qubes-core-admin main (d6f47cb4), tested on an R4.3.2 dom0. R4.3 isn't affected." The introducing commit moves to the cause line.
4. Lead with the symptom. Accepted: "A qube that asks for a feature value gets it even when it adds an unknown option." The methods come next; the shared helper also serves CheckWithTemplateAndAdminVM, but only CheckWithTemplate was run, and the body says so.
5. Policy sentence. Accepted: deleted. The proposed limitation about deny rules is not added: the body makes no claim about deny rules, so the sentence would raise a question the issue doesn't answer. Follow-up for the orchestrator (not this lane's text): the open PR QubesOS/qubes-core-admin#1017 still asserts a deny-rule bypass that was never run.
6. Steps: starting state, where each runs, comparison lookup, cleanup. Accepted.
7. Expected. Accepted: "The call rejects the unknown option." Actual: "returns the same value as the plain lookup".
8. affects-4.3 attribution. Accepted: dropped from the notes; labels are left to maintainers.
9. Option B wording. Accepted.

## Choice
A, with the changes above.

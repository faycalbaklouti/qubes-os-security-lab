# RESPONSES round 1 (plan), RESUBMIT-V3-ISSUES-other-6-mirage-qubes-85

Critic: openai/gpt-6.3-astra.

## BLOCKING
1. Evidence status misstated ("item 1 live, 2-4 from reading the code"). Accepted. The live record (MV2 proof) also shows an 80 KB line without a newline being buffered (item 3), so the body says: items 1 and 3 were seen live (the receiver waited for the rest of a 100,000-byte qrexec or 20 MiB GUI message; an 80 KB line without a newline was buffered), items 2 and 4 come from reading the code. The earlier shim-harness results are not cited: they ran outside Mirage and are superseded by the live record.
2. A proof link alone without the observed trace. Accepted: one plain fold with the decisive lines of the live runs (the oversize and long-line cases, from raw/out/base and the results row), no bold testing spoiler.
3. Proof page lacks model disclosure. Rejected, with the reason: the lane brief says the pipeline writes a "Models used for each step" table from the queue item's `models` field into the proof page before the pre-judge and points the body's proof links at that commit; the lane must not write a model list on the proof page itself. The item's `models` field will carry every step (finding, verification, review, text, kind judgement), with `unknown` where RESUBMIT-ATTRIB says so. The body ends with the one true sentence "Written with AI assistance: AI models found the bug, ran the tests on bare-metal Qubes OS 4.3.2 and wrote this text, with nothing checked by hand."

## NON-BLOCKING
1. #70/#38 rationale. Accepted: PLAN corrected (#80 supports asking a direct design question; numbering is an editorial choice).
2. Lead with the remaining decision; say #84 is open and only proposes the fixes. Accepted.
3. Title shorter ("Which checks do you want for malformed messages? [feat:low]"). Rejected for this edit: the parenthesis tells maintainers which checks, nobody has answered, and a title change on an open question adds churn for little gain. The line-length question is covered in the body.
4. Terminology: QubesDB talks to dom0, the GUI peer is dom0 or the GUI domain, a qrexec data peer can be another qube. Accepted.
5. "The receiver waited for the rest of the message"; no implied 2 GiB allocation or system hang. Accepted.
6. Same order, explicit choices, cite #45 without implying a decision. Accepted.
7. Keep why message-size and line-length limits need separate answers (a 60,000-byte line is valid). Accepted, using the live record: #84's live test reads a 60,000-byte line split across chunks, so a cap on one chunk would reject valid lines. The old harness result is not cited.

## Decision
Option B as amended. Recorded in PLAN.md.

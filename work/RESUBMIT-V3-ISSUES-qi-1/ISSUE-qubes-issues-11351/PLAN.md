# Plan: answer to the pre-judge hold on the edit of QubesOS/qubes-issues#11351

Author: anthropic/claude-opus-5-5 (writer gate: Fable unavailable at lane start). Item RESUBMIT-V3-ISSUES-qi-1-qubes-issues-11351. Its council already ran two prose rounds on the body alone: round 1 blocking, round 2 clean.

## Problem
The pre-judge held the edit. The council record has no PLAN.md and no round that covered the new title. The body links the proof page of the fix PR's revision (proofs/QubesOS__qubes-gui-daemon__193-revision), whose model list describes the PR text, not this issue text. The judge found the body itself accurate.

## Options
A. A new, small proof page for the issue, proofs/QubesOS__qubes-issues__11351-v3: each claim of the body with the lines that show it and links to the full record at its existing permalinks, then the model for each step of this issue text. The body's last link ("The proof page ...") becomes PROOF_URL. The embedded screenshot, the kit link and the link to the earlier run stay as they are, because they point at fixed files.
B. Republish the PR's proof folder with an extra section and link the new commit.
C. Keep the proof link and put the model list into the issue body.

## Trade-offs
- A: touches no folder another lane publishes. Every claim in the body stays visible on the linked page: 5 of 5, 90 of 105 with xfwm4 and with i3, 0 with the fix, the installed 4.3.18-1 and 4.3.20-1, and the workaround's 0 of 5. The screenshots and logs are one link further.
- B: the publisher replaces the whole folder, and two other lanes have pending proof folders for #193 (RESUBMIT-CODE-gui-daemon with the same name, REV-193-MARMAREK-A2). One would overwrite the other.
- C: against the user's 15 Dec rule "One sentence + proof page".

## Maintainers' preference (evidence)
- marmarek (15 Dec): texts are for the package maintainer, and test detail stays behind a link. Option A changes one link and leaves the accepted body as it is.
- ben (12 Dec): with our PR open, the issue stays short and points to QubesOS/qubes-gui-daemon#193. marmarek's open review question on #193 is about the PR's code. This edit doesn't answer it.

## Title
"A qube can cover the title bar and coloured frame of its own window [sec:high]". It states the symptom, has no component prefix, and keeps [sec:high]: maintainers labelled the issue security and P: major.

## Rounds
council.py allows three rounds per item, and rounds 1 and 2 are used. So round 3 is one cut-only prose round with reader test on body.md and title.txt, with this plan passed as context. A separate plan round would need a fourth round, which only the orchestrator can grant (GRANT-ROUND-4). The item's notes say so.

## Choice
A, then round 3 as above.

## Decision (16 Dec 2026, claude-opus-5-5)
A. The proof link becomes PROOF_URL to proofs/QubesOS__qubes-issues__11351-v3. The disclosure becomes one sentence, as the plan critics asked on the sibling items #11319 and #11350. "the installed 4.3.18-1 and 4.3.20-1" now reads "the installed 4.3.18-1 and the official 4.3.20-1 binary", because trace 42 ran the 4.3.20-1 RPM's binary from a test path.

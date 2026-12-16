# PLAN: the owed reply on QubesOS/qubes-issues#11050 (item T11050-UNLOCK-reply, rewrite T11050-UNLOCK-CLAUDE)

## Problem
marmarek corrected our 13 Dec comment: the report is about unlocking, not about failing to disable the lock. We owe
him one reply. The draft from 15 Dec can't be posted, because nobody can show which model wrote it.

## Options
A. Admit the misread only.
B. Admit the misread, then give the unlock test result in a few sentences (four reported scenarios with xss-lock
   running and stopped, one passphrase each time, no switch between lock screens, not reproduced in a virtual
   machine without a lid switch or real GPU) and link the proof page.
C. B plus the mechanism (xss-lock asking for a second lock a few seconds after each lock) and the #3898 runs.

## Trade-offs
A is shortest but leaves the "needs diagnosis" issue without the negative result. C adds a mechanism whose trace
isn't on the proof page any more, so the reply could not show it, and #3898 is a side issue. B answers his point
and the open question in one short paragraph.

## Maintainers' preference (evidence)
Replies lead with the answer and stay short (qubes-description-quality D5.1; marmarek's own reply here is one
sentence: https://github.com/QubesOS/qubes-issues/issues/11050#issuecomment-7675396420). On 15 Dec all three critics
of the plan round chose B (COUNCIL/T11050-UNLOCK-reply/round-1/SUMMARY.md and RESPONSES.md).

## Choice
B, as decided on 15 Dec. Changes from that plan: the reply makes no screenshot claim (the proof page now holds logs
and frame labels only), and the frame claim covers passphrase entries and resumes, since the quick runs had no
frames. The decision itself is the one the 15 Dec plan round judged, so no new plan round; the text goes through one
cut-only round with a reader test (brief, step 4). The text is written by prose_writer.py (writer card only), and
the disclosure line is added from the model records.

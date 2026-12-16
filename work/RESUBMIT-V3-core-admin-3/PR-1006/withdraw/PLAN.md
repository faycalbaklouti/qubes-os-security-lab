# Plan: withdraw comment for QubesOS/qubes-core-admin#1006

Problem: the orchestrator decided (16 Dec 10:43Z) to withdraw #1006 after review round 3 blocked on a new case. Ben Grande is reviewing it and asked for two commits and human-written text on 10 Dec.

Options for the comment:
A. A few plain sentences to Ben: why we close (each review found a new case, so it needs a design discussion, not a moving target), one link to the page with the cases. Chosen.
B. A full list of the cases in the comment: repeats the page and makes a long AI text, the thing Ben said was hard to read.
C. Close silently: leaves his review request without an answer.

Maintainers' preference: short comments (repository guide, PR descriptions median 37 words); Ben asked for text that is easy to read (#1006 comment of 10 Dec); closed-without-merge PRs in this repository carry one or two sentences of reason (guide section 6).

Process: prose_writer.py --kind reply from FACTS-comment.md, one council.py --kind reply cut round, style-check --kind comment, then the disclosure sentence from our records.

16 Dec 11:5xZ: the hold on round 1 changed only facts, not the plan: the split is already on the PR (6873d571, 8b194aea), so the comment no longer says it is pending.

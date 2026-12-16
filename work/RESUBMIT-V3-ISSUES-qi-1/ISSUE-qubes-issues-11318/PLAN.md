# Plan: answer to the pre-judge hold on the edit of QubesOS/qubes-issues#11318

Author: anthropic/claude-opus-5-5 (writer gate: Fable unavailable at lane start). Item RESUBMIT-V3-ISSUES-qi-1-qubes-issues-11318. Its council ran two cut-only prose rounds on body.md alone, both clean. Round 2 judged the [sec:mid] and "named disposables" change.

## Problem
The pre-judge held the edit again. The record has no PLAN.md, and no round judged the new title. The body and the tag already follow the orchestrator's decision (PRIORITY-11318/VERDICT.md: [sec:mid]; "named disposables" in the title and lead, because only a named disposable was shown).

## Options
A. Keep the body and the title as they are, write this plan, and run round 3 as one cut-only prose round with reader test on body.md and title.txt, with this plan as context. Take the cut text and restore only required facts.
B. Rewrite the body with prose_writer.py from FACTS.md and run new rounds on it.
C. Run round 3 as a plan round only, and ask the orchestrator for round 4 on title and body.

## Trade-offs
- A: answers both open points with the one round council.py still allows. The accepted body changes only where the cut finds something. A separate plan critique doesn't run, so the item notes ask the orchestrator to waive it, as it did for #11351 on 16 Dec 05:53Z.
- B: throws away two clean rounds for a hold that found nothing wrong in the body. It also needs more rounds than the cap allows.
- C: the plan critique runs, but the title still waits for a grant only the orchestrator can give. The hold stays open longer.

## Maintainers' preference (evidence)
- ben (12 Dec): with our fix PR open, the issue stays short and points to QubesOS/qubes-core-admin#1000. The body does that.
- marmarek (15 Dec): texts are written for the package maintainer, and test detail stays behind a link. The fold keeps only the three decisive lines. The full logs are on the proof page.
- The issue has no comments, so no sentence is quoted by anyone and every sentence may change.

## Title
"Named disposables lose the firewall rules of their disposable template after qubesd restarts [sec:mid]". It states the symptom and has no component prefix. The tag and "named disposables" come from the priority judge's verdict. QubesOS/qubes-core-admin#1000 must carry the same tag, which is that PR's rework lane's job, not this item's.

## Rounds
council.py allows three rounds per item without a grant, and rounds 1 and 2 are used. So round 3 is the prose round on body.md and title.txt (option A).

## Choice
A.

## Decision (16 Dec 2026, claude-opus-5-5)
A. Round 3 (prose, body.md and title.txt, PLAN.md as context) came back clean. The cut title is taken; two required facts are restored in the body, as in round 2 (COUNCIL round-3/RESPONSES.md).

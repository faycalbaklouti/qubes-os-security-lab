# PLAN: QubesOS/qubes-core-admin#1018 (body to the 15 Dec standards)

Author of this plan: Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-6). Code author: Claude Opus 5.5 (12 Dec, OpenCode session recorded in attribution.json); kept by Claude Fable 5.2 on 14 Dec (lane RESUBMIT-CODE-core-admin-w2b).

## Problem
The release4.3 cherry-pick a1bc31ab of our "Adjust for pylint 4.2" (#1008) dropped nine lines of the get_power_state() docstring: the table header and five rows. Sphinx reports a malformed table and the API page shows the rest as running text; main isn't affected. The PR (head ac008e38, base release4.3, +9, one commit, docs only) puts the nine lines back byte for byte (git diff 16d5a733 ac008e38 -- qubes/vm/qubesvm.py is empty).

## Code options
A. Keep the commit as it is: no test can exist for a docstring table in this repository's unit suite, so there is nothing to split; the tree 26666fb7 still merges cleanly into release4.3 d092db8b, which is still broken. Only the body changes (pr-keep).
B. Copy main's table instead. main's text has later wording and no 'Dying' row; not what was lost.
C. Re-commit to reword the message. Replaces a CI-tested commit for nothing.
Preferred: A. Evidence: Marek merges commits as written (guide section 5), and a docs-only commit with no test needs no split under the 15 Dec rule.

## Text options
1. Visible: one or two sentences (what is broken on the 4.3 API page, that this restores the lines the cherry-pick of #1008 removed, that main isn't affected). Testing fold: Sphinx build of release4.3 without and with the commit (14 Dec three-arm run, Sphinx 9.2.0), decisive lines only; the Read the Docs check is red for an unrelated missing page on release4.3.
2. A longer body with the screenshots of 12 Dec. The captures show lab details and add little over the Sphinx messages.
Preferred: 1, with a new proof page (r2) that carries the 14 Dec Sphinx logs, because the 12 Dec page miscounts the states left ("three", the capture shows four).

## Kind
[bug:low] stays: docs only, no run-time change.

## Choice after round 1
Code A (pr-keep), text 1 as revised (round 1 RESPONSES.md).

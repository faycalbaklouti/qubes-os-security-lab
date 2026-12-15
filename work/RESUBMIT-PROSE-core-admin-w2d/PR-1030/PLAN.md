# PLAN: body of QubesOS/qubes-core-admin#1030 (revision RESUBMIT-CODE-core-admin-w2d)

Writer: Claude Opus 5.5 (Fable 5.2 unavailable at lane start). Inputs: FACTS.md and the final commit 8e49acd8
(tree 131973b2), the proof page at tracker commit 2244aefa with its three full-screen wizard screenshots, and
traces.md from the same commit.

## Problem

The fix (five removed lines) and the changed unit assertion are the same as on the PR today, but the integration
tests, the numbers and the proof link change, so the body is written again. A dom0 backup fails on an immutable
file in dom0 home, and every dom0 backup changes the owner of root-owned files there; the chown that does both
is removed.

## Options

A. The commit body as the description, plus verification and the proof link. Close to the repository's habit,
   but it leaves out the archive owner change, the changed existing test and the wizard symptom.
B. A new text from the fact list in the D2.1 order: the symptom in sentence 1 without code names, the two
   messages users see (CLI and wizard), the reporter's use of the flag, the owner side effect; the cause and why
   the chown is no longer needed (2012, #492, qubesd reads as root, restore gives files to the user); the one
   behaviour change beyond the fix (the archive keeps real owners); the changed `test_613` (C4.3 asks the
   description to say so); verification; the 4.3 note. One fold with the before/after screenshot pair (D2.7,
   D1.3), then the trace folds.
C. As B with the screenshots visible above the folds.

Choice: B. Evidence: core-admin guide sections 6 and 8 (plain paragraphs, no images or folds in human PRs, so the
text must stand alone and the pictures go into a fold), D2.3 (a behaviour change beyond the fix is stated once),
qubes-code-quality C4.3 (an existing test that changes because it tested the bug is named in the description).

## What is visible, folded, linked or dropped

- Visible: as in B, plus the proof link. The thread's maintainers' requests (ben-grande's test request on the
  issue) are met by `test_102`, but the text describes the tests, not the thread.
- Folded: the wizard pair (stock, rebuilt; one line under each), then the five runs of traces.md unchanged.
- Linked only: the third screenshot (stock again, identical to stock), the environment, the must-keep table,
  the restore-chown-disabled run, the backport diff.
- Dropped: the PR's history (tests changed against the first version), the held tightening item.

## Trailer

`Fixes QubesOS/qubes-issues#8867`. Model line from attribution.json (first version fully attributed: patch,
verification, review and text by Claude Opus 5.5) and the code lane's records (tests reworked and commit message
by Claude Fable 5.2, verification by Claude Fable 5.2, council critics), text by Claude Opus 5.5. Title
unchanged.

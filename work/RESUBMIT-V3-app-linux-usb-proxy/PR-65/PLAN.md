# Plan: QubesOS/qubes-app-linux-usb-proxy#65 after the upstream revert

Author: Claude Opus 5.5 (writer gate). Evidence: DECISION.md, NOTES.md, and the earlier rework's EVIDENCE-65.md (aws:/srv/qubes-lab/runs/completion-20261212/RESUBMIT-CODE-app-linux-usb-proxy-w2/PR-65/EVIDENCE-65.md).

## Problem
#65 fixes a backend lookup in the attached-device listing that the attachment cache change of #58 (fbe494a2) broke on main. marmarek reverted that change on 15 Dec (9d4e53d), which restores the listing code of 4.3.6 and 4.3.8 (AST-identical); the regression is gone from `main` (and `master`, which equals it), and #65 now conflicts and changes code main no longer has.

## Options
A. Close #65 unmerged with one sentence linking the revert. Close our issue #11379 as completed with one sentence linking the revert and one saying the cache change never reached `release4.3` (linked branch history), so no backport is needed. One queue item for both, posted by a judge after a fresh re-read.
B. Close #65 only and leave #11379 to the maintainers.
C. Rebase #65 to a test-only PR (a regression test for the reverted listing).
D. Leave #65 open until a maintainer speaks.

## Trade-offs
- A: two short comments, nothing of ours left open about a regression that is gone from `main`. Reopening is one click if marmarek wants the issue for a future cache version.
- B: #11379 stays assigned to us with "pr submitted" pointing at a closed PR; the issue-tracking guide says an issue "should be assigned to a person who currently works on it".
- C: a new non-security submission nobody asked for (stopped by the user on 14 Dec; marmarek on qubes-devel puts user-reported issues first). openQA already caught the regression.
- D: a conflicting PR in the review queue describing a bug main doesn't have.

## Maintainers' preference (evidence)
- Moot PRs in this repository are closed unmerged: #42 ("already covered in #39") and #23 (repository guide, section 6).
- "Being closed as completed means ... a commit containing the relevant work has been pushed" (https://doc.qubes-os.org/en/latest/introduction/issue-tracking.html). The revert is pushed.
- marmarek already told the cache author on #58 why he reverted; we post nothing on #58.

## Texts
Each comment is written by prose_writer.py (--kind reply) from a fact sheet, then one cut-only --kind reply council round, then style-check --kind comment. Each ends with the parenthesised disclosure naming the steps and models. The judge re-reads both threads and main right before posting and holds on any new comment, review, label or assignee change, a missing revert, or a re-landed cache change.

## Choice
A (same as the clean round 3 of council RESUBMIT-CODE-usb-proxy-w2-PR65). Round 1 of this council: A, with the release claim narrowed to `release4.3` and backed by the public branch history; each closure is checked on its own before the judge acts on it.

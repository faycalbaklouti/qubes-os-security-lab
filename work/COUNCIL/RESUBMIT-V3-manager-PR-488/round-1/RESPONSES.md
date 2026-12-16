# Responses, RESUBMIT-V3-manager-PR-488 round 1 (plan)

Author: Claude Opus 5.5. Critic: GPT 6.3 Astra, 4 blocking points, 13 non-blocking. Code unchanged (tree d9ac6b06, same
as the PR head written by Claude Fable 5.2); `git diff --shortstat`: 9 files, +141/-13 before and after.

## Blocking

1. Screenshots only on the proof page. Accepted: one visually checked full-screen pair (official package / with the
   commit, Template Manager description) goes into the bold testing spoiler; the rest stays on the proof page.
2. Fold structure. Accepted: bold spoiler first, plain trace folds with the decisive lines below.
3. No unit tests for the three Template Manager paths. Rejected for code, recorded as a limitation. qvm_template_gui.py
   imports `from qui.utils import EOL_DATES, SUFFIXES` (line 49), and CI doesn't install qui (desktop-linux-manager), so
   the module can't be imported in this repository's CI; no existing test imports it. The live run covers the three
   paths (proof 8362b48d). The list-fetch warning is precautionary escaping (its first line is a constant string), and
   the commit message already says so. Only the [markup] cases fail on main; the [no-markup] cases pass there by design
   (logs/ci-488-arm-revert.log: 4 failed, the markup variants).
4. Disclosure and references. Accepted: no issue exists, so no Fixes line; the body ends with the one-sentence
   disclosure.

## Non-blocking

1-4. Security-grounds wording: accepted for FACTS.md (effect first, the two sources separated, the precondition as a
   sentence, the observed before/after in the spoiler, "code execution was not attempted" as a limitation).
5. [sec:mid]: kept. The proof shows that a qube's bytes reach dom0's image decoders (SVG and PDF drawn), beyond the
   crash; the crash alone would be DoS.
6-7. Keep the helper and the appended red line: accepted.
8. Line breaks clause: accepted.
9-10. Split and tests: accepted; the tree identity is recorded (d9ac6b06).
11. #451: checked with git merge-tree. #451 already conflicts with main in four files; this branch adds one conflict,
   test_restore.py (both add it). One line in the body.
12-13. Keep the branch untouched, write from the facts: accepted.

## Decision

Option A. Next: the shape round on tree d9ac6b06, then FACTS.md and the body.

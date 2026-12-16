# Responses, RESUBMIT-V3-manager-PR-486 round 1 (plan)

Author: Claude Opus 5.5. Critic: GPT 6.3 Astra, 1 blocking point, 6 non-blocking. Code and commit message unchanged (tree
41c8d2aa, same as the PR head); `git diff --shortstat`: 4 files, +25/-2 before and after.

## Blocking

1. "the dialog refuses any edit that keeps the dot" is said to overstate the failure. Rejected, with evidence. Qt undoes
   an edit only when the new text is invalid and the text before it was valid (QWidgetLineControl::finishChange, the
   file the critic links). CloneVMDlg sets the suggested name before it installs the validator, so the field starts out
   counted as valid, and every edit that leaves a dot in the name is undone; replacing the whole preselected name works.
   That is exactly "refuses any edit that keeps the dot", and it is why the issue looked intermittent: typing over the
   selection works. The live proof shows Backspace x7 plus typing refused (364fee3d README, before table) and the unit
   test shows one appended character refused on main (logs/ci-486-arm-revert.log). The commit message stays as it is.

## Non-blocking

1. Validator scope: accepted, both fields stay (marmarta's 3f0af4498c17 precedent).
2. Tests and commit order: accepted, as done.
3. Proof reuse: accepted. The tree equals the published tested head; CI jobs on both new commits (422 and 424 passed,
   1 skipped; pylint 10.00/10; screenshot job passed) and the arms (both new tests fail with the fix reverted) are in
   the new proof folder.
4. Visible explanation: accepted in part. The body leads with what the user sees; the Qt detail gets one sentence at
   most, because it answers the question a reviewer will ask ("why only sometimes?").
5. Evidence placement: accepted, the two-tier folds with the screenshot pair in the bold spoiler.
6. References and disclosure: accepted.
7. No reply: accepted.

## Decision

Option A. Next: the shape round on tree 41c8d2aa, then FACTS.md and the body.

# DOCS-README-STATUS-20261217, round 2: responses

Author: Claude Opus 5.5. Critic: GPT 6.3 Astra (cut and reader). Result: clean. No cut is taken, so the patch stays byte for byte the artifact of this round.

## Cuts

1. "He closed it on 13 Dec after patching the `08beta` and `09alpha` branches." -> "He closed it on 13 Dec after patching `08beta` and `09alpha`."
   Rejected, as in round 1: the row sets branches against releases ("No release has the fix yet"), and `08beta` isn't called a branch anywhere else in the row.
2. "No release has the fix yet: the newest tag is `v0.8.1`, from May." -> "The fix is unreleased. The latest tag is May's `v0.8.1`."
   Rejected. It isn't plainer, and "May's `v0.8.1`" puts a possessive on a version identifier (description skill, W12).
3. UPSTREAM-STATUS.md: "the fix is in the 08beta and 09alpha branches since 13 December (commits ... on 08beta, a25784208b on 09alpha)." -> "by 13 December both branches had the fix: 08beta (...) and 09alpha (...)."
   Rejected. The sentence already has a colon after "the Codeberg issue", so the cut gives it two. It also rewrites words another lane wrote and this patch doesn't need to change. The date stays: 13 December is when the maintainer wrote "Patches have been pushed to 08beta and 09alpha" and closed the issue.
4. UPSTREAM-STATUS.md: DELETE "No release carries it yet. "
   Rejected: unchanged text by another lane. The brief allows only confirmed factual fixes on that page, and this sentence is correct.

## Reader

- Answers 1 to 4 restate the change correctly.
- Answer 5: the dates, the package state, the Wyng tags and branch commits were checked upstream (lane NOTES.md). The builder proof covers our superseded #273 only, and the row doesn't claim more. The README's Wyng link already points to Codeberg.
- Answer 6: all four skimmed sentences are unchanged text, out of scope for this patch.
- Answer 7: no testing fold applies to a tracker README edit.

`git diff --shortstat`: 2 files changed, 6 insertions(+), 5 deletions(-), before and after this round.

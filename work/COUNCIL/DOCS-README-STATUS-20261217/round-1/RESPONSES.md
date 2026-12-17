# DOCS-README-STATUS-20261217, round 1: responses

Author: Claude Opus 5.5. Critic: GPT 6.3 Astra (cut and reader). Result: clean.

## Cuts

1. "He closed it on 13 Dec after pushing patches to the `08beta` and `09alpha` branches." -> "He closed it on 13 Dec after patching `08beta` and `09alpha`."
   Accepted with one word restored: "He closed it on 13 Dec after patching the `08beta` and `09alpha` branches." The row contrasts branches with releases ("No release has the fix yet"), and `08beta` isn't named as a branch anywhere else in the row, so "branches" stays.
2. "Both now refuse an unencrypted archive unless `--encrypt=off` is given." -> "Both now require `--encrypt=off` for unencrypted archives."
   Accepted as is. It's shorter, active, and matches the maintainer's own release note ("Require --encrypt=off to access unencrypted archives").
3. UPSTREAM-STATUS.md: "the fix is in the 08beta and 09alpha branches since 13 December (commits 736a4b1654 and b0e1597237 on 08beta, a25784208b on 09alpha)." -> "both branches have had the fix since 13 December (08beta: 736a4b1654 and b0e1597237; 09alpha: a25784208b)."
   Rejected. The cut rewrites the part of the sentence this patch doesn't change (another lane wrote it), and "both branches" then depends on the parenthetical to say which branches. The patch only adds which commit is on which branch.

## Reader

- Answers 1 to 4 restate the change correctly. Nothing to change.
- Answer 5, dates, package state and tags: each was checked against GitHub, updates-status and Codeberg on 17 Dec between 03:35 and 03:55 UTC (lane NOTES.md, sources table).
- Answer 5, README Wyng link: the README's `[is-wyng-backup-311]` already points to https://codeberg.org/tasket/wyng-backup/issues/311 (README line 567). Only the status page had the GitHub link, which answers 404.
- Answer 5, ISO builder proof: the proof in that row tested our own patch (v2), not fepitre's qubes-builderv2#275. The row doesn't claim a test of #275; it says only that #275 was merged and replaced our #273. No change, since a new test claim is beyond this status update.
- Answer 6: the three skimmed sentences are unchanged text in the Wyng row. Out of scope: the brief keeps every line except the fix status untouched.
- Answer 7: there is no testing fold in a tracker README edit. Nothing to change.

`git diff --shortstat` before and after this round: 2 files changed, 6 insertions(+), 5 deletions(-), both times (the accepted cuts change words inside the same line).

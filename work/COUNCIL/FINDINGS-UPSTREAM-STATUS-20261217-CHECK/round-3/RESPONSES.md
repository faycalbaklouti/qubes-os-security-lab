# Responses, round 3 (patch), author Claude Opus 5.5

Round 3 is this item's last, and it found one blocking point. The fix and the accepted README changes below are in the lane's tree and in docs.patch, but no critic has reviewed them yet. The item is held for the orchestrator, who can allow round 4 (GRANT-ROUND-4 in this item's folder on aws2).

## Blocking

- The check counted every issue URL on the submissions page as one of ours, though tools/refresh_submissions.py also writes titles and labels there, so a title naming someone else's issue would let any page link it. Accepted: reproduced, then fixed where the page is parsed. `submitted_issue_numbers(page)` counts only the first cell of the generated item rows (those starting with `| [`), which the generator writes as `| [repo#N](url) |`. It reuses `ISSUE_URL`, and `EXPECTED` is built from it. The new test `test_only_the_item_link_of_a_submissions_row_counts` renders a page with the real generator, with an issue row and a PR row whose title and label name other issues, and expects only the issue row's number. Runs (check-demo-4.log): with the fix, a page that links #1 while a PR title names #1 fails with `unexpected=[1]`. With the mutant that counts every URL of a row, the same case passes, which is the hole, and the new test fails. On the current page the parse finds the same 82 numbers as before, because no title or label names an issue today.

## Non-blocking

- Reading the page at import time. Rejected, as in round 2: `EXPECTED` stays a module constant the tests patch. A missing page still fails the gate through the import error, and the real parse runs in `test_issue_on_submissions_page_needs_no_link` and now directly in the new test.
- Keep the single scan, the eight entries, the asymmetric comparison and the tests. Agreed.
- README: say that a page can link a new issue only once the submissions page lists it. Accepted: "A page can link a newly opened issue once the submissions page lists it."
- README: two failure conditions in one sentence, with an unclear "them". Accepted, with a per-issue wording, because "if no scanned file links to an issue on the manual list" can mean one issue or each issue (the prose reader's question in FINDINGS-UPSTREAM-STATUS-20261217-DELTA round 3): "In every other page and log, a link to an issue on neither list fails the check. It also fails for each issue on the short list that no such page or log links any more." The rule now has its own paragraph, before the CI limitation.
- Keep the snapshot separate from the current rule. Agreed.

## Size

`git diff --shortstat` of the three files: before this round 3 files, 40 insertions, 25 deletions; after it 3 files changed, 64 insertions(+), 25 deletions(-). check_index.py goes from 11/19 to 19/19 for `submitted_issue_numbers()`, and test_index.py from 27/4 to 39/4 for the regression test the blocking point asked for. The README goes from 2/2 to 6/2 because the rule became its own paragraph.

## Round 4

The orchestrator granted round 4 (GRANT-ROUND-4, 23:31 UTC). The script change is unchanged since these answers, and docs.patch is the same file (sha256 0f6b67a1dab75a3f...). check-demo-5.log replays every run above on the tracker's new main, 6f1b22a7a, with the same results.

# Responses, round 1 (patch), author Claude Opus 5.5

## Blocking

- The test repeats the set comparisons from `check()` without exercising it, so restoring the old equality would leave it green. Accepted, fixed in `test_index.py`, which owns the guard's tests. The inventory test is replaced by tests that call `check()` through a small `run_check()` helper, which patches `OTHERS` and `EXPECTED` and captures the output:
  - `test_issue_on_submissions_page_needs_no_link`: an issue only the submissions page lists, with no incoming link (`EXPECTED | {0}`), passes.
  - `test_link_to_unlisted_issue_fails`: a strictly linked issue that is in neither set (#9084 taken out of both) fails with `unexpected=[9084]`.
  - `test_hand_kept_issue_without_link_fails`: a hand-kept entry nothing links (`OTHERS | {0}`) fails with `missing=[0]`.
  - `test_scan_finds_log_only_reference`: the independent assertion that the strict scan finds the log-only #9084.

  Mutation runs (check-demo-2.log): with the old equality restored, `test_issue_on_submissions_page_needs_no_link` fails; with the unexpected side dropped, `test_link_to_unlisted_issue_fails` fails; with the missing side dropped, `test_hand_kept_issue_without_link_fails` fails. Each time the other 12 pass, and the script is restored byte for byte afterwards. The suite now takes about 10 s instead of 1 s, because each of the three tests runs the whole check once; the CI job's limit is 5 minutes.

## Non-blocking

- Keep the design and the exclusion of the generated page. Agreed, no change.
- An `OTHERS` entry survives while only an exempt page links it; clarify the comment as permission, not usage. Accepted: "Issues opened by other people that pages outside proofs, audit notes and advisories may link."
- Keep the 14 Dec file and its README link. Agreed: the dated note now reads "The [14 December snapshot](github-issues-2026-12-14.json) lists the issues the index linked that day and their states."
- README S2/S3, heavy subject. Accepted, in the wording above.
- README W12/T2, the current rule buried in a dated note. Accepted: the rule moved to the paragraph that introduces the check ("Run the no-network issue/link/patch coverage check ..."), and the dated note keeps only the snapshot link.
- README T7, overbroad claim. Accepted: the text now names `QubesOS/qubes-issues`, says that proofs, audit notes and advisories may cite related upstream issues, and that the mirrored `ops/`, `skills/` and `work/` trees aren't scanned.
- No commit messages or commit boundaries. Rejected as not applicable: the tracker takes this as one docs.patch through its gate, which applies and commits it and runs `check_index.py` and `test_index.py` on the result, so there are no commits of ours to split or to describe. Why the fixed inventory rejected new links is shown in check-demo.log: the base script on the patched docs prints `FAIL: linked issues: missing=[], unexpected=[11420]`.

## Size

`git diff --shortstat` of the three files: before this round 3 files, 15 insertions, 16 deletions; after it 3 files changed, 37 insertions(+), 17 deletions(-). The growth is the three tests that run `check()` (test_index.py 4/3 to 26/4), which the blocking point asked for. check_index.py stays at 9 insertions and 11 deletions (only its comment changed), and the README changes from 1/1 to 2/2 lines.

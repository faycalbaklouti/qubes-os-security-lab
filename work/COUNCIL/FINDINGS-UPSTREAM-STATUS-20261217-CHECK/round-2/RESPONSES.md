# Responses, round 2 (patch), author Claude Opus 5.5

GPT 6.3 Astra returned nothing after 11 s (counted as no review). Gemini 4 Neon reviewed the round, and its points are answered here.

## Blocking

1. The leftover two-pass `inventory_numbers()`: its docstring overstated, it let 6 of the 8 `OTHERS` entries survive on proof or advisory links alone, and it scanned the tree twice. Accepted, fixed where the state lives. `inventory_numbers()` and the `include_proofs` switch are gone. `linked_issue_numbers()` always skips `proofs/`, `docs/audits/` and `advisories/`, together with `ops/`, `skills/`, `work/` and the submissions page. `check()` calls it directly, so `missing` is now `OTHERS` minus the strictly linked issues, which is what the hand-kept set is for. `test_scan_finds_log_only_reference` calls `linked_issue_numbers()` without the keyword. The two-pass formula existed only for the old equality, which kept proof-only links to listed issues in the inventory (d62ee0517, a2ff7ac71). On this tree all 8 `OTHERS` entries are still linked from strictly checked pages, so the check passes. Only check_index.py and test_index.py used the removed names (`git grep`; the hits in work/ are old lane notes).
2. The README sentences: the skip claim was false for the whole check, used three code identifiers in one sentence and passive voice, joined two rules, and had unclear pronouns. Accepted. You were right that the local Markdown link scan reads `ops/` and `skills/` and skips only `work/`. The paragraph now reads: "For links to `QubesOS/qubes-issues`, the check accepts the issues the audit opened, which it reads from the generated submissions page, and a short list of issues opened by other people. The check ignores such links in proofs, audit notes and advisories, which may cite any related upstream issue. The issue-link scan also skips the ops, skills and work folders, which mirror the audit's tools and working data. In the other pages and logs, the check fails on a link to any other issue of that tracker, and on an issue of the short list that none of them links any more." So the tracker comes first, the exempt pages and the skipped folders get a sentence each, the skip is limited to the issue-link scan, the folders appear in plain words, the check is the subject, and the stale-entry failure is stated.

## Non-blocking

- Reading `docs/submissions.md` at import time breaks the file's idiom, crashes collection when the page is missing, and keeps the tests from exercising the parse. Rejected, with these reasons. `EXPECTED` was already a module constant, and keeping it one lets the tests patch it; a helper called only by `check()` would be new machinery for one caller (C3.2). A missing generated page still fails the gate, because the import error exits non-zero, so the check stays fail-closed. The real parse is exercised: `test_issue_on_submissions_page_needs_no_link` runs `check()` on the real tree with the parsed `EXPECTED` plus one number, and the strictly checked pages link our issues (#11420 from README.md, #11315 and many others). A parse that returned nothing would make them unexpected and fail the test.
- `test_issue_on_submissions_page_needs_no_link` threw away the captured output. Accepted: it unpacks both values and passes the output as the failure message.

## Choice

Option A stays, as both critics chose.

## Size

`git diff --shortstat` of the three files: before this round 3 files, 37 insertions, 17 deletions; after it 3 files changed, 40 insertions(+), 25 deletions(-). check_index.py goes from 9/11 to 11/19, because removing `inventory_numbers()` and the switch takes out more than the one-line docstring adds. test_index.py goes from 26/4 to 27/4 for the unpacked output, and the README stays at 2/2 lines. Check runs on the revised tree: check-demo-3.log (85 strictly linked issues, 13 tests pass, every mutant caught, the count no longer moves on a simulated refresh).

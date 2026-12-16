# PLAN: rework QubesOS/qubes-app-linux-pdf-converter#67 to the 15 Dec standard

## Problem
`qvm-convert-pdf` fails to archive an original that is not on the archive's filesystem (`/tmp`, another drive): `Path.rename()` raises EXDEV after the trusted PDF is written, the job counts as failed and the original stays in place. The open PR fixes it with one line, but fix and test share one commit and the body is a long agent-style text with full logs inline.

## Code options
A. Keep the code; split into a fix commit and a test commit (test after the fix, since it fails on base). Tree unchanged (e8cf9ca), so the live proof still holds.
B. Rewrite as `try: rename() except OSError as e: if e.errno != EXDEV: raise; copy2 + unlink`. More lines, duplicates `shutil.move`.
C. Keep the single commit. Breaks the 15 Dec rule (tests in their own commit).
Trade-offs: A is one changed line in the owner (`Job._archive()`) with the helper the same class already uses for the trusted output (`client.py:732`); B keeps rename errors other than EXDEV, but needs its own copy and unlink code; C fails the standard.
Maintainers' preference: A. Guide section 2: "Prefer the simple stdlib construct" (marmarek on #35, #47), "No one-call wrappers" (#44). Commits: tests go in their own commit by the user's 15 Dec rule; `686f737` ("tests: set timeout to cancelled qvm-convert-pdf") shows the `tests:` naming. Commit subjects: `client:` parallels the maintainers' `server: do not parse arguments on import`.

## Test placement
Keep `TC_Archive` (16 lines, one test) in `test_client.py`. No existing class covers `Job._archive()`; the file uses one class per behaviour (`TC_OutputHeader`, `TC_OcrLang`). It mocks `os.rename` with EXDEV, which both `Path.rename` and `shutil.move` call, so it goes red if the fix is reverted (checked: errors with `OSError: [Errno 18]` on the reverted arm).

## Text options
1. Short body like marmarek's #66/#63: what breaks (one or two sentences, no code names in sentence 1), cause and fix in one or two sentences, a bold "Testing and verification" fold of three to five sentences with the A1 before/after lines and the unit-test lines, then `Fixes QubesOS/qubes-issues#11393` and the disclosure sentence.
2. Keep the current table of five cases visible. Rejected: the 15 Dec rule moves testing out of visible text, and the table repeats the proof page.
3. Empty body (18% of merged PRs). Rejected: a PR body must carry the issue line, the proof link and the disclosure.
Preference: 1. Guide section 6: merged human bodies median 25 to 46 visible words, no headings, no folds by maintainers (the fold is the user's and marmarek's 15 Dec rule). D2.1 says the visible text may reuse the commit body.

Visible: the symptom with the `/tmp` example, the cause (rename cannot cross filesystems), the change (`shutil.move`, as already used for the trusted output). In the testing fold: built as RPMs from main and from the branch on bare-metal Qubes OS 4.3.2 with a Fedora 44 template; `/tmp`, another mounted filesystem and `--archive` fail before and pass after; normal use in home, `--in-place` and same-name overwrite unchanged; the unit test fails on main and passes here; untested scope: file-manager action, a real USB drive, Debian templates; proof link. Then one plain fold per run with only the decisive lines: before (main), after (this branch, with the home-directory lines of the same run), unit tests. Every number must appear on the proof page.

Title stays: `client: archive originals stored on another filesystem [bug:low]`.

Queue kind: `pr-revision` (the commits change, the tree does not). No reply: nobody asked for the change.

## Decision
Code: option A. Text: option 1 with one plain fold per run. Round 1 (GPT 6.3 Astra) preferred B; rejected with evidence in round-1/RESPONSES.md (the output move in the same function already uses shutil.move, and no differing case loses data).

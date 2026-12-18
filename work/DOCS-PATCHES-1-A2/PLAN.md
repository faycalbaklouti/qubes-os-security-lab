# DOCS-PATCHES-1-A2 plan

## Problem

The 23 notes next to the patch files of the public tracker (`patches/` and `patches/verified/`) were written between 29 November and 12 December 2026 and not updated since. They open with long blockquotes, use bold-label bullets, em dashes and very long table rows (several tables scroll sideways even on desktop), and several states are out of date: issues closed, fixes shipped in Qubes bulletins, pull requests opened, merged or closed since.

## Options

1. Full rewrite of every page from scratch. Best prose, but retyping about 260 KB risks changing facts and the verbatim logs of the evidence pages.
2. Restructured rewrite with mechanical safeguards. New lead and headings per page, current-state sections from docs/submissions.md, dense reference tables turned into sections or two-column tables that fit a phone, verbatim blocks inserted from the base by script (`assemble.py`), and every block, link, code span and number checked against the base (`preserve.py`).
3. Mechanical fixes only (style-check FAILs, footers). Fast, but leaves the walls of text and the tables that scroll.

## Choice

Option 2, as the earlier docs lanes of this tracker did (DOCS-PAGES-A2, DOCS-PROOFS-05-A2). The tracker rules ask for plain English with the point first and no lab identifiers; the maintainers' steer asks for concise, low-noise text.

Per page: a lead that says what the page records and whether its patch is current; a "where it stands now" section with the upstream state from docs/submissions.md (18 December 2026), the retractions and the bulletins in the root README; findings and test results as sections or narrow tables; verbatim logs folded in `<details>` whose summary says what the run shows; lab paths replaced by the published copies (`audit/phase1`, `audit/phase2`) or dropped; model names of reviews only inside folds (the checker allows them only there and in the model line); the footer `Models used: ...` plus `Written with AI assistance.`, as on the sibling pages.

Stale or wrong facts are corrected only from a source in the tracker or the submissions ledger, and each is listed in SUMMARY.md.

## Checks

`preserve.py` (blocks, links, code spans, numbers, anchors), style-check `--kind issue` on every page, `render_md.py --check`, `measure.py` at 390 and 1280 px, and a look at the screenshots.

## Council

Prose rounds on the combined `docs.patch`, at most three, with before and after screenshots of the largest pages as context.

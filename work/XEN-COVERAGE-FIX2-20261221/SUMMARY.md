# SUMMARY: XEN-COVERAGE-FIX2-20261221

skills loaded: programming (with its Python and testing references), qubes-code-quality, qubes-description-quality,
clear-human-communication, 2026-12-21T09:55Z. There was no context compaction in this lane, so they were not reloaded.

All 9 points of `coverage-fix2/REVIEW.md` are fixed in the sandbox copy of `xenwave_coverage.py`: the 2 blocking
points R1 and R2, and the 7 non-blocking ones N1 to N7. Every first-round fix is kept. CHANGES.md has one paragraph
per point. The tests are in `tests/test_coverage.py`: 58 hermetic tests, all passing (the first round's 33, of which 32
are unchanged and 1 was rewritten for N1, plus 25 new). On ORIG/, 23 of them fail, each for the point it names. Every
new rule has a test that fails on ORIG/, or one that goes red when the rule is broken (7 mutations, all red). The real
run against aws exited 2 with 3 problems, all from the sandbox's stale copies of the queue and lab briefs. On the same
data, the fixed collector shows 2 reproduced variants that ORIG/ hides (V-002-01, V-009-02), and 164 one-go ledgers
where ORIG/ counts 89. TESTS.md compares every count with the reviewer's 7 manual spot checks and explains each
difference.

Two findings go beyond the review. First, since XV-044 the verifier briefs put `ledger written in one go` in the
SPOTCHECK.tsv reason, not in REDO.tsv, so the page undercounted one-go ledgers by 75 chunks (fixed under N7). Second,
XV-001C finished after the review and found the same two defects as the lab-briefed V-001B-03 and V-001B-04. Once
XL-001 and XL-002 finish, the page will list both ids for each defect (N1 limit, left to the orchestrator).

## Records (R/XEN-COVERAGE-FIX2-20261221/ on aws)

- CHANGES.md, TESTS.md, PATCH.diff, SUMMARY.md, and STATUS, written last;
- `xenwave_coverage.py` and `tests/test_coverage.py`: the final files. PATCH.diff applied to ORIG/ and the first
  round's test file reproduces both byte for byte;
- `real-run2/`: coverage.json, coverage.md, stdout and stderr of the real run, and in `orig-same-data/` ORIG/'s output
  on the same lane data.

The sandbox holds the same final files. There, the records of this round replaced CHANGES.md, TESTS.md, SUMMARY.md
and PATCH.diff of the first round, which are still in ORIG/. The test temp dirs and the lane-file snapshot were removed.

## Model of each step (from this lane's transcript)

| step | model |
|---|---|
| reading the review, the code and the live lane files; checking XV-001B's and XV-PILOT-C's prompts | Claude Opus 5.5 |
| the fixes (all code in xenwave_coverage.py) | Claude Opus 5.5 |
| the tests (tests/test_coverage.py) | Claude Opus 5.5 |
| test runs, mutation checks, real run, snapshot replay, comparison with the spot checks | Claude Opus 5.5 |
| CHANGES.md, TESTS.md, SUMMARY.md | Claude Opus 5.5 |

All 65 assistant turns of this lane up to writing this file ran on `anthropic/claude-opus-5-5`. No refusal fallback answered any
part. The review this round answers was by Gemini 4 Neon. No model of another family has reviewed the code of this round
yet, and the standing rule requires that before the collector's counts are published.

## Checks and notes

- Duplicate check: nothing here is a submission (an internal tool, no PR, issue, comment or mail), so no judge item
  was queued.
- Style check: `style-check --kind comment` ran on CHANGES.md, TESTS.md and SUMMARY.md. These are internal lane
  records, not posts, and its kinds are all for posts to Qubes projects. Its FAILs are posting rules these records
  must break: the disclosure trailer, model names (the brief asks for the model of each step), lane IDs, host names,
  internal paths and the word "orchestrator". The WARNs left, with their answers:
  - headings (all three files): the records are documents with sections, not comments;
  - identifier density (CHANGES.md lines 13 to 23, TESTS.md lines 14, 208 and 224): these sentences name the exact
    words, functions and files the collector matches or writes. A reader of the record needs those names;
  - the long sentences, parentheticals, possessives and semicolons it flagged have been rewritten.
- Size: the collector is 502 non-blank, non-comment lines (401 before), over the programming skill's 250. It is
  carried, not split, because splitting is a refactor beyond the review points (follow-up in CHANGES.md).

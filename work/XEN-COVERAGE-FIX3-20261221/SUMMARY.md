# SUMMARY: XEN-COVERAGE-FIX3-20261221

skills loaded: programming (with its Python and testing references), qubes-code-quality, qubes-description-quality,
clear-human-communication, 2026-12-21T11:03Z. There was no context compaction in this lane, so they were not reloaded.

The sandbox copy of xenwave_coverage.py now fixes every point of the sandbox's REVIEW.md. B1, the blocking point, also
finishes the second round's N1. The 6 non-blocking points, N1 to N6, are fixed as the review proposes, and the brief's
cross-family rule is now strict. Every earlier fix stays. CHANGES.md has one paragraph per point.

75 hermetic tests pass: the second round's 58, unchanged, and 17 new cases. On ORIG/, 14 of the new cases fail, each
for the point it names, while the second round's 58 pass. The other 3 new cases are keepers that pass on both. Each new
rule has a test that goes red when the rule is broken (7 mutations).

The real run against aws exited 2 with the same 4 problems as the run of the review, all from the stale input copies
in the sandbox. On the same lane data, the only lead row that differs from ORIG/ is V-001B-03, which leaves the page
as B1 asks. So needs-lab goes from 108 to 107 and blocked from 5 to 4. With the 09:22Z input copies, the same data
gives exit 0 and no problem. TESTS.md compares every count with the 7 manual spot checks of the reviewer and explains
each difference.

Four findings go beyond the review:

- The N1 premise of the review is only partly right. XV-SW01 and XV-SW02 have queue lines with `after=`, which list
  verifier lanes, and ORIG/ already counts both once its queue copy has those lines. The live miss came from the stale
  queue copy. I still made the proposed change, for queue lines without `after=`.
- XV-PILOT-C doesn't cover XFC-0001 to XFC-0003, as the brief says. Its prompt and its files on aws name only
  XF44-0096, XF44-0140 and XF44-0085.
- XF44-0117-R2 finished after the review with 8 leads, and no queue line covers it yet.
- Second passes never get model counts, because xenwave_prompts.py skips them when it records counts. Their verdicts
  stay family unknown.

## Records (R/XEN-COVERAGE-FIX3-20261221/ on aws)

- CHANGES.md, TESTS.md, PATCH.diff, SUMMARY.md, and STATUS, written last;
- `xenwave_coverage.py` and `tests/test_coverage.py`: the final files. PATCH.diff applied to ORIG/ and the second
  round's test file reproduces both byte for byte;
- `real-run3/`: coverage.json, coverage.md, stdout, stderr and the exit status of the real run. Its subfolder
  `orig-same-data/` has the output of ORIG/ on the same lane data, and `newest-inputs/` the output of the fixed
  collector with the 09:22Z input copies.

The sandbox holds the same final files and real-run3/. There, the records of this round replaced CHANGES.md,
TESTS.md, SUMMARY.md and PATCH.diff of the second round, which are still in ORIG/. The lane-file snapshot, the replay
copies, the mutants and the test temp dirs were removed.

## Model of each step (from this lane's transcript)

| step | model |
|---|---|
| reading the review, the code, the live lane files and the prompts of XV-001B and XV-PILOT-C | Claude Opus 5.5 |
| the fixes (all code in xenwave_coverage.py) | Claude Opus 5.5 |
| the tests (tests/test_coverage.py) | Claude Opus 5.5 |
| test runs, mutation checks, the real run, the snapshot replays, the comparison with the spot checks | Claude Opus 5.5 |
| CHANGES.md, TESTS.md, SUMMARY.md | Claude Opus 5.5 |

All 41 assistant turns of this lane up to writing this file ran on `claude-opus-5-5` (provider anthropic), by
the lane's out.jsonl. No refusal fallback answered any part. The review this round answers was by Gemini 4 Neon. No
model of another family has reviewed the code of this round yet, and the standing rule requires that before the
collector's counts are published.

## Checks and notes

- Duplicate check: nothing here is a submission. This is an internal tool, with no PR, issue, comment or mail, so no
  judge item was queued.
- Style check: `style-check --kind comment` ran on CHANGES.md, TESTS.md and SUMMARY.md. These are internal lane
  records, not posts, and the tool's kinds are all for posts to Qubes projects. Its FAILs are posting rules these
  records must break. They cover the disclosure trailer, model names, the lane ID, host names, internal paths and
  process words such as "orchestrator". The brief asks for the model names. The WARNs left, with their answers:
  - headings (all three files): the records are documents with sections, not comments;
  - identifier density in CHANGES.md, the N4 paragraph: the sentence names the exact words the one-go rule skips, and
    a reader of the record needs them;
  - the double parentheticals, the semicolon, the possessive chains and the dense sentences it flagged first have
    been rewritten.
- Size: the collector is 532 non-blank, non-comment lines (502 before), over the 250 of the programming skill. It is
  carried, not split, because splitting is a refactor beyond the review points (follow-up in CHANGES.md). The strict
  Python rules of that skill (annotations, match/case) don't fit this existing untyped script, so the change follows
  the style of the file.
- Hooks: the write hook flagged docstrings in the copies of xenwave_coverage.py and xenwave_prompts.py that the tests
  place under tmp_path. Those docstrings already existed. The docstrings this round changed describe rules the page's
  counts depend on.

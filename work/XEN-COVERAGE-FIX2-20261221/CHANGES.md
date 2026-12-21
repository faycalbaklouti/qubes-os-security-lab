# CHANGES: xenwave_coverage.py, second review round (XEN-COVERAGE-FIX2-20261221)

These changes answer the re-review of the first fix round in `coverage-fix2/REVIEW.md`, written by Gemini 4 Neon. It
lists 2 blocking points, R1 and R2, and 7 non-blocking ones, N1 to N7. All 15 fixes of the first round stay. Of the
first round's 33 tests, 32 are unchanged. One asserted the behavior N1 changes and was rewritten (see N1). The code,
the tests and these notes are by Claude Opus 5.5. The diff against ORIG/ is in PATCH.diff, and the test and real-run
evidence in TESTS.md.

## Blocking points

**R1. Verdict, lab and ledger words were not checked.** The collect script now sends the text after `VERDICT <id>:`
and `LAB <id>:`, and each LEDGER.tsv verdict cell, instead of a first token split off on the lab host. One helper,
`first_word()`, reads them the way the briefs write them. It skips leading `*`, `_` and backticks, takes the leading
`[a-z]+(-[a-z]+)*` word, and reads `not reproduced` as `not-reproduced`, so `reproduced.`, `**refuted**` and `clean,`
count as their word. Each word is then checked against its brief's list: `VERIFIER_VERDICTS`, `LAB_RESULTS`, and
`LEDGER_VERDICTS` (the list in ledger_check.py). Any other word is counted in its own `unrecognized verdict` or
`unrecognized lab result` bucket, so the sums still add up, and it is listed in `problems`, which makes the exit status
2. Problems are de-duplicated, so a bad line repeated in a summary and a body is reported once. Today's data has no
such word (every VERDICT line, LAB line and ledger cell of the finished lanes was checked), so no live count changes.

**R2. Spot-check rows were dropped silently.** Spot checks use the same `first_word()`, so `lead(code-note)` reads as
lead and `clean,` as clean. A verifier's own verdict word in the "your verdict" column (code-note, needs-lab,
confirmed-source, duplicate) means it found a lead in a row the finder called clean, so it counts as lead. A row whose
verdict is `none`, `nothing`, `not-reviewed` or `-` has nothing to sample and is skipped, as the review proposed. Any
other row, `refuted` included because its meaning there is unclear, is listed in `problems` instead of being dropped.
The three live placeholder rows (XV-017 twice, XV-046) are still skipped without a problem, and today's totals are
unchanged.

## Non-blocking points

**N1. Lab results of replaced variants vanished.** The review asked for a decision, and I took the first option it
named: a variant of a replaced first pass stays when a finished lab lane has a result for it. A live result is
evidence whatever the verifier's family, and a reproduced defect must not drop off the page. The variant keeps the
first pass's verdict, verifier and cross-family value. A new per-lead field `replaced_by` names the pass that replaced
it, and coverage.md lists these variants in their own table. Variants without a finished lab result still leave with
the rest of the first pass, as before. In the live data, V-002-01 and V-009-02 are back among the findings with the
results of XL-003 and XL-004, and the two "not shown" problems are gone. This reverses what the first round's test_lab_result_of_a_replaced_variant_is_reported
asserted, so that test became the N1 test. Its other rule, that a finished lab result no row shows is reported, has a
new keeper test. One limit remains. A second pass doesn't reuse the first pass's variant ids, so it can list the same
defect again under its own id. This will happen once XL-001 and XL-002 finish. V-001B-03 will then return next to
V-001C-03, which XV-001C found at the same place, `domctl.c:421`. V-001B-04 will return next to V-001C-01, one line
away in `event_2l.c`. A sentence under the table in coverage.md says so. Whether a lab result should move to the second pass's id is
left to the orchestrator.

**N2. A plain file named like a lane crashed the run.** The collect script lists only directories (the new `lanes()`
helper), so a file such as `R/XV-notes.txt` is skipped.

**N3. A non-finder lane in `after=` crashed the run.** `chunk_of()` returns None for a lane that isn't a finder lane,
and the queue reader keeps only finder lanes in each verifier's list. A dependency such as `PREP-01` no longer crashes
the run or turns the group's tree and class into `?`.

**N4. A second LEAD header for a variant overwrote the first.** VARIANTS.md headers now come as a list. The first
header for an id is shown, and a second one with another location or summary is listed in `problems`. Identical
repeats are accepted.

**N5. Lab lanes were ordered as strings.** Lab lanes sort by number and then suffix (`lab_order()`), so XL-1000 is
newer than XL-999 and XL-001B newer than XL-001. This holds for the lane shown while labs run and for the result
picked once they finish.

**N6. One `replaced_by` hop, and no loop guard.** A verifier's queue line is now looked up through all its later
passes (`queue_line()`), so a three-pass chain resolves. `later_passes()` stops where xenwave-secondpass.json loops
back. `earlier_passes()` builds on it instead of recursing. A loop is listed once in `problems`, because it would
otherwise drop both passes' verdicts without a word.

**N7. Minor hardening and compatibility.**
- The temporary file is named after the process id and removed if the write fails, so two runs into the same OUT_DIR
  don't collide.
- A report that isn't a JSON object with finder, verifier and lab lanes now stops with a message (exit 1, nothing
  written) instead of a traceback.
- One-go ledgers: the review proposed copying the narrowed REDO.tsv rule of the followups fix (no failure word, no
  function name). I didn't copy it, because for the page "written in one go" is a fact about the ledger. A redo row
  can say both that the ledger was written in one go and that a row is wrong. The collector now looks for the exact
  words the verifier briefs prescribe, `ledger written in one go`. A row that mentions "one go" in another sense, such
  as "not written in one go", is not counted, and all 92 live one-go REDO.tsv rows still match. Reading the briefs
  showed what was really missing. Since XV-044, and in every second pass, the brief tells verifiers to write those
  words in the SPOTCHECK.tsv reason, and to add a REDO row only when a sampled row is wrong. The collector now reads
  both files. On the same data, 75 more chunks count as written in one go (89 becomes 164), and an independent recount
  from the raw files agrees. The collector no longer uses `xwp.ONE_GO_RE`.
- Output compatibility: the top-level keys and all earlier summary and per-lead keys are unchanged. New are
  `summary['variants_of_replaced_passes']` and the per-lead `replaced_by`. `cross_family` is still True, False,
  'unknown' or None, so a consumer must still test for `true` exactly, as the review noted.
- A lab-reproduced finder lead that a second pass calls duplicate stays among the findings with both words visible,
  as the review found. No change.

## Follow-ups (not changed here)

- The one-go rule should live in one place. The followups fix sets `ONE_GO_RE` to `\bone go\b`. That also matches the
  nine rows of XV-R03 that say "not in one go by the brief's test". Followups would then record XF43-0010-R,
  XF44-0217-R and XF44-0249-R as written in one go. If xenwave_prompts.py used the briefs' exact words, the collector could import
  the rule again.
- When XL-001 and XL-002 finish, the page will list V-001B-03 and V-001B-04 next to V-001C-03 and V-001C-01 (see N1).
- The collector is 502 non-blank, non-comment lines (401 before this round), well over the 250 the programming skill
  allows. Moving the collect script and the Markdown rendering into their own modules is a separate change.
- Before publishing, refresh the sandbox's xenwave.queue, briefs/ and xenwave-secondpass.json. The real run's 3
  problems and its 19 verifiers without model counts come from the 08:10Z to 08:23Z copies (TESTS.md, section 5).

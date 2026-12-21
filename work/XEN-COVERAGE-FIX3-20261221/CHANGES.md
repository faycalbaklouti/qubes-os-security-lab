# CHANGES: xenwave_coverage.py, third review round (XEN-COVERAGE-FIX3-20261221)

These changes answer REVIEW.md in the sandbox, the Gemini 4 Neon re-review of the second round. It lists 1 blocking
point, B1, which is also the part of the second round's N1 that was left open, and 6 non-blocking points, N1 to N6.
All fixes of the first two rounds stay, and the second round's 58 tests pass unchanged. The code, the tests and these
notes are by Claude Opus 5.5. The diff against ORIG/ and the second round's tests is in PATCH.diff, and the evidence is
in TESTS.md.

## Blocking point

**B1. A blocked lab lane brought back replaced variants and hid newer lab lanes.** A blocked lab lane tested nothing,
so the collector no longer treats its entry as a result. `lab_tested()` now needs a result other than blocked before a
replaced pass's variant stays. A variant that leaves with its pass takes its blocked lab entries along, so the check
for lab results that no row shows doesn't report them. A lab result for a lead that no row has is still reported (the
V-002-07 test). `lab()` still picks the newest result other than blocked. Without one, the lead is now blocked when its
newest lab lane ended blocked, and pending while that lane runs, instead of taking an older lane's blocked. In the live
data, V-001B-03 leaves the page: one lead fewer, needs-lab 108 to 107, blocked 5 to 4, and `domctl.c:421` is listed
once, as V-001C-03. X44-0005-01, -03 and -04 still show XL-002 blocked, because XL-050 to XL-052 have no brief in the
sandbox and no lane dir on aws yet. With their briefs, the three leads show pending while those lanes run (tested).

**The second round's N1, finished.** B1 was the part of N1 left open. The rule now reads: a replaced pass's variant
stays when a finished lab lane tested it and no later pass lists it again under the same id (see N5). The live
variants kept are V-002-01 and V-009-02, both reproduced. One limit stays, and the sentence under that table in
coverage.md says so: a second pass that names the same defect with its own id lists it once more.

## Non-blocking points

**N1. Variant sweep lanes.** The live failure came from the sandbox's stale queue copy, not from the line format. The
live queue lines for XV-SW01 and XV-SW02 do have `after=`, but it lists verifier lanes. The queue reader already turns
that into an empty list of finder lanes, and ORIG/ counts both sweeps once its queue copy has those lines (TESTS.md,
section 5). I still took the proposed change, because it is small. An XV-* queue line without `after=` now covers no
finder lanes instead of being skipped, so a sweep queued that way counts its own variants. A verdict on a finder lead
in such a lane is still reported. Sweep variants get tree and class `?`, because their searches span both trees.

**N2. Lab lanes named without a number.** `lab_order()` sorts names such as XL-PILOT after the numbered lanes instead
of crashing.

**N3. Word boundaries.** `first_word()` reads not-reproduced however many spaces separate the two words, and takes a
word only where it ends. So `reproduced2` or `clean_foo` counts as unrecognized and is reported, instead of counting
as reproduced or clean. No live text reads differently.

**N4. One-go words.** The one-go rule skips the briefs' words after `not`, `not a` or `no`. The collect script keeps
every REDO.tsv column after the second, joined with tabs, as it already did for SPOTCHECK.tsv. No live row reads
differently, and no live REDO.tsv row has four columns.

**N5. A reused variant id, and a second pass with a longer suffix.** A replaced pass's variant now also leaves when a
later finished pass has a verdict for the same id. The later pass's row then carries the lab result, because its lab
lookup includes the labs of the passes it replaced. `queue_line()` also tries the queue lines of the passes a lane
replaced, so a second pass named like XV-002-S2 finds the line of XV-002.

**N6. Lab results of leads with another verdict.** The new summary key `lab_other_verdicts` counts the lab results of
leads whose verdict isn't needs-lab. Under the needs-lab table, coverage.md now says: "Leads with another verdict also
have lab results, not counted above: blocked 1, reproduced 2. The findings list every reproduced lead, whatever its
verdict." Live, X44-0078-03 and X44-0322-01 were reproduced and X44-0078-02 was blocked. XV-009B rated all three
code-note. The review's compatibility audit stands. This round adds `lab_other_verdicts` and removes no key.

## The brief's own points

**Cross-family only with known counts.** A verdict was already `unknown` without a model record or with zero turns.
But ORIG/ counted a record without a Gemini count as cross-family. It also stopped with a traceback on a count that
isn't a number, or on a record that isn't an object. The collector now keeps a model record only when `gemini` and
`other` are both whole numbers. Any other record is listed in `problems`, and its lane's verdicts count as family
unknown. A verdict is cross-family only when its lane's record shows turns and none by Gemini.

**Overrides for tests.** The two overrides came in the first round and are unchanged. `XENWAVE_LAB_HOST` defaults to
aws, and `local` runs the collect script with local bash. `XENWAVE_RUNS` sets the runs dir. The command line, the two
output files and their top-level keys are unchanged too.

**The verifiers outside the queue.** The prompt of XV-001B names XF44-0001 to XF44-0010, the lanes of the XV-001C
queue line, as the brief says. XV-PILOT-C's prompt names only XF44-0096, XF44-0140 and XF44-0085, and its files on aws name
no XFC lane or C- lead. So the brief's list for XV-PILOT-C, which adds XFC-0001 to XFC-0003, doesn't match the records.
The collector keeps mapping XV-PILOT-C to the queue line of XV-PILOT.

## Follow-ups (not changed here)

- Refresh the sandbox's xenwave.queue, briefs/ and xenwave-secondpass.json before publishing. The real run's 4 problems
  come from the 08:10Z to 08:23Z copies. With the 09:22Z copies, the same lane data gives no problem (TESTS.md,
  section 5).
- Add the briefs of XL-050 to XL-052 to briefs/, so X44-0005-01, -03 and -04 show pending while those lanes run.
- No queue line covers XF44-0117-R2, so its 8 leads have no verdict yet.
- Second passes never get model counts. `second_passes()` in xenwave_prompts.py skips the lanes that are second passes
  when it records counts. So XV-001C, XV-002B, XV-007B, XV-009B and XV-032S stay `unknown`, though they were queued as
  Claude writer lanes. The followups-fix3 copy of that file still does this.
- The collector is 532 non-blank, non-comment lines (502 before this round), over the programming skill's 250. Moving
  the collect script and the Markdown rendering into their own modules is a separate change.

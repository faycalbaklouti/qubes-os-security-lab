# CHANGES: xenwave_coverage.py, review points B1 to B9 and N1 to N6

The command line is unchanged (`python3 xenwave_coverage.py OUT_DIR`). So are the two output files and their top-level
keys (`summary`, `leads`); the summary gains fields where a fix needs them. The merge rules now live in one class,
`Wave`, and the embedded collect script reports per lane what `Wave` needs. Tests: `tests/test_coverage.py` (33 cases);
results in TESTS.md.

**B1, verifiers missing from the queue.** A finished verifier takes the finder lanes of its own queue line. Failing
that, it takes those of its second pass's line, and then those of the lane it retried (its name without the last
letter, so XV-PILOT-C uses XV-PILOT). XV-001B gets XF44-0001 to XF44-0010 from XV-001C, and XV-PILOT-C gets XF44-0096,
XF44-0140 and XF44-0085 from XV-PILOT. Both lists match the lanes' prompt.md on aws2. The brief also said XV-PILOT-C
covers XFC-0001 to XFC-0003, but neither its prompt nor its VERIFY.md mentions them. A finished lane that none of these
rules places is reported as a problem instead of being dropped. `summary['verifiers_outside_queue']` shows which queue
line each such lane borrowed. On live data, 29 verdicts and 6 variants that ORIG dropped are counted again.

**B2, second passes.** A first pass is superseded once any later pass in its `xenwave-secondpass.json` chain has
finished. Superseded lanes count nowhere: not in verdicts, variants, spot checks or one-go flags. So a finished second
pass replaces its first pass whole, and the `(first, lead)` remapping is gone. A lead that a finished second pass gives
no verdict shows as `missing verdict` and is reported, instead of keeping the first pass's verdict.
`second_passes_pending` lists the finished first passes that no later pass has replaced yet.

**B3, cross-family.** A verdict is cross-family only when `xenwave-secondpass.json` records its verifier's transcript
counts with no Gemini turn and at least one other turn. A recorded Gemini turn makes it `False`. A missing record or a
record of zero turns makes it `'unknown'`, as task point 3 asks. `summary['verdicts_family_unknown']` and a coverage.md
column count the unknown ones, and `summary['verifiers_without_model_counts']` names their lanes. On live data, ORIG
called 116 verdicts of XV-040 and XV-042 to XV-048 cross-family with no record. They are now unknown, as are
XV-PILOT-C's 10. The collector doesn't count transcripts itself, because that record belongs to followups (see
follow-up 1).

**B4, spot checks.** Only the verifiers that count contribute rows. The collect script drops blank lines, `#` lines and
header rows anywhere in a TSV. A row counts only when both verdict columns start with a ledger verdict: clean, lead,
unreachable or not-built, the set ledger_check.py accepts. The allow-list also catches a placeholder that XV-046 wrote
after the review (`(no clean or unreachable rows) | lead 2, not-built 2 | nothing to sample`), which a deny-list of
`none` and `not-reviewed` missed. On live data the counts are 1,259 sampled, 1,252 agree and 7 disagree, the
reviewer's 7.

**B5, missing or unreadable report.** The collect script exits non-zero when the runs directory is missing. It catches
only `FileNotFoundError`, so a permission or I/O error stops the run. `run_collect()` turns a failed run, truncated
JSON or a report without finder lanes into exit 1, before anything is written. Both files are written to a temporary
file and moved into place with `os.replace`. A finished finder whose STATUS counts don't match its LEDGER.tsv rows and
FINDINGS.md leads is reported, because a format change there would hide leads. All finders match today.

**B6, unmatched and conflicting verdicts.** A finder-lead verdict counts only when exactly one finished finder lane
covered by that verifier declares that lead id in FINDINGS.md. Any other verdict is reported and not counted. With no
prefix arithmetic, `C-0001-nn` now matches XFC-0001. Two different verdicts for one lead are reported, and the lead
shows `conflicting verdicts`. Repeated identical lines (a summary block plus the body) are still fine. A finder lane
covered by two finished verifiers is reported.

**B7, variant location.** A variant's `where` and `summary` come from its `## LEAD V-... | path:line | summary` header
in VARIANTS.md. A header without a VERDICT line shows as `missing verdict` and is reported.

**B8, lab results.** Lab briefs are read in sorted order, and the lane name is the file name without `.prompt.md`, so
XL-001B and XL-1000 work. Results come only from labs whose STATUS starts with `done` or `blocked`. LAB lines may be
Markdown headings. XL-003 writes `## LAB <id>: reproduced`, so ORIG missed its 3 reproduced results even after it
finished. A `HARDWARE-NEEDED` line, or a lead left without a line by a blocked lab, gives `blocked`. Several things are
reported as problems: different results for one lead in one lab (the lead shows `conflicting lab results`), a done lab
with no line for a lead in its brief, a line for a lead outside its brief, and a finished lab without a brief. The
lookup follows the lead's verifier and the passes that verifier replaced. A lead without a verdict gets no lab lane.
Across retried labs, a definite result beats `blocked`. A finished result that no lead in the table shows, such as a
superseded first-pass variant's, is reported.

**B9, redo finders.** For each chunk, the latest finished finder lane (by redo round) supplies `finder done`, the
function counts and the one-go flag. `redone` counts chunks where that lane is a redo. Leads come only from finished
finder lanes. A chunk's original and redo leads both stay, because their ids differ and different verifiers judge
them. On live data, 10 redo ledgers replace their originals.

**N1, one-go ledgers.** The flag is derived on each run from the REDO.tsv rows of the verifiers that count, using
`xwp.ONE_GO_RE` on the function and reason columns, the same rule followups uses. `xenwave-onego.tsv` is no longer read.

**N2, calibration.** Calibration chunks stay out of `per_class`, `functions`, the verdict totals, `needs_lab` and
`findings`. `summary['calibration']` holds their chunk counts, ledger verdicts and leads. coverage.md shows them as
one row in a separate table.

**N3, order.** Every glob is sorted. Leads are sorted by lead id, then finder and verifier, and findings follow that
order.

**N4, coverage.md.** Cells escape `|` and newlines. The page names the pending second passes and the verifier lanes
without model counts. When there are problems, a "Not counted" table comes first.

**N5, hygiene.** The collect script opens files with `with`. Verifier and lab directories aren't name-filtered.
Instead, only the verifiers that count and briefed labs are used, and a finished one that can't be placed is reported.
Blank lines in the chunk table are ignored. The superseded set replaces `second_passes_last`.

**N6, variant tree and class.** A variant takes the tree and class of its verifier's finder lanes when they all share
one, else `?`.

**Test overrides (task point 4).** `XENWAVE_LAB_HOST` (default `aws`; `local` runs the collect script with local bash)
and `XENWAVE_RUNS` (default `/srv/qubes-lab/runs/completion-20261212`) are read in `main()`. The collect script takes
the runs directory as its argument.

**Exit status.** 0: both files are written and every count is attributed. 2: both files are written, and
`summary['problems']` lists what could not be counted; the list also goes to stderr and to the top of coverage.md.
1: the lab host's report is missing, empty or truncated, and nothing is written. The final real run exits 0 with no
problems.

## Follow-ups outside this file

1. Followups records model counts only for first passes, and skips XV-PILOT* lanes (`second_passes()` and
   `FOLLOWUP_SCRIPT` in xenwave_prompts.py). So finished second passes and XV-PILOT-C will show `unknown` until
   followups records their counts. This belongs to the followups fix lane (XEN-FOLLOWUPS-FIX-20261221).
2. The sandbox copy of `xenwave-secondpass.json` dates from 08:20 and has no record for XV-040, XV-042 to XV-048 or
   XV-050. The production copy may have them after the next followups run.
3. The followups fix lane is changing `ONE_GO_RE` to `(?i)\bone go\b`. The collector's use still matches every one-go
   row seen today, because all their reasons say "one go".
4. The file is 401 non-blank lines, above the 250-line bar of the programming skill. I kept it as one script, because
   the orchestrator deploys it beside xenwave_prompts.py (315 lines, the same shape). If the owner wants a split, the
   clean one is moving class `Wave` into its own module.

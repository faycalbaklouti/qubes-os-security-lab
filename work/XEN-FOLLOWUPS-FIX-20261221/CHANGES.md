# XEN-FOLLOWUPS-FIX-20261221: changes

All changes are in the sandbox copy (/srv/lanes/xenwave/orchestrator/followups-fix/ledger/ on aws2): `xenwave_prompts.py`,
`briefs/XEN-VERIFIER-CC.template.md` and `briefs/XEN-LAB.template.md`. PATCH.diff is `diff -ru ORIG ledger`. The tests are
in `tests/test_followups.py` next to `ledger/`. `lane_queue.py` is unchanged. The review's line numbers refer to the copy
it read, which had one line less than this one from line 149 on.

Three of the review's proposed fixes would misfire as written, so I used another rule that removes the same failure:
point 4 (one-go rule), point 7 (STATUS awk) and point 12 (`shuf` resample). In point 7 I also kept two checks a little
looser than proposed. Each paragraph below says why.

**1. A failure halfway through dropped lab lanes.** `followups()` now does every remote read first (the report from the
lab host, the model counts from the runner host) and every check, and only then writes. `lab()`, `redo()` and
`verifier()` take an optional `prompts` dict. Through it `followups()` collects the prompt files and writes them at the
end, then the two queues, then the state files. `covered` now comes only from XL lanes that are in the lab queue, so a
prompt that a stopped run left in briefs/ no longer hides its leads.

**2. xenwave-secondpass.json could lose or skip second passes.** `followups()` loads the state, `second_passes()` records
the new passes in it, and `followups()` saves it after both queues are replaced. A pass whose `S` lane is already in the
wave queue isn't queued again, even when the state lost it. The state file, xenwave-onego.tsv, the queues and the
prompts are written by `replace_file()`: a temporary file in the same directory, then `os.replace`. It doesn't write
when the content is unchanged.

**3. `second_passes()` crashed on blank lines and on verifiers without a queue line.** It reads only non-blank,
non-comment queue lines. A finished verifier with Gemini turns but no queue line with `after=` gets a
`FOLLOWUP-WARNING` on stderr and no second pass, and the state doesn't mark it.

**4. The one-go rule misclassified REDO rows.** A row counts as "ledger written in one go" only when its reason says
"one go", its reason says nothing about a failure (`\bfail`), and its function column isn't a function name. So a
`(whole ledger)` row for a ledger_check failure is redone, and so is a wrongly clean row whose reason mentions one go.
I didn't take the review's exclusion of every reason that mentions `ledger_check`. On aws, all ten XV-039 rows say
"ledger_check.py passes" and XV-018's XF44-0174 row says "ledger_check.py confirms", so that rule would queue eleven
redos nobody asked for. On all 104 REDO rows on aws, the old and the new rule agree on every row: 93 one-go, 11 redo.

**5. `redo()` rewrote queued prompts, and XFC and tab-only rows crashed the run.** `followups()` names the redo lane with
`redo_lane()` and skips it when it is already queued, before any prompt is built, so a queued prompt is never rewritten.
One `chunk_id()` maps XF44-, XF43- and XFC- lanes and their -R and -R2 redos to chunk ids, for both `verifier()` and
`followups()`. A REDO row that names no finder lane of a known chunk gets a warning and is skipped. The awk in
FOLLOWUP_SCRIPT also drops rows whose first column is empty.

**6. Redo lead ids collided with pass-1 ids.** This was already fixed in the copy, and I kept it: redo finders write
`## LEAD X44-NNNNR-<nn>`. I extended it so a second redo (-R2) writes `X44-NNNNR2-<nn>`. With `R` for every round, a
second redo would collide with the first in the same way.

**7. FOLLOWUP_SCRIPT missed `done`, read VARIANTS.md wrongly, and had no end marker.** STATUS is read like
`lane_queue.py` reads it: the first word, colons dropped, any case. So `done`, `Done:` and `DONE` count, and `done:5`
doesn't. I didn't take the review's awk, which exits 0 on an empty or missing STATUS and so counts a verifier that is
still working as done. The awk now decides on the first line and fails without one. A verifier counts only once
VERIFY.md and REDO.tsv exist and SUMMARY.md isn't empty. For VERIFY.md that is `-f` rather than the review's `-s`, so a
verifier with no leads and an empty VERIFY.md isn't skipped forever. VERIFY.md and VARIANTS.md are grepped as separate
files (`grep -h`). The pattern also allows a space before the colon and punctuation after `needs-lab`, which the old
pattern allowed too. The review's `([[:space:]]|$)` would drop `needs-lab.` and `needs-lab,`. Both find the same 117
verdicts on aws today. The script ends with `END`. `followups()` stops before writing when END is missing or a record
has the wrong number of fields, and it splits the report on `\n` only.

**8. There was no lock, and queue appends could be torn.** `followups()` holds an exclusive `flock` on
`xenwave-followups.lock` next to the wave queue for the whole run. A second run prints `FOLLOWUP-WAIT ...`, waits, and
then reads the queues and state that the first run left. `append_lines()` adds a missing final newline and replaces the
whole queue file. `--dry-run` takes no lock and creates no lock file.

**9. The lead-list regex and the fixed-digit globs were fragile.** A queued XL lane whose prompt has no lead list stops
the run before anything is written. All 41 current XL prompts match. XL and XV-R numbers come from the lane names in
both queues and in briefs/, with any number of digits.

**10. MODEL_SCRIPT cached 0/0, matched case-sensitively and used the default ssh mux.** A lane without transcripts isn't
cached: it gets a warning and is checked again on the next run. The model name is compared in lower case. Both remote
calls go through `run()` with `-o ControlMaster=no -o ControlPath=none`, as in `lane_queue.py`. Counting the turns of
all attempts stays, as the review suggested.

**11. The second-pass note went in after the header.** `verifier(group, lanes, note=None, prompts=None)` puts the note
before INPUTS before the header is added. `second_passes()` skips lanes that are themselves second passes.

**12. The step-4 sampling in XEN-VERIFIER-CC.template.md repeated rows.** Step 3 now gives REDO.tsv's layout
(tab-separated lane | function | reason, one row per function). Step 4 names `(whole ledger)` as the function of a
ledger_check failure, gives the resample command and covers a lane with no clean rows. STOP WHEN says 6 rows for a
one-go ledger. I didn't take the review's "keep the first 3 of `shuf -n 6`": with the same seed, `shuf -n 6` returns a
different sample than `shuf -n 3`. For `seq 1 40` with seed 001 they give `16 37 24` and `24 17 9 32 13 10`. Step 4 now
takes the first 3 rows of the `-n 6` run that step 3 didn't pick, which always makes 6 different rows.

**13. XEN-LAB.template.md left `<your lane>` and assumed Qubes.** The xenlab line has `{LANE}-<n>`, the version step asks
for `rpm -q xen-hypervisor` only on Qubes, and the normal-use check allows a normal test or XTF domain with xenlab.

**14. The summary counts were wrong.** `redo=` counts only redo finders and their verifier. Second passes have their own
`second-pass=`. `one-go-not-redone=` leaves out lanes that are also redone, either now or earlier (a wrongly clean row,
or a queued -R lane). xenwave-onego.tsv still lists every one-go row, as before. Lab lanes are still queued from
verifiers that fell back to Gemini. A live lab test is an independent check of its own, and because its leads are then
covered, the second pass doesn't queue them again.

**Host and path overrides, and `--dry-run`.** `XENWAVE_LAB_HOST` (aws), `XENWAVE_RUNNER_HOST` (aws2) and `XENWAVE_RUNS`
(/srv/qubes-lab/runs/completion-20261212) pick where the two scripts run and read. The host `local` runs bash on this
machine. I also added `XENWAVE_LANES` (/srv/lanes), the transcript root on the runner host. Without it, a test on aws2
with host `local` would read the real lane transcripts. The defaults give the same hosts and paths as before. `followups
... --dry-run`, as the last argument, prints the FOLLOWUP lines and the summary and writes no file.

**What else changes for the loop.** A failed remote script now ends with one line,
`followups: the script on HOST exited N: <end of stderr>`, instead of a CalledProcessError traceback. `verifier`
refuses a lane that isn't a finder lane; before, it built a wrong chunk id. stderr can carry `FOLLOWUP-WARNING` lines,
stdout a `FOLLOWUP-WAIT` line, and the summary line gains `second-pass=`. A lock file appears next to xenwave.queue. The
command lines of `finders`, `verifier`, `lab` and `followups` and all function names stay. Their output is
byte-identical to ORIG's with the same templates (TESTS.md).

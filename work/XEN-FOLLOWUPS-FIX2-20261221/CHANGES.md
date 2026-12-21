# XEN-FOLLOWUPS-FIX2-20261221: changes

Every change is in the sandbox copy of `xenwave_prompts.py` (/srv/lanes/xenwave/orchestrator/followups-fix2/ledger/ on
aws2). No template changed, and `lane_queue.py`, the queues and the state files are as in ORIG. PATCH.diff is
`diff -ru ORIG ledger` and applies to ORIG with `patch -p1`. For point 3 the body of `followups()` moved one level in,
into a `with` block, so that hunk is easier to read with `diff -w`. The command lines (`finders`, `verifier`, `lab`,
`followups [--dry-run]`), the function names and the default hosts and paths stay.

**Lab lanes run on Gemini 4 Neon.** `lab()` writes its queue line with the new constant `LAB = FINDER`, that is
`ai-gateway/gemini/gemini-4-neon xhigh`, and `followups` takes its lab lines from `lab()`, so both use it. Verifier,
redo and second-pass lines keep their models. The module docstring gives the reason: a lab lane writes test code only,
never a fix, a live result is evidence whatever model ran it, and on Claude these lanes kept failing with provider 404
errors after safety declines. XEN-LAB.template.md doesn't say which model runs the lane, so it stays as it is. Its "This
lane writes no fix" already fits the header's rule for lanes on Gemini. followups only appends to the queue, so the lines
moved to Neon by hand (XL-007 to XL-042) stay as they are.

**1. The one-go rule misread some REDO rows.** A REDO row now counts as a wrongly clean function when its function
column is `path:function` or `function()` too. A reason that says "one go" no longer hides a failure worded as
`missing`, `extra`, `bad` or `error`; `fail`, `failed` and `FAIL` were caught before and still are. These are the
review's two patterns. The failure words are the ones ledger_check.py prints (FAIL, MISSING, EXTRA, BAD), plus "error".
On the 104 REDO rows on aws the new rule and the old one agree on every row: 93 one-go, 11 redo. A one-go row whose
reason says that LEDGER.times is missing would now be redone. No live row says that, and the CC template no longer puts
one-go ledgers into REDO.tsv. `ONE_GO_RE` itself is unchanged, because xenwave_coverage.py imports it.

**2. A cut-short list of model counts went unnoticed.** MODEL_SCRIPT's Python now prints `END` after the last lane.
Because Python prints it, a crash midway still ends the script with a non-zero status and no END line. `run()` now
checks the END line for both remote scripts and returns the lines before it, so the check that `followups()` made for
the lab host's report moved there. A cut-short answer from either host stops the run before anything is written, with
`followups: the output from HOST has no END line, so it may be cut short`.

**3. The lock file and three reads weren't closed by scope, and ssh had no keepalive.** `followups()` holds the lock
file in a `contextlib.ExitStack`. The file closes and the lock goes away when the run ends or stops, even while a caller
keeps the exception. The three bare `open()` reads (the wave queue in `second_passes()`, both queues in `queued_lanes()`,
the chunks file in `followups()`) now use `read_text().splitlines()`. `SSH` adds
`-o ServerAliveInterval=30 -o ServerAliveCountMax=3`, so a connection that drops silently fails after about 90 s
instead of holding the lock until the 300 s or 600 s timeout. The FOLLOWUP lines and the summary are now printed after
the lock is released. `main()`'s read for `finders` is outside followups and stays as it was.

**4. A second pass lost from the state wasn't written back.** Take a verifier with Gemini turns whose `S` lane is
already in the wave queue while the state doesn't record it, after a reset state file or a run that stopped between
replacing the queue and the state. `second_passes()` now writes `lane -> lane + 'S'` back into the state, so once that
second pass finishes it is known as one and never gets an `SS` pass of its own. The backfill needs `done` to list a
verifier before its `S` lane. It does, because `done` comes from the shell's sorted `XV-*` glob, where a name always
sorts before any longer name it begins.

**5. One-go ledgers recorded only in SPOTCHECK.tsv were missing, and a lane could count twice.** FOLLOWUP_SCRIPT also
reads each finished verifier's SPOTCHECK.tsv and reports rows whose reason column mentions "one go" as
`ONEGO verifier lane reason`. `followups()` adds the pair to xenwave-onego.tsv when `ONE_GO_RE` matches the reason. So
the list again holds the one-go ledgers of verifiers on the updated CC template, which record them only there. The awk
check is a loose substring test that keeps the report small. `ONE_GO_RE` decides, so "none goes" doesn't count.
`one-go-not-redone` now counts distinct lanes, so a lane that two verifiers list counts once. On the data of the dry run
the count goes from 90 to 155 (TESTS.md).

**6. A failed write left a temporary file.** `replace_file()` removes its temporary file when writing, copying the mode
or renaming fails, and raises the error again.

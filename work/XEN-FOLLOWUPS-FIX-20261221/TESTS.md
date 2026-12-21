# XEN-FOLLOWUPS-FIX-20261221: tests

Everything below ran on aws2 (boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636) on 21 Dec 2026, with Python 3.12.3 and
pytest 7.4.4. The code under test is the sandbox copy in /srv/lanes/xenwave/orchestrator/followups-fix/ledger/.

## Unit tests

`tests/test_followups.py` copies the script and five templates (REMOTE-LANE-HEADER.md, the two finder templates,
XEN-VERIFIER-CC and XEN-LAB) into `tmp_path`, builds a fake runs directory with two finished verifiers, fake
transcripts (XV-002 has Gemini turns in `attempt-1/out.jsonl`), a chunks file, both queues and one queued lab lane made
by the real `lab` command. Both hosts are `local`. A fake `ssh` on PATH plays a host that fails (`FAKE_SSH=fail`) or
loses the last line of its output (`FAKE_SSH=truncate`). No test touches anything outside `tmp_path`.

In that world a correct run queues `XL-002` (XV-001's new lead; X44-0001-01 already has XL-001), `XL-003` (XV-002's
lead, although XV-002 fell back to Gemini) and the second pass `XV-002S`.

| Case asked for in the brief | Test |
|---|---|
| ssh failure after the labs were computed writes nothing; a rerun queues the same lanes | `test_runner_failure_writes_nothing_and_a_rerun_queues_the_same_lanes` |
| blank lines and comments in the wave queue | `test_blank_lines_and_comments_in_the_wave_queue` |
| a finished verifier that has no queue line | `test_finished_verifier_without_a_queue_line_gets_a_warning_and_no_second_pass` |
| REDO: ledger_check failure in `(whole ledger)`, one-go-only row, wrongly clean row that says one go | `test_redo_row_is_redone_or_recorded_as_one_go[...]` (4 rows, one more for "ledger_check.py passes") |
| REDO: tab-only line | `test_tab_only_redo_line_is_ignored` |
| REDO: XFC lane | `test_redo_of_a_calibration_lane` |
| second run with no new data writes no file (inode and mtime compared) and queues nothing | `test_second_run_without_new_data_writes_no_file_and_queues_nothing` |
| report without the END line changes nothing | `test_report_without_end_line_changes_nothing` |
| queue file without a trailing newline | `test_queue_files_without_a_trailing_newline` (both queues) |
| two concurrent runs | `test_concurrent_runs_wait_for_each_other_and_queue_each_lane_once` |
| STATUS `done` without a colon | `test_status_done_without_colon_counts_as_done` |

The other tests cover one review point each: `--dry-run` writes nothing and prints what a real run queues; a lab
prompt that a stopped run never queued doesn't hide its leads (point 1, and numbering above it, point 9); a queued lab
prompt without a lead list stops the run (point 9); a verifier is processed only once STATUS and SUMMARY.md exist
(point 7); a needs-lab verdict on line 1 of VARIANTS.md after a VERIFY.md without a final newline (point 7); a
verifier without transcripts is not cached (point 10); a second pass in the queue but not in the state is not queued
again (point 2); a redo of a redo lane gets `X44-NNNNR2-<nn>` lead ids (point 6); and the summary counts (point 14).

The concurrency test holds the lock itself, starts two runs, waits until each prints `FOLLOWUP-WAIT` (select with a 30 s
limit), then releases it. Whichever run goes first queues the three lanes and the other queues none, so the result
doesn't depend on their order.

```
$ cd /srv/lanes/xenwave/orchestrator/followups-fix && python3 -m pytest -p no:cacheprovider -v tests/test_followups.py
============================= test session starts ==============================
platform linux -- Python 3.12.3, pytest-7.4.4, pluggy-1.4.0 -- /usr/bin/python3
rootdir: /srv/lanes/xenwave/orchestrator/followups-fix
plugins: mock-3.17.0
collecting ... collected 24 items

tests/test_followups.py::test_runner_failure_writes_nothing_and_a_rerun_queues_the_same_lanes PASSED [  4%]
tests/test_followups.py::test_blank_lines_and_comments_in_the_wave_queue PASSED [  8%]
tests/test_followups.py::test_finished_verifier_without_a_queue_line_gets_a_warning_and_no_second_pass PASSED [ 12%]
tests/test_followups.py::test_redo_row_is_redone_or_recorded_as_one_go[ledger-check-failure] PASSED [ 16%]
tests/test_followups.py::test_redo_row_is_redone_or_recorded_as_one_go[one-go-only] PASSED [ 20%]
tests/test_followups.py::test_redo_row_is_redone_or_recorded_as_one_go[one-go-with-passing-ledger-check] PASSED [ 25%]
tests/test_followups.py::test_redo_row_is_redone_or_recorded_as_one_go[wrong-clean-row-says-one-go] PASSED [ 29%]
tests/test_followups.py::test_tab_only_redo_line_is_ignored PASSED       [ 33%]
tests/test_followups.py::test_redo_of_a_calibration_lane PASSED          [ 37%]
tests/test_followups.py::test_redo_of_a_redo_lane_gets_lead_ids_of_its_own PASSED [ 41%]
tests/test_followups.py::test_queued_lab_prompt_without_a_lead_list_stops_the_run PASSED [ 45%]
tests/test_followups.py::test_second_run_without_new_data_writes_no_file_and_queues_nothing PASSED [ 50%]
tests/test_followups.py::test_report_without_end_line_changes_nothing PASSED [ 54%]
tests/test_followups.py::test_queue_files_without_a_trailing_newline PASSED [ 58%]
tests/test_followups.py::test_concurrent_runs_wait_for_each_other_and_queue_each_lane_once PASSED [ 62%]
tests/test_followups.py::test_verifier_is_processed_only_once_it_has_finished[STATUS] PASSED [ 66%]
tests/test_followups.py::test_verifier_is_processed_only_once_it_has_finished[SUMMARY.md] PASSED [ 70%]
tests/test_followups.py::test_status_done_without_colon_counts_as_done PASSED [ 75%]
tests/test_followups.py::test_dry_run_prints_what_a_real_run_queues_and_writes_nothing PASSED [ 79%]
tests/test_followups.py::test_lab_prompt_a_stopped_run_never_queued_does_not_hide_its_leads PASSED [ 83%]
tests/test_followups.py::test_needs_lab_lead_on_the_first_line_of_variants_is_queued PASSED [ 87%]
tests/test_followups.py::test_verifier_without_transcript_is_checked_again_next_run PASSED [ 91%]
tests/test_followups.py::test_second_pass_in_the_queue_but_not_in_the_state_is_not_queued_again PASSED [ 95%]
tests/test_followups.py::test_summary_counts_second_passes_apart_and_one_go_lanes_left_out_of_redos PASSED [100%]

============================== 24 passed in 3.36s ==============================
```

## The tests fail without the fixes

Two scratch arms show that the tests catch the bugs (both under /srv/lanes/XEN-FOLLOWUPS-FIX-20261221/arms/ on aws2).

The base arm is ORIG's script with only the plumbing the tests need to run it hermetically (hosts and paths from the
environment, host `local`), and ORIG's templates:

```diff
--- ORIG/xenwave_prompts.py	2026-12-21 08:07:29.000000000 +0000
+++ base-arm/xenwave_prompts.py	2026-12-21 08:55:02.257392024 +0000
@@ -14,6 +14,7 @@
 Gemini 4 Neon (user, 21 Dec). Lab lanes write no fix code, and are queued once their verifier is done.
 """
 import json
+import os
 import pathlib
 import re
 import subprocess
@@ -22,6 +23,16 @@
 BRIEFS = pathlib.Path(__file__).with_name('briefs')
 FINDER = ('ai-gateway/gemini/gemini-4-neon', 'xhigh')
 CLAUDE = ('anthropic/claude-opus-5-5', 'max')
+LAB_HOST = os.environ.get('XENWAVE_LAB_HOST', 'aws')
+RUNNER_HOST = os.environ.get('XENWAVE_RUNNER_HOST', 'aws2')
+RUNS = os.environ.get('XENWAVE_RUNS', '/srv/qubes-lab/runs/completion-20261212')
+LANES = os.environ.get('XENWAVE_LANES', '/srv/lanes')
+
+
+def run(host, script, *args, timeout):
+    command = ['bash', '-s', '--', *args]
+    return subprocess.run(command if host == 'local' else ['ssh', '-o', 'BatchMode=yes', host] + command, input=script,
+                          capture_output=True, text=True, timeout=timeout, check=True).stdout
 
 DATA_ONLY = {
     **{f'X44-{n:04d}': 'font bitmap data, no functions' for n in range(376, 385)},
@@ -171,7 +182,7 @@
 
 LAB_LEADS_RE = re.compile(r'recorded as (.+?)\. For each one')
 ONE_GO_RE = re.compile(r'(?i)one go|LEDGER\.times|whole ledger')
-FOLLOWUP_SCRIPT = r'''cd /srv/qubes-lab/runs/completion-20261212 || exit 1
+FOLLOWUP_SCRIPT = r'''cd "$1" || exit 1
 for d in XV-*; do
   case "$d" in XV-PILOT*) continue;; esac
   [ "$(head -c 5 "$d/STATUS" 2>/dev/null)" = "done:" ] || continue
@@ -186,9 +197,9 @@
 
 MODEL_SCRIPT = r'''python3 - "$@" <<'PY'
 import glob, json, sys
-for lane in sys.argv[1:]:
+for lane in sys.argv[2:]:
     gemini = other = 0
-    for path in glob.glob(f'/srv/lanes/{lane}/out.jsonl') + glob.glob(f'/srv/lanes/{lane}/attempt-*/out.jsonl'):
+    for path in glob.glob(f'{sys.argv[1]}/{lane}/out.jsonl') + glob.glob(f'{sys.argv[1]}/{lane}/attempt-*/out.jsonl'):
         for line in open(path, errors='replace'):
             if '"message_end"' not in line:
                 continue
@@ -216,8 +227,7 @@
     state = json.loads(state_file.read_text()) if state_file.exists() else {'second_pass': {}, 'models': {}}
     unknown = [lane for lane in done if lane not in state['models'] and lane not in state['second_pass'].values()]
     if unknown:
-        counts = subprocess.run(['ssh', '-o', 'BatchMode=yes', '-o', 'ConnectTimeout=15', 'aws2', 'bash', '-s', '--'] + unknown,
-                                input=MODEL_SCRIPT, capture_output=True, text=True, timeout=600, check=True).stdout
+        counts = run(RUNNER_HOST, MODEL_SCRIPT, LANES, *unknown, timeout=600)
         for lane, gemini, other in (line.split('\t') for line in counts.splitlines()):
             state['models'][lane] = {'gemini': int(gemini), 'other': int(other)}
     queue = open(wave_queue, encoding='utf-8').read().splitlines()
@@ -248,8 +258,7 @@
         numbers.append(int(path.name[3:6]))
         found = LAB_LEADS_RE.search(path.read_text())
         covered.update(lead.strip() for lead in found.group(1).split(',')) if found else None
-    report = subprocess.run(['ssh', '-o', 'BatchMode=yes', '-o', 'ConnectTimeout=15', 'aws', 'bash', '-s'],
-                            input=FOLLOWUP_SCRIPT, capture_output=True, text=True, timeout=300, check=True).stdout
+    report = run(LAB_HOST, FOLLOWUP_SCRIPT, RUNS, timeout=300)
     labs, wrong, one_go, done = {}, {}, set(), []
     for fields in (line.split('\t') for line in report.splitlines()):
         if fields[0] == 'DONE':
```

On it 21 of 24 tests fail. The three that pass are guards that ORIG already met: the two REDO rows that must stay
one-go, and "a verifier without STATUS is not processed".

```
FFFF..FFFFFFFFF.FFFFFFFF                                                 [100%]
=================================== FAILURES ===================================
/srv/lanes/XEN-FOLLOWUPS-FIX-20261221/arms/base/tests/test_followups.py:134: assert (1 != 0 and 'Connection refused' in 'Traceback (most recent call last):\n  File "/srv/lanes/XEN-FOLLOWUPS-FIX-20261221/tmp/pytest-of-root/pytest-5/test_ru...-root/pytest-5/test_runner_failure_writes_not0/lanes\', \'XV-001\', \'XV-002\']\' returned non-zero exit status 255.\n')
/srv/lanes/XEN-FOLLOWUPS-FIX-20261221/arms/base/tests/test_followups.py:145: AssertionError: Traceback (most recent call last):
/srv/lanes/XEN-FOLLOWUPS-FIX-20261221/arms/base/tests/test_followups.py:153: AssertionError: Traceback (most recent call last):
/srv/lanes/XEN-FOLLOWUPS-FIX-20261221/arms/base/tests/test_followups.py:170: AssertionError: assert (False, 'XV-001\tXF44-0003\n') == (True, '')
/srv/lanes/XEN-FOLLOWUPS-FIX-20261221/arms/base/tests/test_followups.py:170: AssertionError: assert (False, 'XV-001\tXF44-0003\n') == (True, '')
/srv/lanes/XEN-FOLLOWUPS-FIX-20261221/arms/base/tests/test_followups.py:176: AssertionError: Traceback (most recent call last):
/srv/lanes/XEN-FOLLOWUPS-FIX-20261221/arms/base/tests/test_followups.py:183: AssertionError: Traceback (most recent call last):
/srv/lanes/XEN-FOLLOWUPS-FIX-20261221/arms/base/tests/test_followups.py:192: AssertionError: assert '## LEAD X44-0003R2-<nn>' in 'REMOTE LANE CONTEXT (read this first; it overrides any path or host note below that conflicts with it)\n- Writer mode...n\nSTOP WHEN: ledger_check.py passes on your LEDGER.tsv, and CHECKLIST.md, FINDINGS.md, SUMMARY.md and STATUS exist.\n'
/srv/lanes/XEN-FOLLOWUPS-FIX-20261221/arms/base/tests/test_followups.py:199: AssertionError: assert (0 != 0)
/srv/lanes/XEN-FOLLOWUPS-FIX-20261221/arms/base/tests/test_followups.py:208: assert ([], {PosixPa...st.\n"), ...}) == ([], {PosixPa...st.\n"), ...})
/srv/lanes/XEN-FOLLOWUPS-FIX-20261221/arms/base/tests/test_followups.py:214: AssertionError: assert (0 != 0)
/srv/lanes/XEN-FOLLOWUPS-FIX-20261221/arms/base/tests/test_followups.py:227: AssertionError: assert (['# lab lane...mpt.md', ...]) == (['# lab lane...mpt.md', ...])
/srv/lanes/XEN-FOLLOWUPS-FIX-20261221/arms/base/tests/test_followups.py:238: AssertionError: assert False
/srv/lanes/XEN-FOLLOWUPS-FIX-20261221/arms/base/tests/test_followups.py:250: AssertionError: assert ['XL-002', 'X...3', 'XV-002S'] == ['XL-002']
/srv/lanes/XEN-FOLLOWUPS-FIX-20261221/arms/base/tests/test_followups.py:257: AssertionError: assert ['XL-002'] == ['XL-002', 'X...3', 'XV-002S']
/srv/lanes/XEN-FOLLOWUPS-FIX-20261221/arms/base/tests/test_followups.py:263: AssertionError: Build the Xen per-file wave's lane prompts and xenwave.queue lines (plan: briefs/XEN-WAVE-20261219.plan.md).
/srv/lanes/XEN-FOLLOWUPS-FIX-20261221/arms/base/tests/test_followups.py:273: AssertionError: assert ['XL-006', 'XV-002S'] == ['XL-006', 'X...7', 'XV-002S']
/srv/lanes/XEN-FOLLOWUPS-FIX-20261221/arms/base/tests/test_followups.py:282: AssertionError: assert 'X44-0002-01, V-001-01' in 'REMOTE LANE CONTEXT (read this first; it overrides any path or host note below that conflicts with it)\n- Writer mode...P WHEN: every lead has its LAB line with its evidence, your lab resources are gone, and SUMMARY.md and STATUS exist.\n'
/srv/lanes/XEN-FOLLOWUPS-FIX-20261221/arms/base/tests/test_followups.py:289: AssertionError: assert ['XV-001', 'XV-002'] == ['XV-002']
/srv/lanes/XEN-FOLLOWUPS-FIX-20261221/arms/base/tests/test_followups.py:297: AssertionError: assert 2 == 1
/srv/lanes/XEN-FOLLOWUPS-FIX-20261221/arms/base/tests/test_followups.py:305: AssertionError: assert 'FOLLOWUP-SUM...-not-redone=2' == 'FOLLOWUP-SUM...-not-redone=1'
=========================== short test summary info ============================
FAILED tests/test_followups.py::test_runner_failure_writes_nothing_and_a_rerun_queues_the_same_lanes
FAILED tests/test_followups.py::test_blank_lines_and_comments_in_the_wave_queue
FAILED tests/test_followups.py::test_finished_verifier_without_a_queue_line_gets_a_warning_and_no_second_pass
FAILED tests/test_followups.py::test_redo_row_is_redone_or_recorded_as_one_go[ledger-check-failure]
FAILED tests/test_followups.py::test_redo_row_is_redone_or_recorded_as_one_go[wrong-clean-row-says-one-go]
FAILED tests/test_followups.py::test_tab_only_redo_line_is_ignored - Assertio...
FAILED tests/test_followups.py::test_redo_of_a_calibration_lane - AssertionEr...
FAILED tests/test_followups.py::test_redo_of_a_redo_lane_gets_lead_ids_of_its_own
FAILED tests/test_followups.py::test_queued_lab_prompt_without_a_lead_list_stops_the_run
FAILED tests/test_followups.py::test_second_run_without_new_data_writes_no_file_and_queues_nothing
FAILED tests/test_followups.py::test_report_without_end_line_changes_nothing
FAILED tests/test_followups.py::test_queue_files_without_a_trailing_newline
FAILED tests/test_followups.py::test_concurrent_runs_wait_for_each_other_and_queue_each_lane_once
FAILED tests/test_followups.py::test_verifier_is_processed_only_once_it_has_finished[SUMMARY.md]
FAILED tests/test_followups.py::test_status_done_without_colon_counts_as_done
FAILED tests/test_followups.py::test_dry_run_prints_what_a_real_run_queues_and_writes_nothing
FAILED tests/test_followups.py::test_lab_prompt_a_stopped_run_never_queued_does_not_hide_its_leads
FAILED tests/test_followups.py::test_needs_lab_lead_on_the_first_line_of_variants_is_queued
FAILED tests/test_followups.py::test_verifier_without_transcript_is_checked_again_next_run
FAILED tests/test_followups.py::test_second_pass_in_the_queue_but_not_in_the_state_is_not_queued_again
FAILED tests/test_followups.py::test_summary_counts_second_passes_apart_and_one_go_lanes_left_out_of_redos
21 failed, 3 passed in 3.23s
```

The review arm is the fixed script with two rules taken literally from REVIEW.md: the one-go check excludes every
reason that mentions `ledger_check` (point 4), and STATUS is read with
`head -n 1 STATUS | awk '{gsub(/:/,"",$1); exit (tolower($1) != "done")}'` (point 7). It fails exactly those two
guards. A real one-go row that says "ledger_check.py passes" (as all ten XV-039 rows do) turns into a redo, and a
verifier whose STATUS doesn't exist yet counts as done, because awk with no input line exits 0:

```
.....F.........F........                                                 [100%]
=================================== FAILURES ===================================
/srv/lanes/XEN-FOLLOWUPS-FIX-20261221/arms/review/tests/test_followups.py:170: AssertionError: assert (True, '') == (False, 'XV-001\tXF44-0003\n')
/srv/lanes/XEN-FOLLOWUPS-FIX-20261221/arms/review/tests/test_followups.py:250: AssertionError: assert ['XL-002', 'X...3', 'XV-002S'] == ['XL-002']
=========================== short test summary info ============================
FAILED tests/test_followups.py::test_redo_row_is_redone_or_recorded_as_one_go[one-go-with-passing-ledger-check]
FAILED tests/test_followups.py::test_verifier_is_processed_only_once_it_has_finished[STATUS]
2 failed, 22 passed in 3.17s
```

## The other commands are unchanged

With ORIG's templates in both, ORIG's script and the fixed one were run with
`finders xenwave-chunks.tsv --ids X44-0001,X44-0078,X44-0025,X43-0009,C-0001,X44-0319,X43-0010`,
`verifier T01 XF44-0001,XF43-0010-R,XFC-0001,XF44-0147-R2` and `lab 7 XV-001 X44-0001-01,V-001-01`. Exit codes,
printed queue lines and all nine prompt files are byte-identical. That covers the calibration chunk, the three
special chunks, a D0 chunk, redo lanes and an XFC lane in a verifier.

With no XENWAVE_* variable set, the module resolves to the same hosts and paths as before. The ssh command lines only
gain the two ControlMaster options (point 10) and the path argument:

```
aws aws2 /srv/qubes-lab/runs/completion-20261212 /srv/lanes
ssh -o BatchMode=yes -o ConnectTimeout=15 -o ControlMaster=no -o ControlPath=none aws bash -s -- /srv/qubes-lab/runs/completion-20261212
ssh -o BatchMode=yes -o ConnectTimeout=15 -o ControlMaster=no -o ControlPath=none aws2 bash -s -- /srv/lanes XV-001
```

## Real dry run, read-only

The lab host was `aws` as today, so the report came from the real runs directory. The model counts were read from
aws2's own /srv/lanes (`XENWAVE_RUNNER_HOST=local`):

```
$ cd /srv/lanes/xenwave/orchestrator/followups-fix && XENWAVE_RUNNER_HOST=local python3 ledger/xenwave_prompts.py followups ledger/xenwave-chunks.tsv ledger/xenlab.queue ledger/xenwave.queue --dry-run
# started 2026-12-21T08:55:50+00:00, exit 0
--- stdout
FOLLOWUP XF44-0319-R /srv/lanes/xenwave/orchestrator/followups-fix/ledger/briefs/XF44-0319-R.prompt.md
FOLLOWUP XV-R05 /srv/lanes/xenwave/orchestrator/followups-fix/ledger/briefs/XV-R05.prompt.md
FOLLOWUP-SUMMARY labs=0 redo=2 second-pass=0 one-go-not-redone=90
--- stderr
```

The 131 files of the sandbox ledger (queues, state files, briefs) kept their inode, mtime and size, and no lock file
appeared. The run took 2.1 s.

`FOLLOWUP XF44-0319-R` is a redo finder for chunk X44-0319. XV-042's REDO.tsv has a wrongly clean row for
`mbi2_reloc`: "the unreachable row hides a boot-only memory-safety bug that the D0 brief asks to report as a code-note
lead: a memory-map tag smaller than its 16-byte header wraps mmap_length, and the copy loop then writes over memory
(reloc.c:257-279); V-042-01". XV-042 wrote its STATUS at 08:23:57 UTC. That is after the last live followups run
(08:20:43, the time of xenwave-followups.log, xenwave-onego.tsv and xenwave-secondpass.json in the copy) and after the
sandbox copy (08:23). So neither the sandbox queues nor that live run had it. The old code queues the same lane for
this row, because its reason has no one-go wording.

`FOLLOWUP XV-R05` is the verifier for that redo finder. It is R05 because XV-R01 to XV-R04 already exist in the wave
queue and in briefs/.

The summary numbers come out as follows:

- `labs=0`: the three verifiers that finished after the last live run (XV-043 at 08:21:36, XV-042 at 08:23:57 and XV-040
  at 08:25:30) have no needs-lab verdict. Every needs-lab lead of the older verifiers (117 LAB records) is already in a
  queued XL lane.
- `second-pass=0`: XV-040 has 0 Gemini turns out of 114, XV-042 0 of 74 and XV-043 0 of 56. Every older verifier with
  Gemini turns already has its pass in the state file.
- `one-go-not-redone=90`: 93 REDO rows say only "ledger written in one go" (the 65 in the copy's xenwave-onego.tsv, plus
  9 from XV-040, 10 from XV-042 and 9 from XV-043). Three of those lanes also have a wrongly clean row and are redone,
  so they are left out of the count: XF43-0010 (XV-028), XF43-0091 (XV-041) and XF44-0319 (XV-042). By its own
  counting the old code would print 93 here.

The report was also checked against the old script on the same data, read-only on aws. The old and the new
FOLLOWUP_SCRIPT give the same DONE (45), LAB (117) and REDO (104) records; only the new one ends with END. Across all
104 REDO rows the old and the new one-go rule agree on every row: 93 one-go, 11 redo. The 11 redo rows all name a
function, and none of their reasons says "one go".

## Not tested

- The live loop on the orchestrator's workstation and the live queue files. The brief keeps them out of reach.
- A crash between writing the prompt files and replacing the queues. The order makes such a crash leave only unqueued
  prompts, which the next run rewrites or numbers past (the "stopped run" test covers the second case), but no crash was
  injected.
- The runner host over ssh. The dry run read aws2's transcripts locally. The ssh command line for aws2 is the one shown
  above.
- lane_queue.py is unchanged. It reopens the queue file on each pass, so it reads either the old or the replaced file.

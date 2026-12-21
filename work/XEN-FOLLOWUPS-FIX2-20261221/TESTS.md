# XEN-FOLLOWUPS-FIX2-20261221: tests

Everything below ran on aws2 (boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636) on 21 Dec 2026 between 09:43 and 09:53 UTC,
with Python 3.12.3, pytest 7.4.4 and OpenSSH 9.6p1. The code under test is the sandbox copy in
/srv/lanes/xenwave/orchestrator/followups-fix2/ledger/. The reads on aws (boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88)
were read-only.

## Unit tests

tests/test_followups.py keeps the 24 tests of the first round and adds 11. In the old part only the ids list of the
parametrized one-go test changed, to take three new rows (test_followups.diff: 1 line removed, 69 added). The new tests
use the same world fixture as the old ones: a fake runs directory, fake transcripts, both hosts local, and a fake ssh
that fails or drops the last line of its output.

| Change | New test | What it shows |
|---|---|---|
| lab model | test_lab_lanes_run_on_neon_and_the_other_follow_ups_keep_their_models | XL-001 (made by the lab command) and XL-002, XL-003 (made by followups) carry ai-gateway/gemini/gemini-4-neon xhigh; the redo finder keeps Neon, the redo verifier XV-R01 and the second pass XV-002S keep anthropic/claude-opus-5-5 max |
| point 1 | test_redo_row_is_redone_or_recorded_as_one_go[path-and-function-says-one-go], [function-with-parentheses-says-one-go], [ledger-check-missing-says-one-go] | the review's three failing rows are redone |
| point 2 | test_model_counts_without_end_line_change_nothing | the runner host's answer loses its last line: the run stops with "no END line" and no ledger file changes (inode, mtime, bytes) |
| point 3 | test_lock_is_released_when_a_run_stops_while_its_error_is_kept | followups() stops in-process while the caller keeps the exception; a new open takes the lock with LOCK_NB |
| point 3 | test_run_closes_every_file_it_opens | a run under PYTHONWARNINGS=error::ResourceWarning prints no ResourceWarning |
| point 4 | test_second_pass_in_the_queue_but_lost_from_the_state_is_written_back | XV-002S is queued but missing from the state, finished, and had a Gemini turn: the state gets XV-002 -> XV-002S back, and only the two lab lanes are queued (no XV-002SS) |
| point 5 | test_one_go_ledger_noted_only_in_spotcheck_is_recorded | a SPOTCHECK.tsv row whose reason says "Ledger written in one go." goes into xenwave-onego.tsv; a comment line and a reason that says "none goes" don't |
| point 5 | test_one_go_lane_noted_by_two_verifiers_counts_once | two verifiers list the same one-go lane: one-go-not-redone=1 |
| point 6 | test_failed_write_leaves_no_temporary_file | replace_file() fails while writing (a lone surrogate, which the UTF-8 encoder refuses, after the temporary file exists): no ledger file changes and no temporary file stays |

The keepalive part of point 3 has no test, because it needs an ssh connection that drops silently. ssh -G below shows
that ssh takes both options.

```
$ cd /srv/lanes/xenwave/orchestrator/followups-fix2 && python3 -m pytest -p no:cacheprovider --basetemp=/tmp/xen-followups-fix2-pytest/final -v tests/test_followups.py
============================= test session starts ==============================
platform linux -- Python 3.12.3, pytest-7.4.4, pluggy-1.4.0 -- /usr/bin/python3
rootdir: /srv/lanes/xenwave/orchestrator/followups-fix2
plugins: mock-3.17.0
collecting ... collected 35 items

tests/test_followups.py::test_runner_failure_writes_nothing_and_a_rerun_queues_the_same_lanes PASSED [  2%]
tests/test_followups.py::test_blank_lines_and_comments_in_the_wave_queue PASSED [  5%]
tests/test_followups.py::test_finished_verifier_without_a_queue_line_gets_a_warning_and_no_second_pass PASSED [  8%]
tests/test_followups.py::test_redo_row_is_redone_or_recorded_as_one_go[ledger-check-failure] PASSED [ 11%]
tests/test_followups.py::test_redo_row_is_redone_or_recorded_as_one_go[one-go-only] PASSED [ 14%]
tests/test_followups.py::test_redo_row_is_redone_or_recorded_as_one_go[one-go-with-passing-ledger-check] PASSED [ 17%]
tests/test_followups.py::test_redo_row_is_redone_or_recorded_as_one_go[wrong-clean-row-says-one-go] PASSED [ 20%]
tests/test_followups.py::test_redo_row_is_redone_or_recorded_as_one_go[path-and-function-says-one-go] PASSED [ 22%]
tests/test_followups.py::test_redo_row_is_redone_or_recorded_as_one_go[function-with-parentheses-says-one-go] PASSED [ 25%]
tests/test_followups.py::test_redo_row_is_redone_or_recorded_as_one_go[ledger-check-missing-says-one-go] PASSED [ 28%]
tests/test_followups.py::test_tab_only_redo_line_is_ignored PASSED       [ 31%]
tests/test_followups.py::test_redo_of_a_calibration_lane PASSED          [ 34%]
tests/test_followups.py::test_redo_of_a_redo_lane_gets_lead_ids_of_its_own PASSED [ 37%]
tests/test_followups.py::test_queued_lab_prompt_without_a_lead_list_stops_the_run PASSED [ 40%]
tests/test_followups.py::test_second_run_without_new_data_writes_no_file_and_queues_nothing PASSED [ 42%]
tests/test_followups.py::test_report_without_end_line_changes_nothing PASSED [ 45%]
tests/test_followups.py::test_queue_files_without_a_trailing_newline PASSED [ 48%]
tests/test_followups.py::test_concurrent_runs_wait_for_each_other_and_queue_each_lane_once PASSED [ 51%]
tests/test_followups.py::test_verifier_is_processed_only_once_it_has_finished[STATUS] PASSED [ 54%]
tests/test_followups.py::test_verifier_is_processed_only_once_it_has_finished[SUMMARY.md] PASSED [ 57%]
tests/test_followups.py::test_status_done_without_colon_counts_as_done PASSED [ 60%]
tests/test_followups.py::test_dry_run_prints_what_a_real_run_queues_and_writes_nothing PASSED [ 62%]
tests/test_followups.py::test_lab_prompt_a_stopped_run_never_queued_does_not_hide_its_leads PASSED [ 65%]
tests/test_followups.py::test_needs_lab_lead_on_the_first_line_of_variants_is_queued PASSED [ 68%]
tests/test_followups.py::test_verifier_without_transcript_is_checked_again_next_run PASSED [ 71%]
tests/test_followups.py::test_second_pass_in_the_queue_but_not_in_the_state_is_not_queued_again PASSED [ 74%]
tests/test_followups.py::test_summary_counts_second_passes_apart_and_one_go_lanes_left_out_of_redos PASSED [ 77%]
tests/test_followups.py::test_lab_lanes_run_on_neon_and_the_other_follow_ups_keep_their_models PASSED [ 80%]
tests/test_followups.py::test_model_counts_without_end_line_change_nothing PASSED [ 82%]
tests/test_followups.py::test_lock_is_released_when_a_run_stops_while_its_error_is_kept PASSED [ 85%]
tests/test_followups.py::test_run_closes_every_file_it_opens PASSED      [ 88%]
tests/test_followups.py::test_second_pass_in_the_queue_but_lost_from_the_state_is_written_back PASSED [ 91%]
tests/test_followups.py::test_one_go_ledger_noted_only_in_spotcheck_is_recorded PASSED [ 94%]
tests/test_followups.py::test_one_go_lane_noted_by_two_verifiers_counts_once PASSED [ 97%]
tests/test_followups.py::test_failed_write_leaves_no_temporary_file PASSED [100%]

============================== 35 passed in 4.68s ==============================
```

## The new tests fail without the changes

The arms are scratch copies under /srv/lanes/XEN-FOLLOWUPS-FIX2-20261221/arms/ on aws2, each with the script, the five
templates the tests copy, and the new test file.

On ORIG's code (the live code) the 24 old tests pass and all 11 new ones fail, each for the reason its change names:

```
/srv/lanes/XEN-FOLLOWUPS-FIX2-20261221/arms/orig/tests/test_followups.py:175: AssertionError: assert (False, 'XV-001\tXF44-0003\n') == (True, '')
/srv/lanes/XEN-FOLLOWUPS-FIX2-20261221/arms/orig/tests/test_followups.py:175: AssertionError: assert (False, 'XV-001\tXF44-0003\n') == (True, '')
/srv/lanes/XEN-FOLLOWUPS-FIX2-20261221/arms/orig/tests/test_followups.py:175: AssertionError: assert (False, 'XV-001\tXF44-0003\n') == (True, '')
/srv/lanes/XEN-FOLLOWUPS-FIX2-20261221/arms/orig/tests/test_followups.py:326: AssertionError: assert [('XL-001', '...pus-5-5 max')] == [('XL-001', '...pus-5-5 max')]
/srv/lanes/XEN-FOLLOWUPS-FIX2-20261221/arms/orig/tests/test_followups.py:334: AssertionError: assert (0 != 0)
/srv/lanes/XEN-FOLLOWUPS-FIX2-20261221/arms/orig/tests/test_followups.py:345: BlockingIOError: [Errno 11] Resource temporarily unavailable
/srv/lanes/XEN-FOLLOWUPS-FIX2-20261221/arms/orig/tests/test_followups.py:352: assert 'ResourceWarning' not in "Exception i...g='UTF-8'>\n"
/srv/lanes/XEN-FOLLOWUPS-FIX2-20261221/arms/orig/tests/test_followups.py:363: AssertionError: assert ({'XV-002S': ..., 'XV-002SS']) == ({'XV-002': '...2', 'XL-003'])
/srv/lanes/XEN-FOLLOWUPS-FIX2-20261221/arms/orig/tests/test_followups.py:374: AssertionError: assert '' == 'XV-001\tXF44-0005\n'
/srv/lanes/XEN-FOLLOWUPS-FIX2-20261221/arms/orig/tests/test_followups.py:384: AssertionError: assert 'FOLLOWUP-SUM...-not-redone=2' == 'FOLLOWUP-SUM...-not-redone=1'
/srv/lanes/XEN-FOLLOWUPS-FIX2-20261221/arms/orig/tests/test_followups.py:391: assert {PosixPath('/...ist.\n'), ...} == {PosixPath('/...ist.\n"), ...}
FAILED tests/test_followups.py::test_redo_row_is_redone_or_recorded_as_one_go[path-and-function-says-one-go]
FAILED tests/test_followups.py::test_redo_row_is_redone_or_recorded_as_one_go[function-with-parentheses-says-one-go]
FAILED tests/test_followups.py::test_redo_row_is_redone_or_recorded_as_one_go[ledger-check-missing-says-one-go]
FAILED tests/test_followups.py::test_lab_lanes_run_on_neon_and_the_other_follow_ups_keep_their_models
FAILED tests/test_followups.py::test_model_counts_without_end_line_change_nothing
FAILED tests/test_followups.py::test_lock_is_released_when_a_run_stops_while_its_error_is_kept
FAILED tests/test_followups.py::test_run_closes_every_file_it_opens - assert ...
FAILED tests/test_followups.py::test_second_pass_in_the_queue_but_lost_from_the_state_is_written_back
FAILED tests/test_followups.py::test_one_go_ledger_noted_only_in_spotcheck_is_recorded
FAILED tests/test_followups.py::test_one_go_lane_noted_by_two_verifiers_counts_once
FAILED tests/test_followups.py::test_failed_write_leaves_no_temporary_file - ...
11 failed, 24 passed in 4.59s
```

Then one mutation of the new code at a time, run against the tests that guard it:

| Mutation of the new code | Tests run | Result |
|---|---|---|
| M1 lab() returns the CLAUDE model again | lab-model test | red |
| M2 failure words back to \bfail | [ledger-check-missing-says-one-go], [ledger-check-failure] | red, green (the old rule still catches "failed") |
| M3 function pattern back to [A-Za-z_][A-Za-z0-9_]* | [path-and-function-says-one-go], [function-with-parentheses-says-one-go], [wrong-clean-row-says-one-go] | red, red, green |
| M4 END check in run() turned off | model-counts test, the old report test | red, red |
| M5 lock opened without the ExitStack | lock test, ResourceWarning test, the old concurrency test | red, red, green (the lock still serializes runs) |
| M6 queued_lanes() iterates a bare open() again | ResourceWarning test | red |
| M7 no backfill | backfill test, the old second-pass test | red, green |
| M8 ONEGO rows kept without the ONE_GO_RE check | SPOTCHECK test | red (the "none goes" row is recorded) |
| M9 awk prefilter on the whole row | SPOTCHECK test | green: Python still checks column 5 |
| M9c whole row sent as the reason, prefilter on column 5 | SPOTCHECK test | green: the prefilter still drops the comment line |
| M9d both | SPOTCHECK test | red (the comment line becomes a lane) |
| M10 not_redone a list again | double-count test, the old summary test | red, green |
| M11 no temporary-file cleanup | failed-write test | red |

M9 and M9c alone are equivalent mutants: the awk prefilter and the field Python checks both look only at the reason
column, so only breaking both changes the result. M9b (the whole row with its tabs as the reason) also went red, but
through the field-count check ("unexpected line in the report"), not through the comment line.

## The other commands and the ssh options

On scratch copies with the same templates, finders (seven chunks, among them the three special chunks X44-0078, X44-0025
and X43-0009 and the calibration chunk C-0001) and verifier (group 001 with an XFC lane, group R09 with -R and -R2 lanes)
give byte-identical stdout, stderr and prompt files with ORIG's code and the new code. lab 7 XV-001 X44-0001-01,V-001-02
writes a byte-identical prompt, and its queue line differs only in the model:

```
ORIG: XL-007 anthropic/claude-opus-5-5 max DIR/briefs/XL-007.prompt.md
new:  XL-007 ai-gateway/gemini/gemini-4-neon xhigh DIR/briefs/XL-007.prompt.md
```

ssh -G prints the configuration it would use and doesn't connect:

```
$ ssh -G -o BatchMode=yes -o ConnectTimeout=15 -o ControlMaster=no -o ControlPath=none -o ServerAliveInterval=30 -o ServerAliveCountMax=3 aws | grep -i -E '^(serveralive|controlmaster|controlpath|batchmode|connecttimeout)'
batchmode yes
controlmaster false
serveralivecountmax 3
serveraliveinterval 30
connecttimeout 15
```

## Read-only dry run in the sandbox

```
$ cd /srv/lanes/xenwave/orchestrator/followups-fix2 && XENWAVE_RUNNER_HOST=local python3 ledger/xenwave_prompts.py followups ledger/xenwave-chunks.tsv ledger/xenlab.queue ledger/xenwave.queue --dry-run
FOLLOWUP XL-043 /srv/lanes/xenwave/orchestrator/followups-fix2/ledger/briefs/XL-043.prompt.md
FOLLOWUP-SUMMARY labs=1 redo=0 second-pass=0 one-go-not-redone=155
```

It started at 09:48:55 UTC and exited 0 in 1.96 s, with empty stderr. All 137 files in ledger/
kept their inode, mtime, size and SHA-256, and no lock file appeared.

What each line means:

- FOLLOWUP XL-043: a lab lane for XV-049's three needs-lab leads, X43-0112-01, X43-0112-02 and X43-0112-03. XV-049
  wrote "done: 13 leads verified, 3 needs-lab, 0 redo" at 09:26:20 UTC, after the sandbox was copied, and no queued lab
  lane lists these leads. The highest lab lane in the queues and briefs is XL-042, so the new one is XL-043, and three
  leads fit one lane (four at most). A real run appends it to xenlab.queue with ai-gateway/gemini/gemini-4-neon xhigh
  (the scratch run below shows the line).
- labs=1: that lane.
- redo=0: the 104 REDO.tsv rows give 93 one-go pairs and 10 wrongly clean lanes, and all 10 already have their -R lane
  in the wave queue. XF44-0319-R and XV-R05, which the review's dry run queued, are in the sandbox queue now.
- second-pass=0: two finished verifiers had no model counts in the state, XV-049 and XV-R04. Their transcripts have 0
  Gemini turns (66 and 53 other turns), so neither needs a second pass.
- one-go-not-redone=155: 90 lanes whose one-go ledger a REDO.tsv row records, as before, plus 65 that only
  SPOTCHECK.tsv records. Those come from the verifiers on the updated CC template (XV-044 to XV-050, XV-R04 and
  XV-R05) and from XV-002B and XV-032S. XF43-0050 is in XV-032's REDO.tsv and in XV-032S's SPOTCHECK.tsv, and counts
  once. No lane is in two REDO.tsv files today, so counting lanes once doesn't change the 90. The one-go lanes XF43-0010,
  XF43-0091 and XF44-0319 are left out because they are redone.

## What a real run writes, on a scratch copy

Right after the dry run I ran the new code for real on a copy of the sandbox ledger (09:49:49 UTC), and ORIG's code as a
dry run on another copy (09:49:51 UTC), both against the same aws data (COPY stands for the copy's path). By then XV-001C
had finished: its STATUS, "done: 14 leads verified, 5 needs-lab, 0 redo", is from 09:49:51 UTC. So both runs saw two lab
lanes:

```
new code, real run:
FOLLOWUP XL-043 COPY/ledger/briefs/XL-043.prompt.md
FOLLOWUP XL-044 COPY/ledger/briefs/XL-044.prompt.md
FOLLOWUP-SUMMARY labs=2 redo=0 second-pass=0 one-go-not-redone=158

ORIG code, dry run:
FOLLOWUP XL-043 COPY/ledger/briefs/XL-043.prompt.md
FOLLOWUP XL-044 COPY/ledger/briefs/XL-044.prompt.md
FOLLOWUP-SUMMARY labs=2 redo=0 second-pass=0 one-go-not-redone=90
```

Lines the real run appended to xenlab.queue (xenwave.queue got none):

```
XL-043 ai-gateway/gemini/gemini-4-neon xhigh COPY/briefs/XL-043.prompt.md
XL-044 ai-gateway/gemini/gemini-4-neon xhigh COPY/briefs/XL-044.prompt.md
```

Here XL-043 holds XV-001C's variant lead V-001C-03 and XL-044 XV-049's three leads, because verifiers are taken in
sorted order. XV-001C's five other needs-lab leads already have lab lanes. XV-001C is the second pass of XV-001B in the
state, so it gets no model count of its own. Its SPOTCHECK.tsv adds three one-go lanes that no REDO.tsv lists
(XF44-0001, XF44-0008, XF44-0010), which makes 158. ORIG prints the same two lab lanes, but it would queue them on
Claude, and it counts 90 because it reads one-go ledgers only from REDO.tsv. The real run also cached the model counts of
XV-049 and XV-R04 in the state (second_pass unchanged) and took xenwave-onego.tsv from 93 to 162 rows (69 SPOTCHECK
pairs added, none removed).

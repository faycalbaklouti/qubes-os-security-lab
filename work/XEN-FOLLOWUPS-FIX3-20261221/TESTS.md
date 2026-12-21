# XEN-FOLLOWUPS-FIX3-20261221: tests

Everything below ran on aws2 (boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636) on 21 Dec 2026 between 10:25 and 10:41 UTC,
with Python 3.12.3, pytest 7.4.4 and OpenSSH 9.6p1. The code under test is the sandbox copy in
/srv/lanes/xenwave/orchestrator/followups-fix3/ledger/. The reads on aws (boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88) were read-only.

## Unit tests

tests/test_followups.py keeps the 35 tests of the second round byte for byte (the new file starts with the old file's
19,516 bytes) and adds 3 at the end, one per point (test_followups.diff: 41 lines added, none removed). They use the
same world fixture as the others: a fake runs directory, fake transcripts, both hosts local.

| Point | New test | What it shows |
|---|---|---|
| blocking | test_negated_one_go_in_spotcheck_is_not_recorded | Of five SPOTCHECK.tsv rows, the two whose reason negates "one go" stay out of xenwave-onego.tsv: XV-R03's live wording "not in one go by the brief's test", and "the ledger wasn't written in one go". The three true notes go in: "ledger written in one go, no clean rows", "No clean rows to sample (0 of 12), so every row was re-checked; ledger written in one go.", and "The index is not guest-controlled (ledger written in one go)", which has a "not" earlier in the row |
| non-blocking 1 | test_spotcheck_row_of_no_known_finder_lane_is_left_out_with_a_warning | A 5-column `# note` line, `NOT-A-LANE` and `XF44-0099` (a lane id of no chunk in the list), each saying "ledger written in one go", stay out of xenwave-onego.tsv and draw one `FOLLOWUP-WARNING XV-001:` line each; the valid row for XF44-0005 goes in |
| non-blocking 2 | test_finders_closes_the_chunks_file | `finders ... --ids X44-0001` under PYTHONWARNINGS=error::ResourceWarning exits 0 with empty stderr and prints its queue line |

```
$ cd /srv/lanes/xenwave/orchestrator/followups-fix3 && python3 -B -m pytest -p no:cacheprovider --basetemp=/tmp/xen-followups-fix3-pytest/final -v tests/test_followups.py
============================= test session starts ==============================
platform linux -- Python 3.12.3, pytest-7.4.4, pluggy-1.4.0 -- /usr/bin/python3
rootdir: /srv/lanes/xenwave/orchestrator/followups-fix3
plugins: mock-3.17.0
collecting ... collected 38 items

tests/test_followups.py::test_runner_failure_writes_nothing_and_a_rerun_queues_the_same_lanes PASSED [  2%]
tests/test_followups.py::test_blank_lines_and_comments_in_the_wave_queue PASSED [  5%]
tests/test_followups.py::test_finished_verifier_without_a_queue_line_gets_a_warning_and_no_second_pass PASSED [  7%]
tests/test_followups.py::test_redo_row_is_redone_or_recorded_as_one_go[ledger-check-failure] PASSED [ 10%]
tests/test_followups.py::test_redo_row_is_redone_or_recorded_as_one_go[one-go-only] PASSED [ 13%]
tests/test_followups.py::test_redo_row_is_redone_or_recorded_as_one_go[one-go-with-passing-ledger-check] PASSED [ 15%]
tests/test_followups.py::test_redo_row_is_redone_or_recorded_as_one_go[wrong-clean-row-says-one-go] PASSED [ 18%]
tests/test_followups.py::test_redo_row_is_redone_or_recorded_as_one_go[path-and-function-says-one-go] PASSED [ 21%]
tests/test_followups.py::test_redo_row_is_redone_or_recorded_as_one_go[function-with-parentheses-says-one-go] PASSED [ 23%]
tests/test_followups.py::test_redo_row_is_redone_or_recorded_as_one_go[ledger-check-missing-says-one-go] PASSED [ 26%]
tests/test_followups.py::test_tab_only_redo_line_is_ignored PASSED       [ 28%]
tests/test_followups.py::test_redo_of_a_calibration_lane PASSED          [ 31%]
tests/test_followups.py::test_redo_of_a_redo_lane_gets_lead_ids_of_its_own PASSED [ 34%]
tests/test_followups.py::test_queued_lab_prompt_without_a_lead_list_stops_the_run PASSED [ 36%]
tests/test_followups.py::test_second_run_without_new_data_writes_no_file_and_queues_nothing PASSED [ 39%]
tests/test_followups.py::test_report_without_end_line_changes_nothing PASSED [ 42%]
tests/test_followups.py::test_queue_files_without_a_trailing_newline PASSED [ 44%]
tests/test_followups.py::test_concurrent_runs_wait_for_each_other_and_queue_each_lane_once PASSED [ 47%]
tests/test_followups.py::test_verifier_is_processed_only_once_it_has_finished[STATUS] PASSED [ 50%]
tests/test_followups.py::test_verifier_is_processed_only_once_it_has_finished[SUMMARY.md] PASSED [ 52%]
tests/test_followups.py::test_status_done_without_colon_counts_as_done PASSED [ 55%]
tests/test_followups.py::test_dry_run_prints_what_a_real_run_queues_and_writes_nothing PASSED [ 57%]
tests/test_followups.py::test_lab_prompt_a_stopped_run_never_queued_does_not_hide_its_leads PASSED [ 60%]
tests/test_followups.py::test_needs_lab_lead_on_the_first_line_of_variants_is_queued PASSED [ 63%]
tests/test_followups.py::test_verifier_without_transcript_is_checked_again_next_run PASSED [ 65%]
tests/test_followups.py::test_second_pass_in_the_queue_but_not_in_the_state_is_not_queued_again PASSED [ 68%]
tests/test_followups.py::test_summary_counts_second_passes_apart_and_one_go_lanes_left_out_of_redos PASSED [ 71%]
tests/test_followups.py::test_lab_lanes_run_on_neon_and_the_other_follow_ups_keep_their_models PASSED [ 73%]
tests/test_followups.py::test_model_counts_without_end_line_change_nothing PASSED [ 76%]
tests/test_followups.py::test_lock_is_released_when_a_run_stops_while_its_error_is_kept PASSED [ 78%]
tests/test_followups.py::test_run_closes_every_file_it_opens PASSED      [ 81%]
tests/test_followups.py::test_second_pass_in_the_queue_but_lost_from_the_state_is_written_back PASSED [ 84%]
tests/test_followups.py::test_one_go_ledger_noted_only_in_spotcheck_is_recorded PASSED [ 86%]
tests/test_followups.py::test_one_go_lane_noted_by_two_verifiers_counts_once PASSED [ 89%]
tests/test_followups.py::test_failed_write_leaves_no_temporary_file PASSED [ 92%]
tests/test_followups.py::test_negated_one_go_in_spotcheck_is_not_recorded PASSED [ 94%]
tests/test_followups.py::test_spotcheck_row_of_no_known_finder_lane_is_left_out_with_a_warning PASSED [ 97%]
tests/test_followups.py::test_finders_closes_the_chunks_file PASSED      [100%]

============================== 38 passed in 5.12s ==============================
```

`-B` and `-p no:cacheprovider` keep pytest from writing `__pycache__` or `.pytest_cache` into the sandbox. Afterwards
the sandbox held no cache, lock or temporary file.

## The new tests fail without the changes

The arms are scratch copies under /srv/lanes/XEN-FOLLOWUPS-FIX3-20261221/arms/ on aws2, each with the script, the five
templates the tests copy, and the new test file. The whole test file ran in every arm.

On ORIG's code (the second round's code) the 35 old tests pass and the 3 new ones fail, each for the reason its point
names. For the lane test, the left side of the assertion ends with `XF44-0099`: all three unknown lanes were recorded.

```
test_negated_one_go_in_spotcheck_is_not_recorded:
E       AssertionError: assert 'XV-001\tXF44...\tXF44-0005\n' == 'XV-001\tXF44...\tXF44-0005\n'
E         + XV-001	XF44-0001
E         + XV-001	XF44-0002
tests/test_followups.py:409: AssertionError
test_spotcheck_row_of_no_known_finder_lane_is_left_out_with_a_warning:
E       AssertionError: assert 'XV-001\t# no...\tXF44-0099\n' == 'XV-001\tXF44-0005\n'
E         + XV-001	# note
E         + XV-001	NOT-A-LANE
E           XV-001	XF44-0005
tests/test_followups.py:422: AssertionError
test_finders_closes_the_chunks_file:
E       assert (0, "Exceptio...g='utf-8'>\n") == (0, '')
E         At index 1 diff: 'Exception ignored in: <_io.FileIO name=\'/tmp/xen-followups-fix3-pytest/orig/test_finders_closes_the_chunks0/ledger/xenwave-chunks.tsv\' mode=\'rb\' closefd=True>\nTracebac ...
E         
tests/test_followups.py:431: AssertionError
3 failed, 35 passed in 5.31s
```

Then one mutation of the new code at a time:

| Mutation of the new code | Result of the whole file |
|---|---|
| M1 ONEGO rows counted on `ONE_GO_RE` alone again | 1 failed, 37 passed: only the negation test, which records XF44-0001 and XF44-0002 |
| M2 `NEGATED_ONE_GO_RE` replaced by the review's example regex (a negation anywhere before "one go", up to the next `,` `;` `:` `.` or newline) | 1 failed, 37 passed: only the negation test, which drops XF44-0005 ("The index is not guest-controlled (ledger written in one go)") |
| M3 the lane check on ONEGO rows turned off (`if False:`) | 1 failed, 37 passed: only the lane test, which records `# note`, `NOT-A-LANE` and `XF44-0099` |
| M4 `finders` reads the chunks file with the bare `open()` again | 1 failed, 37 passed: only the finders test, with the ResourceWarning on stderr |

M2 shows what the negation test checks beyond the review's example: a true note with an earlier "not" stays one-go.

## finders gives the same output as ORIG

On scratch copies (arms/parity-orig and arms/parity-new) with their own templates, `finders ledger/xenwave-chunks.tsv`
over all 508 rows exits 0 with both codes, prints the same 497 lines with empty stderr, and writes the same 497 prompt
files byte for byte (the 11 data-only chunks get none). Under PYTHONWARNINGS=error::ResourceWarning, ORIG's code prints
`Exception ignored in: <_io.FileIO name='/srv/lanes/xenwave/orchestrator/followups-fix3/ledger/xenwave-chunks.tsv'
mode='rb' closefd=True>` on stderr; the new code prints nothing and the same stdout.

## The negation rule on the live rows

FOLLOWUP_SCRIPT's own report from aws at 10:25:34 UTC (read-only, 61 finished verifiers) has 254 ONEGO rows and 105
REDO rows, 93 of which mention one go.

| Rule for ONEGO rows | Rows kept | Pairs | Rows left out |
|---|---|---|---|
| second round (`ONE_GO_RE` only) | 254 | 79 | none |
| the review's example regex | 245 | 76 | XV-R03's 9 rows (lanes XF43-0010-R, XF44-0217-R, XF44-0249-R) |
| `NEGATED_ONE_GO_RE` (this change) | 245 | 76 | the same 9 rows |

All 245 kept rows contain the brief's words "ledger written in one go", and none of the 9 does. Neither negation rule
matches any of the 93 one-go REDO rows, and no ONEGO row names a lane outside the chunk list. 18 of the 245 true rows
have a negation earlier in the row, for example `multicall's defect, not this function's; ledger written in one go`.
The review's regex keeps them only because a `;` or `.` comes before the phrase; the new rule looks at most three plain
words back.

| Reason | This change | Review's example |
|---|---|---|
| not in one go by the brief's test (live, XV-R03) | negated | negated |
| ledger not written in one go | negated | negated |
| LEDGER.times spreads over 40 minutes, so the ledger wasn't written in one go | negated | negated |
| never written in one go | negated | negated |
| ledger written in one go, no clean rows (the review's) | one go | one go |
| no clean rows, ledger written in one go (the review's) | one go | one go |
| No clean rows to sample (0 of 12), so every row was re-checked; ledger written in one go. (the review's) | one go | one go |
| multicall's defect, not this function's; ledger written in one go (live, XV-002B) | one go | one go |
| The index is not guest-controlled (ledger written in one go) | one go | negated |
| not used under FRED - ledger written in one go | one go | negated |
| LEDGER.times not there so ledger written in one go | one go | negated |

## Read-only dry run in the sandbox

```
$ cd /srv/lanes/xenwave/orchestrator/followups-fix3 && XENWAVE_RUNNER_HOST=local python3 ledger/xenwave_prompts.py followups ledger/xenwave-chunks.tsv ledger/xenlab.queue ledger/xenwave.queue --dry-run
FOLLOWUP XL-043 /srv/lanes/xenwave/orchestrator/followups-fix3/ledger/briefs/XL-043.prompt.md
FOLLOWUP XL-044 /srv/lanes/xenwave/orchestrator/followups-fix3/ledger/briefs/XL-044.prompt.md
FOLLOWUP XL-045 /srv/lanes/xenwave/orchestrator/followups-fix3/ledger/briefs/XL-045.prompt.md
FOLLOWUP XL-046 /srv/lanes/xenwave/orchestrator/followups-fix3/ledger/briefs/XL-046.prompt.md
FOLLOWUP XL-047 /srv/lanes/xenwave/orchestrator/followups-fix3/ledger/briefs/XL-047.prompt.md
FOLLOWUP XF44-0117-R2 /srv/lanes/xenwave/orchestrator/followups-fix3/ledger/briefs/XF44-0117-R2.prompt.md
FOLLOWUP XV-R06 /srv/lanes/xenwave/orchestrator/followups-fix3/ledger/briefs/XV-R06.prompt.md
FOLLOWUP-SUMMARY labs=5 redo=2 second-pass=0 one-go-not-redone=165
```

It started at 10:35:38 UTC and exited 0 in 2.32 s, with empty stderr. All 137 files in ledger/ kept their inode,
mtime, size and SHA-256, and no lock file appeared. FOLLOWUP_SCRIPT's report, fetched read-only right before and right
after the run, was the same 558 lines both times. The explanation below is computed from that report separately from
the script, and gives the same seven lines and numbers.

What each line means:

- FOLLOWUP XL-043: a lab lane for XV-001C's variant lead V-001C-03. XV-001C finished at 09:49:51 UTC; its five other
  needs-lab leads already have lab lanes.
- FOLLOWUP XL-044: XV-007B's lead X44-0064-01. XV-007B, the second pass of XV-007, wrote "done: 38 leads verified, 4
  needs-lab, 0 redo" at 10:16:03 UTC, after the review's dry run. Its three other needs-lab leads already have lab
  lanes.
- FOLLOWUP XL-045: XV-049's three leads X43-0112-01, X43-0112-02 and X43-0112-03 (finished at 09:26:20 UTC).
- FOLLOWUP XL-046: XV-R02's lead X44-0117R-01. XV-R02 wrote "done: 5 leads verified, 1 needs-lab, 1 redo" at 10:13:59
  UTC.
- FOLLOWUP XL-047: XV-R03's lead X44-0249R-06 (finished at 09:56:21 UTC).

  The highest lab lane in the sandbox's queues and briefs is XL-042, verifiers are taken in sorted order, and a lane
  takes at most four leads, so the numbers run from XL-043 to XL-047. A real run appends them to xenlab.queue on
  ai-gateway/gemini/gemini-4-neon xhigh (the lab model test shows the model). At 10:37 UTC none of them had a lane dir
  on aws2 or aws.
- FOLLOWUP XF44-0117-R2: a redo of the redo lane XF44-0117-R. XV-R02's REDO.tsv says that lane marked
  hap_p2m_ga_to_gfn clean although the row "should have been a lead". A redo of an -R lane gets -R2. This lane is
  live already: it was started on aws2 at 10:15:13 UTC and was still writing its ledger at 10:37 UTC. The sandbox's
  xenwave.queue is a copy from before that, so only the dry run lists it. On the live ledger, whose queue holds the
  lane (inferred from its start), the follow-up step skips a redo whose lane is queued.
- FOLLOWUP XV-R06: the verifier for that redo. The highest redo verifier in the sandbox is XV-R05.
- labs=5: the five lab lanes.
- redo=2: the redo finder and its verifier. The other 10 lanes that verifiers found wrongly clean already have their
  redo lane in the sandbox queue.
- second-pass=0: six finished verifiers had no model counts in the state: XV-049, XV-R02, XV-R03, XV-R04, XV-SW01 and
  XV-SW02. Their transcripts on aws2 have 0 Gemini turns (66, 74, 64, 53, 124 and 185 other turns), so none needs a
  second pass. The other 55 are in the state, 50 with counts and 5 as second passes.
- one-go-not-redone=165: distinct one-go lanes that aren't redone. 89 are recorded only by a REDO.tsv row, 75 only by
  SPOTCHECK.tsv, and XF43-0050 by both (XV-032's REDO.tsv and XV-032S's SPOTCHECK.tsv). XF43-0010, XF43-0091 and
  XF44-0319 are left out because they are redone. With the second round's rule, the same report gives 168 (computed,
  not run): the 3 more are XV-R03's lanes XF43-0010-R, XF44-0217-R and XF44-0249-R, which the blocking point counted.
  Compared with the review's 162 at 10:05 UTC: XV-007B adds six one-go lanes that no other verifier lists (XF44-0058,
  XF44-0061, XF44-0062, XF44-0063, XF44-0066, XF44-0067), which makes 168 with the old rule, and the fix takes away
  the 3. XV-R02 and XV-SW02 list none. A real run would write 169 rows to xenwave-onego.tsv (93 pairs from REDO.tsv,
  76 from SPOTCHECK.tsv), where the old rule gives 172.

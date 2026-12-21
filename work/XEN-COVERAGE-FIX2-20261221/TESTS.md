# TESTS: xenwave_coverage.py, second review round (XEN-COVERAGE-FIX2-20261221)

All runs were on aws2 (`qubes-lab-aws2`, boot_id `e8ad5338-df7d-4ce8-b79d-67546ebeb636`), Python 3.12.3, pytest 7.4.4,
on 21 Dec 2026. During the real run the lab host `aws` had boot_id `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`.

## 1. Hermetic tests on the fixed collector: 58 passed

Command, in the sandbox (`/srv/lanes/xenwave/orchestrator/coverage-fix2/`):

```
python3 -B -m pytest -v -p no:cacheprovider tests/test_coverage.py
```

As in the first round, each test builds a fake orchestrator directory and a fake runs directory under `tmp_path` and
runs `python3 xenwave_coverage.py OUT_DIR` with `XENWAVE_LAB_HOST=local` and `XENWAVE_RUNS=<fake runs dir>`. Nothing
reaches aws. The only new switch is `COVERAGE_UNDER_TEST`: the directory the collector is copied from (default: the
sandbox), so the same file also runs against ORIG/.

```
============================= test session starts ==============================
platform linux -- Python 3.12.3, pytest-7.4.4, pluggy-1.4.0 -- /usr/bin/python3
rootdir: /srv/lanes/xenwave/orchestrator/coverage-fix2
plugins: mock-3.17.0
collecting ... collected 58 items

tests/test_coverage.py::test_consistent_lanes_give_no_problems_and_exit_0 PASSED [  1%]
tests/test_coverage.py::test_verifier_outside_the_queue_counts_for_its_groups_finder_lanes PASSED [  3%]
tests/test_coverage.py::test_finished_verifier_without_a_queue_group_is_reported PASSED [  5%]
tests/test_coverage.py::test_finished_second_pass_replaces_the_first_pass_variants_and_verdicts PASSED [  6%]
tests/test_coverage.py::test_finished_second_pass_spot_checks_replace_the_first_pass_ones PASSED [  8%]
tests/test_coverage.py::test_lead_left_without_a_verdict_by_a_finished_second_pass_is_reported PASSED [ 10%]
tests/test_coverage.py::test_verdict_is_cross_family_only_with_recorded_gemini_free_counts[no record] PASSED [ 12%]
tests/test_coverage.py::test_verdict_is_cross_family_only_with_recorded_gemini_free_counts[no turns counted] PASSED [ 13%]
tests/test_coverage.py::test_spot_checks_skip_comments_headers_placeholders_and_unfinished_lanes PASSED [ 15%]
tests/test_coverage.py::test_unusable_lab_report_fails_and_leaves_the_earlier_output[missing runs dir] PASSED [ 17%]
tests/test_coverage.py::test_unusable_lab_report_fails_and_leaves_the_earlier_output[empty runs dir] PASSED [ 18%]
tests/test_coverage.py::test_unusable_lab_report_fails_and_leaves_the_earlier_output[unreadable STATUS] PASSED [ 20%]
tests/test_coverage.py::test_two_verdicts_for_one_lead_in_one_lane_are_reported PASSED [ 22%]
tests/test_coverage.py::test_verdict_for_a_lead_its_finder_lanes_lack_is_reported PASSED [ 24%]
tests/test_coverage.py::test_verifier_of_a_calibration_lane_matches_its_leads PASSED [ 25%]
tests/test_coverage.py::test_variant_location_and_summary_come_from_its_lead_header PASSED [ 27%]
tests/test_coverage.py::test_lab_result_of_an_unfinished_lab_lane_is_ignored PASSED [ 29%]
tests/test_coverage.py::test_lab_result_written_as_a_heading_counts PASSED [ 31%]
tests/test_coverage.py::test_retried_lab_lane_with_a_suffix_counts PASSED [ 32%]
tests/test_coverage.py::test_lab_lane_is_not_attached_to_a_lead_without_a_verdict PASSED [ 34%]
tests/test_coverage.py::test_first_pass_lab_result_stays_with_its_lead_after_the_second_pass PASSED [ 36%]
tests/test_coverage.py::test_variant_of_a_replaced_pass_stays_when_a_lab_has_a_result_for_it PASSED [ 37%]
tests/test_coverage.py::test_lab_result_for_a_lead_no_row_has_is_reported PASSED [ 39%]
tests/test_coverage.py::test_lead_of_a_lab_blocked_on_hardware_shows_blocked PASSED [ 41%]
tests/test_coverage.py::test_two_results_for_one_lead_in_one_lab_are_reported PASSED [ 43%]
tests/test_coverage.py::test_finished_redo_ledger_replaces_the_chunks_function_counts PASSED [ 44%]
tests/test_coverage.py::test_leads_of_a_running_finder_stay_out PASSED   [ 46%]
tests/test_coverage.py::test_one_go_ledgers_come_from_the_finished_verifiers_redo_rows PASSED [ 48%]
tests/test_coverage.py::test_calibration_chunk_and_leads_stay_out_of_the_wave_counts PASSED [ 50%]
tests/test_coverage.py::test_leads_are_listed_in_lead_order PASSED       [ 51%]
tests/test_coverage.py::test_markdown_escapes_a_pipe_in_a_cell PASSED    [ 53%]
tests/test_coverage.py::test_markdown_names_the_pending_second_passes PASSED [ 55%]
tests/test_coverage.py::test_blank_line_in_the_chunk_table_is_ignored PASSED [ 56%]
tests/test_coverage.py::test_variant_takes_the_tree_and_class_of_its_verifiers_finder_lanes PASSED [ 58%]
tests/test_coverage.py::test_lab_line_is_read_as_the_lab_brief_writes_it[## LAB X44-0001-01: not reproduced-not-reproduced] PASSED [ 60%]
tests/test_coverage.py::test_lab_line_is_read_as_the_lab_brief_writes_it[## LAB X44-0001-01: reproduced.-reproduced] PASSED [ 62%]
tests/test_coverage.py::test_verdict_is_read_as_the_verifier_brief_writes_it[refuted.] PASSED [ 63%]
tests/test_coverage.py::test_verdict_is_read_as_the_verifier_brief_writes_it[**refuted**] PASSED [ 65%]
tests/test_coverage.py::test_ledger_verdict_with_punctuation_counts_as_its_word PASSED [ 67%]
tests/test_coverage.py::test_unknown_verdict_word_is_counted_as_unrecognized_and_reported PASSED [ 68%]
tests/test_coverage.py::test_unknown_lab_word_is_counted_as_unrecognized_and_reported PASSED [ 70%]
tests/test_coverage.py::test_unknown_ledger_word_is_counted_as_unrecognized_and_reported PASSED [ 72%]
tests/test_coverage.py::test_spot_check_rows_with_a_verifier_word_or_punctuation_count PASSED [ 74%]
tests/test_coverage.py::test_spot_check_rows_with_nothing_to_sample_give_no_problem PASSED [ 75%]
tests/test_coverage.py::test_repeated_bad_verdict_line_is_reported_once PASSED [ 77%]
tests/test_coverage.py::test_spot_check_row_with_an_unknown_verdict_is_reported PASSED [ 79%]
tests/test_coverage.py::test_plain_file_named_like_a_lane_is_skipped PASSED [ 81%]
tests/test_coverage.py::test_non_finder_lane_in_an_after_list_is_ignored PASSED [ 82%]
tests/test_coverage.py::test_second_different_lead_header_for_a_variant_is_reported PASSED [ 84%]
tests/test_coverage.py::test_newest_lab_lane_is_picked_by_number[labs running] PASSED [ 86%]
tests/test_coverage.py::test_newest_lab_lane_is_picked_by_number[labs finished] PASSED [ 87%]
tests/test_coverage.py::test_first_of_three_passes_takes_the_queue_line_of_the_last PASSED [ 89%]
tests/test_coverage.py::test_loop_in_the_second_pass_state_is_reported PASSED [ 91%]
tests/test_coverage.py::test_temporary_file_left_by_another_run_does_not_stop_this_one PASSED [ 93%]
tests/test_coverage.py::test_lab_report_of_the_wrong_shape_fails_without_a_traceback PASSED [ 94%]
tests/test_coverage.py::test_one_go_ledger_noted_in_a_spot_check_reason_counts[row is right; ledger written in one go-1] PASSED [ 96%]
tests/test_coverage.py::test_one_go_ledger_noted_in_a_spot_check_reason_counts[LEDGER.times in 8 batches, not one row per function; not in one go by the brief's test-0] PASSED [ 98%]
tests/test_coverage.py::test_redo_row_mentioning_one_go_without_the_briefs_words_is_no_one_go_flag PASSED [100%]

============================== 58 passed in 5.33s ==============================
```

## 2. The same tests on ORIG/: 23 failed, each for the point it names

ORIG/ is the first round's fixed collector. It already reads `XENWAVE_LAB_HOST` and `XENWAVE_RUNS`, so it ran
unchanged:

```
COVERAGE_UNDER_TEST=ORIG python3 -B -m pytest -q -p no:cacheprovider --tb=line -rf tests/test_coverage.py
```

```
.....................F............FFFFFFFFF.FFFFFFFFFFFF.F               [100%]
=================================== FAILURES ===================================
tests/test_coverage.py:135: AssertionError: V-002-01: []
tests/test_coverage.py:368: AssertionError: assert (0, 'not') == (0, 'not-reproduced')
tests/test_coverage.py:368: AssertionError: assert (0, 'reproduced.') == (0, 'reproduced')
tests/test_coverage.py:375: AssertionError: assert (0, 'refuted.') == (0, 'refuted')
tests/test_coverage.py:375: AssertionError: assert (0, '**refuted**') == (0, 'refuted')
tests/test_coverage.py:381: AssertionError: assert (0, {'clean':...eachable': 1}) == (0, {'clean':...eachable': 1})
tests/test_coverage.py:387: AssertionError: assert (0, 'refutd') == (2, 'unrecognized verdict')
tests/test_coverage.py:393: AssertionError: assert (0, 'inconclusive') == (2, 'unrecognized lab result')
tests/test_coverage.py:399: assert (0, None) == (2, 1)
tests/test_coverage.py:407: AssertionError: assert (0, {'agree':...'sampled': 4}) == (0, {'agree':...'sampled': 7})
tests/test_coverage.py:421: assert 0 == 1
tests/test_coverage.py:428: assert (0 == 2)
tests/test_coverage.py:433: AssertionError: assert 1 == 0
tests/test_coverage.py:97: AssertionError: Traceback (most recent call last):
tests/test_coverage.py:447: AssertionError: assert (0, 'xen/common/d.c:999') == (2, 'xen/common/d.c:400')
tests/test_coverage.py:457: AssertionError: assert 'XL-999' == 'XL-1000'
tests/test_coverage.py:457: AssertionError: assert 'XL-999' == 'XL-1000'
tests/test_coverage.py:466: AssertionError: assert (2, None) == (0, 'XV-077')
tests/test_coverage.py:474: assert (0 == 2)
tests/test_coverage.py:479: AssertionError: assert 1 == 0
tests/test_coverage.py:487: assert (1, True, False) == (1, False, False)
tests/test_coverage.py:497: AssertionError: assert 0 == 1
tests/test_coverage.py:504: AssertionError: assert 1 == 0
=========================== short test summary info ============================
FAILED tests/test_coverage.py::test_variant_of_a_replaced_pass_stays_when_a_lab_has_a_result_for_it
FAILED tests/test_coverage.py::test_lab_line_is_read_as_the_lab_brief_writes_it[## LAB X44-0001-01: not reproduced-not-reproduced]
FAILED tests/test_coverage.py::test_lab_line_is_read_as_the_lab_brief_writes_it[## LAB X44-0001-01: reproduced.-reproduced]
FAILED tests/test_coverage.py::test_verdict_is_read_as_the_verifier_brief_writes_it[refuted.]
FAILED tests/test_coverage.py::test_verdict_is_read_as_the_verifier_brief_writes_it[**refuted**]
FAILED tests/test_coverage.py::test_ledger_verdict_with_punctuation_counts_as_its_word
FAILED tests/test_coverage.py::test_unknown_verdict_word_is_counted_as_unrecognized_and_reported
FAILED tests/test_coverage.py::test_unknown_lab_word_is_counted_as_unrecognized_and_reported
FAILED tests/test_coverage.py::test_unknown_ledger_word_is_counted_as_unrecognized_and_reported
FAILED tests/test_coverage.py::test_spot_check_rows_with_a_verifier_word_or_punctuation_count
FAILED tests/test_coverage.py::test_repeated_bad_verdict_line_is_reported_once
FAILED tests/test_coverage.py::test_spot_check_row_with_an_unknown_verdict_is_reported
FAILED tests/test_coverage.py::test_plain_file_named_like_a_lane_is_skipped
FAILED tests/test_coverage.py::test_non_finder_lane_in_an_after_list_is_ignored
FAILED tests/test_coverage.py::test_second_different_lead_header_for_a_variant_is_reported
FAILED tests/test_coverage.py::test_newest_lab_lane_is_picked_by_number[labs running]
FAILED tests/test_coverage.py::test_newest_lab_lane_is_picked_by_number[labs finished]
FAILED tests/test_coverage.py::test_first_of_three_passes_takes_the_queue_line_of_the_last
FAILED tests/test_coverage.py::test_loop_in_the_second_pass_state_is_reported
FAILED tests/test_coverage.py::test_temporary_file_left_by_another_run_does_not_stop_this_one
FAILED tests/test_coverage.py::test_lab_report_of_the_wrong_shape_fails_without_a_traceback
FAILED tests/test_coverage.py::test_one_go_ledger_noted_in_a_spot_check_reason_counts[row is right; ledger written in one go-1]
FAILED tests/test_coverage.py::test_redo_row_mentioning_one_go_without_the_briefs_words_is_no_one_go_flag
23 failed, 35 passed in 5.51s
```

| review point | test | ORIG/ result |
|---|---|---|
| R1 | test_lab_line_is_read_as_the_lab_brief_writes_it [not reproduced] | lab result `not`, exit 0 |
| R1 | test_lab_line_is_read_as_the_lab_brief_writes_it [reproduced.] | `reproduced.`, so the reproduced lead is no finding |
| R1 | test_verdict_is_read_as_the_verifier_brief_writes_it [refuted.], [\*\*refuted\*\*] | verdict buckets `refuted.` and `**refuted**` |
| R1 | test_ledger_verdict_with_punctuation_counts_as_its_word | a `clean,` column next to `clean` |
| R1 | test_unknown_verdict_word_is_counted_as_unrecognized_and_reported | bucket `refutd`, exit 0 |
| R1 | test_unknown_lab_word_is_counted_as_unrecognized_and_reported | lab result `inconclusive`, exit 0 |
| R1 | test_unknown_ledger_word_is_counted_as_unrecognized_and_reported | a `maybe` column, exit 0 |
| R1 | test_repeated_bad_verdict_line_is_reported_once | nothing reported |
| R2 | test_spot_check_rows_with_a_verifier_word_or_punctuation_count | 4 sampled instead of 7: the `lead(code-note)`, `code-note` and `clean,` rows dropped, hiding 2 disagreements |
| R2 | test_spot_check_row_with_an_unknown_verdict_is_reported | row dropped, exit 0 |
| N1 | test_variant_of_a_replaced_pass_stays_when_a_lab_has_a_result_for_it | V-002-01 missing although XL-002 reproduced it |
| N2 | test_plain_file_named_like_a_lane_is_skipped | NotADirectoryError, exit 1 |
| N3 | test_non_finder_lane_in_an_after_list_is_ignored | TypeError traceback, exit 1 |
| N4 | test_second_different_lead_header_for_a_variant_is_reported | the second header's location, exit 0 |
| N5 | test_newest_lab_lane_is_picked_by_number [labs running], [labs finished] | XL-999 instead of XL-1000 |
| N6 | test_first_of_three_passes_takes_the_queue_line_of_the_last | XV-077 not placed, its verdict not counted |
| N6 | test_loop_in_the_second_pass_state_is_reported | exit 0: both passes of the loop dropped without a word |
| N7 | test_temporary_file_left_by_another_run_does_not_stop_this_one | exit 1 on another run's `coverage.json.tmp` |
| N7 | test_lab_report_of_the_wrong_shape_fails_without_a_traceback | TypeError traceback |
| N7 | test_one_go_ledger_noted_in_a_spot_check_reason_counts [ledger written in one go] | 0: SPOTCHECK.tsv reasons not read |
| N7 | test_redo_row_mentioning_one_go_without_the_briefs_words_is_no_one_go_flag | 1: a redo row saying "not written in one go" counted as one go |

The 35 tests that pass on ORIG/ are the first round's 32 unchanged tests and three keepers of rules that ORIG/ already
met or never needed:

- test_lab_result_for_a_lead_no_row_has_is_reported guards the first round's B8 rule (see section 4).
- test_spot_check_rows_with_nothing_to_sample_give_no_problem: ORIG/ skipped these rows silently, and the new code
  must skip them without reporting a problem.
- test_one_go_ledger_noted_in_a_spot_check_reason_counts ["not in one go by the brief's test"]: ORIG/ doesn't read
  these reasons at all.

## 3. Mutations: each keeper goes red

Each rule below was broken in a throwaway copy of the final collector (the edit was checked to occur exactly once),
and only its guarding test ran:

| mutation | test | result | failing assertion (line) |
|---|---|---|---|
| placeholder skip dropped | test_spot_check_rows_with_nothing_to_sample_give_no_problem | 1 failed, 57 deselected in 0.14s | 415: assert 2 == 0 |
| unshown lab result check dropped | test_lab_result_for_a_lead_no_row_has_is_reported | 1 failed, 57 deselected in 0.13s | 290: assert (0 == 2) |
| one-go phrase widened to 'one go' | test_one_go_ledger_noted_in_a_spot_check_reason_counts | 1 failed, 1 passed, 56 deselected in 0.23s | 497: AssertionError: assert 1 == 0 |
| problems not deduplicated | test_repeated_bad_verdict_line_is_reported_once | 1 failed, 57 deselected in 0.13s | 421: assert 2 == 1 |
| verifier words on spot rows not read as lead | test_spot_check_rows_with_a_verifier_word_or_punctuation_count | 1 failed, 57 deselected in 0.13s | 407: AssertionError: assert (2, {'agree':...'sampled': 6}) == (0, {'agree':...'sampled': 7}) |
| replaced passes never keep variants | test_variant_of_a_replaced_pass_stays_when_a_lab_has_a_result_for_it | 1 failed, 57 deselected in 0.13s | 135: AssertionError: V-002-01: [] |
| kept variant without a finished lab result | test_finished_second_pass_replaces_the_first_pass_variants_and_verdicts | 1 failed, 57 deselected in 0.15s | 163: AssertionError: assert (True, 'XV-002B') == (False, 'XV-002B') |

## 4. The first round's 33 tests

32 are unchanged and pass on both versions. One changed: test_lab_result_of_a_replaced_variant_is_reported asserted
that V-002-01's lab result is reported as not shown (exit 2) once XV-002B replaces XV-002. N1 changes exactly that,
so the test became test_variant_of_a_replaced_pass_stays_when_a_lab_has_a_result_for_it. The other rule it guarded, a
finished lab result that no row shows is reported, moved to test_lab_result_for_a_lead_no_row_has_is_reported. That
test passes on ORIG/ and goes red when the check is removed (section 3).

## 5. Real run against aws

Command, in the sandbox, with no `XENWAVE_*` variable set (host `aws`, runs dir
`/srv/qubes-lab/runs/completion-20261212`):

```
python3 -B xenwave_coverage.py real-run2
```

Started 2026-12-21T10:16:45Z, ended 10:16:48Z, exit status 2. Output:

```
{"verdicts": {"code-note": 516, "duplicate": 453, "needs-lab": 107, "confirmed-source": 12, "refuted": 88, "no verdict yet": 24}, "needs_lab": {"pending": 102, "reproduced": 5}, "spot_checks": {"sampled": 1353, "agree": 1345, "disagree": 8}} | findings 19 | second passes pending 5 | problems 3
PROBLEM: XV-R05 is finished, but no queue line lists its finder lanes: its verdicts are not counted
PROBLEM: XV-SW01 is finished, but no queue line lists its finder lanes: its verdicts are not counted
PROBLEM: XL-042 is finished, but no brief lists its leads: its results are not counted
```

Output files: `real-run2/coverage.json` and `real-run2/coverage.md`, copied to `real-run2/` in this record folder.

The collector reads STATUS, LEDGER.tsv, FINDINGS.md, VERIFY.md, VARIANTS.md, SPOTCHECK.tsv, REDO.tsv and LAB.md of
every XF*, XV-* and XL-* lane. These 1,842 files were streamed read-only from aws with tar right before the run, at
10:16:42Z, and right after it, at 10:16:48Z. The two copies are identical (`cmp` exit 0), so the run saw exactly
that data. On that copy, the fixed collector with `XENWAVE_LAB_HOST=local` gives the real run's coverage.json,
coverage.md, stdout and stderr byte for byte. It does so also after the last edit, which only wrapped lines. ORIG/ on
the same copy gives the middle column below, saved in `real-run2/orig-same-data/`.

The 3 problems come from the sandbox's inputs, not from the collector. XV-R05 and XV-SW01 finished, but the sandbox's
xenwave.queue is the 08:10Z copy, which has no line for them. XL-042 finished (blocked on hardware), but the sandbox's
briefs/ copy ends at XL-041. The 19 verifiers listed without model counts are lanes that the 08:20Z copy of
xenwave-secondpass.json has no counts for. With current copies of these files they would be counted.

The final run's coverage.json adds up. The verdicts add up to the 1,200 leads, and the needs-lab results to the 107
needs-lab verdicts. Cross-family True, False, unknown and no verdict make 742 + 149 + 285 + 24 = 1,200. The chunks are
505 wave chunks and 3 calibration chunks.

### Totals

| count | review run (09:28Z) | ORIG/, same data as the final run | fixed, final run (10:16Z) | why fixed differs from ORIG/ |
|---|---|---|---|---|
| leads | 1,197 | 1,198 | 1,200 | +2 variants of replaced passes with a lab result: V-002-01 (XL-003), V-009-02 (XL-004) (N1) |
| needs-lab | 112 | 105 | 107 | the same two (N1) |
| needs-lab reproduced / pending | 2 / 110 | 3 / 102 | 5 / 102 | the same two (N1) |
| findings | 17 | 17 | 19 | V-002-01, V-009-02 (N1) |
| cross-family True / False / unknown / no verdict | 742 / 242 / 165 / 48 | 742 / 147 / 285 / 24 | 742 / 149 / 285 / 24 | the two kept variants are False: XV-002 and XV-009 had Gemini turns |
| ledger written in one go | 90 | 89 | 164 | +75 chunks that newer briefs flag only in SPOTCHECK.tsv (N7) |
| spot checks sampled / agree / disagree | 1,307 / 1,300 / 7 | 1,353 / 1,345 / 8 | 1,353 / 1,345 / 8 | none: no row in today's data uses a form R2 reads differently |
| second passes pending | 9 | 5 | 5 | none |
| problems | 2 | 5 | 3 | the two "not shown" lab results of N1 are shown now |

Everything that differs between the review run and ORIG/ is new data between 09:28Z and 10:16Z:

- XV-001C, XV-007B, XV-009B and XV-032S finished and replaced XV-001B, XV-007, XV-009 and XV-032. So 9 pending
  second passes became 5, and verdicts moved from False to unknown, because the state copy has no model counts for
  the second passes;
- XV-R02, XV-R03 and XV-R04 finished, so `no verdict yet` fell from 48 to 24;
- XL-004 and XL-009 finished, adding X44-0078-03, X44-0322-01 and X44-0075-01 to the findings (and V-009-02, which
  only the fixed collector shows);
- with XV-001B replaced, V-001B-01 and V-001B-02 (confirmed-source variants without a lab lane) left the findings, and
  X44-0007-01 is code-note by XV-001C instead of confirmed-source by XV-001B;
- the eighth disagreement is XV-R02's row for XF44-0117-R `hap_p2m_ga_to_gfn` (clean, the verifier says lead).

Chunks whose ledger was written in one go, per class, on the same data:

| tree class | ORIG/ (REDO.tsv only) | fixed (REDO.tsv and SPOTCHECK.tsv) | change |
|---|---|---|---|
| r43 BOOT | 0 | 14 | +14 |
| r43 D0 | 15 | 16 | +1 |
| r43 G | 4 | 6 | +2 |
| r44 BOOT | 14 | 57 | +43 |
| r44 D0 | 49 | 49 | +0 |
| r44 G | 7 | 22 | +15 |

An independent recount from the raw files gives the fixed column exactly. It looks for the briefs' words in the
REDO.tsv and SPOTCHECK.tsv rows of the 54 verifiers that count, and maps them to the latest finished finder lane of
each chunk. REDO.tsv alone
gives the ORIG/ column. The 75 flags found only in SPOTCHECK.tsv come from XV-044 to XV-050, XV-001C, XV-002B, XV-007B,
XV-009B, XV-032S and XV-R04. The nine rows of XV-R03 that say "not in one go by the brief's test" are not counted.
They are about XF43-0010-R, XF44-0217-R and XF44-0249-R.

### The reviewer's manual spot checks (REVIEW.md, CHECK 2, part 3)

| reviewer's check | review | final run | difference and why |
|---|---|---|---|
| 1. second pass XV-002 -> XV-002B | XV-002 0 rows; XV-002B 26 (7 code-note, 13 duplicate, 4 refuted, 2 needs-lab), unknown; 31 spot rows; 9 pending | XV-002B 26, the same split, unknown; 31 spot rows (31 in the raw file); XV-002 1 row: V-002-01, needs-lab, XL-003 reproduced, replaced_by XV-002B, cross-family False; 5 pending | V-002-01 is back (N1); four more second passes finished |
| 2. variants of XV-003 and XV-001B | XV-003 5 (V-003-01 confirmed-source at `xen/common/sched/credit2.c:2664`, V-003-02 to -05 code-note); XV-001B 5, cross-family False | XV-003 the same 5, r44 G, cross-family True; XV-001B 0 rows; XV-001C's V-001C-01 to -06 (1 code-note, 4 duplicate, 1 needs-lab), unknown | XV-001C replaced XV-001B after the review. V-001B-03 and V-001B-04 have lab lanes (XL-002, XL-001) that haven't finished, so N1 doesn't keep them yet |
| 3. redo finders | 10 finished (r44 G 7, r43 G 1, r43 D0 1, r44 BOOT 1); XF44-0044-R's ledger replaces XF44-0044's; 48 `no verdict yet` | 10 finished, the same per class; r44 G functions 3,836 clean, 612 lead, 1,954 unreachable, 464 not-built, as in the review; 24 `no verdict yet`: XF44-0147-R 8, XF44-0044-R 6, XF44-0045-R 4, XF44-0053-R 1 (XV-R01 not finished), XF44-0319-R 5 (XV-R05 not in the queue copy) | XV-R02, XV-R03 and XV-R04 finished after the review |
| 4. lab lanes XL-003, XL-001, XL-002 | X44-0011-02, X44-0020-01 reproduced via XV-002B; V-002-01 reported as not shown; XL-001 and XL-002 pending on XV-001B's needs-lab leads | the same two, and V-002-01 shown with its result; XL-001 and XL-002 still unfinished: X44-0003-01 and -02 needs-lab and X44-0004-01 code-note by XV-001C carry XL-001; X44-0005-01, -03 and -04 needs-lab by XV-001C carry XL-002 | N1 for V-002-01. XV-001C's verdicts replace XV-001B's and the lab lanes stay through the earlier-pass lookup; X44-0004-01 keeps XL-001 because the lab was briefed when XV-001B called it needs-lab |
| 5. verifiers outside the queue | XV-001B via XV-001C; XV-PILOT-C via XV-PILOT, 10 verdicts (8 duplicate, 2 code-note), unknown; XV-R05 reported | XV-PILOT-C via XV-PILOT, the same 10, unknown; XV-R05 and XV-SW01 reported | XV-001B is replaced now. XV-SW01 finished after the review and has no line in the queue copy |
| 6. calibration chunks | 3 chunks; 75 clean, 9 lead, 13 unreachable, 1 not-built; 9 leads | the same | none |
| 7. one-go counts | 93 one-go REDO.tsv rows, 90 chunks | REDO.tsv alone: 92 finder lanes, 89 chunks (ORIG/); fixed: 164 chunks | 90 to 89: XV-032S replaced XV-032, whose REDO.tsv flagged XF43-0050, and XV-032S writes it only in SPOTCHECK.tsv. 89 to 164: N7 reads SPOTCHECK.tsv too |

The outside-queue lists were checked against the prompts on aws2: `XV-001B/prompt.md` names XF44-0001 to XF44-0010,
and `XV-PILOT-C/prompt.md` names XF44-0096, XF44-0140 and XF44-0085, not the XFC calibration lanes. XV-PILOT-C's
spot-check rows sample only those three lanes.

# TESTS: xenwave_coverage.py, third review round (XEN-COVERAGE-FIX3-20261221)

All runs were on aws2 (boot_id `e8ad5338-df7d-4ce8-b79d-67546ebeb636`), Python 3.12.3, pytest 7.4.4, on 21 Dec 2026.
During the real run the lab host aws had boot_id `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`. Every run below used these
files:

| file | SHA-256 | last edit |
|---|---|---|
| xenwave_coverage.py, fixed | `f68a3ddba8bd32fecddd4c79cb5603f111b67336bd8568f314321d868dfc6758` | 11:09Z |
| tests/test_coverage.py | `4c87be0216b9849b816f068a54bea7fedce0a7261b1ea585b39304642a8d959c` | 11:10Z |
| ORIG/xenwave_coverage.py, the second round's collector | `7443c0cd7f91379d3eab05663fec1fb2fbbe51963f8d523e7513ca463db95c29` | 10:22Z |

## 1. Hermetic tests on the fixed collector: 75 passed

Command, in the sandbox (`/srv/lanes/xenwave/orchestrator/coverage-fix3/`):

```
PYTHONDONTWRITEBYTECODE=1 python3 -B -m pytest -v -p no:cacheprovider tests/test_coverage.py
```

As in the earlier rounds, each test builds a fake orchestrator directory and a fake runs directory under `tmp_path`.
It then runs the collector on them with the host set to `local`, so nothing reaches aws. The second round's 58 cases are unchanged. The 17 new cases (11 test functions) follow them.

```
============================= test session starts ==============================
platform linux -- Python 3.12.3, pytest-7.4.4, pluggy-1.4.0 -- /usr/bin/python3
rootdir: /srv/lanes/xenwave/orchestrator/coverage-fix3
plugins: mock-3.17.0
collecting ... collected 75 items

tests/test_coverage.py::test_consistent_lanes_give_no_problems_and_exit_0 PASSED [  1%]
tests/test_coverage.py::test_verifier_outside_the_queue_counts_for_its_groups_finder_lanes PASSED [  2%]
tests/test_coverage.py::test_finished_verifier_without_a_queue_group_is_reported PASSED [  4%]
tests/test_coverage.py::test_finished_second_pass_replaces_the_first_pass_variants_and_verdicts PASSED [  5%]
tests/test_coverage.py::test_finished_second_pass_spot_checks_replace_the_first_pass_ones PASSED [  6%]
tests/test_coverage.py::test_lead_left_without_a_verdict_by_a_finished_second_pass_is_reported PASSED [  8%]
tests/test_coverage.py::test_verdict_is_cross_family_only_with_recorded_gemini_free_counts[no record] PASSED [  9%]
tests/test_coverage.py::test_verdict_is_cross_family_only_with_recorded_gemini_free_counts[no turns counted] PASSED [ 10%]
tests/test_coverage.py::test_spot_checks_skip_comments_headers_placeholders_and_unfinished_lanes PASSED [ 12%]
tests/test_coverage.py::test_unusable_lab_report_fails_and_leaves_the_earlier_output[missing runs dir] PASSED [ 13%]
tests/test_coverage.py::test_unusable_lab_report_fails_and_leaves_the_earlier_output[empty runs dir] PASSED [ 14%]
tests/test_coverage.py::test_unusable_lab_report_fails_and_leaves_the_earlier_output[unreadable STATUS] PASSED [ 16%]
tests/test_coverage.py::test_two_verdicts_for_one_lead_in_one_lane_are_reported PASSED [ 17%]
tests/test_coverage.py::test_verdict_for_a_lead_its_finder_lanes_lack_is_reported PASSED [ 18%]
tests/test_coverage.py::test_verifier_of_a_calibration_lane_matches_its_leads PASSED [ 20%]
tests/test_coverage.py::test_variant_location_and_summary_come_from_its_lead_header PASSED [ 21%]
tests/test_coverage.py::test_lab_result_of_an_unfinished_lab_lane_is_ignored PASSED [ 22%]
tests/test_coverage.py::test_lab_result_written_as_a_heading_counts PASSED [ 24%]
tests/test_coverage.py::test_retried_lab_lane_with_a_suffix_counts PASSED [ 25%]
tests/test_coverage.py::test_lab_lane_is_not_attached_to_a_lead_without_a_verdict PASSED [ 26%]
tests/test_coverage.py::test_first_pass_lab_result_stays_with_its_lead_after_the_second_pass PASSED [ 28%]
tests/test_coverage.py::test_variant_of_a_replaced_pass_stays_when_a_lab_has_a_result_for_it PASSED [ 29%]
tests/test_coverage.py::test_lab_result_for_a_lead_no_row_has_is_reported PASSED [ 30%]
tests/test_coverage.py::test_lead_of_a_lab_blocked_on_hardware_shows_blocked PASSED [ 32%]
tests/test_coverage.py::test_two_results_for_one_lead_in_one_lab_are_reported PASSED [ 33%]
tests/test_coverage.py::test_finished_redo_ledger_replaces_the_chunks_function_counts PASSED [ 34%]
tests/test_coverage.py::test_leads_of_a_running_finder_stay_out PASSED   [ 36%]
tests/test_coverage.py::test_one_go_ledgers_come_from_the_finished_verifiers_redo_rows PASSED [ 37%]
tests/test_coverage.py::test_calibration_chunk_and_leads_stay_out_of_the_wave_counts PASSED [ 38%]
tests/test_coverage.py::test_leads_are_listed_in_lead_order PASSED       [ 40%]
tests/test_coverage.py::test_markdown_escapes_a_pipe_in_a_cell PASSED    [ 41%]
tests/test_coverage.py::test_markdown_names_the_pending_second_passes PASSED [ 42%]
tests/test_coverage.py::test_blank_line_in_the_chunk_table_is_ignored PASSED [ 44%]
tests/test_coverage.py::test_variant_takes_the_tree_and_class_of_its_verifiers_finder_lanes PASSED [ 45%]
tests/test_coverage.py::test_lab_line_is_read_as_the_lab_brief_writes_it[## LAB X44-0001-01: not reproduced-not-reproduced] PASSED [ 46%]
tests/test_coverage.py::test_lab_line_is_read_as_the_lab_brief_writes_it[## LAB X44-0001-01: reproduced.-reproduced] PASSED [ 48%]
tests/test_coverage.py::test_verdict_is_read_as_the_verifier_brief_writes_it[refuted.] PASSED [ 49%]
tests/test_coverage.py::test_verdict_is_read_as_the_verifier_brief_writes_it[**refuted**] PASSED [ 50%]
tests/test_coverage.py::test_ledger_verdict_with_punctuation_counts_as_its_word PASSED [ 52%]
tests/test_coverage.py::test_unknown_verdict_word_is_counted_as_unrecognized_and_reported PASSED [ 53%]
tests/test_coverage.py::test_unknown_lab_word_is_counted_as_unrecognized_and_reported PASSED [ 54%]
tests/test_coverage.py::test_unknown_ledger_word_is_counted_as_unrecognized_and_reported PASSED [ 56%]
tests/test_coverage.py::test_spot_check_rows_with_a_verifier_word_or_punctuation_count PASSED [ 57%]
tests/test_coverage.py::test_spot_check_rows_with_nothing_to_sample_give_no_problem PASSED [ 58%]
tests/test_coverage.py::test_repeated_bad_verdict_line_is_reported_once PASSED [ 60%]
tests/test_coverage.py::test_spot_check_row_with_an_unknown_verdict_is_reported PASSED [ 61%]
tests/test_coverage.py::test_plain_file_named_like_a_lane_is_skipped PASSED [ 62%]
tests/test_coverage.py::test_non_finder_lane_in_an_after_list_is_ignored PASSED [ 64%]
tests/test_coverage.py::test_second_different_lead_header_for_a_variant_is_reported PASSED [ 65%]
tests/test_coverage.py::test_newest_lab_lane_is_picked_by_number[labs running] PASSED [ 66%]
tests/test_coverage.py::test_newest_lab_lane_is_picked_by_number[labs finished] PASSED [ 68%]
tests/test_coverage.py::test_first_of_three_passes_takes_the_queue_line_of_the_last PASSED [ 69%]
tests/test_coverage.py::test_loop_in_the_second_pass_state_is_reported PASSED [ 70%]
tests/test_coverage.py::test_temporary_file_left_by_another_run_does_not_stop_this_one PASSED [ 72%]
tests/test_coverage.py::test_lab_report_of_the_wrong_shape_fails_without_a_traceback PASSED [ 73%]
tests/test_coverage.py::test_one_go_ledger_noted_in_a_spot_check_reason_counts[row is right; ledger written in one go-1] PASSED [ 74%]
tests/test_coverage.py::test_one_go_ledger_noted_in_a_spot_check_reason_counts[LEDGER.times in 8 batches, not one row per function; not in one go by the brief's test-0] PASSED [ 76%]
tests/test_coverage.py::test_redo_row_mentioning_one_go_without_the_briefs_words_is_no_one_go_flag PASSED [ 77%]
tests/test_coverage.py::test_variant_of_a_replaced_pass_leaves_when_its_only_lab_lane_was_blocked PASSED [ 78%]
tests/test_coverage.py::test_lab_lane_briefed_after_a_blocked_one_decides_the_result[replacement running] PASSED [ 80%]
tests/test_coverage.py::test_lab_lane_briefed_after_a_blocked_one_decides_the_result[replacement blocked too] PASSED [ 81%]
tests/test_coverage.py::test_lab_lane_briefed_after_a_blocked_one_decides_the_result[replacement reproduced] PASSED [ 82%]
tests/test_coverage.py::test_variant_sweep_lane_counts_its_own_variants[no after list] PASSED [ 84%]
tests/test_coverage.py::test_variant_sweep_lane_counts_its_own_variants[after list of verifiers] PASSED [ 85%]
tests/test_coverage.py::test_lab_lane_named_without_a_number_is_read PASSED [ 86%]
tests/test_coverage.py::test_lab_word_is_read_whole[not  reproduced-0-not-reproduced] PASSED [ 88%]
tests/test_coverage.py::test_lab_word_is_read_whole[reproduced2-2-unrecognized lab result] PASSED [ 89%]
tests/test_coverage.py::test_negated_one_go_words_are_no_one_go_flag PASSED [ 90%]
tests/test_coverage.py::test_one_go_words_in_a_fourth_redo_column_count PASSED [ 92%]
tests/test_coverage.py::test_variant_id_reused_by_the_second_pass_is_one_lead PASSED [ 93%]
tests/test_coverage.py::test_second_pass_outside_the_queue_takes_the_queue_line_of_the_pass_it_replaced PASSED [ 94%]
tests/test_coverage.py::test_lab_results_of_leads_with_another_verdict_are_counted_apart PASSED [ 96%]
tests/test_coverage.py::test_incomplete_model_record_is_family_unknown_and_reported[no gemini count] PASSED [ 97%]
tests/test_coverage.py::test_incomplete_model_record_is_family_unknown_and_reported[gemini count not a number] PASSED [ 98%]
tests/test_coverage.py::test_incomplete_model_record_is_family_unknown_and_reported[not a record] PASSED [100%]

============================== 75 passed in 6.64s ==============================
```

## 2. The same tests on ORIG/: 14 failed, each for the point it names

```
COVERAGE_UNDER_TEST=ORIG PYTHONDONTWRITEBYTECODE=1 python3 -B -m pytest -q -p no:cacheprovider --tb=line -rf tests/test_coverage.py
```

```
..........................................................FF..F.FFFFFFFF [ 96%]
FFF                                                                      [100%]
=================================== FAILURES ===================================
/srv/lanes/xenwave/orchestrator/coverage-fix3/tests/test_coverage.py:516: AssertionError: assert (0, True, 'bl...produced': 1}) == (0, False, 'b...produced': 1})
/srv/lanes/xenwave/orchestrator/coverage-fix3/tests/test_coverage.py:531: AssertionError: assert ('XL-002', 'blocked') == ('XL-050', None)
/srv/lanes/xenwave/orchestrator/coverage-fix3/tests/test_coverage.py:135: AssertionError: V-SW01-01: []
/srv/lanes/xenwave/orchestrator/coverage-fix3/tests/test_coverage.py:97: AssertionError: Traceback (most recent call last):
/srv/lanes/xenwave/orchestrator/coverage-fix3/tests/test_coverage.py:556: AssertionError: assert (2, 'unrecognized lab result') == (0, 'not-reproduced')
/srv/lanes/xenwave/orchestrator/coverage-fix3/tests/test_coverage.py:556: AssertionError: assert (0, 'reproduced') == (2, 'unrecognized lab result')
/srv/lanes/xenwave/orchestrator/coverage-fix3/tests/test_coverage.py:563: AssertionError: assert 1 == 0
/srv/lanes/xenwave/orchestrator/coverage-fix3/tests/test_coverage.py:570: AssertionError: assert 0 == 1
/srv/lanes/xenwave/orchestrator/coverage-fix3/tests/test_coverage.py:135: AssertionError: V-002-01: [{'finder': None, 'lead': 'V-002-01', 'where': 'xen/common/d.c:400', 'summary': 'first-pass variant', 'tree': 'r44', 'class': 'G', 'replaced_by': 'XV-002B', 'verdict': 'needs-lab', 'verifier': 'XV-002', 'cross_family': False, 'lab_lane': 'XL-002', 'lab': 'reproduced'}, {'finder': None, 'lead': 'V-002-01', 'where': 'xen/common/d.c:400', 'summary': 'the first-pass variant, found again', 'tree': 'r44', 'class': 'G', 'replaced_by': None, 'verdict': 'needs-lab', 'verifier': 'XV-002B', 'cross_family': 'unknown', 'lab_lane': 'XL-002', 'lab': 'reproduced'}]
/srv/lanes/xenwave/orchestrator/coverage-fix3/tests/test_coverage.py:589: AssertionError: assert (2, None) == (0, 'XV-005-S2')
/srv/lanes/xenwave/orchestrator/coverage-fix3/tests/test_coverage.py:596: AssertionError: assert (0, {'pending...ed': 1}, None) == (0, {'pending...produced': 1})
/srv/lanes/xenwave/orchestrator/coverage-fix3/tests/test_coverage.py:606: AssertionError: assert (0, True) == (2, 'unknown')
/srv/lanes/xenwave/orchestrator/coverage-fix3/tests/test_coverage.py:97: AssertionError: Traceback (most recent call last):
/srv/lanes/xenwave/orchestrator/coverage-fix3/tests/test_coverage.py:97: AssertionError: Traceback (most recent call last):
=========================== short test summary info ============================
FAILED tests/test_coverage.py::test_variant_of_a_replaced_pass_leaves_when_its_only_lab_lane_was_blocked
FAILED tests/test_coverage.py::test_lab_lane_briefed_after_a_blocked_one_decides_the_result[replacement running]
FAILED tests/test_coverage.py::test_variant_sweep_lane_counts_its_own_variants[no after list]
FAILED tests/test_coverage.py::test_lab_lane_named_without_a_number_is_read
FAILED tests/test_coverage.py::test_lab_word_is_read_whole[not  reproduced-0-not-reproduced]
FAILED tests/test_coverage.py::test_lab_word_is_read_whole[reproduced2-2-unrecognized lab result]
FAILED tests/test_coverage.py::test_negated_one_go_words_are_no_one_go_flag
FAILED tests/test_coverage.py::test_one_go_words_in_a_fourth_redo_column_count
FAILED tests/test_coverage.py::test_variant_id_reused_by_the_second_pass_is_one_lead
FAILED tests/test_coverage.py::test_second_pass_outside_the_queue_takes_the_queue_line_of_the_pass_it_replaced
FAILED tests/test_coverage.py::test_lab_results_of_leads_with_another_verdict_are_counted_apart
FAILED tests/test_coverage.py::test_incomplete_model_record_is_family_unknown_and_reported[no gemini count]
FAILED tests/test_coverage.py::test_incomplete_model_record_is_family_unknown_and_reported[gemini count not a number]
FAILED tests/test_coverage.py::test_incomplete_model_record_is_family_unknown_and_reported[not a record]
14 failed, 61 passed in 6.65s
```

The second round's 58 cases all pass on ORIG/. A rerun of the three traceback cases with `--tb=short` shows these
errors, in order. The first comes from `lab_order()`, the other two from `cross_family()`:

```
TypeError: 'NoneType' object is not subscriptable
TypeError: '>' not supported between instances of 'NoneType' and 'int'
AttributeError: 'str' object has no attribute 'get'
```

| review point | test [case] | ORIG/ result |
|---|---|---|
| B1 | test_variant_of_a_replaced_pass_leaves_when_its_only_lab_lane_was_blocked | V-002-01 is back with lab `blocked`, so 2 needs-lab leads count as blocked |
| B1 | test_lab_lane_briefed_after_a_blocked_one_decides_the_result [replacement running] | XL-002 `blocked` instead of XL-050 pending |
| N1 | test_variant_sweep_lane_counts_its_own_variants [no after list] | V-SW01-01 missing, exit 2 |
| N2 | test_lab_lane_named_without_a_number_is_read | traceback, exit 1 |
| N3 | test_lab_word_is_read_whole [not  reproduced] | `unrecognized lab result`, exit 2 |
| N3 | test_lab_word_is_read_whole [reproduced2] | `reproduced`, exit 0 |
| N4 | test_negated_one_go_words_are_no_one_go_flag | 1 one-go chunk from "not a ledger written in one go" |
| N4 | test_one_go_words_in_a_fourth_redo_column_count | 0: the fourth column is dropped |
| N5 | test_variant_id_reused_by_the_second_pass_is_one_lead | two V-002-01 rows |
| N5 | test_second_pass_outside_the_queue_takes_the_queue_line_of_the_pass_it_replaced | XV-005-S2 not counted, exit 2 |
| N6 | test_lab_results_of_leads_with_another_verdict_are_counted_apart | no `lab_other_verdicts` |
| brief, cross-family | test_incomplete_model_record_is_family_unknown_and_reported [no gemini count] | cross-family True, exit 0 |
| brief, cross-family | same test [gemini count not a number], [not a record] | traceback, exit 1 |

Three new cases pass on ORIG/ on purpose, because they pin behavior the fix must keep:

- test_lab_lane_briefed_after_a_blocked_one_decides_the_result [replacement blocked too] and [replacement reproduced].
  Once the newer lab lane finishes, its result counts. They catch a fix that makes every lead without a definite result
  pending, or lets a blocked lane override a result (section 3).
- test_variant_sweep_lane_counts_its_own_variants [after list of verifiers]. This is the form the live queue uses for
  XV-SW01 and XV-SW02, and ORIG/ already counts it.

## 3. Mutations: each new rule has a test that goes red

Each rule was broken in a copy of the final collector under `scratch/mutant/` (the edit was checked to occur exactly
once, and the copy to differ from the final file). Only the guarding tests ran, with `COVERAGE_UNDER_TEST` set to that
copy. The sandbox file kept its SHA-256.

| mutation | tests run | result | failing assertion |
|---|---|---|---|
| a blocked result counts as tested (`lab_tested()`) | the B1 leave test | 1 failed | 516: V-002-01 back (`True` for "in leads") |
| a leaving variant's blocked entries not marked shown | the B1 leave test | 1 failed | 516: exit 2 instead of 0 |
| no definite result always means pending (`lab()`) | the B1 decide test, the hardware-blocked test | 2 failed, 2 passed | 296 and 531: `None` instead of `blocked` |
| a blocked result counts like a definite one (`lab()`) | the B1 decide test, the retry and hardware tests | 2 failed, 3 passed | 531: XL-002 `blocked`, and `conflicting lab results` instead of `reproduced` |
| queue lines without `after=` skipped again | the sweep test | 1 failed, 1 passed | 135: V-SW01-01 missing |
| a reused variant id not checked | the reuse test | 1 failed | 135: two V-002-01 rows |
| a bad model record dropped without a problem | the record test, the second round's cross-family test | 3 failed, 2 passed | 606: exit 0 instead of 2 |

## 4. Real run against aws

Command, in the sandbox, with no override set, so the host is aws and the runs dir the default:

```
PYTHONDONTWRITEBYTECODE=1 python3 -B xenwave_coverage.py real-run3
```

Started 2026-12-21T11:13:21Z, ended 11:13:23Z, exit status 2. Output:

```
{"verdicts": {"code-note": 516, "duplicate": 453, "needs-lab": 107, "confirmed-source": 12, "refuted": 88, "no verdict yet": 32}, "needs_lab": {"pending": 96, "reproduced": 7, "blocked": 4}, "spot_checks": {"sampled": 1353, "agree": 1345, "disagree": 8}} | findings 21 | second passes pending 5 | problems 4
PROBLEM: XV-R05 is finished, but no queue line lists its finder lanes: its verdicts are not counted
PROBLEM: XV-SW01 is finished, but no queue line lists its finder lanes: its verdicts are not counted
PROBLEM: XV-SW02 is finished, but no queue line lists its finder lanes: its verdicts are not counted
PROBLEM: XL-042 is finished, but no brief lists its leads: its results are not counted
```

Tar streamed the lane files read-only from aws at 11:13:18Z, right before the run, and again at 11:13:23Z, right after
it. They are the STATUS, LEDGER.tsv, FINDINGS.md, VERIFY.md, VARIANTS.md, SPOTCHECK.tsv, REDO.tsv and LAB.md files of
every XF*, XV-* and XL-* lane, 1,853 in all. The two archives are identical, so the run saw exactly that data. On that
copy, the fixed collector with `XENWAVE_LAB_HOST=local` gives the real run's coverage.json, coverage.md, stdout and
stderr byte for byte.

The 4 problems are the same as in the run of the review. They come from the input copies in the sandbox, not from the
collector. Its xenwave.queue is the 08:10Z copy, which has no line for XV-R05, XV-SW01 or XV-SW02. Its briefs/ copy ends
at XL-041, so XL-042 has no brief.

The output adds up. The verdicts add up to the 1,208 leads, and the needs-lab results to the 107 needs-lab verdicts.
Cross-family True, False, unknown and no verdict make 742 + 149 + 285 + 32 = 1,208. The chunks are 505 wave chunks and
3 calibration chunks.

## 5. ORIG/ on the same data, and both collectors with the newest input copies

Three replays ran on the same snapshot with `XENWAVE_LAB_HOST=local`. They used ORIG/ with the sandbox's inputs, and
both collectors with the newest input copies on aws2. Those copies are the ones given to the followups-fix3 lane at
09:22Z (`followups-fix3/ORIG/`): queue 08:57Z, briefs up to XL-042, second-pass state 09:22Z. The sandbox's own inputs
were not changed.

| count | review run | ORIG/, same data | fixed, real run | fixed, newest inputs | ORIG/, newest inputs |
|---|---|---|---|---|---|
| leads | 1,201 | 1,209 | 1,208 | 1,220 | 1,221 |
| needs-lab | 108 | 108 | 107 | 107 | 108 |
| needs-lab blocked / pending / reproduced | 5 / 96 / 7 | 5 / 96 / 7 | 4 / 96 / 7 | 6 / 93 / 8 | 7 / 93 / 8 |
| no verdict yet | 24 | 32 | 32 | 27 | 27 |
| findings | 21 | 21 | 21 | 22 | 22 |
| cross-family True / False / unknown / none | 742 / 150 / 285 / 24 | 742 / 150 / 285 / 32 | 742 / 149 / 285 / 32 | 865 / 149 / 179 / 27 | 865 / 150 / 179 / 27 |
| spot checks sampled / agree / disagree | 1,353 / 1,345 / 8 | the same | the same | 1,359 / 1,351 / 8 | 1,359 / 1,351 / 8 |
| ledger written in one go | 164 | 164 | 164 | 165 | 165 |
| problems | 4 | 4 | 4 | 0 | 0 |

What the columns show:

- Fixed against ORIG/ on the same data: one lead row differs, V-001B-03 (XV-001B, `xen/common/domctl.c:421`, lab
  `blocked` through XL-002). ORIG/ shows it, the fixed collector doesn't (B1). I compared all other lead rows one by
  one and found no difference. The summary gains one key, `lab_other_verdicts`, and loses none. Both outputs have the
  same top-level keys.
- Review run to now: XF44-0117-R2, a second redo of chunk X44-0117, finished after the review (`done: 43 functions, 8
  leads`). No queue line in either copy names it, so its 8 leads have no verdict yet: 1,201 - 1 + 8 = 1,208.
- Newest inputs: XV-R05, XV-SW01, XV-SW02 and XL-042 now count. XV-R05 adds 5 leads and 2 variants, all cross-family
  True, because its record shows 0 Gemini and 45 other turns. XV-SW01 adds 4 variants and XV-SW02 adds 6. XL-042
  reproduced X44-0343-01, and -02 and -03 are blocked on hardware. The newer state has model counts for XV-040, XV-042 to XV-048 and XV-050, which moves 116 verdicts from
  unknown to True. With XV-R05's 7, True grows by 123. XV-R05's 6 SPOTCHECK.tsv rows add 6 spot checks. Three of them flag XF44-0319-R as written in one
  go, so r44 BOOT goes from 57 to 58.
- ORIG/ with the newest inputs counts XV-SW01 and XV-SW02 as well, with exit 0. Their live queue lines have `after=`
  lists of verifier lanes, which ORIG/ already reads as covering no finder lanes. So the review's N1 failure needs the
  stale queue copy. The new N1 case covers a line without `after=` (section 2).

## 6. The reviewer's manual spot checks (REVIEW.md, CHECK 2, part 3)

| reviewer's check | review | this run | difference and why |
|---|---|---|---|
| 1. second passes | XV-001C 20 (6 code-note, 1 confirmed-source, 7 duplicate, 6 needs-lab), XV-002B 26 (7 code-note, 13 duplicate, 2 needs-lab, 4 refuted), XV-007B 41 (28 code-note, 7 duplicate, 4 needs-lab, 2 refuted), XV-009B 16 (12 code-note, 4 duplicate), XV-032S 17 (1 code-note, 12 duplicate, 4 refuted), all unknown; 5 pending; replaced passes keep V-001B-03, V-002-01, V-009-02 | the same five counts and splits, all unknown; pending XV-008, XV-011, XV-015, XV-016, XV-026; replaced passes keep V-002-01 and V-009-02 | V-001B-03 is gone (B1) |
| 2. variants | XV-001C's 6 and XV-003's 5 match the raw files on where, summary, verdict, r44, G; V-002-01 and V-009-02 kept with their labs; V-001B-03 wrongly kept next to V-001C-03 | all 11 rows match the raw LEAD headers again; V-002-01 (`compat/memory.c:213`, XL-003 reproduced) and V-009-02 (`cpu/hygon.c:40`, XL-004 reproduced) kept, replaced_by XV-002B and XV-009B; only V-001C-03 at `domctl.c:421` | B1 |
| 3. redo finders | 10 redone chunks (r43 D0 1, r43 G 1, r44 BOOT 1, r44 G 7); 24 `no verdict yet` from XF44-0044-R 6, -0045-R 4, -0053-R 1, -0147-R 8, -0319-R 5; XV-R02 6, XV-R03 16, XV-R04 4; r43 D0 one-go 16 of 16 | the same 10 per class; 32 `no verdict yet`: the same five lanes and XF44-0117-R2 8; XV-R02 6, XV-R03 16, XV-R04 4; r43 D0 16 of 16 | XF44-0117-R2 finished after the review. Its chunk was already redone, so the redone counts stay |
| 4. lab lanes | XL-003 3 reproduced; XL-004 3 reproduced, 1 blocked; XL-005 2 reproduced, 1 blocked; XL-009 1 reproduced; 9 reproduced in the findings (7 needs-lab, 2 code-note); XL-002 fires B1; XL-042 reported | the same results and the same 9 (7 needs-lab, 2 code-note); X44-0005-01, -03 and -04 (needs-lab by XV-001C) show XL-002 blocked; XL-042 reported | XL-002 no longer brings V-001B-03 back. XL-050 to XL-052 have no brief in the sandbox and no lane dir on aws yet, so blocked is right for now. With their briefs the three leads show pending (section 2) |
| 5. one-go recount | 164: r43 BOOT 14, r43 D0 16, r43 G 6, r44 BOOT 57, r44 D0 49, r44 G 22 | the same per class | none |
| 6. spot checks | 1,353 / 1,345 / 8, 3 placeholder rows skipped (XV-017 rows 26 and 27, XV-046 row 2), 0 unrecognized | 1,353 / 1,345 / 8; the same 3 placeholder rows in lanes that count (XV-PILOT-G has 9 more, but it is blocked); no spot-check problem | none |
| 7. calibration and XV-PILOT-C | 75 clean, 9 lead, 13 unreachable, 1 not-built, 9 leads; XV-PILOT-C 10 (8 duplicate, 2 code-note), unknown | the same | none |

The run line of the review read needs-lab 108, no verdict yet 24, blocked 5, 1,201 leads and cross-family False 150.
This run reads 107, 32, 4, 1,208 and 149. Rows 1 to 4 explain each difference.

The two verifiers outside the queue were checked against their records. `/srv/lanes/XV-001B/prompt.md` on aws2 names
XF44-0001 to XF44-0010, the finder lanes of XV-001C's queue line. `/srv/lanes/XV-PILOT-C/prompt.md` names XF44-0096,
XF44-0140 and XF44-0085, the finder lanes of XV-PILOT's queue line. Its VERIFY.md, VARIANTS.md and SPOTCHECK.tsv on aws
name only those lanes, their leads and V-PILOT-01, and no XFC lane or C- lead. So XV-PILOT-C doesn't cover XFC-0001 to
XFC-0003, and the collector's mapping stays.

## 7. Live effect of N3 and N4: none

On the snapshot, every distinct verdict text, lab result text, ledger verdict cell and spot-check verdict cell was read
with the old and the new `first_word()`. None of the 517 texts reads differently. Every REDO.tsv and SPOTCHECK.tsv row
of every verifier was matched with the old and the new one-go rule, and none of the 1,720 rows reads differently. No
REDO.tsv row has four or more columns. So N3 and N4 change no live count today.

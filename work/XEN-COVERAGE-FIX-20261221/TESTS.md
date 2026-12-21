# TESTS: xenwave_coverage.py review fixes (XEN-COVERAGE-FIX-20261221)

All runs were on aws2 (`qubes-lab-aws2`, boot_id `e8ad5338-df7d-4ce8-b79d-67546ebeb636`), Python 3.12.3, pytest 7.4.4, on 21 Dec 2026.

## 1. Hermetic tests on the fixed collector: 33 passed

Command, in the sandbox (`/srv/lanes/xenwave/orchestrator/coverage-fix/`):

```
python3 -B -m pytest -v -p no:cacheprovider tests/test_coverage.py
```

Each test builds a fake orchestrator directory (collector, `xenwave_prompts.py`, chunk table, queue, second-pass state,
lab briefs) and a fake runs directory under `tmp_path`, and runs the real command line
`python3 xenwave_coverage.py OUT_DIR` with `XENWAVE_LAB_HOST=local` and `XENWAVE_RUNS=<fake runs dir>`. Nothing reaches
aws.

```
============================= test session starts ==============================
platform linux -- Python 3.12.3, pytest-7.4.4, pluggy-1.4.0 -- /usr/bin/python3
rootdir: /srv/lanes/xenwave/orchestrator/coverage-fix
plugins: mock-3.17.0
collecting ... collected 33 items

tests/test_coverage.py::test_consistent_lanes_give_no_problems_and_exit_0 PASSED [  3%]
tests/test_coverage.py::test_verifier_outside_the_queue_counts_for_its_groups_finder_lanes PASSED [  6%]
tests/test_coverage.py::test_finished_verifier_without_a_queue_group_is_reported PASSED [  9%]
tests/test_coverage.py::test_finished_second_pass_replaces_the_first_pass_variants_and_verdicts PASSED [ 12%]
tests/test_coverage.py::test_finished_second_pass_spot_checks_replace_the_first_pass_ones PASSED [ 15%]
tests/test_coverage.py::test_lead_left_without_a_verdict_by_a_finished_second_pass_is_reported PASSED [ 18%]
tests/test_coverage.py::test_verdict_is_cross_family_only_with_recorded_gemini_free_counts[no record] PASSED [ 21%]
tests/test_coverage.py::test_verdict_is_cross_family_only_with_recorded_gemini_free_counts[no turns counted] PASSED [ 24%]
tests/test_coverage.py::test_spot_checks_skip_comments_headers_placeholders_and_unfinished_lanes PASSED [ 27%]
tests/test_coverage.py::test_unusable_lab_report_fails_and_leaves_the_earlier_output[missing runs dir] PASSED [ 30%]
tests/test_coverage.py::test_unusable_lab_report_fails_and_leaves_the_earlier_output[empty runs dir] PASSED [ 33%]
tests/test_coverage.py::test_unusable_lab_report_fails_and_leaves_the_earlier_output[unreadable STATUS] PASSED [ 36%]
tests/test_coverage.py::test_two_verdicts_for_one_lead_in_one_lane_are_reported PASSED [ 39%]
tests/test_coverage.py::test_verdict_for_a_lead_its_finder_lanes_lack_is_reported PASSED [ 42%]
tests/test_coverage.py::test_verifier_of_a_calibration_lane_matches_its_leads PASSED [ 45%]
tests/test_coverage.py::test_variant_location_and_summary_come_from_its_lead_header PASSED [ 48%]
tests/test_coverage.py::test_lab_result_of_an_unfinished_lab_lane_is_ignored PASSED [ 51%]
tests/test_coverage.py::test_lab_result_written_as_a_heading_counts PASSED [ 54%]
tests/test_coverage.py::test_retried_lab_lane_with_a_suffix_counts PASSED [ 57%]
tests/test_coverage.py::test_lab_lane_is_not_attached_to_a_lead_without_a_verdict PASSED [ 60%]
tests/test_coverage.py::test_first_pass_lab_result_stays_with_its_lead_after_the_second_pass PASSED [ 63%]
tests/test_coverage.py::test_lab_result_of_a_replaced_variant_is_reported PASSED [ 66%]
tests/test_coverage.py::test_lead_of_a_lab_blocked_on_hardware_shows_blocked PASSED [ 69%]
tests/test_coverage.py::test_two_results_for_one_lead_in_one_lab_are_reported PASSED [ 72%]
tests/test_coverage.py::test_finished_redo_ledger_replaces_the_chunks_function_counts PASSED [ 75%]
tests/test_coverage.py::test_leads_of_a_running_finder_stay_out PASSED   [ 78%]
tests/test_coverage.py::test_one_go_ledgers_come_from_the_finished_verifiers_redo_rows PASSED [ 81%]
tests/test_coverage.py::test_calibration_chunk_and_leads_stay_out_of_the_wave_counts PASSED [ 84%]
tests/test_coverage.py::test_leads_are_listed_in_lead_order PASSED       [ 87%]
tests/test_coverage.py::test_markdown_escapes_a_pipe_in_a_cell PASSED    [ 90%]
tests/test_coverage.py::test_markdown_names_the_pending_second_passes PASSED [ 93%]
tests/test_coverage.py::test_blank_line_in_the_chunk_table_is_ignored PASSED [ 96%]
tests/test_coverage.py::test_variant_takes_the_tree_and_class_of_its_verifiers_finder_lanes PASSED [100%]

============================== 33 passed in 3.29s ==============================
```

## 2. The same tests on ORIG/: 33 failed, each for the bug it names

ORIG cannot read a local runs directory, so a copy of it was changed in exactly the two places that pick the host and
the runs directory, and nothing else:

```diff
--- ORIG/xenwave_coverage.py
+++ orig-comparison/xenwave_coverage.py
@@ -21,7 +21,7 @@
 
 COLLECT = r'''python3 - <<'PY'
 import glob, json, os, re
-R = '/srv/qubes-lab/runs/completion-20261212'
+R = os.environ['XENWAVE_RUNS']
 def first_line(path):
     try:
         return open(path, errors='replace').readline().strip()
@@ -88,7 +88,7 @@
 def main(out_dir):
     out_dir = pathlib.Path(out_dir)
     out_dir.mkdir(parents=True, exist_ok=True)
-    data = json.loads(subprocess.run(['ssh', '-o', 'BatchMode=yes', '-o', 'ConnectTimeout=15', 'aws', 'bash', '-s'],
+    data = json.loads(subprocess.run(['bash', '-s'],
                                      input=COLLECT, capture_output=True, text=True, timeout=600, check=True).stdout)
     chunks = {row[0]: row for row in (line.rstrip('\n').split('\t') for line in open(HERE / 'xenwave-chunks.tsv'))
               if row[0] != 'chunk id'}
```

Failure lines, verbatim (`--tb=line`):

```
tests/test_coverage.py:144: assert (0, None) == (0, [])
tests/test_coverage.py:134: AssertionError: V-001B-01: []
tests/test_coverage.py:156: assert (0 == 2)
tests/test_coverage.py:162: AssertionError: assert (True, 'XV-002B') == (False, 'XV-002B')
tests/test_coverage.py:169: AssertionError: assert {'agree': 6, 'sampled': 6} == {'agree': 5, 'sampled': 5}
tests/test_coverage.py:175: AssertionError: assert (0, 'needs-lab') == (2, 'missing verdict')
tests/test_coverage.py:185: AssertionError: assert (True, {'refuted': 1}) == ('unknown', {})
tests/test_coverage.py:185: AssertionError: assert (True, {'refuted': 1}) == ('unknown', {})
tests/test_coverage.py:196: AssertionError: assert {'agree': 5, ...'sampled': 10} == {'agree': 5, ... 'sampled': 6}
tests/test_coverage.py:211: assert (0, '{\n "sum...]\n}\n', True) == (1, 'earlier\n', False)
tests/test_coverage.py:211: assert (0, '{\n "sum...]\n}\n', True) == (1, 'earlier\n', False)
tests/test_coverage.py:211: assert (0, '{\n "sum...]\n}\n', True) == (1, 'earlier\n', False)
tests/test_coverage.py:219: AssertionError: assert (0, 'needs-lab') == (2, 'conflicting verdicts')
tests/test_coverage.py:226: assert (0 == 2)
tests/test_coverage.py:233: AssertionError: assert 'no verdict yet' == 'refuted'
tests/test_coverage.py:239: AssertionError: assert ('', '(varian...he verifier)') == ('xen/common/...pass variant')
tests/test_coverage.py:245: AssertionError: assert ('reproduced', True) == (None, False)
tests/test_coverage.py:251: AssertionError: assert (None, False) == ('reproduced', True)
tests/test_coverage.py:259: AssertionError: assert (None, None) == ('XL-001B', 'not-reproduced')
tests/test_coverage.py:265: AssertionError: assert 'XL-004' is None
tests/test_coverage.py:272: AssertionError: assert ('XV-002B', None) == ('XV-002B', 'reproduced')
tests/test_coverage.py:279: assert (0 == 2)
tests/test_coverage.py:285: AssertionError: assert (None, None, {'pending': 2}) == ('blocked', '...produced': 1})
tests/test_coverage.py:292: AssertionError: assert (0, 'reproduced') == (2, 'conflicting lab results')
tests/test_coverage.py:297: AssertionError: assert {'clean': 5, 'lead': 6} == {'clean': 5, ...reachable': 1}
tests/test_coverage.py:302: AssertionError: assert 'X43-0099-01' not in ['X44-0011-01', 'X44-0011-02', 'C-0001-01', 'X44-0044-01', 'X44-0001-01', 'X43-0099-01', ...]
tests/test_coverage.py:309: AssertionError: assert None == 1
tests/test_coverage.py:315: AssertionError: assert (True, None, None, [], 7) == (False, 1, 1,...-0001-01'], 2)
tests/test_coverage.py:322: AssertionError: assert ['X44-0011-01...0099-01', ...] == ['C-0001-01',...0003-01', ...]
tests/test_coverage.py:331: AssertionError: assert 'V-002-0\\|2' in '| V-002-0|2 |  | ? | confirmed-source | - | False |'
tests/test_coverage.py:336: AssertionError: assert 'XV-001B, XV-002' in '## Chunks per tree and class\n\n| tree class | chunks | finder done | data only, not reviewed | ledger written in one...urce, or reproduced in the lab)\n\n| lead | where | tree | verdict | lab | cross-family |\n|---|---|---|---|---|---|\n'
tests/test_coverage.py:342: assert 1 == 0
tests/test_coverage.py:347: AssertionError: assert ('?', '?') == ('r44', 'G')
FAILED tests/test_coverage.py::test_consistent_lanes_give_no_problems_and_exit_0
FAILED tests/test_coverage.py::test_verifier_outside_the_queue_counts_for_its_groups_finder_lanes
FAILED tests/test_coverage.py::test_finished_verifier_without_a_queue_group_is_reported
FAILED tests/test_coverage.py::test_finished_second_pass_replaces_the_first_pass_variants_and_verdicts
FAILED tests/test_coverage.py::test_finished_second_pass_spot_checks_replace_the_first_pass_ones
FAILED tests/test_coverage.py::test_lead_left_without_a_verdict_by_a_finished_second_pass_is_reported
FAILED tests/test_coverage.py::test_verdict_is_cross_family_only_with_recorded_gemini_free_counts[no record]
FAILED tests/test_coverage.py::test_verdict_is_cross_family_only_with_recorded_gemini_free_counts[no turns counted]
FAILED tests/test_coverage.py::test_spot_checks_skip_comments_headers_placeholders_and_unfinished_lanes
FAILED tests/test_coverage.py::test_unusable_lab_report_fails_and_leaves_the_earlier_output[missing runs dir]
FAILED tests/test_coverage.py::test_unusable_lab_report_fails_and_leaves_the_earlier_output[empty runs dir]
FAILED tests/test_coverage.py::test_unusable_lab_report_fails_and_leaves_the_earlier_output[unreadable STATUS]
FAILED tests/test_coverage.py::test_two_verdicts_for_one_lead_in_one_lane_are_reported
FAILED tests/test_coverage.py::test_verdict_for_a_lead_its_finder_lanes_lack_is_reported
FAILED tests/test_coverage.py::test_verifier_of_a_calibration_lane_matches_its_leads
FAILED tests/test_coverage.py::test_variant_location_and_summary_come_from_its_lead_header
FAILED tests/test_coverage.py::test_lab_result_of_an_unfinished_lab_lane_is_ignored
FAILED tests/test_coverage.py::test_lab_result_written_as_a_heading_counts - ...
FAILED tests/test_coverage.py::test_retried_lab_lane_with_a_suffix_counts - A...
FAILED tests/test_coverage.py::test_lab_lane_is_not_attached_to_a_lead_without_a_verdict
FAILED tests/test_coverage.py::test_first_pass_lab_result_stays_with_its_lead_after_the_second_pass
FAILED tests/test_coverage.py::test_lab_result_of_a_replaced_variant_is_reported
FAILED tests/test_coverage.py::test_lead_of_a_lab_blocked_on_hardware_shows_blocked
FAILED tests/test_coverage.py::test_two_results_for_one_lead_in_one_lab_are_reported
FAILED tests/test_coverage.py::test_finished_redo_ledger_replaces_the_chunks_function_counts
FAILED tests/test_coverage.py::test_leads_of_a_running_finder_stay_out - Asse...
FAILED tests/test_coverage.py::test_one_go_ledgers_come_from_the_finished_verifiers_redo_rows
FAILED tests/test_coverage.py::test_calibration_chunk_and_leads_stay_out_of_the_wave_counts
FAILED tests/test_coverage.py::test_leads_are_listed_in_lead_order - Assertio...
FAILED tests/test_coverage.py::test_markdown_escapes_a_pipe_in_a_cell - Asser...
FAILED tests/test_coverage.py::test_markdown_names_the_pending_second_passes
FAILED tests/test_coverage.py::test_blank_line_in_the_chunk_table_is_ignored
FAILED tests/test_coverage.py::test_variant_takes_the_tree_and_class_of_its_verifiers_finder_lanes
33 failed in 3.11s
```

Which test covers which review point, and what ORIG produced:

| review point | test | ORIG result |
|---|---|---|
| B1 | test_verifier_outside_the_queue_counts_for_its_groups_finder_lanes | XV-001B's variant V-001B-01 is missing: XV-001B's verdicts are dropped |
| B1 | test_finished_verifier_without_a_queue_group_is_reported | exit 0, nothing reported for a finished verifier it can't place |
| B2 | test_finished_second_pass_replaces_the_first_pass_variants_and_verdicts | first-pass variant V-002-01 stays after XV-002B finished |
| B2 | test_finished_second_pass_spot_checks_replace_the_first_pass_ones | 6 sampled instead of 5: XV-002 and XV-002B both counted |
| B2 | test_lead_left_without_a_verdict_by_a_finished_second_pass_is_reported | stale XV-002 verdict `needs-lab` survives, exit 0 |
| B3 | test_verdict_is_cross_family_only_with_recorded_gemini_free_counts [no record], [no turns counted] | `cross_family` True, counted cross-family |
| B4 | test_spot_checks_skip_comments_headers_placeholders_and_unfinished_lanes | 10 sampled instead of 6 (header, both placeholder forms, blocked XV-PILOT-G, qualified `clean`) |
| B5 | test_unusable_lab_report_fails_and_leaves_the_earlier_output [missing runs dir], [empty runs dir], [unreadable STATUS] | exit 0, earlier coverage.json overwritten with zero or partial counts |
| B6 | test_two_verdicts_for_one_lead_in_one_lane_are_reported | last line wins silently (`needs-lab`), exit 0 |
| B6 | test_verdict_for_a_lead_its_finder_lanes_lack_is_reported | exit 0, unmatched verdict dropped silently |
| B6 | test_verifier_of_a_calibration_lane_matches_its_leads | `no verdict yet`: the `XC--001` prefix matches nothing |
| B7 | test_variant_location_and_summary_come_from_its_lead_header | where `''`, summary `(variant found by the verifier)` |
| B8 | test_lab_result_of_an_unfinished_lab_lane_is_ignored | a running lab's draft `reproduced` becomes a finding |
| B8 | test_lab_result_written_as_a_heading_counts | `## LAB ...: reproduced` (the form XL-003 uses) is not read |
| B8 | test_retried_lab_lane_with_a_suffix_counts | XL-001B's brief is not globbed |
| B8 | test_lab_lane_is_not_attached_to_a_lead_without_a_verdict | lab lane XL-004 attached to a `no verdict yet` lead |
| B8 | test_first_pass_lab_result_stays_with_its_lead_after_the_second_pass | result not read (heading form); guards the earlier-pass lookup |
| B8 | test_lab_result_of_a_replaced_variant_is_reported | exit 0, nothing reported |
| B8 | test_lead_of_a_lab_blocked_on_hardware_shows_blocked | `HARDWARE-NEEDED` and the blocked status ignored, leads `pending` |
| B8 | test_two_results_for_one_lead_in_one_lab_are_reported | first line wins silently |
| B9 | test_finished_redo_ledger_replaces_the_chunks_function_counts | original ledger counted, redo ledger ignored |
| B9 | test_leads_of_a_running_finder_stay_out | partial lead X43-0099-01 listed |
| N1 | test_one_go_ledgers_come_from_the_finished_verifiers_redo_rows | stale xenwave-onego.tsv: 0 |
| N2 | test_calibration_chunk_and_leads_stay_out_of_the_wave_counts | `calib G` row in the wave table, calibration lead in the totals |
| N3 | test_leads_are_listed_in_lead_order | filesystem order |
| N4 | test_markdown_escapes_a_pipe_in_a_cell, test_markdown_names_the_pending_second_passes | raw `|` in a cell; pending second passes absent from coverage.md |
| N5 | test_blank_line_in_the_chunk_table_is_ignored | IndexError, exit 1 |
| N6 | test_variant_takes_the_tree_and_class_of_its_verifiers_finder_lanes | `?`, `?` |
| baseline | test_consistent_lanes_give_no_problems_and_exit_0 | no `problems` key (new field) |

## 3. Mutations of the fixed code: each guarding test goes red

Some rules have no ORIG counterpart, so each was broken in a throwaway copy of the fixed collector and only its
guarding test was run (mutation | result | assertion):

```
allow-list -> old deny-list | 1 failed in 0.12s | assert cov['summary']['spot_checks'] == {'sampled': 6, 'agree': 5, 'disagree': 1} / E   AssertionError: assert {'agree': 5, ... 'sampled': 7} == {'agree': 5, ... 'sampled': 6}
blocked lab rule dropped | 1 failed in 0.13s | assert (lead(cov, 'X44-0011-02')['lab'], lead(cov, 'V-002-01')['lab'], cov['summary']['needs_lab']) == ( / E   AssertionError: assert ('blocked', N...produced': 1}) == ('blocked', '...produced': 1})
no earlier-pass lab lookup | 1 failed in 0.12s | assert (lead(cov, 'X44-0011-02')['verifier'], lead(cov, 'X44-0011-02')['lab']) == ('XV-002B', 'reproduced') / E   AssertionError: assert ('XV-002B', None) == ('XV-002B', 'reproduced')
missing verdict shown as no verdict yet | 1 failed in 0.14s | assert (proc.returncode, lead(cov, 'X44-0011-02')['verdict']) == (2, 'missing verdict') / E   AssertionError: assert (2, 'no verdict yet') == (2, 'missing verdict')
second passes never supersede | 1 failed in 0.12s | assert ('V-002-01' in lead_ids(cov), lead(cov, 'X44-0011-01')['verifier']) == (False, 'XV-002B') / E   AssertionError: assert (True, 'XV-002') == (False, 'XV-002B')
latest redo not preferred | 1 failed in 0.15s | assert cov['summary']['functions']['r44 G'] == {'clean': 5, 'lead': 7, 'unreachable': 1} / E   AssertionError: assert {'clean': 5, 'lead': 6} == {'clean': 5, ...reachable': 1}
```

## 4. Real run against aws

Command, in the sandbox, with no environment overrides (host `aws`, runs dir `/srv/qubes-lab/runs/completion-20261212`):

```
python3 -B xenwave_coverage.py real-run
```

Output (date, aws2 boot_id, hostname, the collector's line, exit status):

```
2026-12-21T09:16:51Z
e8ad5338-df7d-4ce8-b79d-67546ebeb636
qubes-lab-aws2
{"verdicts": {"confirmed-source": 15, "needs-lab": 110, "code-note": 497, "duplicate": 431, "refuted": 82, "no verdict yet": 61}, "needs_lab": {"pending": 107, "reproduced": 3}, "spot_checks": {"sampled": 1259, "agree": 1252, "disagree": 7}} | findings 18 | second passes pending 10 | problems 0
EXIT=0
STDERR:
```

Output files: `real-run/coverage.json` and `real-run/coverage.md` in the sandbox, copied to `real-run/` in this record
folder.

To tie every number to its cause, the lane files the collector reads (STATUS, LEDGER.tsv, FINDINGS.md, VERIFY.md,
VARIANTS.md, SPOTCHECK.tsv, REDO.tsv, LAB.md of every XF*, XV-* and XL-* lane) were copied read-only from aws by tar
right before (09:16:50Z) and right after (09:16:55Z) the run. The two copies are identical (`diff -rq` prints nothing),
so the run saw exactly that data. On that copy, the fixed collector with `XENWAVE_LAB_HOST=local` gives the same
coverage.json and coverage.md as the real run, byte for byte, and ORIG (the copy above) gives the numbers in the
middle column below.

An earlier real run at 09:11:31Z, with a deny-list in the spot checks, reported 8 disagreements. One was XV-046's row
`XF44-0355 | (no clean or unreachable rows) | lead 2, not-built 2 | nothing to sample`, a placeholder in a form the
review didn't list. Spot checks now count a row only when both verdict columns start with a ledger verdict word
(clean, lead, unreachable, not-built), and the B4 test includes that row.

### Totals

| count | review run | ORIG, same data as the final run | fixed, final run | why fixed differs from ORIG |
|---|---|---|---|---|
| leads | 1,134 | 1,199 | 1,196 | -9 calibration leads moved to their own row (N2); +5 XV-001B variants and +1 V-PILOT-01 (B1) |
| verdicts added | | | +29 | XV-001B 19 (4 confirmed-source, 8 needs-lab, 4 code-note, 3 duplicate) and XV-PILOT-C 10 (8 duplicate, 2 code-note) (B1) |
| `no verdict yet` | | 93 | 61 | -23 finder leads of XV-001B and XV-PILOT-C (B1), -9 calibration leads (N2) |
| findings | 11 | 11 | 18 | +4 confirmed-source of XV-001B (V-001B-01, V-001B-02, X44-0005-05, X44-0007-01) (B1); +3 reproduced by XL-003 (V-002-01, X44-0011-02, X44-0020-01), written as `## LAB` headings (B8) |
| needs-lab | 99 pending | 102 pending | 107 pending, 3 reproduced | +8 needs-lab of XV-001B (B1); XL-003's 3 results read (B8) |
| spot checks sampled / agree / disagree | 1,043 / 1,025 / 18 | 1,272 / 1,253 / 19 | 1,259 / 1,252 / 7 | -9 rows of blocked XV-PILOT-G, -1 XV-004 header, -2 XV-017 placeholders, -1 XV-046 placeholder, XV-028's `clean (row text incomplete)` agrees (B4) |
| verdicts counted cross-family | | 858 | 742 | ORIG counted 116 verdicts of XV-040, XV-042 to XV-048 as cross-family although xenwave-secondpass.json has no model counts for them (B3) |
| verdicts with verifier models not counted yet | | (no such column) | 126 | those 116, plus XV-PILOT-C's 10 (B3, task point 3) |
| second passes pending | 10 | 10 | 10 | same |

The 7 disagreements left are the reviewer's 7: six `clean -> lead` (XV-005 twice, XV-006, XV-013, XV-016, XV-026) and
one `unreachable -> lead` (XV-042). Sampled grew from the reviewer's corrected 1,031 because XV-040, XV-044 to XV-048
and XV-050 finished after the review.

Chunk and function tables, fixed against ORIG on the same data:

| class | change | why |
|---|---|---|
| calib G | row removed; reported as `calibration`: 3 chunks, 3 finder done, 9 leads | N2 |
| r43 D0 | one-go 10 -> 15; functions lead +1, unreachable -1 | N1: +6 one-go ledgers flagged by XV-040 (XF43-0083, XF43-0084) and XV-042 (XF43-0095 to XF43-0098); -1 XF43-0091, whose finished redo XF43-0091-R now holds the chunk's ledger (B9) |
| r43 G | one-go 6 -> 5; functions clean -7, lead +3, unreachable +4 | B9: XF43-0010-R replaces XF43-0010's ledger, which XV-028 had flagged as written in one go |
| r44 BOOT | one-go 0 -> 14; functions lead +3, unreachable -3 | N1: +15 flagged by XV-042 and XV-043; B9: -1 XF44-0319, replaced by XF44-0319-R |
| r44 D0 | one-go 42 -> 49 | N1: +7 flagged by XV-040 (XF44-0307, 0308, 0310 to 0313, 0315) |
| r44 G | functions clean +23, lead +1, unreachable -24 | B9: the ledgers of XF44-0044-R, -0045-R, -0053-R, -0117-R, -0147-R, -0217-R and -0249-R replace the originals |

### The reviewer's manual spot checks (REVIEW.md, CHECK 2)

| reviewer's check | review | final run | difference and why |
|---|---|---|---|
| XF44-0159 | 36 functions (11 clean, 7 lead, 18 unreachable); 7 leads; XV-017: 2 confirmed-source, 4 refuted, 1 code-note; cross-family True; r44 G | `done: 36 functions, 7 leads`; ledger 11 / 7 / 18; 7 leads by XV-017: 2 confirmed-source, 4 refuted, 1 code-note; cross-family True; r44 G | none |
| XF44-0021 | 51 functions (26 clean, 2 lead, 23 unreachable); 2 leads; XV-003: 1 code-note, 1 confirmed-source | the same | none |
| XF43-0099 | running, header-only ledger, not in `finder done` | `done: 21 functions, 0 leads, 2 class changes`; r43 BOOT `finder done` 17 of 17 reviewable chunks | the lane finished after the review |
| XF44-0044 | 11 leads with XV-005 verdicts | 11 leads by XV-005 (9 code-note, 2 duplicate), cross-family True | none |
| redo finders (XF44-0044-R and 4 more) | none finished, `redone` 0 | 10 redo lanes finished; XF44-0044-R's 6 leads are `no verdict yet` because XV-R01 hasn't run; `redone`: r44 G 7, r43 G 1, r43 D0 1, r44 BOOT 1; their ledgers replace the originals | lanes finished after the review; B9 |
| XV-003 | 15 + 5 verdicts; 22 spot rows, all agree; V-003-01 has a blank `where` | 20 verdicts by XV-003, cross-family True; 22 spot rows, all agree; V-003-01 at `xen/common/sched/credit2.c:2664` | B7 fixed |
| XV-017 | 43 + 10 verdicts; two `none / none` rows inflate the spot checks | 53 verdicts by XV-017; rows XF44-0161 and XF44-0165 `(no clean rows)` not counted | B4 fixed |
| XV-002 | 22 + 3 verdicts, cross-family False, second pass pending | 25 verdicts by XV-002, cross-family False; XV-002 listed under pending second passes (also in coverage.md) | none; N4 adds the coverage.md line |
| XV-001B | 14 + 5 verdicts dropped | 19 verdicts counted (4 confirmed-source, 8 needs-lab, 4 code-note, 3 duplicate), cross-family False (44 Gemini turns recorded); finder lanes from XV-001C's queue line (XF44-0001 to XF44-0010, the list in its prompt) | B1 fixed |
| XV-PILOT-C | 10 verdicts dropped; 0 Gemini turns in its transcript on aws2 | 10 verdicts counted (8 duplicate, 2 code-note); finder lanes from XV-PILOT's queue line (XF44-0096, XF44-0140, XF44-0085, the list in its prompt); cross-family `unknown` | B1 fixed. The reviewer's transcript count isn't in xenwave-secondpass.json, and followups skips XV-PILOT* lanes, so the rule of task point 3 gives `unknown` |
| XL-003 | not finished; its 3 leads have lab lane XL-003 and no result | finished: X44-0011-02, X44-0020-01 and V-002-01 `reproduced`, all three in the findings | the lab finished after the review; ORIG on the same data still shows no result, because XL-003 writes `## LAB` headings (B8) |
| XL-001 | not finished; X44-0003-01, X44-0003-02, X44-0004-01 carry XL-001 with `no verdict yet`; V-001B-04 missing | the same three leads are `needs-lab` by XV-001B, lab lane XL-001, result pending; V-001B-04 present (needs-lab, XL-001, `xen/common/event_2l.c:37`) | B1, B8 fixed |
| XL-002 | V-001B-03 missing | V-001B-03 needs-lab, lab lane XL-002, pending | B1 fixed |
| chunks (CHECK 7) | 508 = 3 + 18 + 16 + 84 + 70 + 52 + 265; 11 data-only (10 r44 BOOT, 1 r43 BOOT) | wave 505 = 18 + 16 + 84 + 70 + 52 + 265, calibration row 3; data-only 10 r44 BOOT and 1 r43 BOOT | N2: the 3 calibration chunks are in their own row |

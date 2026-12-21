# SUMMARY: XEN-COVERAGE-REV3-20261221

Independent cross-family re-review of `XEN-COVERAGE-FIX2-20261221`'s changes to `/srv/lanes/xenwave/orchestrator/coverage-fix2/xenwave_coverage.py` and `tests/test_coverage.py` (authored by Claude Opus 5.5).

**Verdict: `VERDICT: changes`.**

- **CHECK 1 (`coverage-fix2/REVIEW.md`):** 8 of 9 points (`R1`, `R2`, `N2`-`N7`) are `fixed`; `N1` is `partly fixed`. `PATCH.diff` reproduces both final files byte-for-byte against `ORIG/` + first-round `tests/test_coverage.py`, and all 6 record files in `R/XEN-COVERAGE-FIX2-20261221/` match the sandbox copies by SHA-256.
- **CHECK 2 (tests, live run, spot-checks):** `58 passed in 5.38s` on the fixed collector, `23 failed, 35 passed in 5.93s` on `ORIG/`, sandbox verified unchanged afterwards. Live run against `aws` exited `2` (4 problems from stale sandbox `xenwave.queue`/`briefs/`, plus `XV-SW01`/`XV-SW02`). All 7 independent hand spot-checks against raw `aws` lane files (5 finished second passes, variants, all 10 redo finders and `XV-R02`-`XV-R04`, 6 lab lanes, full 164-chunk one-go recount across `REDO.tsv` + `SPOTCHECK.tsv`, full 1,353-row spot-check recount, calibration chunks + `XV-PILOT-C`) match `coverage.json` exactly where expected.
- **CHECK 3 (new problems):**
  - **1 blocking (`B1`):** `lab_tested()` treats `'blocked'` as a lab result, so `XL-002` (blocked on provider content filters with zero `LAB.md` lines and split into `XL-050`-`XL-052`) already resurrects superseded first-pass variant `V-001B-03` live on `aws` today, silently double-counting `xen/common/domctl.c:421` next to `XV-001C`'s `V-001C-03` (`needs-lab` `107 -> 108`, `blocked` `4 -> 5`, permanent because `V-001B-03` will never get a replacement lab). In addition, `lab()` falls back to an older `'blocked'` lane (`XL-002`) even when newer replacement lanes (`XL-050`-`XL-052`) are briefed and running, silently reporting `blocked` instead of `pending` (both reproduced with `rc=0, problems=[]`).
  - **6 non-blocking (`N1`-`N6`):** variant-only sweep lanes (`XV-SW01`, `XV-SW02`) lack `after=` and stay uncounted even with a fresh queue (`N1`); `lab_order()` crashes with `TypeError` on non-numeric `XL-*` brief names (`N2`); `first_word()` rejects `not  reproduced` and lacks a trailing boundary check (`N3`); `ONE_GO` matches immediate negation and `COLLECT` truncates `>3`-col `REDO.tsv` rows (`N4`); duplicate row if a second pass reuses a first-pass variant ID and `queue_line()` omits `earlier_passes()` for multi-char retry suffixes (`N5`); presentation nuance between `Needs-lab leads` (`reproduced: 7`) and `Findings` (`9` reproduced) plus additive-only schema audit (`N6`).

## Records written (`R/XEN-COVERAGE-REV3-20261221/` on `aws`)

- `REVIEW.md` (`VERDICT: changes`, `B1`, `N1`-`N6`, CHECK 1 table, CHECK 2 tests/live run/7 spot-checks)
- `SUMMARY.md` (this file)
- `STATUS` (written last)

## Model of each step (from this lane's transcript)

| Step | Model |
|---|---|
| Reading `REVIEW.md`, `xenwave_coverage.py`, `tests/test_coverage.py`, `ORIG/`, `CHANGES.md`, `TESTS.md`, `PATCH.diff`, `SUMMARY.md` | `ai-gateway/gemini/gemini-4-neon` (xhigh) |
| Line-by-line code review, schema diff, and CHECK 1 audit | `ai-gateway/gemini/gemini-4-neon` (xhigh) |
| Running pytest (fixed + `ORIG/`), live `aws` collection run, 7 independent hand spot-checks against raw `aws` files, and 12 synthetic stress tests | `ai-gateway/gemini/gemini-4-neon` (xhigh) |
| Writing `REVIEW.md`, `SUMMARY.md`, and `STATUS` | `ai-gateway/gemini/gemini-4-neon` (xhigh) |

All 22 assistant turns of this lane up to writing these records ran on `ai-gateway/gemini/gemini-4-neon` (`xhigh`); no refusal fallback answered any turn.

## Constraints and hygiene

- Read-only review: zero files modified in `/srv/lanes/xenwave/orchestrator/coverage-fix2/` (verified by pre/post file size and mtime snapshot) or anywhere outside `R/XEN-COVERAGE-REV3-20261221/` on `aws`.
- Temporary experiment directories under `/tmp/xen-rev3-*` removed after verification.
- Internal review records only (no public submission, no subagents started, no Matrix/GitHub/mail actions, no lanes started/stopped/resumed).

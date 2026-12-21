# SUMMARY: XEN-COVERAGE-REV4-20261221

Re-reviewed `XEN-COVERAGE-FIX3-20261221`'s fixes to `/srv/lanes/xenwave/orchestrator/coverage-fix3/xenwave_coverage.py` and `tests/test_coverage.py` against `coverage-fix3/REVIEW.md`, `ORIG/`, `R/XEN-COVERAGE-FIX3-20261221/`, live lane files on `aws`, and 17 synthetic stress tests under `/tmp/xen-rev4-stress`.

## Verdict

`VERDICT: accept`

- All 7 points of `coverage-fix3/REVIEW.md` (`B1` / round-2 `N1`, plus `N1`-`N6`) and the strict `xenwave-secondpass.json` model-count check are fixed and verified.
- `PATCH.diff` applies cleanly to `ORIG/xenwave_coverage.py` + `coverage-fix2/tests/test_coverage.py`, reproducing both final files byte-for-byte; all 6 files in `R/XEN-COVERAGE-FIX3-20261221/` match the sandbox by SHA-256.
- `pytest` passes (`75 passed in 6.28s`; `14 failed, 61 passed` on `ORIG/`).
- Real run on live `aws` passes all internal invariants and 8 independent manual spot-checks against raw lane files (including newly finished `XV-008S`, `XV-016B`, `XL-010`, `XF44-0117-R2`, `XV-SW01`/`XV-SW02`, `XV-R05`, and `XL-042`), exiting `0` with `0` problems with the current `09:22Z` inputs (`followups-fix3/ORIG/`) and cleanly transitioning `X44-0005-01/-03/-04` to `pending` when `XL-050`-`XL-052` briefs are present.
- 0 blocking issues found; 3 minor non-blocking edge cases documented in `REVIEW.md` (`ONE_GO` `"the ledger was written in one go"` seen on `XV-008S/SPOTCHECK.tsv:2` with 0 live miscount today, `first_word()` trailing underscore lookahead on `_clean_`/`__clean__`, and `lab_order()` placing non-numeric `XL-*` names after numbered ones).
- Sandbox files were not modified (verified by full size/mtime snapshot before and after); all temporary directories under `/tmp/xen-rev4-*` were removed.

## Hosts verified

- Local (`aws2`): `qubes-lab-aws2`, boot_id `e8ad5338-df7d-4ce8-b79d-67546ebeb636`
- Remote (`aws`): `<cloud-host>`, boot_id `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`

## Models per step (from this lane's transcript)

| step | model |
|---|---|
| Reading `REVIEW.md`, `xenwave_coverage.py`, `ORIG/`, `tests/test_coverage.py`, `xenwave_prompts.py`, and `R/XEN-COVERAGE-FIX3-20261221/` | `ai-gateway/gemini/gemini-4-neon` (xhigh) |
| Verifying `FIX3` transcript model independence (`47/47` `message_end` turns on `anthropic/claude-opus-5-5`), SHA-256 parity, and `PATCH.diff` round-trip | `ai-gateway/gemini/gemini-4-neon` (xhigh) |
| Running `pytest` on fixed and `ORIG/`, live runs against `aws` (sandbox inputs, `09:22Z` inputs, and `XL-050`-`XL-052` simulation), 8 manual raw-file spot-checks, and 17 synthetic stress tests | `ai-gateway/gemini/gemini-4-neon` (xhigh) |
| Writing `REVIEW.md`, `SUMMARY.md`, and `STATUS` in `R/XEN-COVERAGE-REV4-20261221/` on `aws` | `ai-gateway/gemini/gemini-4-neon` (xhigh) |

No refusal fallback occurred; every assistant turn in this lane ran on `ai-gateway/gemini/gemini-4-neon` (xhigh), independent of `XEN-COVERAGE-FIX3-20261221` (`anthropic/claude-opus-5-5`).

## Records written on `aws` (`R/XEN-COVERAGE-REV4-20261221/`)

- `REVIEW.md`
- `SUMMARY.md`
- `STATUS` (written last)

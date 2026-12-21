# XEN-COVERAGE-REV2-20261221 summary

Independent second-family re-review (`ai-gateway/gemini/gemini-4-neon`, reasoning `xhigh`) of the fixes written by Claude Opus 5.5 (`XEN-COVERAGE-FIX-20261221`) for `xenwave_coverage.py` and `tests/test_coverage.py` in `/srv/lanes/xenwave/orchestrator/coverage-fix/` on `aws2` (`qubes-lab-aws2`, boot_id `e8ad5338-df7d-4ce8-b79d-67546ebeb636`, Python 3.12.3, pytest 7.4.4).

## Verdict

`VERDICT: changes` — all 15 points of the earlier review (`B1`–`B9`, `N1`–`N6`) are fixed, `PATCH.diff` reproduces both final files cleanly from `ORIG/`, all 33 tests pass, and all 7 manual spot-checks reconcile exactly against raw lane files on `aws`. However, edge-case testing under `/tmp/rev2-stress` found 2 new blocking silent-miscount/silent-drop bugs (exit `0` with `problems = []`), plus 7 non-blocking items:

- **Blocking R1 (`xenwave_coverage.py:65, 74, 81, 205-209, 232-248, 316, 367-372`):** `LAB`, `VERDICT`, and `LEDGER.tsv` verdict words are not validated against allow-lists. `LAB <id>: not reproduced` (space, echoing `XEN-LAB.template.md` line 34 with 40/41 labs still pending) records `lab = 'not'` with exit `0`; trailing punctuation (`reproduced.`, `confirmed-source.`) silently drops findings with exit `0`.
- **Blocking R2 (`xenwave_coverage.py:125-126, 336-344`):** `SPOTCHECK.tsv` silently drops real disagreements when punctuation touches the verdict word (`lead(code-note)`, `clean,`) or when column 3 uses a verifier verdict word (`code-note`, `needs-lab`, `confirmed-source`).
- **Non-blocking N1–N7:** Live operational interaction already firing on `aws` (`XL-003`'s live-reproduced `V-002-01` dropped from `Findings` and permanent exit `2` after `XV-002B` finished, with 7 more queued lab briefs / 9 more `V-*` variants in the same situation); `NotADirectoryError` crash if a regular file in `R` matches `XF*`/`XV-*`/`XL-*`; `chunk_of()` crash on non-finder `after=` entries; duplicate `## LEAD V-...` overwrite in `VARIANTS.md`; lexicographical `XL-999 > XL-1000` lab sorting; 1-hop `replaced_by` lookup in `verifier_groups()` + missing cycle guard; minor temp-file / JSON-shape / `one_go` alignment notes.

## Checks run

- `PATCH.diff` applied cleanly to a `/tmp/rev2-patch-verify` copy of `ORIG/` and matched sandbox `xenwave_coverage.py` and `tests/test_coverage.py` byte-for-byte; all 4 fix-lane record files matched `R/XEN-COVERAGE-FIX-20261221/` by SHA-256.
- `PYTHONDONTWRITEBYTECODE=1 python3 -B -m pytest -q -p no:cacheprovider tests/` in `/srv/lanes/xenwave/orchestrator/coverage-fix/`: `33 passed in 3.11s` (exit `0`), sandbox verified unmodified.
- `PYTHONDONTWRITEBYTECODE=1 python3 -B xenwave_coverage.py /tmp/xen-cov-rev2-out`: exit `2` (`1197` leads, `17` findings, `110` pending + `2` reproduced `needs_lab`, `1307 / 1300 / 7` spot checks, `9` pending second passes, `2` problems: unqueued `XV-R05` and unshown `XL-003` `V-002-01`).
- Full read-only scan of all 508 `XF*`, 60 `XV-*`, and 3 `XL-*` directories on `aws` plus 7 manual spot-checks (`XV-002`/`XV-002B`, `V-003-*`/`V-001B-*`, 10 redo finders, `XL-003`/`XL-001`/`XL-002`, `XV-001B`/`XV-PILOT-C`/`XV-R05`, `XFC-0001..0003`, and 93 `REDO.tsv` one-go rows).
- Synthetic stress tests in `/tmp/rev2-stress` reproducing R1, R2, and N2–N7.

## Model of each step (from this lane's transcript)

Every assistant turn in this session ran on `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`); no refusal fallback occurred and no subagents were started.

| step | model |
|---|---|
| Reading prior `REVIEW.md`, `ORIG/`, fixed `xenwave_coverage.py`, `tests/test_coverage.py`, and `R/XEN-COVERAGE-FIX-20261221/` records | ai-gateway/gemini/gemini-4-neon |
| Verifying `PATCH.diff` fidelity, running pytest in sandbox, and executing live collection into `/tmp/xen-cov-rev2-out` | ai-gateway/gemini/gemini-4-neon |
| Full read-only scan and 7 manual spot-checks against live lane files on `aws` | ai-gateway/gemini/gemini-4-neon |
| Synthetic stress tests in `/tmp/rev2-stress` and compatibility audit against `ORIG/` and `followups-fix2` | ai-gateway/gemini/gemini-4-neon |
| Writing `REVIEW.md`, `SUMMARY.md`, and `STATUS` in `R/XEN-COVERAGE-REV2-20261221/` | ai-gateway/gemini/gemini-4-neon |

## Constraints verified

- No files modified in `/srv/lanes/xenwave/orchestrator/coverage-fix/` or anywhere else outside `/tmp` and `R/XEN-COVERAGE-REV2-20261221/` on `aws`.
- All `aws` operations outside `R/XEN-COVERAGE-REV2-20261221/` were strictly read-only.
- No subagents started, nothing posted publicly or on Matrix, no lanes started/stopped/resumed.

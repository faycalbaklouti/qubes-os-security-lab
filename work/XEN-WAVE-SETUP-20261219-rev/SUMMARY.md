# XEN-WAVE-SETUP-20261219-rev: summary

**Verdict:** `changes` (3 blocking fixes, 6 non-blocking items).

All six checks from the review brief were completed offline and read-only against `/srv/lanes/xenwave/` (aws2), `/srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/` (aws), and `perf3bm` (read-only). Nothing in the tools, tests, or setup lane files was modified, nothing was posted/pushed/mailed, and no calibration answer content was copied into any deliverable or log.

## Counts

| Check | Result | Key counts / findings |
|---|---|---|
| 1. `ledger_check.py` | 1 blocking, 1 non-blocking | Pytest 18/18 passed; 24 scratch cases run; 0/508 chunks allow skipping a function; blocking `PLACEHOLDERS` bypass (`todo`/`?`) on `unreachable`/`not-built` at line 93 |
| 2. `wave_status.py` | 1 blocking, 1 non-blocking | Pytest 9/9 passed; 2 scratch runs + live `--remote aws` run; 0 lane-dir modifications; blocking `COLLECTOR` crash on broken symlink/vanishing file + old-mtime false `XW-NOSTATUS` at line 66 |
| 3. `xenidx.py` | 1 blocking, 2 non-blocking | 100% offline (`unshare -n`), 9,340/9,340 r44 + 9,292/9,292 r43 functions indexed (20,218 records, 12,570 vectors, 0 calib/NB), 10/10 live body self-retrieval, 3/3 sanity queries relevant; blocking `similar` self-exclusion at line 120; 142 same-file duplicate names unaddressable |
| 4. Scope & chunks | Pass (2 non-blocking) | 15/15 G/D0/BOOT samples compiled; 9/10 NB samples + 35/35 `lib.a` unlinked (16/42 NB tools rows have compiled `.o`/`.opic` test/helper objects and inaccurate note; 9 shadow NB notes cite `CONFIG_HVM`); all guest-reachable hypercalls, HVM portio/MMIO, MSR, CPUID handlers in G; 0 coverage errors across 508 chunks (9,340 r44 + 2,357 r43 delta fns); 0 r43 delta rule mismatches |
| 5. Trees & `perf3bm` | Pass | `r43` (`RELEASE-4.19.6` + 84/84 `release4.3` spec patches) & `r44` (`RELEASE-4.22.0` + 64/64 `main` spec patches) verified; 5/5 patches per tree reverse-apply at fuzz 0; `perf3bm` (`4.19.6-7.fc41`, `9a0e6ec`, matching `.config` sha256) verified |
| 6. Calibration | Pass (ops note) | 0 leaks/metadata/telling strings in `calib/`; 3/3 chunks byte-identical to reverse-applying single-file upstream XSA fix commits to `r44`; 3/3 pass `ledger_check.py`; 0 answer content copied |

## Deliverables in `/srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219-rev/`

- `REVIEW.md` (starts with `VERDICT: changes`)
- `SUMMARY.md`
- `STATUS`
- `logs/check1_ledger_run.log`
- `logs/check2_wave_status_run.log`
- `logs/check3_xenidx_run.log`
- `logs/check4_chunks_delta.log`
- `logs/check4_handlers.log`
- `logs/check4_handlers_detail.log`
- `logs/check4_build_sample.log`
- `logs/check4_nb_deep.log`
- `logs/check5_trees_run.log`
- `logs/check6_calib_run.log`

## Models used

| Step | Model |
|---|---|
| All review checks (1–6), scratch tests, log verification, `REVIEW.md`, `SUMMARY.md` | `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`) |

From this session's transcript (`/root/.omo/agent/sessions/--srv-lanes-XEN-WAVE-SETUP-20261219-rev--/2026-12-19T14-26-31-867Z_01a28eb2-7d3b-72a3-9f7b-fa8914c9801c.jsonl`): every assistant turn ran on `ai-gateway/gemini/gemini-4-neon` (24+ assistant messages, 0 refusal fallbacks, independent model family from `XEN-WAVE-SETUP-20261219` which ran on `anthropic/claude-opus-5-5`). Earlier print-mode attempts (`attempt-1` through `attempt-5`) ended before writing `STATUS`; all checks reported here were freshly executed and verified in this session.

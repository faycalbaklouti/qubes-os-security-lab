# XEN-WAVE-SETUP-20261219-rev2: summary

Second independent offline review of the Xen per-file wave setup fixes (`XEN-WAVE-SETUP-20261219`) and first audit of the orchestrator's prompt generator and lane templates (`/srv/lanes/xenwave/orchestrator/`).

**Verdict:** `VERDICT: changes` (see `REVIEW.md`).
- **Setup lane (`XEN-WAVE-SETUP-20261219`):** clean and ready to accept. All 3 blocking items and non-blocking items 1-5 from round 1 are fixed (`item 1` through `item 8: fixed`; `item 9: partly fixed` because calibration blindness was deferred to the finder briefs). All 45 pytest tests, 72/72 `ledger_check.py` scratch cases, 7/7 `wave_status.py` scratch and live `--remote aws` cases, 5/5 `xenidx.py similar` self-first checks, 142/142 same-file duplicate disambiguation checks, offline `xenidx.py sanity -n 10 --seed 42` (`unshare -n`), and `fixround/fixround_checks.py` on aws pass. Independent coverage recomputation confirms 9,340/9,340 r44 and 2,357/2,357 r43-delta functions each sit in exactly one chunk (0 errors), with 0 changes to chunk IDs, files, line ranges, or counts and only the 11 expected class/priority updates (every guest-reachable path verified in source; `coverage.h` and `smp.h` promoted via header inheritance). All calibration copies are byte-for-byte unchanged on both hosts, and `/root/xenwave-calib-answers.md` was never read.
- **Orchestrator prompt generator (`/srv/lanes/xenwave/orchestrator/`):** 1 blocking defect breaks calibration blindness (`XFC-0001.prompt.md` still has contradictory `INPUTS`/`METHOD 5` references to `r43`, `xsa-history.tsv`, and `repos/xen`, `CALIBRATION_NOTE` allows `repos/xen` duplicate searches after a lead and omits setup-transcript/`/root/` prohibitions, and `XFC-SCORE-20261220.prompt.md` inside `/srv/lanes/xenwave/orchestrator/` names `/root/xenwave-calib-answers.md`). Plus 1 minor template bug (`XEN-FINDER-D0.template.md:11` points to a nonexistent bug-class list in `README.md`) and 3 minor operational notes.

## Logs (in `logs/` in this lane dir on aws)

- `01_pytest_suite.log`: clean `pytest -p no:cacheprovider -v tests/` run on aws2 (45/45 passed).
- `02_ledger_check_scratch.log`: 72 scratch cases for `ledger_check.py` (0 mismatches).
- `03_wave_status_scratch.log`: 7 scratch and live `--remote aws` cases for `wave_status.py` (0 mismatches).
- `04_xenidx_scratch_and_sanity.log`: `xenidx.py` self-first `similar`, all 142 duplicate specs, unknown tree checks, and offline `sanity -n 10 --seed 42` under `unshare -n`.
- `05_aws_fixround_checks.log`: `fixround/fixround_checks.py` run on aws (`PASS`).
- `06_aws_coverage_scope_calib.log`: `chunks.tsv`/`scope.tsv` diffs vs `work/fixround/before/`, independent chunk coverage recomputation, NB `.config` and compiled tools verification, DWARF header users, and aws calibration file hashes/inodes.
- `07_class_changes_source_and_calib_aws2.log`: source excerpts verifying guest reachability for every re-classed file and kept-D0/BOOT neighbor, shadow NB rows, and aws2 calibration file hashes/inodes.
- `08_prompt_generator_audit.log`: full audit of `xenwave_prompts.py` on the fixed `chunks.tsv` (497 finder + verifier + lab prompts), `DATA_ONLY` file contents, `lane_queue.py` parse check, sample prompt diffs, and header/placeholder checks.

## Models used

| Step | Model |
|---|---|
| All review checks, scratch runs, coverage/source verification, prompt generator audit, REVIEW.md, SUMMARY.md, STATUS | ai-gateway/gemini/gemini-4-neon (reasoning: xhigh) |

From this session's transcript (`PI_SESSION_FILE`, 24 assistant messages before writing deliverables; `/srv/lanes/XEN-WAVE-SETUP-20261219-rev2/out.jsonl`, 71 assistant records): 100% of assistant responses came from `ai-gateway/gemini/gemini-4-neon` (no refusal fallback occurred). This is a different model family from Claude Opus 5.5 (`anthropic/claude-opus-5-5`), which wrote the setup fixes and orchestrator templates.

Nothing was posted, pushed, or mailed, no subagents were started, no setup or orchestrator files were modified, and all temporary scratch directories on aws2 and aws were removed.

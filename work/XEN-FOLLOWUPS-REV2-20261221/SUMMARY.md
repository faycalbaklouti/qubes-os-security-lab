# XEN-FOLLOWUPS-REV2-20261221: summary

Independent second-family re-review (`ai-gateway/gemini/gemini-4-neon`, `xhigh`) of the Claude Opus 5.5 fix lane `XEN-FOLLOWUPS-FIX-20261221` for the Xen wave follow-up script (`xenwave_prompts.py`) and its two templates (`XEN-VERIFIER-CC.template.md`, `XEN-LAB.template.md`).

## Verdict and key results

- **Verdict:** `VERDICT: accept` (0 blocking points, 6 non-blocking improvements in `REVIEW.md`).
- **Earlier 14 points:** All 14 points of `REVIEW.md` are fixed (point 6 was already fixed for `-R` before the review was answered and was extended here to `-R2`+). On points 4, 7, and 12, the fix lane improved on literal proposals in the earlier review that would have misfired on live data or GNU `shuf` behavior.
- **Tests and dry run (run on `/tmp/rev2-followups-check`, leaving the sandbox untouched):**
  - `PATCH.diff` and `test_followups.py` on `aws` are byte-identical to `diff -ru ORIG ledger` and `tests/test_followups.py` in `/srv/lanes/xenwave/orchestrator/followups-fix/`.
  - `python3 -m pytest -q tests/`: `24 passed in 3.41s` (matches `TESTS.md`).
  - Read-only dry run (`XENWAVE_RUNNER_HOST=local ... --dry-run`): exit `0` in `2.15s`, 131/131 ledger files unchanged (inode, mtime, size), no lock file created. Output was `FOLLOWUP XL-042`, `FOLLOWUP XF44-0319-R`, `FOLLOWUP XV-R05`, and `FOLLOWUP-SUMMARY labs=1 redo=2 second-pass=0 one-go-not-redone=90`. The `labs=1` difference from `TESTS.md` (`labs=0` at 08:55:50 UTC) is explained by `XV-044` finishing at 08:59:53 UTC with 3 `needs-lab` leads (`X44-0343-01..03`) and 0 Gemini turns.
- **Regressions and template alignment:** Default hosts/paths (`aws`, `aws2`, `/srv/qubes-lab/runs/completion-20261212`, `/srv/lanes`), CLI compatibility (`finders`, `verifier`, `lab` byte-identical with `ORIG` templates), prompt immutability for already-queued lanes, queue-before-state write ordering, atomic replacements, and lock serialization all checked out. Both templates render cleanly with zero unfilled placeholders and match `xenwave_prompts.py`, `/srv/qubes-lab/xenlab/README.md`, and live `XV-*`/`XL-*` outputs.
- **Non-blocking improvements noted:** (1) `ONE_GO_RE` handling of `path:function`/`func()` and non-`"fail"` `ledger_check.py` reasons combined with `"one go"`, (2) `END`/completeness check on `MODEL_SCRIPT`, (3) `with`-managed lock/file handles and `ServerAliveInterval` on `SSH`, (4) backfilling `state['second_pass']` when `lane + 'S'` is found in `wave_queue`, (5) `xenwave-onego.tsv` missing `XV-044+` one-go rows recorded only in `SPOTCHECK.tsv` plus set deduplication of `not_redone`, and (6) temp-file cleanup on write error in `replace_file()`.

## Environment

- `aws2` `boot_id`: `e8ad5338-df7d-4ce8-b79d-67546ebeb636`
- `aws` `boot_id`: `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`
- No files were modified in `/srv/lanes/xenwave/orchestrator/followups-fix/` or outside `R/XEN-FOLLOWUPS-REV2-20261221/` on `aws`. The `/tmp` scratch copy was removed after verification.

## Model record

All assistant messages in this review session ran on one model with zero refusal fallbacks (`ai-gateway/gemini/gemini-4-neon`, reasoning `xhigh`; 13 assistant messages recorded prior to writing this record).
Source transcript: `/root/.omo/agent/sessions/--srv-lanes-XEN-FOLLOWUPS-REV2-20261221--/2026-12-21T09-08-32-361Z_01a297dc-13e9-77b8-9c87-11bc1bc7441b.jsonl`.

| Step | Model |
|---|---|
| Reading sandbox inputs, `ORIG/`, `ledger/`, `tests/`, and `aws` fix records (`CHANGES.md`, `TESTS.md`, `PATCH.diff`) | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, `xhigh`) |
| Checking live `XV-*` / `XL-*` records and `xenlab/README.md` on `aws` (read-only) | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, `xhigh`) |
| Verifying all 14 review points, running `pytest`, dry run, CLI parity, GNU `shuf` math, and 10 adversarial edge-case tests in `/tmp` | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, `xhigh`) |
| Writing `REVIEW.md`, `SUMMARY.md`, and `STATUS` | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, `xhigh`) |
| Fix lane reviewed (`XEN-FOLLOWUPS-FIX-20261221`) | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, from its `SUMMARY.md`) |
| Earlier review (`XEN-FOLLOWUPS-REV-20261221`) | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, from `XEN-FOLLOWUPS-FIX-20261221/SUMMARY.md`) |

# XEN-FOLLOWUPS-REV4-20261221: summary

Re-review (independent model family: Gemini 4 Neon) of Claude Opus 5.5 lane `XEN-FOLLOWUPS-FIX3-20261221` (`/srv/lanes/xenwave/orchestrator/followups-fix3/` on `aws2`, `boot_id` `e8ad5338-df7d-4ce8-b79d-67546ebeb636`; read-only checks on `aws`, `boot_id` `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`).

## Verdict

`VERDICT: accept` (0 blocking points, 2 pre-existing minor non-blocking notes).

- **Blocking point (`SPOTCHECK.tsv` negated `"not in one go"`):** fixed (`xenwave_prompts.py:222-223, 235, 373-379`). Excludes all 9 live `XV-R03` negated rows (`XF43-0010-R`, `XF44-0217-R`, `XF44-0249-R`), keeps all 245 live true one-go rows across 61 finished verifiers (`0` diffs vs `coverage-fix2/xenwave_coverage.py`), and preserves true one-go rows with an earlier unpunctuated `"not"`.
- **Non-blocking point 1 (`ONEGO` missing `chunk_id` check):** fixed (`xenwave_prompts.py:235, 373-377`), matching `REDO`'s `FOLLOWUP-WARNING` guard.
- **Non-blocking point 2 (`finders` bare `open()`):** fixed (`xenwave_prompts.py:413`), byte-identical across all 508 chunk rows and 497 generated prompts, clean under `PYTHONWARNINGS=error::ResourceWarning`.
- **Lab model change and earlier fixes:** intact (`LAB = FINDER` on Gemini 4 Neon; redo finders on Neon; `XV-R*` and `XV-*S` on Opus; all Round 1 and Round 2 fixes preserved).
- **Tests and dry run:** `38 passed in 5.40s` (`-q`) and `38 passed in 5.49s` (`-v`) on a `/tmp` copy (`ORIG` arm: `3 failed, 35 passed in 5.49s`), and the read-only dry run at `10:51:09 UTC` matched `TESTS.md` line-for-line (`XL-043`..`XL-047`, `XF44-0117-R2`, `XV-R06`, `FOLLOWUP-SUMMARY labs=5 redo=2 second-pass=0 one-go-not-redone=165`, 137 ledger files unchanged, no lock file).
- **Regressions and templates:** no regressions in defaults, CLI, queue handling, prompt immutability for already-queued lanes, write ordering, or lock lifetime; both unchanged templates match the code, `/srv/qubes-lab/xenlab/README.md`, and live verifier/lab records.

## Constraints observed

- Read-only on `aws` except writing `REVIEW.md`, `SUMMARY.md`, and `STATUS` under `R/XEN-FOLLOWUPS-REV4-20261221/`.
- Sandbox `/srv/lanes/xenwave/orchestrator/followups-fix3/` left untouched; all test, dry-run, real-mode, and probe experiments ran on copies under `/tmp/rev4-*` and were removed before stopping.
- No subagents started, nothing posted, and no lanes started, stopped, or resumed.

## Model record

All assistant messages in this session ran on `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`), with no refusal fallback. Source: session transcript `/root/.omo/agent/sessions/--srv-lanes-XEN-FOLLOWUPS-REV4-20261221--/2026-12-21T10-48-13-320Z_01a29837-5708-78f7-9dd4-f008e9c2b910.jsonl` (12/12 assistant messages on `ai-gateway/gemini/gemini-4-neon` prior to writing these records; final record-writing and wrap-up turns on the same model).

| Step | Model |
|---|---|
| Reading `REVIEW.md`, `ORIG/`, `ledger/`, `tests/`, `FIX3` records, `/srv/qubes-lab/xenlab/README.md`, and live `aws` `XV-*` / `XL-*` records | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, xhigh) |
| Auditing all three review points, lab model change, earlier fixes, and template alignment | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, xhigh) |
| Running pytest, `ORIG` arm, read-only dry run, real `/tmp` run, and regression/edge-case probes | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, xhigh) |
| Writing `REVIEW.md`, `SUMMARY.md`, and `STATUS` | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, xhigh) |
| Code and tests under review (`XEN-FOLLOWUPS-FIX3-20261221`, from its `SUMMARY.md`) | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, max) |

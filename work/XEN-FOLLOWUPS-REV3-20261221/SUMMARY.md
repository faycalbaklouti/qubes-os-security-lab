# XEN-FOLLOWUPS-REV3-20261221: summary

Re-reviewed `XEN-FOLLOWUPS-FIX2-20261221` (`/srv/lanes/xenwave/orchestrator/followups-fix2/` on `aws2` and `R/XEN-FOLLOWUPS-FIX2-20261221/` on `aws`) as an independent model family (Gemini 4 Neon reviewing Claude Opus 5.5).

## Verdict

`VERDICT: changes` (1 blocking point, 2 non-blocking points).

- Five of the six `REVIEW.md` points (points 1, 2, 3, 4, 6) and the Gemini 4 Neon lab-model change (`LAB = FINDER`) are fixed and verified.
- All 35 tests pass (`python3 -m pytest -q tests/`: `35 passed in 5.07s`), `PATCH.diff` and `test_followups.py` match the sandbox byte for byte, the read-only dry run exits `0` without touching any file or creating a lock file, and both templates (`XEN-VERIFIER-CC.template.md`, `XEN-LAB.template.md`) align with the follow-up code, `REMOTE-LANE-HEADER.md`, `xenlab/README.md`, and live `XV-*`/`XL-*` runs.
- **Blocking defect (point 5):** the new `SPOTCHECK.tsv` one-go collector (`ledger/xenwave_prompts.py:234-235, 371-373`) matches negated `"not in one go"` phrasing, which already fires on live `aws` data (`XV-R03`, finished `09:56:21 UTC`, writing `"not in one go by the brief's test"`). A real run falsely records `XV-R03`'s three redo lanes (`XF43-0010-R`, `XF44-0217-R`, `XF44-0249-R`) in `xenwave-onego.tsv` and reports `one-go-not-redone=162` instead of `159`.
- **Non-blocking points:** (1) `ONEGO` omits `chunk_id(fields[2]) in rows` validation (reproduced in `/tmp` with 5-column `#` comment and invalid lane id; 0 live hits today); (2) `main()`'s `finders` at line 407 still uses bare `open()` (emits `ResourceWarning` under `PYTHONWARNINGS=error::ResourceWarning`, already noted in `CHANGES.md`).

## Hosts and hygiene

- `aws2` (`qubes-lab-aws2`, `boot_id` `e8ad5338-df7d-4ce8-b79d-67546ebeb636`): read sandbox, ran pytest, dry run, real-run copy, CLI parity, and adversarial probes under `/tmp/rev3-*`, then removed all `/tmp/rev3-*` directories and verified `/srv/lanes/xenwave/orchestrator/followups-fix2/` remained untouched with zero stray files.
- `aws` (`boot_id` `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`): read-only inspection of `R/XEN-FOLLOWUPS-FIX2-20261221/`, `/srv/qubes-lab/xenlab/README.md`, and live `XV-*`/`XL-*` records; wrote only `R/XEN-FOLLOWUPS-REV3-20261221/{REVIEW.md,SUMMARY.md,STATUS}`.
- Started no subagents, posted nothing, and started/stopped/resumed no lanes.

## Files written

In `/srv/qubes-lab/runs/completion-20261212/XEN-FOLLOWUPS-REV3-20261221/` on `aws`:

- `REVIEW.md`
- `SUMMARY.md`
- `STATUS` (written last)

## Model record

All assistant turns of this review session ran on a single model (`ai-gateway/gemini/gemini-4-neon`, reasoning `xhigh`), with zero refusal fallbacks. Source: `/srv/lanes/XEN-FOLLOWUPS-REV3-20261221/out.jsonl` and `/root/.omo/agent/sessions/--srv-lanes-XEN-FOLLOWUPS-REV3-20261221--/2026-12-21T10-01-12-060Z_01a2980c-4a7b-704a-9a04-d40bf4668941.jsonl`.

| Step | Model |
|---|---|
| Reading sandbox (`REVIEW.md`, `ORIG/`, `ledger/`, `tests/`) and `XEN-FOLLOWUPS-FIX2-20261221` records | `ai-gateway/gemini/gemini-4-neon` (xhigh) |
| Running pytest, read-only dry run, real-run `/tmp` comparison, CLI parity, and adversarial probes | `ai-gateway/gemini/gemini-4-neon` (xhigh) |
| Auditing live `REDO.tsv`, `SPOTCHECK.tsv`, `XL-*`, `XV-*`, and `xenlab/README.md` on `aws` | `ai-gateway/gemini/gemini-4-neon` (xhigh) |
| Checking templates and writing `REVIEW.md`, `SUMMARY.md`, and `STATUS` | `ai-gateway/gemini/gemini-4-neon` (xhigh) |
| Code and tests under review (`XEN-FOLLOWUPS-FIX2-20261221`, from its `SUMMARY.md`) | `anthropic/claude-opus-5-5` (max) |

# XEN-FOLLOWUPS-REV-20261221 summary

Read-only cross-family code review of the Xen per-file wave followups orchestration code and templates in `/srv/lanes/xenwave/orchestrator/followups-review/` (`xenwave_prompts.py`, `XEN-VERIFIER-CC.template.md`, `XEN-LAB.template.md`, and `samples/`), checked against `samples/lane_queue.py`, `/srv/lanes/xenwave/chunks.tsv`, live `XV-*` verifier outputs on `aws`, and live `XV-*` transcripts on `aws2`.

## Verdict

`VERDICT: changes` — 8 blocking problems and 6 non-blocking problems documented in `REVIEW.md` with exact `file:line` citations and smallest fixes.

## Highest-priority blocking findings

1. **Permanent lab-lane loss on halfway failures (`xenwave_prompts.py:246-249, 267-285`):** `XL-*.prompt.md` files are written before `second_passes()` runs `ssh aws2` and before `lab_queue` is appended; an `ssh aws2` failure or exception leaves unqueued `XL-*.prompt.md` files on disk whose leads the next run marks `covered` and permanently skips (reproduced in an isolated scratch test).
2. **State-file loss / desync (`xenwave_prompts.py:234, 281-285`):** `xenwave-secondpass.json` is written non-atomically and *before* `wave_queue` is appended, so a crash between lines 234 and 285 permanently skips queuing the second pass, and an interrupted write corrupts the JSON file.
3. **`second_passes()` crashes on blank queue lines or unqueued finished verifiers (`xenwave_prompts.py:227-228`):** `IndexError` on blank lines in `wave_queue` and `StopIteration` when a finished Gemini-tainted verifier (such as `XV-001B`) is absent from `wave_queue` or has no `after=` field.
4. **False-positive `ONE_GO_RE` filtering (`xenwave_prompts.py:172, 259-264`):** matching `one go|LEDGER.times|whole ledger` across `function + ' ' + reason` silently drops `ledger_check.py` failures with `(whole ledger)` in column 2 and new step-4 wrongly-clean redos whose reason mentions `one go` or `LEDGER.times`.
5. **Redo prompt overwrite race & chunk-id crashes (`xenwave_prompts.py:181, 273-277`):** `redo()` truncates and rewrites already-queued `-R` prompt files on every 5-minute cycle before checking `queued`; `base[2:4]`/`base[5:9]` fails with `KeyError: 'XC--001'` on `XFC-*` calibration chunks; a stray tab-only line in `REDO.tsv` fails with `KeyError: 'X-'`.
6. **Redo lead-ID collision (`xenwave_prompts.py:144-154, 245-258`):** redo finders reuse `## LEAD X44-xxxx-<nn>`, colliding in `covered` with pass-1 `needs-lab` leads (such as `X44-0147-04` and `X44-0249-02`) and silently dropping new redo leads.
7. **`FOLLOWUP_SCRIPT` protocol gaps (`xenwave_prompts.py:173-183`):** requires literal `done:` (missing bare `done` accepted by `lane_queue.py`), does not check `VERIFY.md`/`REDO.tsv`/`SUMMARY.md` before `DONE` (freezing `models` if `STATUS` is written early), concatenates `VERIFY.md` + `VARIANTS.md` with `cat` (dropping line 1 of `VARIANTS.md` if `VERIFY.md` lacks a trailing newline), and emits no end-of-stream sentinel to detect truncated/empty reports.
8. **Missing concurrency lock and non-atomic queue appends (`xenwave_prompts.py:243, 282-285`):** no `fcntl.flock` against overlapping runs; `open(..., 'a')` without a trailing-newline check or atomic replace risks glued or mid-line torn reads in `lane_queue.py`.

## Verification performed (read-only)

- Read all files in `/srv/lanes/xenwave/orchestrator/followups-review/` and `samples/`, plus `XEN-FINDER.template.md`, `XEN-FINDER-D0.template.md`, `REMOTE-LANE-HEADER.md`, and `chunks.tsv`.
- Audited live `XV-*` directories on `aws` (`STATUS`, `VERIFY.md`, `VARIANTS.md`, `REDO.tsv`, `SUMMARY.md`) and `/srv/lanes/XV-*` and `/srv/lanes/XL-*` on `aws2` read-only.
- Reproduced blocking issues #1, #3, #4, #5 in an isolated temporary directory under `/srv/lanes/XEN-FOLLOWUPS-REV-20261221/tmp/simtest` (deleted after running), with zero writes to any real queue, prompt, or state file.

## Model record (from `/srv/lanes/XEN-FOLLOWUPS-REV-20261221/out.jsonl`)

- Configured model (`lane.conf`): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`), independent model family from the code's author (Claude Opus 5.5).
- Observed assistant messages in `/srv/lanes/XEN-FOLLOWUPS-REV-20261221/out.jsonl` (zero refusal fallbacks, single model throughout):
- `ai-gateway/gemini/gemini-4-neon`: 13 assistant messages (plus this final wrap-up turn)
- Step breakdown: file reading, live read-only inspection on `aws` and `aws2`, isolated simulation tests, and drafting `REVIEW.md`, `SUMMARY.md`, and `STATUS` — all performed by `ai-gateway/gemini/gemini-4-neon` (`xhigh`).

# RESUBMIT-V3-core-qubesdb, 16 Dec 2026

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [#88](https://github.com/QubesOS/qubes-core-qubesdb/pull/88) | rewrite, narrowed to the per-qube storage limit in dom0 ([DECISION](PR-88/DECISION.md)) | 1 fix commit `ecd32b7a` (tree `f8f46463`), replaces `d6b5e283`; no test commit: the repository has no unit-test target and CI only builds packages | 4 files +80/-11 -> 3 files +26 | RPMs fc41/fc44 built; bare-metal e2e stock vs PR plus normal use (KSM off); scratch handler check under ASan/UBSan (passes on final tree, fails on an earlier draft); gcc/clang `-Wall -Werror`; `-Wextra` warnings 37 -> 37 | `proof-for-publish/QubesOS__qubes-core-qubesdb__88-rev2/` (new folder, to publish) | `JUDGE-QUEUE/items/RESUBMIT-V3-core-qubesdb-PR-88.json`, kind `pr-revision`, title changes, no reply |

Key result (bare metal, Qubes OS 4.3.2, 16 Dec): after root in the qube wrote 40,000 entries of 3,000 bytes, dom0's daemon for the qube went 2,196 -> 124,072 KiB RSS with all 40,000 entries on `main`, and 2,208 -> 18,716 KiB with 5,418 entries with this PR. Normal use (dom0 writes, rm, writes after rm, watch, restart, shutdown) was the same on both builds. All throwaway qubes removed; dom0 back on the stock 4.3.3 RPMs, `rpm -V` clean.

Dropped from #88 and recorded in [TRACKER-NOTES.md](TRACKER-NOTES.md): the queued-reply cap (duplicate of open PR #80), the non-blocking vchan change for qubes-issues#7269 (untested), two validation changes with no shown impact, plus two pre-existing defects seen while testing (fuzz harness setup, `memcpy` before the malloc check in `qubesdb_write()`).

## Council

| round | kind | critic | result |
|---|---|---|---|
| 1 | plan | openai/gpt-6.3-astra | blocking 4, answered in RESPONSES.md |
| 2 | patch | openai/gpt-6.3-astra | blocking 2, fixed (exact credit for replacements; handler-level check) |
| 3 | shape, tree `f8f46463` | openai/gpt-6.3-astra | ship, 0 blocking |
| body 1 | prose (cut-only) | openai/gpt-6.3-astra | clean, 14 cuts taken, one flagged sentence removed |

Records: `COUNCIL/RESUBMIT-V3-core-qubesdb-PR-88/` and `COUNCIL/RESUBMIT-V3-core-qubesdb-PR-88-body/` on the lab host. After round 3 only the commit message changed (same tree).

## Style-check WARNs

- Shape, `same-stmt` at `daemon/db-cmds.c:427`: the new refusal reuses `discard_data_and_send_error()`, the helper the repository guide and marmarek on #72 ask for; the shape critic agreed.
- Body, commit message, proof README and tracker notes: 0 failures, 0 warnings.

## Models, per step (from this lane's transcript and the tools' records)

| step | model |
|---|---|
| Original finding and first version of #88 | not on record (earlier lane) |
| Scope decision, code, commit message, FACTS, scripts, scratch checks, e2e runs, proof README, tracker notes | anthropic/claude-opus-5-5 (this lane; 371 of 371 assistant messages claude-opus-5-5, no refusal fallback) |
| PR body draft | anthropic/claude-opus-5-5 via prose_writer.py |
| Plan, patch, shape and prose reviews | openai/gpt-6.3-astra |
| Disclosure sentence | added by this lane |

Notes for the judge: the priority stays `[bug:low]` as set by the orchestrator. The plan critic asked the priority judge to weigh qubes-issues#10473 first. Earlier rework RESUBMIT-CODE-core-qubesdb-w2 wrote no code; nothing was reused from it.

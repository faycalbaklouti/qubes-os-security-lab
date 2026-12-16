# RESUBMIT-V3-core-qubesdb-2, 16 Dec 2026

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [#89](https://github.com/QubesOS/qubes-core-qubesdb/pull/89) | rewrite, narrowed to the allocation check in `qubesdb_write()` ([DECISION](PR-89/DECISION.md)) | 1 fix commit `a5393e4f` (tree `45e5eb1e`), replaces `26bc7ef9`; no test commit, because the repository has no unit-test target and CI only builds packages | 9 files +581/-64 -> 1 file +1/-1 | scratch three-arm check, gcc 13 and clang 18 (base SEGV, fix `malloc(3) failed` exit 1, reverted SEGV); RPMs fc41/fc44 + `make all` + fuzz target, on base and fix; bare-metal Qubes OS 4.3.2 live run, base/fix/base, with injected failure and normal use (KSM off) | `proof-for-publish/QubesOS__qubes-core-qubesdb__89-rev2/` (new folder, to publish) | `JUDGE-QUEUE/items/RESUBMIT-V3-core-qubesdb-2-PR-89.json`, kind `pr-revision`, title changes, no reply |

Key result (bare metal, Qubes OS 4.3.2, stock dom0 qubes-db-dom0 4.3.3, throwaway Fedora 44 qube): with
`malloc(2999)` forced to fail in the qube's daemon, a 2999-byte write made the stock daemon dump core
(`status=11/SEGV`). The fixed daemon printed `malloc(3) failed` and exited with `status=1/FAILURE`. With
main reinstalled, it crashed with SIGSEGV again. Normal use was the same on all three builds. The qube
was removed, and dom0's packages were not changed.

Left out of #89 and recorded in [TRACKER-NOTES.md](TRACKER-NOTES.md): zeroing freed memory,
`init_vchan()` reconnect cleanup, `qubesdb_destroy()` watches, `buffer_append(b, NULL, 0)`, the unchecked
`strdup("")` in `qubesdb_init()`, and the test infrastructure (overlaps #80). Also there: one untested
observation about the Windows reconnect path.

Decision for the orchestrator: both council critics preferred holding or closing #89, because no user
reported the crash. I kept it as a revision under the 16 Dec rule for already-submitted PRs: it cuts the
review to one line and completes the maintainer commit 31038b5. If you'd rather close #89, drop the queue
item; nothing else depends on it.

## Council

| round | kind | critic | result |
|---|---|---|---|
| 1 | plan | openai/gpt-6.3-astra | blocking 4; answered (duplicate search widened, builds added, two-tier fold; the hold rejected with reasons) |
| 2 | patch | openai/gpt-6.3-astra | blocking 2; live run done, hold rejected again; commit body tightened (tree unchanged) |
| 3 | shape, tree `45e5eb1e` | openai/gpt-6.3-astra | ship, 0 blocking |
| body 1 | prose (cut-only) | openai/gpt-6.3-astra | clean; 8 cuts taken; two skimmed sentences deleted, disclosure rewritten, fold merged to 5 sentences |
| body 2 | prose (cut-only), body + title | openai/gpt-6.3-astra | clean; 5 cuts taken; body.md = cut-body.r2.md byte for byte, title unchanged |

Records: `COUNCIL/RESUBMIT-V3-core-qubesdb-2-PR-89/` and `COUNCIL/RESUBMIT-V3-core-qubesdb-2-PR-89-body/`, each round with RESPONSES.md.

## Style-check

- commit message, body (`--kind pr-body`), shape (`--kind shape`), proof README (`--kind issue`): 0 failures, 0 warnings in the final versions.
- Earlier WARNs, all fixed: commit S6 (split sentence); body T6 and S6 (cut or rewritten); README lead, W11, S11 and S6 (rewritten).

## Models, per step (from this lane's transcript and the tools' records)

| step | model |
|---|---|
| Original finding | unknown (no record in RESUBMIT-ATTRIB) |
| Old head `26bc7ef9` code | Gemini 4 Carbon (DEEP-ATTRIB); not reused |
| Decision, code, commit message, FACTS, scratch check, build and live scripts, runs, proof README, tracker notes, disclosure sentence | anthropic/claude-opus-5-5 (this lane; all assistant messages claude-opus-5-5, no refusal fallback) |
| PR body draft | anthropic/claude-opus-5-5 via prose_writer.py |
| Plan, patch, shape and prose reviews | openai/gpt-6.3-astra |
| Kind and priority | `[bug:low]` from the orchestrator, unchanged |

Writer note: the brief says Fable 5.1 or Opus 5.5. Fable was unavailable at lane start (family.note), so
this lane ran on Claude Opus 5.5.


## Hold fix, 16 Dec 2026 (pre-judge automatic round 1)

- Disclosure sentence: now ends ", with nothing checked by hand", which is true for #89 (every step was done by AI models). The restored fact is recorded in `COUNCIL/RESUBMIT-V3-core-qubesdb-2-PR-89-body/round-2/RESPONSES.md`. body.md changed only in that line; style-check `--kind pr-body`: 0 failures, 0 warnings (one INFO note on line 1, unchanged text).
- Keep or close: the orchestrator decided on 2026-12-16T09:30Z to keep #89 in its narrowed form ([ORCHESTRATOR-DECISIONS.md](ORCHESTRATOR-DECISIONS.md)), so the open question above is settled.
- Queue item updated in place: `models.text` names the hold-fix edit, `notes` describe it, and the body's sha256 in `proof_placeholders_replaced` is the new file's. Tree `45e5eb1e`, head `a5393e4f`, bundle, push.md and title unchanged.
- Model for the hold fix: Claude Opus 5.5, through the ai-gateway-anthropic route after the direct anthropic route failed mid-session.

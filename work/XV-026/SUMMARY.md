# XV-026 summary

This lane reviewed all 33 LEAD lines noted by the ten Gemini 4 Neon finder lanes `XF44-0245` through `XF44-0254` across Xen r44 chunks `X44-0245` through `X44-0254` (`libxl_xshelp.c`, `tools/libs/vchan/`, `vchan-socket-proxy.c`, and `tools/xenstored/` `core.c`, `core.h`, `domain.c`, `hashtable.c`, `posix.c`, `list.h`). Lane `XF44-0251` had no leads. All 33 leads have a verdict in `VERIFY.md`, all 30 non-refuted leads have `xenidx.py` variant searches in `VARIANTS.md` and `variants/`, 30 clean rows (3 per lane) were re-reviewed in `SPOTCHECK.tsv`, and all 10 ledgers were checked with `ledger_check.py` and `LEDGER.times`.

**Important model-family notice (from `out.jsonl`):** All ten finder lanes (`XF44-0245`..`XF44-0254`) ran 100% on `ai-gateway/gemini/gemini-4-neon` (36 to 72 assistant messages each). This verification lane ran on second-family model `anthropic/claude-opus-5-5` across two passes (272 `toolUse` turns total, 8 `error` turns on Anthropic cyber safeguards), with refusal-fallback passes on `ai-gateway/gemini/gemini-4-neon` (thinking `xhigh`):
- **Verified independently on `anthropic/claude-opus-5-5` (26 of 33 leads):** `X44-0245-01`..`X44-0247-07` (13 leads, including `needs-lab` `X44-0247-01`, verified and drafted directly in Pass 1) and `X44-0248-01`..`X44-0252-05` (13 leads, including `needs-lab` `X44-0248-01`, `duplicate` `X44-0249-01`, and `needs-lab` `X44-0249-02`, independently re-checked in Pass 2 directly against `r44`, `r43`, `dev-qubes 119f9b8f47`, upstream `xen.git staging 4d908c5ec8`, `xsa-history.tsv`/XSA-481, and the tracker into `scratch/claude-recheck.md`, agreeing 13/13 with the earlier fallback verdicts).
- **Verified on `ai-gateway/gemini/gemini-4-neon` refusal fallback only (7 of 33 leads, 3 variants, and 30 spot-checks):** `X44-0253-01`..`X44-0253-06` and `X44-0254-01` (including `needs-lab` `X44-0253-04` and `X44-0254-01`), `V-026-01` (`needs-lab`), `V-026-02` (`needs-lab`), `V-026-03` (`duplicate`), and the 30 clean-row spot checks in `SPOTCHECK.tsv` (including the 1 `REDO.tsv` row `XF44-0249` `delnode_sub`). Anthropic cyber safeguards declined four consecutive Pass 2 retry attempts as `anthropic/claude-opus-5-5` began checking `X44-0253`/`X44-0254`, routing the turn back to `ai-gateway/gemini/gemini-4-neon`. Because those remaining items ran on the same model family as the finder lanes, `X44-0253-04`, `X44-0254-01`, `V-026-01`, and `V-026-02` (plus the 30 spot checks) still need cross-family verification downstream (note that `anthropic/claude-opus-5-5`'s earlier Pass 1 notes before refusal already agreed with `needs-lab` on `X44-0253-04`, and the three highest-impact `needs-lab` leads `X44-0247-01`, `X44-0248-01`, and `X44-0249-02` now have full `anthropic/claude-opus-5-5` second-family verification).

## Verdicts

| Verdict | Leads | Count |
|---|---|---:|
| refuted | X44-0245-01, X44-0246-04, X44-0249-03 | 3 |
| code-note | X44-0246-03, X44-0247-02, X44-0247-06, X44-0247-07, X44-0249-04, X44-0249-05, X44-0249-06, X44-0252-04, X44-0252-05, X44-0253-01, X44-0253-06 | 11 |
| needs-lab | X44-0247-01, X44-0248-01, X44-0249-02, X44-0253-04, X44-0254-01 | 5 |
| confirmed-source | (none) | 0 |
| duplicate | X44-0245-02 (`X44-0214-01`), X44-0246-01 (`qubes-vmm-xen#224` / adv 31), X44-0246-02 (`libxenvchan-blocking-unset.md`), X44-0247-03 (adv 31 / `m2-04`), X44-0247-04 (`libxenvchan-blocking-unset.md`), X44-0247-05 (adv 31 / `m2-04`), X44-0249-01 (`X44-0248-01`), X44-0250-01 (`X44-0249-06`), X44-0252-01 (`H1-xenstored` `03-a`), X44-0252-02 (`H1-xenstored` `03-b`), X44-0252-03 (`ENTRY-XEN-20261217` `FINDING-02`), X44-0253-02 (`ENTRY-XEN-20261217` `FINDING-03` / patch 07), X44-0253-03 (patch 06 / `X44-0256-03`), X44-0253-05 (`X44-0249-04`) | 14 |

Variant searches and targeted sweeps produced 3 variant entries in `VARIANTS.md`: `V-026-01` (`needs-lab`), `V-026-02` (`needs-lab`), and `V-026-03` (`duplicate X44-0256-01` / XSA-514).

## For a lab lane

All five `needs-lab` leads and two `needs-lab` variants affect host availability (no memory corruption or data leak demonstrated); `X44-0248-01` is the highest-impact item because a single unprivileged qube can abort dom0 `xenstored` host-wide on both Qubes R4.3 and R4.4.

| Item | Verified by | What a test should observe |
|---|---|---|
| X44-0248-01 (and X44-0249-01) | Claude Opus 5.5 (re-checked in Pass 2; agrees with Gemini 4 Neon fallback) | Single unprivileged qube raises XenStore `ACC_MEM` just below 2.5 MiB, then sends `XS_SET_PERMS` growing an existing node's perms from 1 to 5 (up to twice). `db_write()` -> `write_node_raw()` -> `write_node()` fails without setting `errno` while `acc_add_changed_dom()` set `errno = 0`; `do_set_perms()` returns `0` without replying and `consider_message()` aborts dom0 `xenstored` (`SIGABRT` on `assert(conn->in == NULL)` at `core.c:2158`), breaking XenStore host-wide (affects both r43 and r44; distinct from XSA-481). |
| X44-0249-02 | Claude Opus 5.5 (re-checked in Pass 2; agrees with Gemini 4 Neon fallback) | Single unprivileged qube opens a transaction, hits `ACC_TRANSNODES` (1,024) via reads (or caches a parent with a child in the transaction and deletes the child outside it), then loops `XS_RM` on its own directory inside the transaction. Observe unthrottled `"corruption detected ... error when deleting sub-nodes of ..."` and `"Checking store ..."` log floods and elevated dom0 `xenstore-read` latency (affects both r43 and r44). |
| V-026-01 | Gemini 4 Neon (fallback only; needs second-family review) | Single unprivileged qube caches `parent` in a transaction `T`, creates `parent/c` outside `T`, then calls `XS_RM("parent/c")` inside `T`. Observe `"Can't find child 'c' in ..."` and `"Checking store ..."` in dom0 logs from `delete_child()` (`core.c:1685`; affects both r43 and r44). |
| X44-0253-04 | Gemini 4 Neon (fallback only; Opus 5.5 Pass 1 notes agreed pre-refusal, Pass 2 refused before re-check) | Two cooperating qubes A and B: A grants `wB` on `dir`, B creates `dir/node`, A caches `dir` and `dir/node` in transaction `T`, B exits, A loops `XS_RM("dir")` in `T`. Observe `"Missing domain <B>"` plus `"error when deleting sub-nodes of ..."` (two `check_store()` runs on first `XS_RM`), followed by repeated `"error when deleting sub-nodes of ..."` + `check_store()` on every subsequent `XS_RM` (affects both r43 and r44). |
| X44-0254-01 & V-026-02 | Gemini 4 Neon (fallback only; needs second-family review) | Single unprivileged qube creates ~1,000 ~2 KiB paths colliding under unkeyed DJB2 (`"aN"`/`"b-"` pairs after a ~1,980-byte prefix), then floods unthrottled `XS_READ` on a colliding miss (and combines with `X44-0249-02` / `V-026-01` to trigger `O(N^2)` `check_store()` via `data.reachable`). Compare `xenstored` CPU and dom0 `xenstore-read` latency / `check_store()` duration against random keys (affects both r43 and r44). |
| X44-0247-01 | Claude Opus 5.5 | Stub domain clears `srv_live`, sends one event, and keeps advancing its vchan producer index without requesting notifications. Observe dom0 `vchan-socket-proxy` pinned near 100% of one vCPU in `discard_buffers()` and new libxl QMP connections to that qube getting no greeting until the stubdom stops or is destroyed (affects both r43 and r44). |

## Upstream-only notes (not Qubes defaults)

- **Nested `ro_front` keys (`X44-0245-01`):** `libxl__xs_writev_perms()` leaves intermediate directories guest-owned for `vdispl` (`<i>/resolution`, `<i>/unique-id`); Qubes never creates `vdispl` devices.
- **Transaction commit stale ACLs (`X44-0253-03`):** Duplicate of tracker patch `06` and `X44-0256-03`; additionally unreachable under Qubes due to patch `1011` disabling domid reuse.
- **Live-update dump/restore defects (`X44-0249-06`, `X44-0250-01`, `X44-0253-01`, `V-026-03`):** Reachable only when dom0 runs `XS_CONTROL` live-update, which Qubes does not use.

## Sample of clean rows

29 of 30 sampled clean rows agree (3 per lane across all 10 lanes, drawn with `awk -F'\t' '$7=="clean"' LEDGER.tsv | shuf -n 3 --random-source=<(yes 026)`).

One disagreement is recorded in `SPOTCHECK.tsv` and `REDO.tsv`:
- `XF44-0249` `delnode_sub` (`tools/xenstored/core.c:1691-1719`): marked `clean`, but line 1700-1708 clears `i->ta_node = false` via `access_node()` before calling `domain_nbentry_dec(conn, get_node_owner(node))`, returning `WALK_TREE_ERROR_STOP` for a transaction-cached node whose owner died, causing double `corrupt()`/`check_store()` and leaving an unthrottled `corrupt()` loop in that transaction. This is the caller half of `X44-0253-04` (`needs-lab`); only this row needs correcting in `XF44-0249`.

## Ledger checks

`ledger_check.py` returned `OK` (exit 0) for all 10 reviewer ledgers (350 functions total). Every lane has a `LEDGER.times` file with exact function-name parity (`diff_fn = 0`), strictly monotonic timestamps, and timestamps spread over 3.5 to 12.6 minutes (none written in one go).

| Lane | Rows | Distinct times | Largest batch | Span of times (min) | Lane start to STATUS (UTC) |
|---|---:|---:|---:|---:|---|
| XF44-0245 | 19 | 19 | 1 | 9.9 | 04:31:13 to 04:54:12 |
| XF44-0246 | 35 | 9 | 8 | 6.8 | 04:36:36 to 04:52:22 |
| XF44-0247 | 10 | 10 | 1 | 6.5 | 04:36:40 to 04:55:17 |
| XF44-0248 | 59 | 8 | 9 | 12.6 | 04:36:44 to 04:59:06 |
| XF44-0249 | 48 | 9 | 10 | 8.9 | 04:36:48 to 04:57:39 |
| XF44-0250 | 11 | 11 | 1 | 9.2 | 04:36:51 to 05:01:25 |
| XF44-0251 | 6 | 6 | 1 | 3.5 | 04:36:55 to 04:52:00 |
| XF44-0252 | 60 | 7 | 11 | 7.6 | 04:36:59 to 04:54:34 |
| XF44-0253 | 49 | 6 | 11 | 10.8 | 04:37:03 to 04:58:17 |
| XF44-0254 | 53 | 7 | 12 | 9.2 | 04:42:29 to 04:58:12 |

`REDO.tsv` has 1 row (`XF44-0249` `delnode_sub` from the clean-row spot check); zero ledger-gate failures and zero one-go ledgers.

## Model record

| Step | Model |
|---|---|
| Reviewer lanes `XF44-0245`..`XF44-0254` (inputs) | `ai-gateway/gemini/gemini-4-neon` (100% of assistant turns across all 10 transcripts: 72, 39, 38, 52, 55, 68, 36, 52, 45, 44 messages) |
| Setup, duplicate lookups, verification and drafting of `X44-0245-01`..`X44-0247-07` (13 leads, including `X44-0247-01`), initial pass on `X44-0248`..`X44-0254`, and initial 29 `xenidx.py` search setup (Pass 1) | `anthropic/claude-opus-5-5` (226 `toolUse` turns, 4 `error` turns ending on Anthropic cyber safeguards) |
| Source verification of `X44-0248-01`..`X44-0254-01` (20 leads), `X44-0253-03` `xenidx.py` run, review of all 30 variant search sets + targeted xenstored sweeps, 30 clean-row spot checks, 10 ledger/`LEDGER.times` audits, and initial assembly of `VERIFY.md`, `VARIANTS.md`, `SPOTCHECK.tsv`, `REDO.tsv`, `SUMMARY.md`, `STATUS` (Pass 1 fallback) | `ai-gateway/gemini/gemini-4-neon` (thinking `xhigh`, refusal fallback: 37 `toolUse` turns, 1 `stop` turn; `xenidx.py` embeddings by `Qwen/Qwen3-Embedding-0.6B`, ledger validation by `ledger_check.py`) |
| Independent second-family re-check of `X44-0248-01`..`X44-0252-05` (13 leads: all of `X44-0248`, `X44-0249`, `X44-0250`, `X44-0252`) against `r44`, `r43`, `dev-qubes 119f9b8f47`, upstream `xen.git staging 4d908c5ec8`, XSA-481, and earlier tracker records into `scratch/claude-recheck.md` (13/13 verdict agreement) (Pass 2) | `anthropic/claude-opus-5-5` (46 `toolUse` turns, 4 `error` turns ending on Anthropic cyber safeguards as Pass 2 moved into `X44-0253`/`X44-0254`) |
| Final transcript audit, folding Opus 5.5's completed Pass 2 re-check record (`X44-0248-01`..`X44-0252-05` and XSA-481/staging note) into `VERIFY.md` and `SUMMARY.md`, uploading to `aws`, and rewriting `STATUS` last (Pass 2 fallback; no new lead verification performed on Gemini) | `ai-gateway/gemini/gemini-4-neon` (thinking `xhigh`, refusal fallback) |

## Hosts and scope

- **aws2** (`qubes-lab-aws2`, boot_id `e8ad5338-df7d-4ce8-b79d-67546ebeb636`): `r44` and `r43` source reads, `xenidx.py` searches, `ledger_check.py`, `LEDGER.times`, and transcript audits.
- **Lab host aws** (boot_id `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`): reviewer lane dirs, `dev-qubes` `119f9b8f47` comparisons, tracker and earlier-lane lookups, and this lane dir `/srv/qubes-lab/runs/completion-20261212/XV-026/`.
- No test, VM, or lab was started; no test code was written; nothing was pushed, posted, mailed, or queued, and no proof folder was created.
- `skills loaded: qubes-code-quality (references/repos/xen.md) 2026-12-21T05:07Z`. This lane writes internal review records only (no patch, commit message, submitted text, tracker note, or proof README), so `style-check` did not apply and there are no WARNs to answer.

## Files

`VERIFY.md` (all 33 verdict lines first), `VARIANTS.md`, `SPOTCHECK.tsv`, `REDO.tsv`, `SUMMARY.md`, `STATUS`, and `variants/` (raw `xenidx.py` TSV outputs and `leads.json`).

# XEN-WAVE-TRIAGE-B10-20261222: Summary

Read-only skeptical triage and priority review of four live-reproduced Xen leads (`X44-0003-02`, `X44-0153-01`, `X44-0004-01`, `V-001B-03`) from `XL-001N`, `XL-015N`, and `XL-058`. No code was patched, no VMs were started, no subagents were spawned, and nothing was posted, commented, queued, or mailed.

## Counts

### By route

| Route | Count | Leads |
|---|---:|---|
| `xen-security` | 1 | `X44-0003-02` (patchless bug report to `security@xenproject.org` with explicit no-embargo reminder; `FACTS-X44-0003-02.md`) |
| `qubes-issue` | 0 | none (`X44-0003-02` and `X44-0004-01` are `bug:low` DoS/resource-leak findings under the Qubes OS threat model, excluded from `QubesOS/qubes-issues` under the 21 Dec rule; `X44-0153-01` is held; `V-001B-03` is a duplicate of B6 `V-001C-03`, which already carries the `qubes-issue` route) |
| `qubes-patch` | 0 | none (all four leads are in unmodified upstream Xen code) |
| `tracker-note` | 0 | none |
| `hold` | 1 | `X44-0153-01` (AMD-Vi twin of B4 `V-016-01`; `XL-015N` proved hard-IRQ re-entry under synchronous QEMU TCG emulation with `pre_send_done=0` and `async_pend=0`, not an actual early return before `IOMMU_CMD_BUFFER_HEAD_OFFSET` passes the wait descriptor) |
| `duplicate` | 2 | `X44-0004-01` (coupled `dummy_vcpu_info` root-cause sibling of B9 `V-001C-01` — merge `FACTS-X44-0004-01.md` into B9's single unified `xen-security` mail so `XL-058`'s live guest-visible `HVMIRQ_callback_vector` storm evidence is included without sending a second mail); `V-001B-03` (exact `XV-001B` copy of B6 `V-001C-03` at `xen/common/domctl.c:421`, already triaged and merged with `X44-0005-01` in `XEN-WAVE-TRIAGE-B6-20261222`, pending `B6-REV` edits) |

### By Qubes threat-model `kind:priority`

| `kind:priority` | Count | Leads |
|---|---:|---|
| `bug:low` | 2 | `X44-0003-02`, `X44-0004-01` |
| `bug:low` (provisional while held; `sec:low` if early return shown) | 1 | `X44-0153-01` |
| `sec:low` | 1 | `V-001B-03` (duplicate, follows canonical B6 `V-001C-03`) |

### By verdict

- `agree`: 3 (`X44-0003-02`, `X44-0004-01`, `V-001B-03`)
- `agree on the re-entry; the early return is unshown`: 1 (`X44-0153-01`)
- `refuted`: 0
- `needs-lab`: 0 (held item `X44-0153-01` records `lab: needed` on asynchronous bare-metal AMD-Vi hardware)

## Key notes for the orchestrator and downstream lanes

1. **`X44-0003-02` (`xen-security`, `FACTS-X44-0003-02.md`):** Ready for second-family triage review (Claude or GPT) and then a patchless bug report to `security@xenproject.org` (no embargo). Fully reproduced on unmodified nested `r44` (`Xen 4.22.0-1`, 6/6 across `XL-001N` + `XL-058`) and `r43` (`Xen 4.19.6-9`, 1/1 in `XL-001N`), KSM off.
2. **`X44-0004-01` (`duplicate` of B9 `V-001C-01`, addendum `FACTS-X44-0004-01.md`):** Do **not** queue a second mail to `security@xenproject.org`. Pass both `R/XEN-WAVE-TRIAGE-B9-XL059-20261222/FACTS-V-001C-01.md` and `R/XEN-WAVE-TRIAGE-B10-20261222/FACTS-X44-0004-01.md` to the single unified `dummy_vcpu_info` mail writer lane so the report cites `XL-058`'s live guest-visible `HVMIRQ_callback_vector` storm on `r44` (`0 -> 10` hits, 3/3 fresh boots without debug keys) alongside `XL-059`'s `r44` + `r43` `event_2l.c` proof.
3. **`X44-0153-01` (`hold`, no fact sheet):** Parallel to B4's held Intel VT-d twin `V-016-01`. `XL-015N` caught 12 hard-IRQ re-entries sharing `poll_slot` (`0x178e213a8`), but `pre_send_done=0` and `async_pend=0` under synchronous QEMU TCG emulation (its `phase1=12` hits occurred after `send_iommu_command()`'s `writel(TAIL)` at `_spin_unlock_irqrestore`, not in Window 1). A bare-metal AMD-Vi follow-up (`amd1bm` under `/root/e2e/LOCK`, 1 AMD-Vi unit `0000:00:00.2`, or a disposable AMD-Vi host) can test Window 1 (`pre_send_done > 0`) and Window 2 (`IOMMU_CMD_BUFFER_HEAD_OFFSET` behind the exiting wait's `COMPLETION_WAIT` entry). If confirmed on real hardware, unify with `V-016-01` into one `xen-security` mail.
4. **`V-001B-03` (`duplicate` of B6 `V-001C-03`, no fact sheet):** Already triaged in `XEN-WAVE-TRIAGE-B6-20261222` (merged with `X44-0005-01`, pending `B6-REV` editorial revisions). No action needed from B10.
5. **Cross-family provenance note:** This triage lane ran 100% on `ai-gateway/gemini/gemini-4-neon` (`xhigh`), the same model family as the finder (`XF44-*`) and lab (`XL-001N`, `XL-015N`, `XL-058`) lanes (while `XV-001C`, `XV-016B`, and `XV-027` ran 100% on `anthropic/claude-opus-5-5`). Run a non-Gemini (Claude or GPT) triage review before forwarding `FACTS-X44-0003-02.md` and `FACTS-X44-0004-01.md` to writer lanes.

## Model record (from this lane's transcript)

Verified from `/root/.omo/agent/sessions/--srv-lanes-XEN-WAVE-TRIAGE-B10-20261222--/2026-12-22T13-24-52-748Z_01a29ded-1f8c-7437-bbf9-bc7091ce60ff.jsonl` and `/srv/lanes/XEN-WAVE-TRIAGE-B10-20261222/out.jsonl`: 100% of assistant turns ran on `ai-gateway/gemini/gemini-4-neon` (`xhigh`), with zero refusal fallbacks and zero subagents.

| Step | Model |
|---|---|
| Discovery of finder (`XF44-0003`, `XF44-0004`, `XF44-0153`), verifier (`XV-001C`, `XV-001B`, `XV-016B`), lab (`XL-001N`, `XL-015N`, `XL-058`), raw lab logs/harnesses, and prior triage batches (`B1..B9`) | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |
| Independent code verification across `r44`, `r43`, partial clone of upstream `xen.git` (`staging` `779c0514aa`, `stable-4.22` `59e7e39179`, `stable-4.19` `f671f965a5`), introducing-commit tracing (`git show` / `git tag --contains`), `AGENTS.md` 5.1, and `SUPPORT.md` | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |
| Duplicate searches (`xenbits` `xsa.json` 550 XSAs through XSA-552, `xsa-history.tsv`, `xen-devel` `2026-06..2026-12` 12,270 messages, `QubesOS/qubes-issues` API, tracker, `ACTIONS.md`, `RECHECK.md`, `JUDGE-QUEUE`, wave r43/B1..B9 cross-checks) | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |
| Transcript provenance audit across all cited lanes and writing `TRIAGE.tsv`, `TRIAGE.md`, `FACTS-X44-0003-02.md`, `FACTS-X44-0004-01.md`, `SUMMARY.md`, and `STATUS` | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |

## Deliverables in `R/XEN-WAVE-TRIAGE-B10-20261222/` on `aws`

- `TRIAGE.tsv`
- `TRIAGE.md`
- `FACTS-X44-0003-02.md`
- `FACTS-X44-0004-01.md`
- `SUMMARY.md`
- `STATUS`

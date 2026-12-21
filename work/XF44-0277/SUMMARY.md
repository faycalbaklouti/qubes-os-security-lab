# Summary — XF44-0277 (Chunk X44-0277)

- **Chunk:** `X44-0277` (`r44`, initial class `D0`)
- **Files:** `xen/arch/x86/gdbsx.c:1-256` (6 functions), `xen/arch/x86/hpet.c:1-1002` (34 functions)
- **Model used (from session transcript):** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; 100% of assistant turns, no refusal fallbacks)
- **Steps performed by this model:** Class verification, exhaustive line-by-line source audit of all 40 functions, bug-class checklist (items a–l), upstream/r43/tracker duplicate and variant checks, `LEDGER.tsv` / `LEDGER.times` / `FINDINGS.md` / `CLASS.md` / `CHECKLIST.md` / `SUMMARY.md` authoring, and `ledger_check.py` verification.

## Counts

| Metric | Count |
|---|---:|
| Total functions | 40 |
| `clean` | 4 |
| `lead` (ledger rows) | 6 |
| `unreachable` | 30 |
| `not-built` | 0 |
| Unique leads in `FINDINGS.md` | 4 (1 security, 3 `code-note`) |
| Class changes (`D0 -> G`) | 6 |

## Class Changes (`D0 -> G`)

6 functions in `xen/arch/x86/hpet.c` were moved from `D0` to `G` because an unprivileged HVM, PVH, or PV guest controls `per_cpu(timer_deadline, cpu)` via `VCPUOP_set_singleshot_timer` (`xen/common/domain.c:2253-2278`) or `HYPERVISOR_set_timer_op` (`xen/common/sched/core.c:2044-2078`), and on `!X86_FEATURE_XEN_ARAT` hosts where HPET broadcast is active, idle deep C-state entry/exit and broadcast handling pass that deadline directly through these functions (`CLASS.md`):

- `ns2ticks`, `hpet_next_event`, `reprogram_hpet_evt_channel`, `handle_hpet_broadcast`, `hpet_broadcast_enter`, `hpet_broadcast_exit`.

All 6 functions in `xen/arch/x86/gdbsx.c` and the remaining 28 functions in `xen/arch/x86/hpet.c` were verified non-G (dom0-only via `XSM_PRIV` or RTC I/O port permissions, boot-only `__init`, or hardware/pCPU-internal with no guest input).

## Leads

| Lead ID | Location | Kind | Defect Rating | Trigger under Qubes Defaults | Summary |
|---|---|---|---|---|---|
| `X44-0277-01` | `xen/arch/x86/hpet.c:118` | Security (G-class) | high | low | `ns2ticks()` 64-bit multiplication overflow makes `delta > UINT32_MAX` dead code (regression from Xen 4.22 commit `5eedd1fa1d`) and wraps to `0`, causing an infinite loop with IRQs disabled and `ch->lock` held in `reprogram_hpet_evt_channel(..., force=1)` |
| `X44-0277-02` | `xen/arch/x86/gdbsx.c:102` | `code-note` (D0) | high | low | `dbg_pv_va2mfn()` omits `_PAGE_PRESENT`, page-owner, writable-type, and refcount checks on L1 PTEs (allowing arbitrary host MFN read/write from non-present PV PTEs) and omits `mfn_valid()` before `map_domain_page(pgd3val)` |
| `X44-0277-03` | `xen/arch/x86/gdbsx.c:37` | `code-note` (D0) | medium | low | `dbg_hvm_va2mfn()` and `dbg_pv_va2mfn()` dereference `dp->vcpu[0]` without checking `dp->vcpu` / `max_vcpus`; `dbg_hvm_va2mfn()` also returns non-RAM `p2m_mmio_direct` MFNs without `mfn_valid()` |
| `X44-0277-04` | `xen/arch/x86/hpet.c:600` | `code-note` (BOOT/D0) | medium | low | `hpet_broadcast_init()` leaves `hpet_events` allocated with `msi.irq >= 0` on failure, causing a NULL pointer dereference in `hpet_broadcast_resume()` -> `__hpet_setup_msi_irq()` / `hpet_msi_write()` on S3 resume (plus boot-OOM NULL deref in `hpet_setup_msi_irq()` -> `destroy_irq()` -> `hpet_msi_mask()`) |

## Verification

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0277 LEDGER.tsv`: `OK X44-0277 rows=40` (exit 0).
- All `## LEAD` headers in `FINDINGS.md` verified against `wave_status.py`'s `LEAD_RE`.
- Deliverables synced to `/srv/qubes-lab/runs/completion-20261212/XF44-0277/` on `aws`.

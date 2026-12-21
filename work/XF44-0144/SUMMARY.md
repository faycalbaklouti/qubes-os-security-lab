# Summary — Lane XF44-0144 (Chunk X44-0144: `xen/arch/x86/irq.c:1-1496`)

## Function Verdict Counts

| Metric | Count |
|---|---:|
| Total functions in chunk `X44-0144` | 57 |
| `clean` | 30 |
| `lead` (functions participating in a defect lead) | 8 |
| `unreachable` (boot `__init` / CPU bring-up / dom0-only lifecycle) | 18 |
| `not-built` (`_trace_irq_mask`, `CONFIG_TRACEBUFFER` unset) | 1 |
| Distinct defect leads in `FINDINGS.md` | 6 |

`ledger_check.py` result: `OK X44-0144 rows=57`.

## Leads by Confidence (`defect` / `trigger under Qubes defaults`)

| Lead ID | Location | Functions in chunk | `defect` | `trigger under Qubes defaults` | One-line summary |
|---|---|---|---|---|---|
| `X44-0144-03` | `xen/arch/x86/irq.c:345` | `destroy_irq` | `high` | `high` | `destroy_irq()` clears `IRQ_GUEST` and raw-`xfree`s live `irq_guest_action_t` on bound secondary `MAP_PIRQ_TYPE_MULTI_MSI` IRQs (`unmap_domain_pirq` only force-unbinds `pirq + 0`), causing active `eoi_timer` Xen heap UAF, deterministic `BUG_ON(irq <= 0)` in `pirq_guest_unbind`, NULL `pirq_info` race, and `cpu_eoi_map` heap leak. |
| `X44-0144-01` | `xen/arch/x86/irq.c:227` | `_clear_irq_vector`, `_assign_irq_vector`, `irq_move_cleanup_interrupt` | `high` | `medium` | `_clear_irq_vector()` ignores `move_cleanup_count > 0`, `_assign_irq_vector()` returns `0` on the pending-move fallback leaving `desc->arch.used == IRQ_RESERVED`, and `irq_move_cleanup_interrupt()` mutates `vector_irq` without re-validating its unlocked read under `desc->lock`. |
| `X44-0144-04` | `xen/arch/x86/irq.c:1030` | `irq_ratelimit_timer_fn` | `high` | `medium` | `irq_ratelimit_timer_fn()` unconditionally calls `desc->handler->enable(desc)` without checking `IRQ_DISABLED`, unmasking an unbound level-triggered IO-APIC GSI in hardware and bypassing `do_IRQ`'s `IRQ_GUEST`-only ratelimiter. |
| `X44-0144-06` | `xen/arch/x86/irq.c:1454` | `flush_ready_eoi` | `high` | `medium` | `flush_ready_eoi()` pops `ready == 1` `pending_eoi` entries without calling `ack_APIC_irq()` when `unmap_domain_pirq`/`destroy_irq` reset a lower-vector non-maskable MSI (`ACKTYPE_EOI`) descriptor's `handler` to `&no_irq_type` (`no_irq_type.end == NULL` on x86), permanently stranding its Local APIC `ISR` bit. |
| `X44-0144-05` | `xen/arch/x86/irq.c:1261` | `irq_guest_eoi_timer_fn` | `high` | `low` | `irq_guest_eoi_timer_fn()` copies `action->cpu_eoi_map` into `this_cpu(scratch_cpumask)` and calls `spin_unlock_irq(&desc->lock)` before `on_selected_cpus()`, exposing `scratch_cpumask` to hardirq overwrite (`msi_compose_msg` at `xen/arch/x86/msi.c:166`). |
| `X44-0144-02` | `xen/arch/x86/irq.c:305` | `create_irq` | `medium` | `low` | `create_irq()` grants `irq_permit_access(current->domain, irq)` and writes `creator_domid` unlocked before `d->event_lock` serialization in `allocate_and_map_msi_pirq()`, allowing concurrent `index = irq` mapping before `destroy_irq(irq)` on multi-vCPU callers (`max_vcpus = 1` on Qubes stub domains by default). |

All 6 leads were verified present in `r44` (`Xen 4.22.0` + Qubes `main` patches), `r43` (`Xen 4.19.6-9` + Qubes `release4.3` patches), and newest upstream `QubesOS/xen` (`119f9b8f47`, `4.23-unstable`), with no duplicates in `xsa-history.tsv` or `/srv/qubes-lab/tracker`.

## `scope.tsv` Reachability Note Check

- `scope.tsv` assigns class `G` to `xen/arch/x86/irq.c`. Class `G` is accurate.
- Two minor corrections for `irq.c:1-1496`: (1) `irq.c` does not implement IOMMU DMA page mappings or IOMMU fault handlers itself, only the generic IRQ/vector helpers those IOMMU MSIs call; (2) in addition to stub-domain `PHYSDEVOP_map_pirq` / `PHYSDEVOP_unmap_pirq` / `XEN_DOMCTL_bind_pt_irq` and qube EOI / MSI-X table writes, guests with bound PIRQ event channels (including PV64 stub domains) also reach `pirq_set_affinity`, `set_pirq_eoi`, `clear_pirq_eoi`, `alloc_pirq_struct`, and `pirq_cleanup_check` via `EVTCHNOP_bind_pirq`, `EVTCHNOP_bind_vcpu`, `EVTCHNOP_close`, and `PHYSDEVOP_pirq_eoi_gmfn_v1/v2`.

## Models Used (from Session Transcript)

- Source reading and per-function ledger rows 1–19 (`parse_irq_vector_map_param` through `_assign_irq_vector`): `ai-gateway/gemini/gemini-4-neon` (34 assistant messages in current session transcript `01a29679-8652-7861-8dd4-2b0a9b143569.jsonl`).
- Source reading and per-function ledger rows 20–57 (`assign_irq_vector` through `set_eoi_ready`), bug-class review pass (`CHECKLIST.md`), XSA/upstream/tracker duplicate checks, `r43` comparison, `xenidx.py` variant checks (`FINDINGS.md`), `ledger_check.py` verification, and `SUMMARY.md`: `ai-gateway/gemini/gemini-4-carbon` (retry-engine fallback after `ai-gateway/gemini/gemini-4-neon` failed mid-session).
- Prior interrupted `attempt-1` (wrote no deliverables): `ai-gateway/gemini/gemini-4-neon` and `ai-gateway/gemini/gemini-4-carbon`.
- No submitted patches or public prose were written in this session (internal source-review deliverables only).

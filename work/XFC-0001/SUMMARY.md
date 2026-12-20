# Summary — Lane XFC-0001 / Chunk C-0001

Chunk: `C-0001` (`calib/1/xen/arch/x86/irq.c:1497-2972`, tree `calib`, context `r44`, class `G`, 1476 lines, 25 functions).

## Function Counts (`LEDGER.tsv`)

- Total functions: 25
- Clean: 17
- Lead: 4 (`__pirq_guest_unbind`, `map_domain_pirq`, `unmap_domain_pirq`, `allocate_pirq`)
- Unreachable: 4 (`dump_irqs`, `setup_dump_irqs`, `fixup_irqs`, `fixup_eoi`)
- Not-built: 0

`ledger_check.py` result: `OK C-0001 rows=25` (exit 0).

## Leads by Confidence (`FINDINGS.md`, 5 leads total)

- High (3):
  - `C-0001-01` (`calib/1/xen/arch/x86/irq.c:2928`): `allocate_pirq()` and `map_domain_pirq()` bypass all `MAP_PIRQ_TYPE_MULTI_MSI` validation when caller supplies `pirq >= 0` (1-hypercall `ZERO_BLOCK_PTR` host crash with `entry_nr = 0`, overlapping `pirq + k` corruption / `BUG_ON` host crash, out-of-bounds `pirq` insertion, `!iommu_intremap` bypass).
  - `C-0001-02` (`calib/1/xen/arch/x86/irq.c:2449`): `unmap_domain_pirq()` only calls `pirq_guest_force_unbind()` on vector 0 of a Multi-MSI group, leaving secondary bound vectors un-unbound so `destroy_irq()` frees live `irq_guest_action_t` without `kill_timer()` (hypervisor timer-heap UAF on non-maskable MSI) and triggers deterministic `BUG_ON` host crashes at lines `1771` / `1859`.
  - `C-0001-03` (`calib/1/xen/arch/x86/irq.c:2199`): `map_domain_pirq()` and `unmap_domain_pirq()` accept `pirq == 0`, colliding with `domain_irq_to_pirq()`'s `0` unmapped sentinel (and `-0 == 0` on forced unbind), allowing a stub domain on any MSI or MSI-X passthrough device to delete the `irq_pirq` slot while `info(0)->arch.irq = -irq0` remains bound and trigger a deterministic NULL pointer dereference host crash in `clear_domain_irq_pirq()`.
- Medium (2):
  - `C-0001-04` (`calib/1/xen/arch/x86/irq.c:2345`): `map_domain_pirq()` Multi-MSI error recovery double-unlocks `desc->lock` on `create_irq()` / `prepare_domain_irq_pirq()` failure (causing immediate CPU self-deadlock at line `2351` or `destroy_irq()`), leaks `irq` when `prepare_domain_irq_pirq()` fails, and omits `clear_domain_irq_pirq()` before `cleanup_domain_irq_pirq()` on any `nr >= 1` rollback (leaving dangling `info->arch.irq > 0` -> NULL pointer dereference on unmap/teardown).
  - `C-0001-05` (`calib/1/xen/arch/x86/irq.c:1797`): `__pirq_guest_unbind()` drops `desc->lock` in the `ACKTYPE_EOI` branch when `action->nr_guests != 0` and re-reads stale `action->nr_guests` after relocking, permitting a concurrent PV unbind (`evtchn_close`, which does not hold `pcidevs_lock()`) of the last guest to free `action` and cause a hypervisor heap use-after-free and double-free of `irq_guest_action_t`.
- Low (0): none.

## `scope.tsv` Reachability Check

`scope.tsv` class `G` for `xen/arch/x86/irq.c` is accurate, as are the stubdom pirq/MSI binding, HVM driver-domain EOI, and device-interrupt paths. However, the note inaccurately attributes IOMMU DMA mappings/faults and MSI-X table writes to `arch/x86/irq.c`, omits non-passthrough PV64 stubdom (`PHYSDEVOP_eoi`/`IRQ_UNMASK_NOTIFY`/`irq_status_query`/`get_free_pirq`, `XEN_DMOP_inject_msi`) and HVM/PVH (`EVTCHNOP_bind_pirq`/`close`) paths into this file, and does not note that `dump_irqs`, `setup_dump_irqs`, `fixup_irqs`, and `fixup_eoi` are strictly dom0/boot-only.

## Model Record

- Model used for all steps (source review, caller/callee tracing, bug-class checklist, lead analysis, ledger verification, and deliverable drafting): `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`), with no refusal fallbacks.

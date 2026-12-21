# Summary: XF44-0163 (`X44-0163`, `xen/drivers/passthrough/vtd/intremap.c:1-839`, tree `r44`)

## Function Counts

- Functions reviewed: 22
- clean: 13
- lead: 2 (`alloc_remap_entry`, `msi_msg_to_remap_entry`)
- unreachable: 7 (`init_apic_pin_2_ir_idx`, `intel_iommu_supports_eim`, `intel_setup_hpet_msi`, `enable_intremap`, `disable_intremap`, `intel_iommu_enable_eim`, `intel_iommu_disable_eim`)
- not-built: 0
- `ledger_check.py`: `OK X44-0163 rows=22`

## Leads by Confidence

Total leads: 3 (1 duplicate of earlier tracker finding `EXP-U39-01`, 2 new).

1. **`X44-0163-01`** (`xen/drivers/passthrough/vtd/intremap.c:267`) - `defect: high`, `trigger under Qubes defaults: medium` - **duplicate of `EXP-U39-01`** (`work/EXP-U39/finding-01/report.md`, retained in tracker, still unfixed in `r44`, `r43`, and upstream `xen.git` `119f9b8f47`). `alloc_remap_entry()` returns end index `i` instead of start index `i - nr + 1` for multi-MSI (`nr > 1`), causing `msi_msg_to_remap_entry()` to overwrite or clear up to `nr - 1` adjacent live IRTEs (dom0/other qubes) or assign indices `>= IREMAP_ENTRY_NR`.
2. **`X44-0163-03`** (`xen/drivers/passthrough/vtd/intremap.c:539`) - `defect: high`, `trigger under Qubes defaults: medium` - **new**. `alloc_remap_entry()` determines free slots strictly via `p->val == 0` with no reservation bitmap; `msi_msg_to_remap_entry()` populates only slot 0 before dropping `iommu->intremap.lock`, leaving multi-MSI slots `1 .. nr - 1` zero while `map_domain_pirq()` runs per-domain IRQ allocation (`irq.c:2309-2333`). Concurrent `alloc_remap_entry()` on another PCPU (dom0 or another stubdom on the same DRHD) aliases those slots, leading to IRTE overwrite and double-free. Persists even after fixing `X44-0163-01`.
3. **`X44-0163-02`** (`xen/drivers/passthrough/vtd/intremap.c:530`) - `defect: high`, `trigger under Qubes defaults: low` - **new**. In `msi_msg_to_remap_entry(..., msg=NULL)`, the teardown loop calls `free_remap_entry(iommu, msi_desc->remap_index + i)` for `i = 0 .. nr - 1` without checking `msi_desc->remap_index >= 0`. When `remap_index == -1` and `nr > 1`, `i = 1 .. nr - 1` clears live IRTEs `0 .. nr - 2` (boot IO-APIC/HPET/dom0 entries) and decrements `iommu->intremap.num` by `nr - 1`. Reaching `msi_free_irq()` with `remap_index == -1` and `nr > 1` requires either IRTE table exhaustion or a multi-vCPU race into `irq.c:2277` (default Qubes stubdoms have `max_vcpus = 1`).

## Scope Check (`scope.tsv`)

Class `G` is accurate because PV64 stub domains (`XSM_DM_PRIV`) reach `msi_msg_write_remap_rte()` via `PHYSDEVOP_map_pirq` / `unmap_pirq` and `XEN_DOMCTL_bind_pt_irq` / `unbind_pt_irq`, and HVM driver domains indirectly trigger `io_apic_{read,write}_remap_rte()` on legacy INTx passthrough. However, `scope.tsv`'s note overstates direct guest reach for this file: guest MSI-X table MMIO writes do not directly enter `intremap.c`, DMA mappings/fault handling are in `iommu.c`, PVH AppVMs cannot reach `intremap.c`, 7 of 22 functions are boot/S3/shutdown-only (`unreachable`), and 2 functions serve only Xen's internal HPET timer.

## Boot-Only Notes (Out of Threat Model)

Not filed as leads (unreachable by guests, stub domains, or driver domains):
- `init_apic_pin_2_ir_idx()` (`intremap.c:74-79`): calls `xfree(apic_pin_2_ir_idx)` on OOM without clearing the global pointer to `NULL`.
- `intel_setup_hpet_msi()` (`intremap.c:627-631`): dereferences `hpet_to_iommu()` without checking for `NULL`.

## Model Record

- Source review, caller/input tracing, bug-class checklist, duplicate/r43/variant checks, and report drafting: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; verified from session transcript, 100% of assistant turns, zero refusal fallbacks).
- No patches, PRs, issues, mails, or proof folders were generated or queued (source-review lane only).

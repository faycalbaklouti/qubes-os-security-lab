# Summary — XF43-0045 (Chunk X43-0045)

Chunk: `X43-0045` | tree `r43` | class `G` | `xen/arch/x86/mm/p2m.c:1478-2213` (736 lines, 12 functions)

## Counts
- Functions reviewed: 12
- `clean`: 7 (`p2m_get_p2m`, `np2m_schedule`, `mmio_order`, `map_mmio_regions`, `unmap_mmio_regions`, `p2m_add_foreign`, `relinquish_p2m_mapping`)
- `lead`: 2 (`paging_gva_to_gfn`, `xenmem_add_to_physmap_one`)
- `unreachable`: 2 (`p2m_get_nestedp2m_locked`, `p2m_get_nestedp2m`)
- `not-built`: 1 (`audit_p2m`, `P2M_AUDIT == 0` because `CONFIG_DEBUG` is unset)
- `ledger_check.py`: `OK X43-0045 rows=12`

## Leads by confidence
1. **`X43-0045-02` (`xen/arch/x86/mm/p2m.c:2080`, `xenmem_add_to_physmap_one`)** — `defect: high`, `trigger under Qubes defaults: low`
   - Incomplete XSA-535 and XSA-537 handling: on the `is_special_page(mfn_to_page(prev_mfn))` branch (`p2m.c:2080-2082`, and sibling `p2m_add_foreign()` at `p2m.c:1935-1937`), `p2m_remove_page()` clears M2P (`p2m.c:555`) before EPT/NPT PTE removal (`p2m.c:561`), deferred EPT TLB flush (`put_gfn()`), and deferred IOMMU IOTLB flush (`XENMAPSPACE_gmfn_range`), without pinning `prev_mfn` or suspending `iommu_dont_flush_iotlb`. Additionally, on `XENMAPSPACE_gmfn_range` with IOMMU, if `p2m_add_page()` fails at `p2m.c:2103` after `p2m_remove_page(old_gfn)` at `p2m.c:2099`, `p2m.c:2117-2134` calls `put_page(page)` before `common/memory.c:939` runs `iommu_iotlb_flush_all()`.
   - When grant table v2 is enabled, a racing vCPU calling `GNTTABOP_set_version(1)` -> `gnttab_unpopulate_status_frames()` frees the Xen heap status page before EPT/NPT and IOMMU TLB flushes. Blocked under Qubes OS defaults only because `qubes-vmm-xen` applies `1015-gnttab-disable-grant-tables-v2-by-default.patch` (`GNTTAB_MAX_VERSION == 1`). Unfixed in `r43`, `r44`, and newest upstream Xen (`119f9b8f47`).
2. **`X43-0045-01` (`xen/arch/x86/mm/p2m.c:1622`, `paging_gva_to_gfn`)** — `defect: high`, `trigger under Qubes defaults: low`
   - Assigning `*pfec & PFEC_write_access` (`1U << 1`) and `*pfec & PFEC_insn_fetch` (`1U << 4`) without `!!` to 1-bit `unsigned int` bitfields in `struct npfec` truncates both fields to `0`, disabling L1 EPT/NPT write and execute permission enforcement in `nvmx_hap_walk_L1_p2m()` and `nsvm_hap_walk_L1_p2m()`.
   - Requires nested HVM (disabled by default in Qubes OS via `qubes-core-admin/templates/libvirt/xen.xml:25-27` and `libxl_create.c:529`, and not guest-settable), and breaks L2->L1 isolation inside a nested-HVM guest rather than L0 host isolation. Unfixed in `r43`, `r44`, and newest upstream Xen (`119f9b8f47`).

## Reachability note check (`scope.tsv`)
- `scope.tsv` correctly classifies `xen/arch/x86/mm/p2m.c` as `G` and accurately notes that altp2m, PoD, and nested p2m are off unless configured.
- Omissions in `scope.tsv`: a PV64 stub domain also reaches `map_mmio_regions()` and `unmap_mmio_regions()` on its target HVM domain via `XEN_DOMCTL_memory_mapping` (`common/domctl.c:433-468`, `XSM_DM_PRIV`, restricted by `iomem_access_permitted` on both domains), and reaches `xenmem_add_to_physmap_one()` via `XEN_DMOP_relocate_memory` (`hvm/dm.c:575`) and `XENMEM_add_to_physmap(_batch)`.

## Model record (from session transcript)
- Source review, ledger generation, bug-class checklist, duplicate/r44/variant checks, and report drafting: `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`, 100% of assistant turns; no refusal fallbacks occurred). No submitted code or public prose was written.

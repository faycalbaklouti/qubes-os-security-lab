VERDICT X43-0047-01: duplicate X43-0044-02 (XV-031 code-note for X43-0044-02 and X43-0044-03; my reading: code-note for the remove_from_physmap self-race; see V-032-02 in VARIANTS.md for the ioreq second route into #11325)
VERDICT X43-0047-02: duplicate X44-0133-01 (XV-014 confirmed-source; same code in r43 and dev-qubes; my reading: confirmed-source, low weight)
VERDICT X43-0047-03: duplicate EXP-U4-04 (tracker proofs/xenproject__xen__pod-order-and-chunk; r44 copy X44-0133-02 in XV-014; my reading: code-note)
VERDICT X43-0048-01: duplicate X44-0146-01 (XV-016 needs-lab; same code in r43 and dev-qubes; my reading: needs-lab)
VERDICT X43-0050-01: duplicate X44-0154-01 (XV-016 needs-lab; same code in r43 and dev-qubes; my reading: needs-lab)
VERDICT X43-0050-02: duplicate X44-0154-02 (XV-016 code-note; my reading: code-note)
VERDICT X43-0050-03: duplicate X44-0154-03 (XV-016 code-note; my reading: code-note)
VERDICT X43-0051-01: duplicate X44-0155-01 (XV-016 needs-lab; same code in r43 and dev-qubes; my reading: needs-lab)
VERDICT X43-0051-02: duplicate X44-0154-02 (XV-016 code-note; the extra MSI enable that only r43 has is a separate code-note, removed upstream by 83187a21fd)
VERDICT X43-0051-03: duplicate X44-0154-03 (XV-016 code-note; my reading: code-note)
VERDICT X43-0052-01: refuted
VERDICT X43-0052-02: refuted
VERDICT X43-0052-03: refuted
VERDICT X43-0052-04: refuted
VERDICT X43-0055-01: duplicate X44-0180-01 (XV-019 needs-lab; same code in r43 and dev-qubes; my reading: needs-lab)

# XV-032: second review of the r43 leads in chunks X43-0047 to X43-0056

Ten Gemini 4 Neon finder lanes (XF43-0047 to XF43-0056) noted 15 leads, in seven of the lanes. XF43-0049, XF43-0053, XF43-0054 and XF43-0056 noted none. I read each lead's header line and then the code, its callers and the checks in front of it. The descriptions below are my own.

Line numbers refer to r43 (`/srv/lanes/xenwave/trees/r43`, Xen 4.19.6 with the qubes-vmm-xen release4.3 queue at rel 9) unless a line names another tree. r44 is `trees/r44` (Xen 4.22.0). dev-qubes is `/srv/qubes-lab/repos/xen` at `119f9b8f47` (2026-11-22). The Qubes defaults are those of the xenwave README: XSM off (dummy policy), AppVMs PVH, HVM qubes with a PV64 stub domain, PV32 and shadow paging off, no `ats` or `gnttab=max-ver:2` on the Xen command line.

## X43-0047-01 | xen/common/memory.c:1641

Code. `XENMEM_remove_from_physmap` looks up the frame with `get_page_from_gfn()` (memory.c:1641). That call takes a page reference, but the gfn lock is not held once it returns. The handler then passes the MFN it found to `guest_physmap_remove_page()` (1644-1645). `p2m_remove_page()` takes the gfn lock (p2m.c:597), and `p2m_remove_entry()` compares the current entry with the MFN it was given only when `p2m_is_valid(t)` holds (p2m.c:540-543). That covers the RAM and MMIO types (p2m.h:171). If a second vCPU changes the entry in between, the removal still goes ahead when the entry is now:

- a hole, because the second vCPU moved the page to another gfn with `XENMAPSPACE_gmfn`. The M2P loop (p2m.c:549-556) then marks the page's M2P entry invalid, although the new gfn maps the page;
- a grant mapping placed at that gfn. `p2m_set_entry(..., p2m_invalid)` (p2m.c:561-562) drops it. The M2P loop leaves it alone, because grant types count as special (p2m.h:146-148);
- a PoD entry. It is dropped without lowering the PoD entry count. Because `get_page_from_gfn()` passes `P2M_ALLOC` (memory.c:1641), an existing PoD entry is populated first, so reaching `p2m_remove_entry()` with a PoD entry requires another caller to mark that gfn PoD in between; at runtime only dom0 or a stub domain on its target can do that (memory.c:211-213 refuses `d == curr_d`, while dom0/libxl only creates PoD entries at build time when `target_memkb < max_memkb` without passthrough).

Reach. Any HVM or PVH qube can do this to itself with two vCPUs. The call needs a translated domain and passes `xsm_remove_from_physmap(XSM_TARGET)` (memory.c:1632-1634). `XENMAPSPACE_gmfn` and grant maps are open to the same qube. A stub domain can do the same to its target.

Effect. Under Qubes defaults the effect stays inside the calling domain:

- With the M2P entry invalid, the next `XENMAPSPACE_gmfn` move of that page fails with -EXDEV (p2m.c:2067-2073), and `p2m_add_page()` skips its alias check for the frame (p2m.c:717-735). A guest can ask Xen to add an already mapped frame in only two ways. The `XENMAPSPACE_gmfn` move is refused. The shared_info and v1 grant-table frames can end up at two gfns of the same domain, but they are Xen heap pages: `put_page_alloc_ref()` never frees those (xen/mm.h:641-648), and they are freed only when the domain is destroyed.
- The one path that frees a page after looking up its gfn in the M2P is the final loop of `memory_exchange()` (memory.c:751). It can't run for HVM or PVH domains, because `steal_page()` returns -EOPNOTSUPP for `paging_mode_external()` domains (mm.c:4394-4395).
- The grant v2 status-frame case (grant_table.c:1854-1866, the XSA-379 path) needs `gnttab=max-ver:2`. r43 builds with `GNTTAB_MAX_VERSION 1` (grant_table.c:185-189).
- Dropping a grant entry removes only the caller's own p2m mapping. The maptrack entry keeps its page reference, so the granting domain's page can't be freed while it is mapped. The caller's later unmap fails at `replace_grant_p2m_mapping()` (hvm/grant_table.c:49-56), and the grant stays in use until the caller dies. The caller could get the same result by never unmapping.
- A PoD count that is too high affects only the target's own PoD accounting.

Newer code. r44 and dev-qubes carry upstream b04114ae2d ("x86/P2M: correct old entry checking in p2m_remove_entry()", 11 Mar 2025, first in 4.21.0-rc1; r44 p2m.c:555, dev-qubes p2m.c:555). It also checks holes and rejects PoD entries, so the hole and PoD cases return -EILSEQ there. The unlocked lookup in `XENMEM_remove_from_physmap` is unchanged in dev-qubes (memory.c:1775-1783), and a grant entry for the same MFN can still be dropped there. b04114ae2d was not an XSA and is not in r43. In xsa-history.tsv, XSA-378 touched `p2m_remove_entry()` only for `p2m_mmio_direct`.

Earlier reports. Lane XF43-0044 reported the same gap in `p2m_remove_entry()` from the p2m.c side: X43-0044-02 (M2P cleared on a hole, p2m.c:554) and X43-0044-03 (grant and foreign entries not checked, p2m.c:540). XV-031 judged both as `code-note`, and I agree for the `XENMEM_remove_from_physmap` self-race itself. However, checking other callers of `p2m_remove_page()` for `VARIANTS.md` turned up `V-032-02` (`hvm_remove_ioreq_gfn()`), where this same r43 `p2m_remove_entry()` hole gap creates a second trigger route into `QubesOS/qubes-issues#11325`. XV-013's X44-0116-02 concerns another caller (altp2m, which is off by default). I found no tracker item or submission for `p2m_remove_entry()` itself beyond a commit inventory entry for `b04114ae2d`.

Fix direction, in words: backport b04114ae2d to the release4.3 queue (which also closes the r43-specific bypass in V-032-02). Holding the gfn lock across the lookup and the removal in `XENMEM_remove_from_physmap` would also close the same-MFN grant case that remains in r44 (where `p2m_is_any_ram()` includes `P2M_GRANT_TYPES`, r44 p2m.h:187-189).

## X43-0047-02 | xen/common/memory.c:1838

`XENMEM_reserved_device_memory_map` (memory.c:1838-1863) checks only the buffer (1845-1847) and the flags (1849-1850). It then lists reserved ranges through `iommu_get_reserved_device_memory()`. There is no XSM or domain-type check, and `hvm_memory_op()` refuses only `XENMEM_machphys_mapping` (hvm/hypercall.c:22-28), so every HVM and PVH qube and every stub domain can make the call. The AMD callback walks all `ivrs_bdf_entries` BDFs without preemption, and it takes `pcidevs_lock()` once for each BDF that has no IOMMU (iommu_map.c:716-731).

Effect. The caller learns the host's firmware-reserved ranges (RMRR on Intel, IVMD on AMD) as host frame numbers. That is static firmware data, not another domain's memory. Each call costs one bounded walk. This is the same code as the r44 lead X44-0133-01, which XV-014 judged confirmed-source with low weight. The AMD walk is X44-0157-02 (XV-017, needs-lab), and the generic helper is X44-0159-02 (XV-017, confirmed-source). I agree with those verdicts. The code is unchanged in dev-qubes (memory.c:1975), and no XSA touched it.

## X43-0047-03 | xen/common/memory.c:1434

`do_memory_op()` turns the caller's `XENMEMF_populate_on_demand` flag into `MEMF_populate_on_demand` (memory.c:1434-1436) after only `xsm_memory_adjust_reservation(XSM_TARGET)` (1438). For PoD requests, `populate_physmap()` then allows extents up to `MAX_ORDER` instead of `max_order(curr_d)` (171-173). It refuses PoD on the caller's own domain (211-213), and it marks each extent with `guest_physmap_mark_populate_on_demand()` (215-217), checking for preemption only between extents. So only a stub domain can use it, and only on its own target.

The reviewer named the duplicate itself: EXP-U4-04 (tracker proofs/xenproject__xen__pod-order-and-chunk, sent to xen-devel as an RFC on 13 Dec). XV-014 matched the r44 copy, X44-0133-02, to the same record. The code is the same in dev-qubes (memory.c:241). My reading is code-note: the unpreempted work per extent is bounded, and it is done on behalf of the target.

## X43-0048-01 | xen/arch/x86/include/asm/irq.h:211

Code. `domain_irq_to_pirq()` returns 0 both when the irq has no radix slot and when the slot holds pirq 0 (irq.h:211-214). `clear_domain_irq_pirq()` marks an irq as unmapped by storing 0 in its slot (irq.c:1326-1332). Yet pirq 0 is accepted as a real value. `map_domain_pirq()` refuses only negative pirqs (irq.c:2179). `allocate_pirq()` accepts a caller-chosen pirq of 0 when `current_pirq == 0` (irq.c:2908, 2945-2952). `init_domain_irq_mapping()` starts at 1 (irq.c:1350), so nothing reserves 0.

Once pirq 0 maps an irq, the conflict check in `map_domain_pirq()` sees `old_pirq == 0` and lets a second pirq P map the same irq (irq.c:2186-2196). Both `struct pirq` then point at that irq. Unmapping pirq 0 clears the irq's radix slot and deletes it (irq.c:2458-2459, 2475-2476). Unmapping P then calls `clear_domain_irq_pirq()` again. `radix_tree_lookup_slot()` now returns NULL, and `radix_tree_replace_slot()` writes through that pointer (irq.c:1329-1331). The forced-unbind branch stores `-pirq` (irq.c:2462-2465), which is 0 again for pirq 0.

Reach. `PHYSDEVOP_map_pirq` and `PHYSDEVOP_unmap_pirq` on another domain pass `xsm_map_domain_pirq(XSM_DM_PRIV)` and `xsm_unmap_domain_pirq(XSM_DM_PRIV)` (physdev.c:108, 141). So the PV stub domain of an HVM qube with a passed-through device, such as sys-net or sys-usb, can make both calls on its target. For a GSI, `allocate_and_map_gsi_pirq()` requires the caller to hold that GSI itself (irq.c:2966-2977), and libxl sets that up for the stub domain of a passthrough HVM qube (XV-016 traced it in libxl_pci.c).

Effect. Xen writes through a NULL pointer, which crashes the host. The code is the same as the r44 lead X44-0146-01 (XV-016, needs-lab) and unchanged in dev-qubes (irq.h:211-214, irq.c:2198). No XSA touched it. I agree with needs-lab. What a test should observe, on a test host: a stub domain of a passthrough HVM qube unmaps the target's GSI pirq, maps that GSI to pirq 0 and then to a second pirq P, unmaps pirq 0 and then P, and Xen reports a page fault at address 0 in `clear_domain_irq_pirq()` called from `unmap_domain_pirq()`. V-032-01 (VARIANTS.md) records a second place that reads 0 as "nothing mapped" in the HVM passthrough GSI path, which is refuted under Qubes defaults because `has_pirq(d)` is off by default.

## X43-0050-01 | xen/drivers/passthrough/amd/iommu_init.c:572

For every IO_PAGE_FAULT entry, `parse_event_log_entry()` prints a `XENLOG_ERR` line with no rate limit (iommu_init.c:572-583). It also scans all `ivrs_bdf_entries` BDFs and calls `pci_check_disable_device()` for each one whose requestor ID matches (588-591). The function runs from the IOMMU tasklet through `iommu_read_log()`, which drains entries up to a tail it reads once per call (311-358). `iommu_check_event_log()` reschedules the tasklet when more events have come in (620-639). `pci_check_disable_device()` clears bus mastering only when `pdev->fault.count` reaches `PT_FAULT_THRESHOLD` (10), and it halves `pdev->fault.count` whenever more than 10 ms have passed since the previous fault (pci.c:1118-1144, pci.h:151), so a device that spaces out its faults past 10 ms is never stopped. A driver domain decides what DMA its passed-through device issues, so it decides how often this path runs.

The code is the same as the r44 lead X44-0154-01 (XV-016, needs-lab) and unchanged in dev-qubes. I agree with needs-lab. The cost is CPU time in a softirq on one pCPU plus console ring traffic, and only a measurement can show whether a steady fault stream starves that pCPU or stays log noise. What a test should observe, on an AMD host (amd1bm): the time spent in the IOMMU tasklet per second, and dom0's responsiveness, while a driver domain's device faults continuously at a rate just below the 10 ms throttle.

## X43-0050-02 | xen/drivers/passthrough/amd/iommu_init.c:899

`enable_iommu()` takes `iommu->lock` (iommu_init.c:873). When the IOMMU interrupt exists and runs in x2APIC mode, it then calls `set_x2apic_affinity()` (897-899), which takes `iommu->lock` again (523). Spin locks don't nest, so the CPU spins forever. At boot in x2APIC mode the interrupt isn't set up yet: `amd_iommu_init()` calls `amd_iommu_init_one(iommu, !xt)` (1508), and the handler is added later in `amd_iommu_init_late()` (1538). So the first time this branch runs with `msi.irq > 0` is S3 resume (`amd_iommu_resume()`, 1628-1629), and only dom0 can start S3. This is the same as X44-0154-02 (XV-016, code-note), and dev-qubes still nests the lock the same way. Code-note.

## X43-0050-03 | xen/drivers/passthrough/amd/iommu_init.c:216

When it enables the command buffer, `set_iommu_command_buffer_control()` writes 0 to the hardware head and tail (iommu_init.c:216-217). The event log and PPR log controls do the same (269-270, 286-287). The software copies, `cmd_buffer.tail`, `event_log.head` and `ppr_log.head`, keep their old values. Only `iommu_reset_log()` resets `log->head` (406).

After S3 resume, `send_iommu_command()` writes the new command at the old software tail and moves the hardware tail to the old tail plus one entry (iommu_cmd.c:34-52). The IOMMU therefore first runs the old commands again, from slot 0 up to the old tail. If the old tail was the last slot, the new tail wraps to 0, which equals the hardware head, and the wait loop never ends (iommu_cmd.c:38-45). `iommu_read_log()` walks from the old software head to the new hardware tail (324). These paths are reached only through `enable_iommu()`, at boot and on S3 resume, which dom0 starts. This is the same as X44-0154-03 (XV-016, code-note), and dev-qubes is unchanged. Code-note.

## X43-0051-01 | xen/drivers/passthrough/amd/iommu_init.c:1604

`amd_iommu_suspend()` calls `amd_iommu_crash_shutdown()` (iommu_init.c:1604), which runs `disable_iommu()` on every IOMMU (1613-1614). `disable_iommu()` clears the translation enable bit (958). VT-d's suspend skips this step when `force_iommu` is set (vtd/iommu.c:3006-3010). With AMD translation off, DMA from a passed-through device is no longer translated until resume. Only dom0 starts host S3 or S5, but a driver domain can keep its device doing DMA.

The code is the same as the r44 lead X44-0155-01 (XV-016, needs-lab) and unchanged in dev-qubes. I agree with needs-lab: only a test can show whether a device can still write to memory between `iommu_suspend()` and the sleep state. What a test should observe, on an AMD host with a passed-through device that keeps DMA running toward an address outside its IOMMU mappings: whether data reaches that host address while the host enters S3.

## X43-0051-02 | xen/drivers/passthrough/amd/iommu_init.c:1629

`amd_iommu_resume()` calls `enable_iommu()` (iommu_init.c:1628-1629). This is the lock recursion of X43-0050-02, seen from the caller, so it is a duplicate of X44-0154-02 (XV-016, code-note).

The part the reviewer marked as r43-only is real. r43's `enable_iommu()` calls `amd_iommu_msi_enable(iommu, IOMMU_CONTROL_ENABLED)` a second time, unconditionally (911). It enables the IOMMU's PCI MSI even at boot in x2APIC mode, when no IRQ exists yet. Upstream 83187a21fd ("AMD/IOMMU: drop stray MSI enabling", 4 Feb 2025) removed the line, and r44 and dev-qubes don't have it. It runs only at boot and on S3 resume. Code-note.

## X43-0051-03 | xen/drivers/passthrough/amd/iommu_init.c:1629

This is the ring-pointer defect of X43-0050-03, seen from `amd_iommu_resume()`. Duplicate of X44-0154-03 (XV-016, code-note).

## X43-0052-01 to X43-0052-04 | xen/drivers/passthrough/vtd/x86/ats.c

All four need ATS in use, and ATS is off under Qubes defaults. `ats_device()` returns 0 at once unless `ats_enabled` is set (ats.c:49-50). `ats_enabled` is the `ats` boot option, which defaults to false and is documented as unsafe (drivers/passthrough/ats.c:21-22; docs/misc/xen-command-line.pandoc, "ats (x86)"). Only `ats_device()` adds to `ats_dev_drhd_units` (ats.c:67-74). Only `enable_ats_device()` adds to `iommu->ats_devices` (drivers/passthrough/ats.c:60), and it runs only after `ats_device()` found the capability (vtd/iommu.c:1550 checks `ats_enabled` as well). With ATS off, both lists stay empty, `dev_invalidate_iotlb()` loops over nothing (ats.c:124), and no device has a device TLB that a missed invalidation could leave stale.

- X43-0052-01 (the unlocked walk of `ats_devices`, ats.c:124): refuted. Its r44 form is V-016-03 (vtd/qinval.c:333), which XV-016 kept as a code-note for setups with `ats=1`.
- X43-0052-02 (a domain-selective flush skipped after the context entry changed, ats.c:132): refuted.
- X43-0052-03 (the unlocked insert and the ignored -ENOMEM, ats.c:67-74): refuted.
- X43-0052-04 (capability presence read as enabled state, ats.c:65): refuted.

XV-017 refuted the matching r44 ATS leads (X44-0159-03 to X44-0159-05) on the same ground. r44 and dev-qubes no longer have vtd/x86/ats.c.

## X43-0055-01 | xen/arch/x86/include/asm/processor.h:289

`write_cr4()` first stores the new value with FSGSBASE kept at its old state (processor.h:289), then writes %cr4 (291-293), then stores the full value (295). Suppose an interrupt arrives between the %cr4 write and that last store, and the handler rewrites CR4 from the cached value. It undoes the FSGSBASE change in hardware. The last store then records FSGSBASE as set, while %cr4 has it clear. `do_tlb_flush()` does exactly that when INVPCID isn't used and PGE is set (flushtlb.c:98-104), and it runs from the TLB flush IPI. The writer that sets FSGSBASE with interrupts enabled is the PV CR4 emulation (pv/emul-priv-op.c:838-840), so the guests that can reach this are PV64 stub domains. Xen would then run RD/WR{FS,GS}BASE with %cr4.FSGSBASE clear, which raises #UD inside Xen.

The code is the same as the r44 lead X44-0180-01 (XV-019, needs-lab) and unchanged in dev-qubes (processor.h:272-278). I agree with needs-lab. What a test should observe, on a host without INVPCID or one booted with `invpcid=0`: a check of `info->cr4` against %cr4 after the CR4 emulation that reports FSGSBASE set in the cache and clear in hardware, or a Xen #UD at an FSGSBASE instruction.

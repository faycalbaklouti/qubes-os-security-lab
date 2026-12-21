# XV-017: second review of the leads in X44-0156 to X44-0165

VERDICT X44-0156-01: duplicate tracker patches/verified/saturation/s1-xen-boot/0001-amd-vi-use-requestor-ID-when-allocating-MSI-HPET-IRT.patch
VERDICT X44-0156-02: duplicate EXP-U39-03
VERDICT X44-0156-03: code-note
VERDICT X44-0156-04: refuted
VERDICT X44-0157-01: code-note
VERDICT X44-0157-02: needs-lab
VERDICT X44-0157-03: refuted
VERDICT X44-0157-04: duplicate XSA-537 (tracker advisories/02-outside-threat-model-worth-fixing/80-HIGH-UPSTREAM-xen-xsa-537-iommu-flush-pci-qubes.md)
VERDICT X44-0157-05: refuted
VERDICT X44-0157-06: needs-lab
VERDICT X44-0157-07: duplicate EXP-U39-06
VERDICT X44-0158-01: needs-lab
VERDICT X44-0158-02: code-note
VERDICT X44-0158-03: refuted
VERDICT X44-0158-04: refuted
VERDICT X44-0158-05: refuted
VERDICT X44-0159-01: confirmed-source
VERDICT X44-0159-02: confirmed-source
VERDICT X44-0159-03: refuted
VERDICT X44-0159-04: refuted
VERDICT X44-0159-05: refuted
VERDICT X44-0159-06: refuted
VERDICT X44-0159-07: code-note
VERDICT X44-0160-01: needs-lab
VERDICT X44-0160-02: code-note
VERDICT X44-0160-03: code-note
VERDICT X44-0160-04: code-note
VERDICT X44-0160-05: code-note
VERDICT X44-0160-06: code-note
VERDICT X44-0161-01: duplicate X44-0159-01
VERDICT X44-0162-01: duplicate tracker patches/verified/saturation/s1-xen-boot/0004-VT-d-check-device-count-before-reading-scope.devices.patch
VERDICT X44-0162-02: duplicate X44-0159-02
VERDICT X44-0163-01: duplicate EXP-U39-01 (tracker proofs/xenproject__xen__vtd-multi-msi-irte-overwrite)
VERDICT X44-0163-02: code-note
VERDICT X44-0163-03: needs-lab
VERDICT X44-0164-01: code-note
VERDICT X44-0164-02: duplicate tracker patches/verified/saturation/s1-xen-boot/0003-VT-d-fix-primary-fault-register-bounds-in-fault-hand.patch
VERDICT X44-0164-03: needs-lab
VERDICT X44-0165-01: code-note
VERDICT X44-0165-02: code-note
VERDICT X44-0165-03: duplicate X44-0164-01
VERDICT X44-0165-04: code-note
VERDICT X44-0165-05: duplicate tracker patches/verified/saturation/s1-xen-boot/0003-VT-d-fix-primary-fault-register-bounds-in-fault-hand.patch

Reviewer: Claude Opus 5.5 (anthropic/claude-opus-5-5), a different model family from the Gemini 4 Neon reviewer lanes XF44-0156 to XF44-0165. Line numbers refer to the r44 tree in /srv/lanes/xenwave/trees/r44 unless a line says r43 or dev-qubes. "dev-qubes" is QubesOS/xen `119f9b8f47` (22 Nov 2026) in /srv/qubes-lab/repos/xen on the lab host. All ten chunk files are identical in dev-qubes except iommu.c (only `domain_shutting_down()` in four printks), pci.c (only the `pci_device_detect()` signature and one printk) and vtd/iommu.c (one printk), so "dev-qubes: unchanged" below means the lead lines are the same there.

Qubes defaults used for reach: PVH AppVMs, HVM sys-net and sys-usb with a PV stub domain each, XSM off (dummy policy), `CONFIG_PV32` off, `CONFIG_DEBUG` off, `CONFIG_IOMMU_QUARANTINE_BASIC=y`, interrupt remapping on, `ats` off, `iommu_verbose` off (xen/.config and xen/drivers/passthrough/iommu.c:35-48).

## X44-0156-01 | amd/iommu_intr.c:457

- Code: `update_intremap_entry_from_msi_msg()` takes the lock (425) and later writes the entry (467) of `req_id = get_dma_requestor_id(bdf)` (422), but allocates the slot with `alloc_intremap_entry(iommu, bdf, nr)` (457). That function reads `ivrs_mappings[bdf].intremap_inuse` and sizes the table from `ivrs_mappings[bdf].intremap_table` (135-139).
- When the two differ: `get_dma_requestor_id()` returns the alias unless both the device and its alias are marked valid (pci_amd_iommu.c:74-85). IVRS alias entries (types 0x42/0x43) set the alias in `dte_requestor_id`, mark only the alias valid and give only the alias a table (iommu_acpi.c:57-107, 553, 605). `amd_iommu_add_device()` and the device-table setup allocate tables only where `dte_requestor_id == bdf` (pci_amd_iommu.c:604-619, iommu_init.c:1275-1311). So for a device described only by an alias entry, `ivrs_mappings[bdf].intremap_inuse` is NULL.
- Reach: enabling MSI or MSI-X on such a device. For a qube's device this happens through its device model (`PHYSDEVOP_map_pirq`, XSM_DM_PRIV) and the qube's driver; dom0 does the same for its own devices. AMD hosts only, and only where firmware describes a device by an alias entry without its own select or range entry, as is typical for conventional PCI devices behind a PCIe-to-PCI bridge.
- Effect: `find_first_zero_bit()` on a NULL bitmap, after `intremap_table_entries()` read the page order of `virt_to_page(NULL)`. In a release build that is a Xen page fault, which crashes the host.
- Newer code: dev-qubes unchanged; r43 has the same line (457). Not touched by any XSA in xsa-history.tsv (only XSA-36 for this file).
- Earlier report: tracker patch s1-xen-boot/0001 describes exactly this, with the same fix for the HPET path. verification/verified-patches/xen-upstream-staging-2026-12-10.md marks it "not tested on booted Xen / AMD-Vi hardware" and not submitted. If a lab lane picks it up, it should observe: a fatal Xen page fault in `alloc_intremap_entry()` when a qube's driver enables MSI on a device that the IVRS lists only through an alias entry.

## X44-0156-02 | amd/iommu_intr.c:150

- Code: `slot = (slot + nr - 1) & ~(nr - 1)` aligns correctly only when `nr` is a power of two.
- Callers pass 1 (297, 706) or `msi_desc->msi.nvec` (531). When Xen picks the pirq, `allocate_pirq()` limits MULTI_MSI counts to 1..32 and rounds them up to a power of two (arch/x86/irq.c:2941-2949). When the caller names the pirq, nothing checks the count (irq.c:2960-2972). `physdev.c:344` copies `entry_nr` from the hypercall, and `msi_capability_init()` only requires `nvec <= msi_maxvec` (msi.c:608).
- Reach: a device model (XSM_DM_PRIV) or dom0. Stock QEMU never sends MULTI_MSI.
- Effect: with `nvec = 3`, `multi_msi_enable()` programs two vectors (fls(3)-1), while three IRTEs are taken from a possibly odd slot. The device then uses indices outside its block in its own per-device table (per-device tables are the default), so it loses its own interrupts or sends them to the wrong entry.
- Earlier report: same root cause as EXP-U39-03 (no count check for an explicit pirq; EXP-U39-03 showed `nvec = 0`). EXP-U39-XEN-FABLE test change 0005 moves the 1..32 check and the power-of-two rounding in front of the pirq branch, which also closes this case. dev-qubes and r43 unchanged.

## X44-0156-03 | amd/iommu_intr.c:381

- Code: `pin = (reg - 0x10) / 2` (371), then `ioapic_sbdf[idx].pin_2_idx[pin]` with no bound against the IO-APIC's pin count (381).
- Reach: `io_apic_read()` sends registers >= 0x10 here when interrupt remapping is on (asm/io_apic.h:140-155). Xen's own callers pass valid pins. The only caller-chosen register comes from `ioapic_guest_read()` (io_apic.c:2195-2208) through `PHYSDEVOP_apic_read`, which needs `xsm_apic(XSM_PRIV)` (physdev.c:382-394), so only dom0 can choose it.
- Effect: dom0 can make Xen read up to about 4 GiB past the per-IO-APIC `pin_2_idx` array, which means a Xen page fault or a garbage IRTE value returned to dom0.
- Newer code: dev-qubes unchanged; r43 line 380. Variants: V-017-01 (VT-d) and V-017-02 (`ioapic_guest_write()`).

## X44-0156-04 | amd/iommu_intr.c:431

- Code: the free path clears entries and drops the lock before flushing (428-441), and a freshly allocated slot is not flushed (464, 472-477).
- Why no stale entry is reachable: for one device, MSI setup and teardown both run under the owner's `d->event_lock` write lock. `map_domain_pirq()` and `unmap_domain_pirq()` (irq.c:2415) call `msi_free_irq()` (2510) under it, so the free and its flush finish before the next allocation for that device. `amd_iommu_flush_intremap()` invalidates per device ID, so a slot reused for another device ID has no cached entry under that ID. Tables are per device by default. Two domains could share one table only through devices with the same requester ID, which can't be isolated from each other anyway.
- Verdict: no reachable window; refuted.

## X44-0157-01 | amd/iommu_map.c:479

- Code: `amd_iommu_map_page()` drops `mapping_lock` (471) and then walks and queues the replaced table with `queue_free_pt()` (474-480); the unmap path does the same (539-547). `iommu_queue_free_pgtable()` takes `pgtables.lock` (x86/iommu.c:707-718). `iommu_free_pgtables()` empties the same list without that lock after a single `spin_barrier()` (x86/iommu.c:592-619).
- Reach: the race needs an order > 0 map or unmap on domain d while d's `iommu_free_pgtables()` runs (`domain_relinquish_resources()`, domain.c:2489). By then `domain_kill()` has paused d, and libxl pauses the stub domain first. The callers left are dom0's (for example `XEN_DOMCTL_memory_mapping` or memory ops on a dying domain).
- Effect if hit: unlocked against locked list changes, a freed table walked by `queue_free_pt()`, and a page freed twice.
- Verdict: a real lock-discipline defect that only dom0 can trigger; code-note. dev-qubes unchanged; r43 493/560. EXP-U39/covered-clean.md lists `queue_free_pt` clean, with no mention of the race. VT-d has the same pattern (X44-0164-01).

## X44-0157-02 | amd/iommu_map.c:702

- Code: `amd_iommu_get_reserved_device_memory()` loops over all `ivrs_bdf_entries` (up to 65,536). For every BDF that IVRS doesn't assign to an IOMMU it takes `pcidevs_lock`, walks the segment's `alldevs_list` in `pci_get_pdev()` and unlocks (710-723), with no preemption point.
- Reach: `XENMEM_reserved_device_memory_map` (memory.c:1995-2020) calls it through `iommu_get_reserved_device_memory()` (iommu.c:678-690) for any caller, with no privilege check (see X44-0159-02). HVM and PVH guests may issue the memory op (hvm_memory_op only refuses machine_memory_map and machphys_mapping). AMD hosts only; the VT-d version walks the RMRR list, which is short.
- Effect: per call, roughly (unlisted BDFs × PCI devices) list steps plus the same number of `pcidevs_lock` round trips, without preemption. The size of the delay to other domains, and to `pcidevs_lock` users such as MSI setup in sys-net, needs measuring.
- The "lockless find_iommu_for_device" part: the copy runs once per unlisted function, normally already inside dom0's `amd_iommu_add_device()`. The loop only reaches it for devices that exist (`pci_get_pdev()` under the lock), so a guest rarely triggers a copy (see X44-0158-01).
- Test should observe, on an AMD host such as amd1bm: `ivrs_bdf_entries`, how long one `XENMEM_RDM_ALL` call from an unprivileged PVH qube stays in Xen, and whether a loop of such calls on several vCPUs delays vCPUs of another domain on those pCPUs or lengthens `pcidevs_lock` waits in dom0 or sys-net.
- Newer code: dev-qubes unchanged; r43 726. Earlier reports: none found.

## X44-0157-03 | amd/iommu_map.c:572

- `amd_iommu_print_entries()` walks a device's page tables without `mapping_lock`, but its only call is behind `if ( iommu_verbose )` in the event-log handler (iommu_init.c:573-574). `iommu_verbose` is off by default (iommu.c:35) and set only by `iommu=verbose` or `iommu=debug`.
- Verdict: not reached under Qubes defaults; refuted. With the debug option set, a fault-triggered walk could read a table freed by a concurrent superpage change.

## X44-0157-04 | amd/iommu_map.c:638 (and common/memory.c)

- XSA-537 part: r44 `xenmem_add_to_physmap()` still makes the two narrow `iommu_iotlb_flush()` calls that the XSA-537 fix replaces with one `iommu_iotlb_flush_all()` (r44 memory.c:1063-1081). r43 has the fix (memory.c:939, patch `0511-xsa537.patch`), qubes-vmm-xen `main` 9b0525d carries no xsa537 patch, and dev-qubes `119f9b8f47` still has the old code (memory.c:1049). This is the published XSA-537 / CVE-2026-119786, already in the tracker advisory 80 ("No fix for R4.4 yet").
- Flag-order part: `amd_iommu_flush_iotlb_pages()` returns when `IOMMU_FLUSHF_modified` is clear before it looks at `IOMMU_FLUSHF_all` (619-627). That follows the flag rule: paths that change page structures set `modified` together with `all` (map 466 and 476; unmap 533, with 543 whenever the cleared entry was present). An unmap can set `all` without `modified` only by coalescing after clearing an entry that was already empty in an all-empty table. Tables become all-empty only through unmaps that free them at once, or as direct children of the root, where the coalescing loop doesn't run (523). The XSA-537 fix itself passes `IOMMU_FLUSHF_modified`.
- Verdict: duplicate of XSA-537.

## X44-0157-05 | amd/iommu_map.c:452

- The coalescing loop can install a leaf one level above the largest size in `page_sizes` (4K|2M|1G, pci_amd_iommu.c:767). That needs a full table of 512 present 1 GiB leaves with contiguous MFNs and equal permissions, plus a 5-level table (`++level < paging_mode`): at least 512 GiB of machine-contiguous memory in one domain's IOMMU tables. Guests can't choose MFNs, and no Qubes domain has that much.
- Verdict: values can't reach it; refuted.

## X44-0157-06 | amd/iommu_map.c:853

- Code: `amd_iommu_quarantine_init()` puts the device's new root into dom_io (851) "for iommu_identity_mapping()" and calls `amd_iommu_reserve_domain_unity_map(dom_io, ...)` (853-855). That function returns 0 at once for dom_io (655-656), so the AMD quarantine page tables never get the device's IVMD unity ranges.
- History: the early return came with 899272539c (XSA-378, 2021). The quarantine call came with 14dd241aad (XSA-400 / CVE-2022-26361, 2022), whose message says quarantine page tables "need to have mappings of those regions". VT-d calls `iommu_identity_mapping(dom_io, ...)` directly and keeps the RMRRs mapped (vtd/iommu.c:3199-3201).
- Reach: every quarantine init of an AMD device that has unity ranges, which happens in `assign_device()` (pci.c:1626) and `deassign_device()` (pci.c:913), that is on every start and stop of a qube holding such a device. The qube decides what the device is doing when it is stopped.
- Effect: while quarantined, device accesses to its IVMD ranges fault instead of reaching the unity mapping, the case XSA-400 describes as having unpredictable results.
- Test should observe, on an AMD host with a device that has an IVMD range (from firmware, or Xen's `ivmd=` option): after assigning the device to a qube and stopping the qube (basic quarantine, the default), the device's quarantine table (`pdev->arch.amd.root_table`) has no entries for the range, and a DMA into the range raises IO_PAGE_FAULT events. VT-d with `rmrr=` keeps the range mapped. EXP-U39-06 notes that QEMU 8.2's amd-iommu rejected `ivmd=`, so bare metal (amd1bm) may be needed.
- Newer code: dev-qubes unchanged; r43 864. Earlier reports: none; EXP-U39/covered-clean.md:119 marks `amd_iommu_reserve_domain_unity_*` clean. Related, outside this chunk: r44 also maps IVMD read and write permissions swapped (iommu_acpi.c:417-418), which dev-qubes fixes in db85cf0d08 (see SUMMARY.md).

## X44-0157-07 | amd/iommu_map.c:842

- Duplicate of EXP-U39-06, which covers both the AMD and VT-d `quarantine_init()` and was reproduced live on VT-d (MFN 0 zeroed on the second deassign). r44 is the same: `leaf_mfn` is set only in scratch-page mode (871), `alloc_pdev()` zeroes the pdev (pci.c:328), and `arch_pci_init_pdev()` sets only `pseudo_domid` (x86/iommu.c:532-535). r43 856; dev-qubes unchanged.

## X44-0158-01 | amd/pci_amd_iommu.c:48

- Code: for a function with no IOMMU in IVRS, `find_iommu_for_device()` copies function 0's `ivrs_mappings` entry by value without a lock (48-53) and sets `.iommu` last (59). The copy includes the `intremap_lock` spinlock, `intremap_table` and `intremap_inuse`. `dte_requestor_id` is rewritten to the function's own BDF (51-52), so MSI setup for it uses the copied lock (iommu_intr.c:119-124, 425). `amd_iommu_add_device()` then skips giving it a table of its own because `intremap_table` is already set (604-606).
- Result: one IRT and in-use bitmap are protected by two different locks, function 0's and the copy, and `__set_bit()` is not atomic (iommu_intr.c:154). If function 0's lock is held during the copy, the copy starts out held.
- Reach: hosts whose IVRS omits a PCI function while listing its function 0 (Xen logs "not found in ACPI tables; using same IOMMU as function 0"). The copy normally happens in dom0's `PHYSDEVOP_pci_device_add`. Later MSI setup on either function comes from its owner's device model.
- Test should observe, on an AMD host with such an IVRS (real firmware, or a crafted IVRS in a nested lab): concurrent MSI setup on function 0 and the unlisted function giving two `msi_desc` the same `remap_index` in the shared table (visible in the `V` debug-key IRTE dump), or a CPU spinning on the unlisted function's lock. The precondition is rare.
- Newer code: dev-qubes and r43 unchanged. Earlier reports: none.

## X44-0158-02 | amd/pci_amd_iommu.c:691

- Code: `iommu_remove_device()` calls the vendor hook for every phantom devfn before the base devfn (pci.c:1548-1567). `amd_iommu_remove_device()` frees the IRT of any BDF whose `dte_requestor_id` is itself (691-694). Phantom entries share the base function's table (iommu_init.c:1297-1311, or the copy in X44-0158-01). `amd_iommu_free_intremap_table()` clears only the entries after the one being freed (566-587). So freeing at a phantom devfn leaves the base entry pointing at freed memory, and the base call frees the bitmap (`XFREE`) and table pages a second time.
- Reach: `PHYSDEVOP_pci_device_remove` (xsm_resource_unplug_pci XSM_PRIV), dom0 only, for a device with phantom functions.
- Verdict: double free in Xen that only dom0 can trigger; code-note. dev-qubes unchanged; r43 696. Earlier reports: none. The VT-d counterpart for quarantine tables is X44-0165-04.

## X44-0158-03 | amd/pci_amd_iommu.c:420

- `ats_enabled` is a boot option that defaults to false (ats.c:21-22). xen-command-line.pandoc:222-231 warns "Xen cannot currently safely use ATS". `pci_ats_device()` returns 0 when it is off (ats.h:43-49), so the disable at 420-421 never runs under Qubes defaults.
- With `ats=1`, `disable_ats_device()`'s `BUG_ON(!pdev->ats.cap_pos)` (ats.c:72) would be reachable if ATS_ENABLE were set on a device Xen never enabled. Recorded here only. Verdict: refuted.

## X44-0158-04 | amd/pci_amd_iommu.c:479

- The device-IOTLB flush in question is ATS-only: `use_ats()` needs `pci_ats_device()` (pci_amd_iommu.c:117-125), and `amd_iommu_flush_iotlb()` returns when `!ats_enabled` (iommu_cmd.c:285-286). ATS is off under Qubes defaults. Verdict: refuted.

## X44-0158-05 | amd/pci_amd_iommu.c:462

- `untrusted_msi` is read only by `do_entry_int82()`, the 32-bit PV hypercall entry (pv/hypercall.c:183-189), and `CONFIG_PV32` is off in the Qubes build. VT-d sets it only when interrupt remapping is off (vtd/iommu.c:2774-2776), and Qubes runs with remapping on. AMD not setting it changes nothing under Qubes defaults. Verdict: refuted.

## X44-0159-01 | iommu.c:634

- Code: `do_domctl()` hands `XEN_DOMCTL_get_device_group` to `iommu_do_domctl()` without the generic `xsm_domctl()` check (common/domctl.c:531-533; the dummy policy lists it as handled elsewhere, xsm/dummy.h:157-170). `iommu_do_domctl()` returns -EOPNOTSUPP when the target has no IOMMU context (iommu.c:634-635), before the only XSM check, `xsm_get_device_group(XSM_PRIV)` (pci.c:1776).
- Why it matters: since a89ca78901 (16 Jun 2026, "Unprivileged callers better wouldn't be in the position of figuring out domain existence from error codes"), `do_domctl()` answers -EPERM to non-control callers for absent domains (domctl.c:370-372). This sub-op still answers -EOPNOTSUPP for every existing domain without an IOMMU context. 471b377747 (4 Jun 2026) moved the sub-op in front of the generic check.
- Reach: any domain; `domctl` is in the PV and HVM hypercall tables (hypercall-defs.c:278).
- Effect: any qube can tell which domain IDs exist without an IOMMU context. Together with memory ops, which return -ESRCH for absent domains (memory.c:1707-1709), it can tell which domains have one, which in Qubes means which qubes hold PCI devices. Domain existence also leaks through those memory ops, so the IOMMU bit is the only new information. No data of another domain is disclosed: low impact.
- No test needed: the return values come from straight-line code with no hardware or timing dependence.
- Newer code: dev-qubes unchanged. r43 has the same dispatch (domctl.c:552-554, dummy.h:159) but still returns -ESRCH for absent domains, so there only the IOMMU bit is extra. Earlier reports: none. Variants: V-017-04 to V-017-08.

## X44-0159-02 | iommu.c:678

- Code: `XENMEM_reserved_device_memory_map` (memory.c:1995-2020) reaches `iommu_get_reserved_device_memory()` (iommu.c:678-690) with no privilege or XSM check for any caller. The public interface sits in the `__XEN__`/`__XEN_TOOLS__` block of public/memory.h (585-614, "so the toolstack can avoid using them"). Only libxc and libxl call it (xc_domain.c:772-797, libxl_dm.c:385-405), not hvmloader. HVM guests are refused `XENMEM_machine_memory_map` but not this call.
- Effect: any qube reads the host's RMRR (VT-d) or IVMD and exclusion (AMD) physical ranges. By asking per SBDF without `XENMEM_RDM_ALL`, it can find which host devices have them. That is host firmware layout, not data of Xen or another domain: low impact.
- No test needed: straight-line code.
- History: since 9568438113 (2015). r43 the same; dev-qubes unchanged. The AMD per-call cost is X44-0157-02.

## X44-0159-03 | ats.c:78

- `disable_ats_device()` runs only for devices on which ATS is in use. The AMD path needs `pci_ats_device()` (pci_amd_iommu.c:420), VT-d needs `ats_device()`, which checks `ats_enabled` (vtd/iommu.c:1465, 1970-1971), and `iommu_dev_iotlb_flush_timeout()` runs only after a device-IOTLB flush (pci.c:1734-1738). ATS is off by default and documented as unsafe.
- A repeated `list_del()` is real only with `ats=1`. Verdict: refuted.

## X44-0159-04 | ats.h:36

- `pci_ats_enabled()` is called only when `ats_enabled` is set (iommu_cmd.c:285-288) or after `use_ats()` found the capability (pci_amd_iommu.c:277), and on the disable path after `pci_ats_device()` (420). With ATS off, the `BUG_ON(!pos)` is unreachable. Verdict: refuted.

## X44-0159-05 | ats.c:35

- `enable_ats_device()` is reached only through `use_ats()` or `ats_device()`, so only with `ats=1`. Verdict: refuted.

## X44-0159-06 | iommu.c:425

- `iommu_unmap()` passes `flags | IOMMUF_order(order)` to hooks whose third parameter is an order (amd 485-490, vtd 2191-2198). Only `IOMMUF_preempt` (bit 8, iommu.h:160) is allowed in `flags` (410). Every caller passes 0 (iommu.c:364, 459; pv/dom0_build.c:80), so the hooks always get the plain order.
- Verdict: latent only; values can't reach it; refuted.

## X44-0159-07 | msi.c:33

- Code: `msi_maxvec = 1 << QMASK` (asm/msi.h:159-160), so a device reporting the reserved QMASK values 6 or 7 yields 64 or 128.
- Reach: the value comes from read-only config space when dom0 adds the device. An `nvec` above 32 also needs the explicit-pirq MULTI_MSI path without a count check (irq.c:2960-2972, the EXP-U39-03 root cause), because Xen-chosen pirqs cap at `MAX_MSI_IRQS` (irq.c:2943).
- Effect: the per-vector mask code then shifts a u32 by `entry_nr >= 32` (msi.c:333-334, 399) and touches the wrong mask bit of the same device.
- Verdict: non-conforming hardware plus a device-model request, with an effect on the requesting device only; code-note. dev-qubes and r43 unchanged.

## X44-0160-01 | pci.c:541

- Code: `pci_get_real_pdev()` clears function bits from high to low and gives up when the first base it reaches has a different `phantom_stride` (534-543). With base function 0 and stride 1 it returns NULL for functions 2, 4 and 6; with stride 2, for function 4. Example: stride 1, devfn 4 clears bit 2, finds function 0 with stride 1 != 4, and the lower bits are already clear.
- Callers: `pci_check_disable_device()` (1181-1207), which is the DMA-fault throttle used by the VT-d fault loop (vtd/iommu.c:1075-1076) and the AMD event log (iommu_init.c:576-579), and the AMD PPR log (iommu_init.c:637).
- Reach: a device passed to a qube whose phantom functions are in use (`phantom_stride` from PCIe DEVCAP or `pci-phantom=`, alloc_pdev 372-412) and whose DMA faults carry those requester IDs. The qube programs the DMA.
- Effect: faults from those IDs never count towards `PT_FAULT_THRESHOLD` (10, xen/pci.h:162), so Xen never clears bus mastering for them, and fault handling continues as long as the device keeps faulting (see X44-0164-03).
- Test should observe, with a device that emits phantom-function requester IDs (stride 1 or 2) assigned to a qube: continuous faults from function 4 keep producing fault messages without Xen ever clearing the device's bus-master bit, while faults from function 0 are stopped after about 10 within 10 ms. The lookup arithmetic can be checked in a harness; the effect needs such hardware.
- Newer code: dev-qubes unchanged; r43 538. Earlier reports: none.

## X44-0160-02 | pci.c:1205

- `pci_check_disable_device()` reads `pdev->sbdf` after `pcidevs_unlock()` (1198-1206). A concurrent `pci_remove_device()` from dom0 (XSM_PRIV) can free the pdev in that window, and the `PCI_COMMAND` write then goes to a freed structure's SBDF.
- The removal is dom0-only; the fault side can come from a qube's device. Verdict: code-note. dev-qubes unchanged; r43 1142.

## X44-0160-03 | pci.c:567

- With the hardware domain as `d`, `pci_get_pdev()` walks `pseg->alldevs_list` (560-571), while its ASSERT requires `pcidevs_lock` only when `d` is NULL (552). The list is changed under `pcidevs_lock` alone (alloc_pdev 348, free_pdev).
- Callers that pass the hardware domain are dom0's operations on its own devices, which hold only `hardware_domain->pci_lock`. A dom0 PCI add or remove racing another dom0 vCPU's own MSI mapping can therefore walk a list that is being changed.
- Verdict: dom0-only; code-note. dev-qubes unchanged; r43 557.

## X44-0160-04 | pci.c:1148

- `find_upstream_bridge()` tests `bus2bridge[*bus].map` without `bus2bridge_lock` (1148), then loops under the lock while it is set (1151-1162). If dom0 removed the bridge in between (`free_pdev()` clears the map), the function returns 1 without writing `*secbus`, `*bus` or `*devfn`, and callers use `secbus` (vtd/iommu.c:1786-1828; the VT-d MSI source-ID setup).
- The race needs dom0's bridge removal. Verdict: code-note. dev-qubes unchanged; r43 1085.

## X44-0160-05 | pci.c:714

- `alloc_pdev()` returns the existing pdev for the same bus and devfn (324-326). `pci_add_device()` then overwrites `pdev->info` (701), and for an SR-IOV VF request naming a missing PF it calls `free_pdev()` on that existing pdev (708-716), which may be assigned to a domain and still on its `pdev_list`.
- Only dom0 (`xsm_resource_plug_pci(XSM_PRIV)`, 683). Effect: use after free of a live pdev. Verdict: code-note. dev-qubes unchanged; r43 has no such branch (the warning string is absent there).

## X44-0160-06 | pci.c:821

- After `pcidevs_unlock()` (818), `pci_add_device()` prints `pdev->sbdf` (821) and reads `pdev->phantom_stride` (822-829). A concurrent dom0 `pci_remove_device()` can free the pdev in between.
- dom0-only, read-only use. Verdict: code-note. dev-qubes unchanged; r43 831.

## X44-0161-01 | pci.c:1776

- Same defect as X44-0159-01, seen from the late `xsm_get_device_group()` in `iommu_do_pci_domctl()`. Duplicate.

## X44-0162-01 | vtd/dmar.c:1162

- Duplicate of tracker patch s1-xen-boot/0004: `for_each_rmrr_device()` reads `rmrr->scope.devices[idx]` before testing `idx < devices_cnt` (dmar.h:107-110).
- One correction to that record's reach: `intel_iommu_get_reserved_device_memory()` (dmar.c:1155-1181) uses the macro, and any qube reaches it through `XENMEM_reserved_device_memory_map` (X44-0159-02), not only boot or dom0.
- Effect unchanged: one `uint16_t` read just past an xmalloc'd array in mapped Xen heap, with the value discarded by the following bound test. No crash and no disclosure.

## X44-0162-02 | vtd/dmar.c:1155

- Same missing caller restriction as X44-0159-02, seen from the VT-d side. Duplicate.

## X44-0163-01 | vtd/intremap.c:267

- Duplicate of EXP-U39-01: `alloc_remap_entry()` returns the end of the free run (`return i`, 267) where callers expect its start. Shown live in tracker proofs/xenproject__xen__vtd-multi-msi-irte-overwrite and classed `bug:low` there, because only a device model can ask for multi-vector MSI. r43 291; dev-qubes unchanged.

## X44-0163-02 | vtd/intremap.c:530

- Code: the free path frees `remap_index + i` for `i < nvec` without checking `remap_index >= 0` (525-535; AMD has the check, iommu_intr.c:533). `free_remap_entry()` skips only index -1 (213-214). A descriptor with `remap_index == -1` and `nvec > 1` would therefore clear IRTEs 0..nvec-2 of the IOMMU's shared table and decrement `intremap.num`.
- When `remap_index` is still -1 at teardown: only when setup never allocated, that is when `alloc_remap_entry()` found no run of `nvec` free entries among `IREMAP_ENTRY_NR` (65,536) and reset -1 (547-556) before `map_domain_pirq()`'s error path called `msi_free_irq()`. The "irq in use" path (irq.c:2277-2284) can't occur for MULTI_MSI, because `allocate_and_map_msi_pirq()` always creates a fresh irq (irq.c:3034-3036).
- Reach: entries are taken first-fit from the bottom, so a free run of 32 at the top stays available unless the table is nearly full. No device model can bring that about.
- Verdict: real missing guard, no reachable trigger under Qubes; code-note. The AMD-style guard would close it. r43 567; dev-qubes unchanged.

## X44-0163-03 | vtd/intremap.c:539

- Code: for `nvec > 1`, `msi_msg_to_remap_entry()` reserves `nvec` entries (539-541) but writes only the first (559-601) before releasing `intremap.lock` (608). The others are written by the later `setup_msi_irq()` calls in `map_domain_pirq()` (irq.c:2289-2342, which drops the irq descriptor lock between them at 2309).
- Window: `alloc_remap_entry()` treats any zero IRTE as free (255-258), so an allocation on another CPU for the same IOMMU in that window (any device's MSI or MSI-X setup, or an IO-APIC entry) can get the same index. The later write for vector k then overwrites that device's IRTE (601), and each teardown frees the shared index.
- Reach: only a device model (MULTI_MSI is XSM_DM_PRIV) or dom0 can ask for multi-vector MSI, and stock QEMU doesn't. So the requester is a compromised stub domain; the competing allocation can be its own, another stub domain's or dom0's.
- Effect: two devices share an IRTE. The overwritten device's interrupts are rejected by source-ID checking or delivered with the other device's vector.
- Test should observe, on VT-d with EXP-U39-01's start-index fix applied so that any overlap comes from this race alone: a stub domain looping MULTI_MSI map and unmap with `nvec = 4` while another domain maps MSI-X vectors on a device behind the same IOMMU. The `V` debug-key IRTE dump would show one index carrying the multi-MSI device's SID in place of the other device's, and `intremap.num` drifting from the number of present entries.
- Earlier reports: EXP-U39's seven test changes don't touch this. r43 578; dev-qubes unchanged.

## X44-0164-01 | vtd/iommu.c:782

- VT-d's `queue_free_pt()` is called after `mapping_lock` is released in `intel_iommu_map_page()` (2175-2186) and `intel_iommu_unmap_page()` (2259-2266): the same race against `iommu_free_pgtables()` as X44-0157-01.
- Under Qubes defaults on Intel, with EPT shared with the IOMMU, both functions return at once for HVM qubes (2085-2087, 2206-2208). Only separate tables take this path (PV dom0, or `iommu=no-sharept`), and the race needs map or unmap on a domain during its final teardown.
- Verdict: dom0-only; code-note. r43 2207/2289; dev-qubes unchanged.

## X44-0164-02 | vtd/iommu.c:1079

- Duplicate of tracker patch s1-xen-boot/0003. `cap_num_fault_regs()` already adds 1 (vtd/iommu.h:68), so `fault_index > cap_num_fault_regs()` lets the loop read one record past the last fault register before wrapping.

## X44-0164-03 | vtd/iommu.c:1039

- Code: `__do_iommu_page_fault()` loops until it reads a record without the F bit (1039-1081). Each cleared record can be refilled by the hardware with the next fault, so the loop runs as long as faults keep arriving. It runs in the fault tasklet in softirq context.
- The bound: `pci_check_disable_device()` (1075-1076) clears bus mastering after `PT_FAULT_THRESHOLD` faults within about 10 ms, but only for source IDs that `pci_get_real_pdev()` resolves. Unresolved sources (phantom IDs, X44-0160-01; bridge alias IDs, V-017-03) are never throttled.
- Reach: a qube's passed-through device faulting continuously from an unresolved requester ID. Normal PCIe endpoints are stopped after about 10 faults.
- Effect needing a test: whether one pCPU stays in the tasklet indefinitely, with no scheduling on that CPU and stalled RCU, which would be a host hang driven by a qube.
- Test should observe, on VT-d with a conventional PCI device behind a PCIe-to-PCI bridge assigned to a qube (requests tagged with the bridge's secondary bus and devfn 0, where no pdev exists): with the qube's driver writing continuously to an unmapped bus address, whether the DMAR fault messages naming the alias ID continue without end, whether the device's bus-master bit stays set, and whether the pCPU running the tasklet stops scheduling vCPUs. Compare with a PCIe endpoint, which is stopped after about 10 faults.
- Newer code: r43 the same; dev-qubes only changes the printk at 994.

## X44-0165-01 | vtd/iommu.c:1786

- Code: in `domain_context_mapping()` for `DEV_TYPE_PCI`, `find_upstream_bridge(seg, &bus, &devfn, &secbus)` (1786) overwrites the local `bus` and the `devfn` parameter with the bridge's. On a later error, the rollback passes that devfn to `domain_context_unmap()` or `domain_context_mapping()` (1832-1835), which pair it with `pdev->bus`. The device's own context entry is then not undone, and an unrelated `(pdev->bus, bridge devfn)` entry may be. The quirk test `devfn == pdev->devfn` (1847) is also false for bridged devices.
- Reach: assign, deassign and quarantine moves by dom0 that fail after the device's own entry was written (for example -EOPNOTSUPP for RMRR devices at 1800-1802, or mapping failures).
- Effect: after a failed assignment, the device's context can stay pointed at the target domain while Xen records the device as unassigned.
- Verdict: dom0-only; code-note. r43 1807; dev-qubes unchanged.

## X44-0165-02 | vtd/iommu.c:2022

- Code: `domain_context_unmap()` collects `ret` but returns `drhd` (2022) unless it took an early `ERR_PTR` return. Its callers (2383-2385, 2794-2795, 1833) treat any non-error pointer as success.
- What is lost: `domain_context_unmap_one()` clears the entry before flushing (1891-1893) and already crashes or forgives errors for domUs (1922-1933). The dropped error is therefore a flush failure, or -ENXIO from the bridge lookup, for dom0 or dom_io targets. After it, removal or reassignment continues despite a failed context or IOTLB flush.
- Triggered only by dom0 operations together with hardware flush failures. Verdict: code-note. r43 2045; dev-qubes unchanged.

## X44-0165-03 | vtd/iommu.c:2184

- The same VT-d post-unlock `queue_free_pt()` calls as X44-0164-01. Duplicate.

## X44-0165-04 | vtd/iommu.c:2400

- Code: `iommu_remove_device()` calls the hook for each phantom devfn before the base (pci.c:1548-1567). `intel_iommu_remove_device()` runs `quarantine_teardown()` and frees `pseudo_domid` (2400-2407) on every call, including the first phantom one. `quarantine_teardown()` frees the pages at once (2052-2070). Meanwhile the base function's context, when the device sits in quarantine, still uses those tables and that domain ID until the base call unmaps it.
- Reach: `PHYSDEVOP_pci_device_remove` by dom0 for a quarantined device with phantom functions.
- Effect: DMA by the base function in that window can walk freed tables, and the domain ID can be reused.
- Verdict: dom0-only; code-note. r43 2423; dev-qubes unchanged.

## X44-0165-05 | vtd/iommu.c:2427

- Duplicate of tracker patch s1-xen-boot/0003: `end = reg + cap_num_fault_regs()` lacks `* PRIMARY_FAULT_REG_LEN`, so `clear_fault_bits()` clears only the first ceil(N/16) fault records.

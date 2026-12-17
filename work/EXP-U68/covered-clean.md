# EXP-U68 covered-clean: p2m writers against IOMMU flushes, and guest-supplied GFN bounds

Short version: no new sibling of XSA-537 or XSA-538 is reachable from a qube in either shipped Qubes OS Xen. Every path that removes or changes a p2m entry for a page the IOMMU can reach flushes the IOTLB before the page can be freed. Every guest-supplied GFN is bounded before a table walk can truncate it. In the R4.3 package (4.19.6-9) both XSA fixes are present. In the R4.4 package (4.22.0-1) both are still missing, which EXP-U60 recorded and this lane now shows live for XSA-538 on an emulated AMD CPU.

Line numbers are for the trees below, in the order 4.19.6-9 / 4.22.0-1 / staging. A dash means the line is absent in that tree.

## Trees and configuration

| Tree | Built from | Role |
|---|---|---|
| `q43-4.19.6-9` | `RELEASE-4.19.6` a7652a8c0c9f + 84 patches of qubes-vmm-xen `release4.3` 60777e871b5a | shipped in R4.3 (QSB-130, QSB-131) |
| `q44-4.22.0-1` | `RELEASE-4.22.0` 96a1856b5997 + 64 patches of qubes-vmm-xen `main` 9b0525df4bcc | R4.4 development package |
| `stable-4.22` | 59e7e3917930 | next R4.4 base |
| `staging` | bc0508cfb96d (16 Dec) | upstream head |

Both Qubes trees build with the same hypervisor config (`config` in qubes-vmm-xen): `CONFIG_SHADOW_PAGING`, `CONFIG_MEM_SHARING`, `CONFIG_MEM_PAGING`, `CONFIG_BIGMEM` and `CONFIG_HVM_FEP` are off; `CONFIG_MEM_ACCESS` and `CONFIG_IOREQ_SERVER` are on. Three consequences shape the rest of this file:

- Without shadow paging, `p2m-pt.c` serves only HAP on AMD and Hygon (NPT). On Intel every HVM and PVH qube uses `p2m-ept.c` (`p2m_initialise()` picks EPT for `hap_enabled(d) && cpu_has_vmx`).
- libxl creates every stub domain as PV (`tools/libs/light/libxl_dm.c` 2314 / 2070 / 2073, `dm_config->c_info.type = LIBXL_DOMAIN_TYPE_PV`). Live check on perf3bm (boot_id 7824a2b8-eb42-41a8-83e8-a7c58072aefd, xen-hypervisor-4.19.6-7): the only domain with a `target` is the stub domain `e2e-rcaw-win-dm` (id 265, target 264), and Xen's `q` dump shows it with PV `vm_assist=00000024` and no paging-assistance line. So no qube in a default install is an HVM or PVH domain with privilege over another domain, and no qube's p2m can hold `p2m_map_foreign` entries.
- perf3bm's Xen log says `Intel VT-d Shared EPT tables enabled` and `xl info` lists `iommu_hap_pt_share`, so on Intel the IOMMU walks the EPT itself. Both the shared and the separate-table cases are covered below.

## The two invariants

Flush invariant (XSA-537): a page must not reach the free pool while an IOTLB entry can still translate to it. Any p2m or IOMMU change made while `this_cpu(iommu_dont_flush_iotlb)` is set needs a flush wide enough for everything the IOMMU helpers may have changed (including `IOMMU_FLUSHF_all` for page-table changes), on error paths too, before the last page reference drops. XSA-537 broke this in `xenmem_add_to_physmap()`: the deferred flush passed fixed flags, and passed `done == 0` when an iteration failed after removing the old mapping.

Bounds invariant (XSA-538): a guest-supplied GFN must be checked against the p2m's address width before any table walk can truncate it, and `max_mapped_pfn` must never cover a GFN whose mapping didn't land where the GFN says. XSA-538 broke this in `p2m_pt_set_entry()`: `p2m_find_entry()` keeps the L4 index in a `u32`, so a GFN with bit 59 set lands on a low GFN, and `max_mapped_pfn` then lets later lookups alias the same way.

## Flush class: every writer that can remove or change an IOMMU-visible p2m entry

| # | Writer | 4.19.6-9 | 4.22.0-1 | Why |
|---|---|---|---|---|
| F1 | `xenmem_add_to_physmap()` for `XENMAPSPACE_gmfn_range`, also reached by `XEN_DMOP_relocate_memory` | clean (XSA-537 fixed) | open: XSA-537 | The only deferral site in the tree (`grep iommu_dont_flush_iotlb`: `memory.c`, `iommu.c`, `p2m-ept.c`). `xenmem_add_to_physmap_batch()` and the single-page spaces never set it, so each of their p2m changes flushes on the spot. Defer on at `memory.c` 897 / 1024 / 1017, off at 931 / 1058 / 1051. 4.19.6-9 and staging then flush everything (939 / - / 1059) before `put_page(pages[i])` (945 / 1075 / 1065). 4.22.0-1 still has the narrow flush at 1063. Known gap: EXP-U60-01, EXP-U16-01. |
| F2 | Special page unhooked at the destination GFN inside F1's window (`p2m.c` 2081 / 2079 / 2123) | clean | clean | Its IOMMU unmap is deferred to F1's flush. The special pages a guest can have at a GFN in Qubes are `shared_info` and v1 grant-table frames; both live as long as the domain. Grant v2 status frames, which can be freed early, are off by default (patch 1015, `gnttab-v1` on perf3bm). |
| F3 | `guest_remove_page()`, including the call from F1 for a normal page at the destination (`p2m.c` 2093 / 2083 / 2135) | clean | clean except the XSA-535 order | Suspends the deferral for its own removal (`memory.c` 416 / 530 / 517), drops the allocation reference only if the removal succeeded (435 / 549 / 536), and does the final `put_page()` after `put_gfn()` (444 / - / 545, XSA-535; missing in 4.22.0-1, known). The caller in F1 holds `prev_page` across it (XSA-535). |
| F4 | Old GFN unmapped in F1 (`p2m.c` 2099 / 2088 / 2141) | clean | clean | The moved page keeps its allocation reference; on a later failure `put_page(page)` only drops the caller's extra reference, so nothing reaches the free pool inside the window. This is the "fails after having modified the p2m" case that XSA-537's flush-all now covers. |
| F5 | `decrease_reservation()` | clean | clean | Per page through F3. Its PoD branch is unreachable with passthrough (F15). |
| F6 | `populate_physmap()` | clean | clean | Adds pages only; a new page has no stale translation. XSA-511 (TLB flush before scrub) is absent in both Qubes trees; Qubes' XSA tracker lists it as not affecting Qubes (needs `scrub-domheap`). |
| F7 | `memory_exchange()` | clean, dead error path | same | Frees each stolen page even when `guest_physmap_remove_page()` fails (`memory.c` 754 / 862 / 855). Not reachable: `steal_page()` refuses HVM and PVH domains (`mm.c` 4394 / 4391 / 4414, `paging_mode_external`), and for PV the removal returns 0 (`physmap.c` 57). The PV IOMMU unmap runs in `cleanup_page_mappings()` (`mm.c` 2465 / 2462 / 2470), whose failure aborts the steal. |
| F8 | `XENMEM_remove_from_physmap` | clean | clean | Holds a page reference across the removal (`memory.c` 1644 / 1798 / 1783) and does not free the page. |
| F9 | Foreign entries from `XENMEM_acquire_resource` or `XENMAPSPACE_gmfn_foreign` | not reachable in Qubes | not reachable in Qubes | `p2m_entry_modify()` drops the foreign page reference inside the entry write, before the EPT/NPT sync and the IOMMU flush (`p2m.h` 1078 / - / -). Upstream `4565af2182` (stable-4.22 `8d8d8662dd`, no XSA) stops `add_to_physmap` and `p2m_add_foreign()` from overwriting such entries, and `ac607edc2e` (in 4.22.0) turns the caller-reference rule into a check (1097 / 1097). Neither is in stable-4.19 or 4.19.6-9, and `4565af2182` is not in 4.22.0-1. Creating such entries needs `XSM_DM_PRIV` or `XSM_TARGET`, that is, an HVM or PVH domain privileged over another; Qubes stub domains are PV (see the configuration section). Already in the tracker (`verification/xen-recheck-2026-12-12/xsa-542-551-mapping.md`). |
| F10 | `XEN_DMOP_set_mem_type` and `XEN_DMOP_map_mem_type_to_ioreq_server` (stub domain on its own target) | clean | clean | Changes that narrow IOMMU access (ram_rw to ram_ro, ioreq_server or mmio_dm) go through `p2m_change_type_one()`, an immediate `p2m_set_entry()` with IOMMU unmap and flush. `allow_p2m_type_change()` (`dm.c` 206) limits the pairs. The lazy way back (ioreq_server to ram_rw, `ioreq.c` 254 / 257 / 257, then `dm.c` 426 / 427 / 427) only widens access, and on separate IOMMU tables it leaves the page unmapped, which is restrictive. No page is freed. |
| F11 | Log-dirty and `XEN_DMOP_track_dirty_vram` | clean | clean | `p2m_ram_logdirty` keeps the same IOMMU flags as `p2m_ram_rw` (`p2m_get_iommu_flags()`, `p2m.h` 989 / 1007 / 1007); no page is freed. |
| F12 | Lazy (recalc) type changes, which shared EPT never shows the IOMMU | clean | clean | `atomic_write_ept_entry()` (`p2m-ept.c` 54) relies on recalc changes only moving between ram_rw, logdirty and ioreq_server. Every caller of `p2m_change_entry_type_global()` and `p2m_change_type_range()` in 4.19.6-9 and staging does exactly that (`hap.c`, `ioreq.c`, `vmcs.c`, `vvmx.c`), so a recalc never narrows IOMMU access. |
| F13 | `p2m_add_page()`, `p2m_remove_entry()`, `set_typed_p2m_entry()` | clean | clean | Refuse to replace special types (`p2m.c` 671 / 689 / 690 and 669 / 687 / 688). A RAM page overwritten by MMIO or a foreign entry is leaked, not freed, and its IOMMU entry is overwritten at the same DFN with a flush. `p2m_remove_entry()` refuses a mismatched MFN. |
| F14 | `ept_set_entry()` | clean | clean | IOMMU first, tables second: shared-EPT flush or separate-table map/unmap (`p2m-ept.c` 974 / 977 / 979), then the old intermediate tables are freed (992 / 995 / 997). With the deferral on, the shared-EPT flush is skipped, but tables are only freed for order>0 writes, and the only deferral context (F1) writes order 0. |
| F15 | PoD sweeps and reclaim | not reachable with passthrough | same | PoD refuses domains with devices or I/O resources (`p2m-pod.c` 341 and 1406 / 341 and 1405), and device assignment refuses an active PoD (`x86/iommu.c` 782 / 781). |
| F16 | `p2m_pt_set_entry()` | clean | clean | IOMMU sync (`p2m-pt.c` 748 / 747 / 750) before freeing intermediate tables (761 / 760 / 763). AMD-Vi never shares tables with NPT. |
| F17 | `p2m_free_ptp()` | clean | clean | Syncs only the CPU p2m TLB. That is enough because every caller that frees an installed table does so after the IOMMU flush (F14, F16). |
| F18 | Grant unmap, HVM or PVH grantee (for example sys-net as network backend) | clean | clean | `replace_grant_p2m_mapping()` returns an error before `op->done` is set when the p2m or IOMMU removal fails (`hvm/grant_table.c` 58 / 57 / 58), so the granter's page stays pinned. 4.22.0-1 has the pre-XSA-543 type check here (known, EXP-U60). |
| F19 | Grant map and unmap, PV grantee with an IOMMU (dom0, opt-in PV driver domains) | hardening note H1 | same | Map rolls back on IOMMU failure (`grant_table.c` 1293 / 1295 / 1302). Unmap sets `op->done` (1530 / 1532 / 1544) before the PV IOMMU unmap (1577 / 1579 / 1591), so a failed unmap still releases the grant. See H1. |
| F20 | `iommu_map()`, `iommu_unmap()`, `iommu_legacy_map()`, `iommu_legacy_unmap()`, `iommu_iotlb_flush()`, `iommu_iotlb_flush_all()` | clean | clean | The legacy helpers flush only on success (`iommu.c` 395 / 393 / 393). On failure, map and unmap flush everything only for more than one page (379 / 377 / 377); single-page failures happen before the vendor code changes a translation, and the caller sees the error. `iommu_iotlb_flush()` skips `page_count == 0` (487 / 485 / 485); after the XSA-537 fix no caller with pending changes passes 0. |
| F21 | VT-d and AMD-Vi map and unmap | clean | clean | Every table free or coalesce sets `IOMMU_FLUSHF_modified` together with `IOMMU_FLUSHF_all` (VT-d `vtd/iommu.c` 2193 / 2170 / 2170 and the end of unmap; AMD-Vi `iommu_map.c` 480 and 547 plus the `old.pr` case). This matters because AMD-Vi skips flushes without MODIFIED (633 / 619 / 625), and VT-d uses non-present-entry semantics without it. VT-d unmap of a non-present entry returns before any free. |
| F22 | IOMMU page-table frees | clean | clean | Queued per CPU and freed by a tasklet that runs from the idle vCPU (`x86/iommu.c` 718 / 717 / 717), so after the hypercall's own flush. |
| F23 | Domain teardown | clean | clean | Devices are released first (`domain.c` 2417 / 2483 / 2538), then IOMMU tables freed (2423 / 2489 / 2544), then p2m mappings and memory. |
| F24 | Page reuse after free (`page_alloc.c`) | clean | clean | A freed page goes back to the buddy allocator at once and the next allocation on any CPU can take it; nothing on the IOMMU side delays its reuse. So the order of flush before final put in F1 to F19 is what matters, and every writer keeps it. |

## Bounds class: every entry point that turns a guest GFN into a p2m operation

| # | Entry point | 4.19.6-9 | 4.22.0-1 | Why |
|---|---|---|---|---|
| B1 | `p2m_pt_set_entry()` (AMD and Hygon) | clean (XSA-538 fixed, `p2m-pt.c` 597) | open: XSA-538 | The bound comes before the first walk and before `do_recalc()` (618 / 617 / 620). Live: aliasing shown on 4.19.6-7, on 4.22.0-1.18 and on 4.19.6-9 with patch 0512 reverted; rejected on shipped 4.19.6-9 (live table below). |
| B2 | `p2m_find_entry()` `u32` index (`p2m-pt.c` 174 in all three) | callers bounded | B1 open | The truncation that caused XSA-538 is still there in all trees; upstream fixed the caller instead. Remaining callers: `p2m_pt_set_entry()` (B1), `do_recalc()` from B1 and from the NPF handler with a hardware GPA (530 / 532 / 532), `p2m_pt_set_recalc_range()` via `change_type_range()`, which clamps to `max_mapped_pfn` (`p2m.c` 851 / 869 / 870). Hardening note H4. |
| B3 | `p2m_pt_get_entry()` | clean | aliases after B1 | Bounded by `max_mapped_pfn` (`p2m-pt.c` 795 / 794 / 797), which is raised only after a write (746 / 745 / 748). In 4.22.0-1 an aliasing write raises it, and lookups then alias too (shown live: remove and decrease below). |
| B4 | `ept_set_entry()` (Intel) | clean | clean | Rejects `gfn >> ((wl + 1) * 9)` (`p2m-ept.c` 821 / 824 / 826) in every version; shown live on all three shipped hypervisors. |
| B5 | `ept_get_entry()`, `ept_next_level()`, `resolve_misconfig()`, `ept_invalidate_emt_range()` | clean | clean | `ept_get_entry()` checks `max_mapped_pfn` (1026 / 1029 / 1031). `ept_next_level()` only ASSERTs its index (323 / 327 / 329), which is safe because every caller is bounded: B4, `ept_get_entry()`, ranges clamped by `change_type_range()`, and the misconfig handler with a hardware GPA (777 / 780 / 782). |
| B6 | `p2m_set_entry()` order split | clean | clean | Orders follow the alignment of `gfn \| mfn \| todo`; a wrap of `gfn_add()` can only reach low GFNs the guest could map anyway. |
| B7 | Writers of `max_mapped_pfn` | clean | B1 open | Only the two `set_entry` back ends, plus altp2m resets and mem_sharing forks; mem_sharing is not built. |
| B8 | IOMMU width against p2m width | clean | clean | The brief's `domain_p2m_max_gfn` and `paging_max_paddr_bits` don't exist in 4.19.6, 4.22.0 or staging (`git grep`); the width function is `domain_max_paddr_bits()`. It is `min(hap_paddr_bits, 48)` for HAP (`domain.c` 2622 / 2688 / 2743). VT-d domain tables are always 48-bit (`vtd/iommu.c` 1441 / 1433 / 1433), equal to the EPT bound. AMD-Vi depth comes from the same bits (`pci_amd_iommu.c` 373 / 372 / 372) and covers 2^36 frames whenever `hap_paddr_bits` is at least 40. Below that, maps past the depth fail and crash the domain (`iommu_map.c` 455 / 441 / 441), and unmaps report nothing mapped (304 / 290 / 290); nothing stale results, because nothing was mapped there. |
| B9 | VT-d `addr_to_dma_page_maddr()` | not reachable | not reachable | Masks the DFN to the domain's width (`vtd/iommu.c` 325 / 328 / 328) instead of refusing it. No caller can pass a DFN at or above 2^36: HVM mappings mirror EPT (B4), and PV uses DFN = MFN. Hardening note H3. |
| B10 | `XEN_DMOP_set_mem_type`, `XEN_DMOP_modified_memory` | clean | clean | Bounded by `domain_get_maximum_gpfn()` (`dm.c` 235 and 148 in all trees). |
| B11 | `XEN_DMOP_track_dirty_vram` and `hap_track_dirty_vram()` | clean | clean | The count is capped at 1 GiB (`dm.c` 51); the start GFN is not bounded, but each GFN goes through `p2m_change_type_one()`, whose lookup is bounded, wrapped ranges skip the loop (`paging.c` 608 in 4.19.6-9), and `change_type_range()` clamps (B2). |
| B12 | `XENMEM_access_op`, `XEN_DOMCTL_memory_mapping` | clean | clean | Both end in a bounded `set_entry()` (B1, B4). `XENMEM_access_op` needs a device-model domain and Intel EPT. |
| B13 | Compat ABI for 32-bit HVM and PVH kernels | clean | clean | `compat_pfn_t` and `compat_ulong_t` are 32-bit and zero-extended (`compat/memory.c` 297 for the batch), so no compat GFN reaches 2^36. Shown live: the 32-bit test maps real GFNs above 2^31 without aliasing on every arm, including the unfixed ones. Separate from bounds: the XSA-550 `BUG_ON` site (516 / 516 / 525) is unfixed in both Qubes trees; it is DoS only, Qubes' XSA tracker says "No", and the tracker has it as item `11327-03`. |
| B14 | altp2m, nested p2m, shadow paging | not reachable in Qubes | same | altp2m needs the toolstack to set `HVM_PARAM_ALTP2M`, Qubes doesn't enable nested HVM, and shadow paging is not built. |

## Upstream fixes in these files since the 29 July tags

Checked by applying each commit's diff forward and in reverse to both Qubes trees (`scripts/patchcheck.sh`):

| Commit | What it fixes | 4.19.6-9 | 4.22.0-1 | Relevance |
|---|---|---|---|---|
| `1de334a3ef` / `1d21dcd66b` (XSA-537) | F1 | present | absent | known R4.4 gap |
| `366ad1900b` / `4e9fe5af4f` (XSA-538) | B1 | present | absent | known R4.4 gap, shown live here |
| `a644c78e97`, `768deeb73e`, `6019959aec` (XSA-535) | F3, F4 | present | absent | known R4.4 gap |
| `aef948a300` (XSA-506) | DMOP buffer count | present | present | - |
| `5bbc5247c3` / `272fc1e923` (XSA-550) | B13 side note | absent | absent | DoS only, Qubes "No", tracker `11327-03` |
| `ed7e656e6c` / `6dd278418c` (XSA-511) | F6 | absent | absent | Qubes "No" |
| `4565af2182` (no XSA) | F9 | absent | absent | not reachable in Qubes |
| `f78ced6adb` (no XSA) | PV `_get_page_type()` IOMMU failure path | absent | absent | PV with an IOMMU, only on IOMMU allocation failure; EXP-U56 noted it for dom0 |
| `1c07278d90` (no XSA, staging only) | `guest_remove_page()` on special pages | absent | absent | guest hurts only itself; tracker mapping file |
| `fefe9682f9`, `ca76983599` (no XSA) | ioreq server set-up, PoD types | absent | absent | tracker items `11327-07`, `11327-08` |

## Live check of the bounds class (17 December)

The XTF test `xtf/gfn-bounds/main.c` runs as an unprivileged PVH guest with no devices. Each 64-bit step hands a memory op a GFN with bit 59 set on top of a low GFN L that holds a marker page; the 32-bit build does the same through the compat ABI with bit 31. A step counts as aliased when L's page changes or when the op succeeds on L's entry. Only the test domain's own p2m is touched; no IOMMU or device is involved, and the test does not try to reach another domain.

Every arm boots the Xen binary with the Qubes R4.3 dom0 kernel `6.18.66-2.qubes.fc41` and the `xl` tools of the matching Xen package, all from signed Qubes RPMs (`logs/source/rpm-signatures.txt`, `logs/source/inputs.sha256`). The signing key of the 4.22.0-1.18 RPM, `c7abbe591cbe626c`, was not on keys.qubes-os.org or under qubes-secpack's release keys, so that signature was not checked. Its build ID `0996e8ad9f9b3b3cc52d4f59fe29404eec3576d5` matches the one EXP-U60 recorded from the R4.4 image.

| Arm | Xen | Where | Path | 64-bit | 32-bit |
|---|---|---|---|---|---|
| `ept-4.19.6-7` | shipped 4.19.6-7 | QEMU/KVM, nested on Intel (aws) | EPT | all 5 rejected | no aliasing |
| `ept-4.19.6-9` | shipped 4.19.6-9 | same | EPT | all 5 rejected | no aliasing |
| `ept-4.22.0-1.18` | R4.4 4.22.0-1.18 | same | EPT | all 5 rejected | no aliasing |
| `npt-4.19.6-7` | shipped 4.19.6-7 | Bochs, emulated Ryzen with SVM and nested paging (aws2) | NPT | 5 of 5 aliased | no aliasing |
| `npt-4.19.6-9` | shipped 4.19.6-9 | same | NPT | all 5 rejected | no aliasing |
| `npt-qbuild-4.19.6-9` | 4.19.6-9 rebuilt here (control) | same | NPT | all 5 rejected | no aliasing |
| `npt-qbuild-4.19.6-9-rev538` | 4.19.6-9 rebuilt here with only patch 0512 reversed | same | NPT | 5 of 5 aliased | no aliasing |
| `npt-4.22.0-1.18` | R4.4 4.22.0-1.18 | same | NPT | 5 of 5 aliased | no aliasing |
| `npt-qbuild-4.19.6-9-debug` | 4.19.6-9 rebuilt with `CONFIG_DEBUG=y` | Bochs | NPT | all 5 rejected, no assertion | no aliasing |
| `npt-qbuild-4.19.6-9-rev538-debug` | the same debug build with patch 0512 reversed | Bochs | NPT | 5 of 5 aliased, no assertion fired, teardown completed | no aliasing |
| `ept-qbuild-4.19.6-9-debug` | 4.19.6-9 rebuilt with `CONFIG_DEBUG=y` | QEMU/KVM | EPT | all 5 rejected, no assertion | no aliasing |

The decisive lines of the unfixed NPT runs (`logs/bochs/npt-4.19.6-7/serial.log`, the same in the other two failing arms):

```
add_to_physmap         gfn 0x80000000000011e (L 0x11e): rc 0 err 0, L ALIASED
add_to_physmap_batch   gfn 0x80000000000011f (L 0x11f): rc 0 err 0, L ALIASED
populate_physmap       gfn 0x800000000000120 (L 0x120): rc 1 err 0, L ALIASED
remove_from_physmap    gfn 0x80000000000011c (L 0x11c): rc 0 err 0, L ALIASED
decrease_reservation   gfn 0x80000000000011d (L 0x11d): rc 1 err 0, L ALIASED
max_gpfn after: 0x800000000000120
```

and of the shipped fix (`logs/bochs/npt-4.19.6-9/serial.log`):

```
add_to_physmap         gfn 0x80000000000011e (L 0x11e): rc -22 err 0, L unchanged
add_to_physmap_batch   gfn 0x80000000000011f (L 0x11f): rc 0 err -22, L unchanged
populate_physmap       gfn 0x800000000000120 (L 0x120): rc 0 err 0, L unchanged
remove_from_physmap    gfn 0x80000000000011c (L 0x11c): rc -2 err 0, L unchanged
decrease_reservation   gfn 0x80000000000011d (L 0x11d): rc 0 err 0, L unchanged
max_gpfn after: 0xfefff
```

What this shows: on AMD and Hygon hosts, an unprivileged PVH qube running an unfixed build can make Xen write, look up, remove and free entries of its own p2m through out-of-range GFNs, and raise `max_mapped_pfn` to such a GFN. That is the p2m half of XSA-538. The half that crosses a boundary, an IOMMU mapping that outlives the freed page, needs an assigned device and was not attempted. The shipped R4.3 package rejects every step; the rebuilt tree with patch 0512 reversed fails again, so the test depends on that patch. Debug builds behave the same way: no ASSERT catches the aliasing when the patch is reversed, so the bounds check is the only guard. Intel hosts are not affected in any version.

Tiers: the EPT arms are a QEMU/KVM VM nested on an Intel host with KSM off at L0; the NPT arms are an emulator (Bochs 7b1baa792be0, `ryzen` model, one CPU), with KSM on at L0, which can't change a single-CPU emulation's results. Neither is Qubes OS hardware or a full Qubes install. QEMU 8.2 TCG with `-cpu EPYC-Milan` was tried first and could not run the nested guest: with SMAP on, the PV dom0 crashed on its first instruction; with `smap=0 smep=0` the PVH guest never ran (Xen looping at VMRUN, guest state CS=0). Those logs are in `logs/qemu/tcg-attempt*`.

## Hardening observations (no finding, no submission)

- H1. PV grant unmap releases the grant before it knows the PV IOMMU unmap result (F19). After a failed unmap the grantee's device can still reach the granted page while the granter may free it. It needs a PV grantee with an IOMMU (dom0, or a PV driver domain, which Qubes only allows as an opt-in) and an IOMMU page-table allocation failure, which a guest can't cause on its own. Passed to EXP-U67, which owns grant lifetime.
- H2. `memory_exchange()` frees a stolen page even if removing it from the physmap failed (F7). Dead error path in both trees.
- H3. VT-d masks out-of-range DFNs instead of refusing them (B9). Not reachable.
- H4. `p2m_find_entry()` still truncates to `u32` (B2). Every caller is bounded after XSA-538.

## What was not done

- IOMMU dumps and IOTLB arms in a nested VT-d lab: no flush candidate survived the source review, so there was no stale state to show. The flush class rests on the source verdicts above.
- AMD hardware: none available (aws3, aws4 and e2e1 didn't answer; perf2bm, perf3bm and aws are Intel). The NPT path ran in Bochs on an emulated Ryzen CPU with SVM and nested paging. QEMU 8.2 TCG with `-cpu EPYC-Milan` could not run the nested guest (logs in `live/logs/`).

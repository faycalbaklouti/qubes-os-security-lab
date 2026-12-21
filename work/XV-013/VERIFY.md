VERDICT X44-0115-01: code-note
VERDICT X44-0116-01: code-note
VERDICT X44-0116-02: code-note
VERDICT X44-0116-03: code-note
VERDICT X44-0116-04: code-note
VERDICT X44-0116-05: code-note
VERDICT X44-0116-06: code-note
VERDICT X44-0116-07: refuted
VERDICT X44-0116-08: duplicate XV-002 X44-0020-01 (needs-lab there; lab lane XL-003; also XV-007 X44-0066-01)
VERDICT X44-0117-01: code-note
VERDICT X44-0117-02: code-note
VERDICT X44-0117-03: duplicate XSA-27 (CVE-2012-5511, commit 24ff9723e0: the 1 GiB cap is that fix's chosen bound)
VERDICT X44-0118-01: code-note
VERDICT X44-0118-02: code-note
VERDICT X44-0118-03: code-note
VERDICT X44-0119-01: code-note
VERDICT X44-0119-02: code-note
VERDICT X44-0119-03: code-note
VERDICT X44-0120-01: refuted
VERDICT X44-0120-02: code-note
VERDICT X44-0120-03: duplicate tracker patches/verified/xen-qemu/11327-08-xen-419-p2m-pod-and-superpage-ioreq-teardown.patch
VERDICT X44-0120-04: code-note
VERDICT X44-0120-05: duplicate tracker proofs/xenproject__xen__4.22-guest-reachable-source-review/README.md (r_pw section; EXP-U56/notes/tracker-note-ept-paging-write.md)
VERDICT X44-0121-01: code-note
VERDICT X44-0122-01: duplicate tracker patches/verified/xen-qemu/11327-08-xen-419-p2m-pod-and-superpage-ioreq-teardown.patch (upstream stable-4.22 7c0d759cd9)
VERDICT X44-0122-02: code-note
VERDICT X44-0122-03: code-note
VERDICT X44-0122-04: needs-lab
VERDICT X44-0122-05: duplicate upstream 41ddcfe808 (dev-qubes; stable-4.22 47b8f2047c, tracker stable-4.22-after-4.22.0.tsv:66)
VERDICT X44-0122-06: duplicate tracker proofs/xenproject__xen__pod-order-and-chunk (RFC mailed to xen-devel 13 Dec 2026)
VERDICT X44-0122-07: refuted
VERDICT X44-0123-01: duplicate XSA-538 (CVE-2026-119787; r44 lacks the fix, tracker proofs/QubesOS__qubes-vmm-xen__rdevel-4.22.0-xsa-gap/recheck-2026-12-15)
VERDICT X44-0123-02: code-note
VERDICT X44-0123-03: duplicate tracker patches/verified/xen-qemu/11327-08-xen-419-p2m-pod-and-superpage-ioreq-teardown.patch
VERDICT X44-0123-04: refuted
VERDICT X44-0124-01: code-note
VERDICT X44-0124-02: code-note
VERDICT X44-0124-03: duplicate X44-0116-01

# XV-013: second-family check of the leads of XF44-0115 to XF44-0124

The ten finder lanes ran on Gemini 4 Neon. This check ran on Claude Opus 5.5. Every verdict below comes from reading the code: r44 (`/srv/lanes/xenwave/trees/r44`), r43 for the other tree, and QubesOS/xen `dev-qubes` `119f9b8f47` on the lab host for newer code. Line numbers are r44 unless marked otherwise. No test was run.

## Facts several verdicts rely on

- Build: the release hypervisor config of the setup lane (`R/XEN-WAVE-SETUP-20261219/work/build-r44/xen/.config`) has `CONFIG_ALTP2M=y`, `CONFIG_VM_EVENT=y`, `CONFIG_MEM_ACCESS=y`, `# CONFIG_DEBUG is not set` (so `ASSERT()` is compiled out), `# CONFIG_XSM is not set`, and no shadow paging, PV32, mem paging or mem sharing. `xen/.config` in the tree is only the package's short input file.
- altp2m is a per-domain opt-in. `hvm_domain_initialise()` takes the mode from the create flags (hvm.c:680-694), and libxl leaves it disabled with `altp2m_count = 0` unless configured (libxl_x86.c:831-834, libxl_create.c:485-492). No file in qubes-core-admin, qubes-core-libvirt or qubes-vmm-xen mentions altp2m. `do_altp2m_op()` refuses every command when the mode is disabled or `nr_altp2m` is 0 (hvm.c:4611-4631). SUPPORT.md:425-431 lists altp2m as Tech Preview.
- Nested HVM: the Qubes libvirt template disables `vmx` and `svm` for every HVM qube (qubes-core-admin `templates/libvirt/xen.xml:24-27`), so no qube gets `XEN_DOMCTL_CDF_nested_virt`. SUPPORT.md:860-866 lists nested HVM as Experimental.
- mem_access: `mem_access_memop()` returns -ENODEV unless the target has a vm_event monitor ring (common/mem_access.c:54-56), and only dom0 can create one.
- PoD: libxl turns it on for every non-PV domain whose target is below maxmem (libxl_create.c:1257-1258). Qubes builds that shape unless `use_memory_hotplug` is set (xen.xml:11-19). Hotplug is automatic only for PVH qubes whose dom0-provided kernel advertises it, and never for HVM (qubesvm.py:2472-2501). So PoD applies to HVM qubes with memory balancing and no PCI device, to PVH qubes without hotplug, and to any non-PCI HVM whose stub domain creates PoD entries at run time (tracker `xenproject__xen__pod-order-and-chunk`). `p2m_pod_set_mem_target()` refuses domains with PCI devices (p2m-pod.c:341).
- Stub domains get `XSM_DM_PRIV` over their target under the dummy policy (DMOPs, `PHYSDEVOP_map_pirq`) and `XSM_TARGET` for memory ops. `dm_op()` looks up the target with `rcu_lock_remote_domain_by_id()`, which accepts a dying domain (dm.c:355, domain.c:1278-1290). libxl destroys a stub domain and its target in parallel (`libxl__domain_destroy`), and pauses the stub domain (libxl_domain.c:1274) before the target reaches `xc_domain_destroy()` (libxl_domain.c:1639). So in practice a stub domain does not run while its target is torn down.
- Unlocked p2m lookups are documented as a racy peek for prints, crash dumps and type checks (asm/p2m.h:526-540). `ept_next_level()` reads each entry once into a local copy (p2m-ept.c:331-334). A live domain's freed p2m pages go back to its own paging pool, and none of the unlocked callers (emulate.c:353,1855,1937,2016-2017,2157, hvm.c:5054, mmio.c:16, mtrr.c:350, vmx.c:3911,3941) dereferences the mfn it gets back.

## XF44-0115

### X44-0115-01 | xen/arch/x86/mm.c:6221 | code-note
- Code: `__set_fixmap()` drops the return value of `map_pages_to_xen()` (mm.c:6217-6222). For a 4 KiB mapping whose L2 slot is empty, `map_pages_to_xen()` calls `virt_to_xen_l1e()` (mm.c:5660-5664), which returns NULL when `alloc_mapped_pagetable()` fails (mm.c:5334-5340). `msix_get_fixmap()` stores the index as if the mapping exists (msi.c:88-97), and `msix_capability_init()` then writes through it (msi.c:885-888).
- When it can fail: the static `l1_fixmap` covers fixmap indices 0 to 511 (boot/x86_64.S:161-171). With the Qubes config the MSI-X slots are 455 to 966 (fixmap.h:37-71, msi.h:58), so only an MSI-X slot at index 512 or above, mapped while L2 slot 510 is still empty, needs a runtime page-table allocation. `msix_fixmap_alloc()` hands out the lowest free slot host-wide, so this needs 57 other MSI-X table pages already mapped across the host (slots 455 to 511), and an order-0 Xen heap allocation failing on the next one.
- Reach and effect: a stub domain reaches the path with `PHYSDEVOP_map_pirq` for its target's MSI-X device, but it chooses neither the slot nor the allocation failure. If both happen, Xen takes a page fault in hypervisor context. Robustness bug only: no guest-chosen value produces the failing state.
- Newer code and other tree: unchanged in dev-qubes (mm.c:6176-6181). r43's `__set_fixmap()` body is the same (not in `r43-diff-functions.tsv`). No XSA and no tracker record (the tracker grep finds only source copies).

## XF44-0116 (altp2m.c, guest_walk.c)

Leads 01 to 07 need altp2m, which no Qubes qube has (see above). A code-note here means a real defect in a Tech Preview feature with no reach under Qubes defaults.

### X44-0116-01 | xen/arch/x86/mm/altp2m.c:337 | code-note
- Code: `p2m_reset_altp2m()` frees the view's EPT pages (`p2m_flush_table_locked()`, altp2m.c:331), frees `ept->invalidate` (`ept_p2m_uninit()`, a plain `xfree()`, cpumask.h:344-347) and allocates a new mask (`ept_p2m_init()`), ignoring its -ENOMEM (altp2m.c:337-338). `p2m_altp2m_propagate_change()` calls it with the domain running (altp2m.c:607, 619). Meanwhile other vCPUs read every active view's `ept.invalidate` in `vmx_vmenter_helper()` without a lock (vmx.c:4997-5014). That is a use-after-free of the cpumask, and a NULL dereference after a failed reallocation. `p2m_flush_table_locked()` flushes only for nested HVM (p2m.c:1411-1412), so running vCPUs can keep cached translations of the freed table pages.
- Reach: only with altp2m. Same code in r43 (renames only) and dev-qubes. No earlier report.

### X44-0116-02 | xen/arch/x86/mm/altp2m.c:543 | code-note
- Code: with `new_gfn == INVALID_GFN`, `p2m_change_altp2m_gfn()` removes the view's entry with `p2m_remove_entry()` (altp2m.c:539-545). That helper also clears the M2P entry of the frame (p2m.c:564-575), while the host p2m still maps it. x86 grant tables find a frame's GFN through the M2P (`gnttab_get_frame_gfn()`, asm/grant_table.h:35-40). So a status frame whose M2P entry was cleared this way would be freed on a v2-to-v1 switch without being unmapped from the host p2m.
- Reach: only with altp2m. In mixed mode the guest itself can call `HVMOP_altp2m_change_gfn`. Same in r43 and dev-qubes.

### X44-0116-03 | xen/arch/x86/mm/altp2m.c:714 | code-note
- Code: `p2m_set_suppress_ve()` builds a one-page range from an unchecked GFN (altp2m.c:649-661, hvm.c:4742-4753). With GFN `~0`, the `++start` at altp2m.c:714 wraps to 0 and the loop continues from GFN 0. On preemption the -ERESTART goes to `do_hvm_op()`, which restarts the call with its original arguments (hvm.c:5183-5185), so the call never ends. The multi variant clamps `last_gfn` (hvm.c:4755-4771) and does not wrap.
- Effect: the calling vCPU loops forever in preemptible chunks and sets suppress-#VE bits on the target's own GFNs, so the effect stays with the caller and its target. Only with altp2m.

### X44-0116-04 | xen/arch/x86/mm/altp2m.c:626 | code-note
- Code: for a host change of order > 0, `p2m_altp2m_propagate_change()` looks only at the first GFN of the range in each view (altp2m.c:626-636), and resets views only when the dropped range overlaps the remapped window (altp2m.c:600-604). A view holding 4 KiB entries elsewhere in that range keeps stale entries.
- Effect: from the host changes a guest or its stub domain can make, I found only stale entries that point at frames the domain still owns, for example after `p2m_add_page()` overwrites a 4 KiB range with a 2 MiB one. Only with altp2m.

### X44-0116-05 | xen/arch/x86/mm/altp2m.c:225 | code-note
- Code: `p2m_switch_vcpu_altp2m_by_id()` checks `altp2m_eptp[idx]`, not `altp2m_visible_eptp[idx]` (altp2m.c:225), and indexes after the bound check without `array_index_nospec()` (altp2m.c:220-225). Its only guest-driven caller is emulated VMFUNC, which runs only on CPUs without hardware VMFUNC (vmx.c:2516-2527). There a guest can switch to a view the monitor hid. The domain-wide switch uses the visible array (altp2m.c:505); see V-013-01 for its missing `array_index_nospec()`.
- Reach: only with altp2m.

### X44-0116-06 | xen/arch/x86/mm/altp2m.c:558 | code-note
- Code: if `ap2m->set_entry()` fails, `rc` keeps the 0 from the preceding `altp2m_get_effective_entry()` call, and the function reports success (altp2m.c:548-567). The caller gets a wrong result and the remap is not applied. No memory-safety effect. Only with altp2m.

### X44-0116-07 | xen/arch/x86/mm/altp2m.c:177 | refuted
- For the host view, `altp2m_get_effective_entry()` returns the host entry unchecked (altp2m.c:174-177). Its only host-view caller is `p2m_set_suppress_ve_multi()` with view 0, which writes back the same mfn, type and access with only the suppress-#VE bit changed (altp2m.c:696-711). Entries already present in a view keep the type they got when they were copied from the host or remapped, and dropping a remapped target resets the view (altp2m.c:600-624). So skipping the RAM-type check is by design. I found no wrong mapping either way, and the code needs altp2m anyway.

### X44-0116-08 | xen/arch/x86/mm/guest_walk.c:225 | duplicate XV-002 X44-0020-01
- Code: in PAE mode the walk indexes the 32-byte PDPT with `l3_table_offset()` (`(va >> 30) & 511`, guest_pt.h:174, guest_walk.c:220-227), and the caller offsets `top_map` by up to `0xfe0` (hap/guest_walk.c:76-79). A linear address of 4 GiB or more therefore reads past the PDPT, and possibly past the page. XV-002 verified the caller side under X44-0020-01 (needs-lab; lab lane XL-003 is queued), where compat handles cross 4 GiB in `__hvm_copy()` (hvm.c:3401). XV-007 marked X44-0066-01 a duplicate of it. Same in r43 and dev-qubes.

## XF44-0117 (hap/guest_walk.c, hap.c, nested_ept.c)

### X44-0117-01 | xen/arch/x86/mm/hap/guest_walk.c:69 | code-note
- Code: the `!top_page` exit clears only `PFEC_page_present` and `PFEC_insn_fetch`, and leaves the input-only `PFEC_implicit` (bit 18) in `*pfec` (hap/guest_walk.c:67-71, 116-124). The normal exit replaces `*pfec` with the walk's own value (line 114). `hvmemul_linear_to_phys()` passes that value to `x86_emul_pagefault()` unmasked (emulate.c:896-902, 911-927), unlike `hvm_translate_get_page()` (hvm.c:3271). Implicit system-segment accesses set the flag (emulate.c:1397, 1490, 1544, 1601, 1745).
- Reach and effect: any HVM or PVH qube whose CR3 frame stops being RAM between the copy attempt and the MMIO path (another vCPU can remove it). The injected #PF error code has bit 18 set. On Intel that fails VM entry and `vmx_vmentry_failure()` crashes the guest. The 16-bit assertion in `__vmx_inject_exception()` (vmx.c:2012) is compiled out in the Qubes build. So only the guest itself is hit. Unchanged in dev-qubes and identical in r43.

### X44-0117-02 | xen/arch/x86/mm/hap/hap.c:72 | code-note
- Code: `track_dirty_vram()` checks `d->is_dying` once, outside any lock (dm.c:54). `hap_track_dirty_vram()` then allocates `dirty_vram.hap` under `paging_lock` without checking again (hap.c:72-85). If `hap_teardown()` has already freed it (hap.c:638), the new copy is never freed. `hap_final_teardown()` does not free it (hap.c:543-557), and `paging_final_teardown()` calls `hap_teardown()` only while paging pages remain (paging.c:826-832). The ioreq-server DMOPs share the same lookup but get cleaned up by the idempotent second relinquish in `hvm_domain_destroy()` (hvm.c:777), so this leak is specific to the dirty-VRAM state.
- Effect: a 16-byte leak at most once per target teardown, only if the stub domain is still running then, which libxl's destroy order prevents in practice. No security impact. Same in r43 and dev-qubes.

### X44-0117-03 | xen/arch/x86/mm/hap/hap.c:127 | duplicate XSA-27
- Code: the second call for the same range walks up to 262,144 frames under `p2m_lock`, with no preemption point (hap.c:117-130, p2m.c:2192-2218). The 1 GiB cap at dm.c:51 is the bound XSA-27 (CVE-2012-5511) chose for this exact loop. Commit 24ff9723e0 reads: "Doing large p2m updates for HVMOP_track_dirty_vram without preemption ties up the physical processor. Integrating preemption into the p2m updates is hard so simply limit to 1GB". Nothing has changed since.

## XF44-0118 (nested_hap.c)

All three need nested HVM, which Qubes turns off for every qube.

### X44-0118-01 | xen/arch/x86/mm/hap/nested_hap.c:139 | code-note
- Code: `nestedhap_walk_L0_p2m()` drops the L0 gfn reference (nested_hap.c:139) before `nestedhap_fix_p2m()` installs the mfn into the nested p2m (nested_hap.c:229-231). A host change in that window, which flushes nested p2ms when it happens, can leave a freed mfn mapped for the L2 guest. This is a real race in nested HVM only.

### X44-0118-02 | xen/arch/x86/mm/hap/nested_hap.c:119 | code-note
- Code: for a read fault on a `p2m_ioreq_server` page, the L0 walk returns DONE (nested_hap.c:125-135), and the nested entry keeps that type. `ept_p2m_type_to_flags()` takes the write bit from the flags of the p2m being written (p2m-ept.c:98-104), and the nested p2m's ioreq flags are 0, so the page is writable in the nested view. Separately, direct MMIO skips the write check (nested_hap.c:118-120), so a write to read-only MMIO refaults forever on the guest's own vCPU. Both effects stay inside the domain and its device model. Nested HVM only.

### X44-0118-03 | xen/arch/x86/mm/hap/nested_hap.c:203 | code-note
- Code: `ASSERT(p2ma_10 <= p2m_access_n2rwx)` (nested_hap.c:203) is out of date, because the switch below handles `p2m_access_r_pw` (nested_hap.c:216-217). The default branch prints `p2ma_10` after setting it to 0 (nested_hap.c:219-223). The assertion only matters in debug builds (Qubes builds without `CONFIG_DEBUG`), and `r_pw` comes only from mem_access or altp2m. Nested HVM only.

## XF44-0119 (mem_access.c, mm-locks.h, nested.c, p2m-basic.c)

### X44-0119-01 | xen/arch/x86/mm/p2m-basic.c:134 | code-note
- Code: when `p2m_init_altp2m()` fails, `p2m_init()` frees the host p2m before tearing down the nested p2ms (p2m-basic.c:131-136). Those are linked into the host p2m's `np2m_list` (nested.c:42), and `p2m_teardown_nestedp2m()` `list_del`s them (nested.c:58). So the error path writes into the freed host p2m. It is reached only when dom0's domain creation runs out of memory. Same in r43 and dev-qubes.

### X44-0119-02 | xen/arch/x86/mm/mem_access.c:391 | code-note
- Code: `p2m_set_mem_access_multi()` copies from the caller's memory while holding the target's host p2m and altp2m locks (mem_access.c:381-392). For an HVM or PVH caller that is not the control domain, that copy takes the caller's p2m read lock at order 16 while order 40 is held. `_check_lock_level()` then calls `BUG()` in the release build (mm-locks.h:50-69, p2m.c:394-402). Without an altp2m view the held order is 16 and the check passes, and the control domain gets the bias. So it needs altp2m plus a translated, non-control caller with monitor or DM rights on the target. Qubes stub domains are PV, and neither altp2m nor monitor rings are used.

### X44-0119-03 | xen/arch/x86/mm/mem_access.c:325 | code-note
- Code: with `gfn == INVALID_GFN`, `p2m_set_mem_access()` sets the host p2m's `default_access` even when an altp2m view was named (mem_access.c:309-333). `p2m_set_mem_access_multi()` likewise translates `XENMEM_access_default` with the host p2m (mem_access.c:398). Wrong permissions in the caller's own introspection setup. Only with mem_access or altp2m.

## XF44-0120 (p2m-ept.c:1-1488)

### X44-0120-01 | xen/arch/x86/mm/p2m-ept.c:1008 | refuted
- Path A, the stub domain racing its target's teardown: libxl pauses the stub domain before it destroys the target (see the facts above). The target's own vCPUs are paused by `domain_kill()`.
- Path B, a live domain: freed EPT pages stay in the domain's own paging pool. `ept_next_level()` reads each intermediate entry once, so a stale walk only ever reads that domain's own p2m pages. The leaf fields can come from two different snapshots, but the unlocked accessor promises only a peek (asm/p2m.h:526-540), and no unlocked caller dereferences the mfn.
- No memory-safety effect either way.

### X44-0120-02 | xen/arch/x86/mm/p2m-ept.c:1119 | code-note
- Code: `ept_walk_table()` runs without a lock on the unhandled-violation path, just before `domain_crash()` (vmx.c:3940-3958). In the shipped binary (`ept_walk_table.cold`), the present test and the mfn come from one load of the entry and the superpage bit from a second load. So an entry that changes from a superpage to a table pointer between the two loads gets mapped as a table.
- Reach and effect: on the faulting GFN's path, domUs cannot create 1 GiB entries (`populate_physmap` allows order 9, or 12 with passthrough: asm/config.h:17-19, memory.c:59-61, 87-100). At L2 the guest can turn a 2 MiB region into a superpage and split it again, but then the walk reads its own 2 MiB frame as an L1 table and stops at the next level after printing one guest word to the Xen console. Reaching a non-RAM frame would need a stub domain's 2 MiB MMIO mapping to be split inside a two-instruction window, and each attempt crashes the guest. Robustness note.

### X44-0120-03 | xen/arch/x86/mm/p2m-ept.c:956 | duplicate tracker 11327-08
- Code: replacing an L2 entry that points at an L1 table with a 2 MiB leaf calls `p2m_entry_modify()` at level 2, which counts nothing (asm/p2m.h:1052-1053). `ept_free_entry()` then frees the L1 table without accounting its leaves (p2m-ept.c:229-245), so `p2m->ioreq.entry_count` stays raised. Our patch 11327-08 ("account L1 teardown") already covers this for EPT and NPT. Effect: the domain's own ioreq-server and log-dirty setup is refused afterwards.

### X44-0120-04 | xen/arch/x86/mm/p2m-ept.c:336 | code-note
- Code: `ept_next_level()` tests for presence before it tests for a superpage (p2m-ept.c:336-358). A 2 MiB or 1 GiB entry with no access bits, which `default_access` of n, n2rwx, or x without exec-sp produces, therefore reads as missing. A read-only walk reports it unmapped, and a write walk replaces it with an empty table. Only mem_access (monitor ring) or altp2m can set such defaults, so there is no reach under Qubes defaults, and the effect stays in the domain's own p2m.

### X44-0120-05 | xen/arch/x86/mm/p2m-ept.c:159 | duplicate tracker r_pw note
- Code: `ept_p2m_type_to_flags()` sets the paging-write bit for `r_pw` without checking the type's write permission. This is the tracker note in `proofs/xenproject__xen__4.22-guest-reachable-source-review/README.md` ("r_pw" section) and `EXP-U56/notes/tracker-note-ept-paging-write.md`.

## XF44-0121 (p2m-ept.c:1489-1628)

### X44-0121-01 | xen/arch/x86/mm/p2m-ept.c:1588 | code-note
- Code: `hap_teardown()` frees `altp2m_eptp` and `altp2m_visible_eptp` and NULLs the pointers (hap.c:600-601), without `altp2m_list_lock`. `do_altp2m_op()` does not refuse dying domains (hvm.c:4600). A create or init racing teardown writes into the freed page (p2m-ept.c:1588-1589). After teardown, `set_domain_state` reads through NULL. Only with altp2m. The external-mode caller would be a stub domain, which libxl pauses first, so in practice only dom0 could race this.

## XF44-0122 (p2m-pod.c)

### X44-0122-01 | xen/arch/x86/mm/p2m-pod.c:773 | duplicate tracker 11327-08
- Code: the superpage zero check accepts any `p2m_is_ram()` type (p2m-pod.c:773). When the full check fails, it restores the 2 MiB entry with that type (p2m-pod.c:884). For `p2m_ioreq_server` that write reaches the release-build `BUG_ON()` in `p2m_entry_modify()` (asm/p2m.h:1050). A stub domain can set the type and create the PoD state. This is the tracker patch 11327-08 (3 Dec 2026), and upstream fixed it in stable-4.22 `7c0d759cd9` ("x86/PoD: replace p2m_is_ram() uses", tracker `stable-4.22-after-4.22.0.tsv:113`). Neither r44 nor dev-qubes `119f9b8f47` has the fix yet.

### X44-0122-02 | xen/arch/x86/mm/p2m-pod.c:256 | code-note
- Code: in the shrink loop, `p2m_pod_cache_get()` has already moved all 512 pages to `d->page_list` and lowered `pod.count` (p2m-pod.c:148-170). A preemption at p2m-pod.c:256-261 leaves the rest allocated to the domain but outside both the p2m and the cache. Only the preemptible path from `XENMEM_set_pod_target` (dom0's qmemman) gets here. The pages stay with the domain until it is destroyed, so the effect is lost usable memory inside that domain.

### X44-0122-03 | xen/arch/x86/mm/p2m-pod.c:315 | code-note
- Code: the clamp to `entry_count` (p2m-pod.c:336-337) can push `pod_target` below `pod.count`, because `p2m_add_page()` lowers `entry_count` without touching the cache (p2m.c:800-805). That breaks `ASSERT(pod_target >= p2m->pod.count)` (p2m-pod.c:339), which only fires in a debug build. `domain_tot_pages()` is read twice without the page_alloc lock (p2m-pod.c:315, 327). In the release build the cache is just resized from those values, preemptibly (X44-0122-02). Domain-scoped.

### X44-0122-04 | xen/arch/x86/mm/p2m-pod.c:681 | needs-lab
- Code: at the end of every PoD `decrease_reservation()`, if `entry_count < count`, Xen frees the excess cache with `p2m_pod_set_cache_target(p2m, entry_count, 0)`. That is one non-preemptible loop of get_page, put_page_alloc_ref and put_page per 4 KiB page, run under the gfn (p2m) lock and the pod lock (p2m-pod.c:517-518, 679-682).
- Reach: the guest itself can open the gap. `populate_physmap`, `XENMEM_exchange` output extents and HVM grant maps placed over PoD GFNs go through `p2m_add_page()`, which lowers `entry_count` without shrinking the cache (p2m.c:700-709, 800-805). A later 4 KiB decrease on one remaining PoD GFN then drains the whole gap, up to the cache size (about the qube's start memory), in one call. XSA-150 (101ce53266) bounded the emergency sweep but left this drain alone. This applies to PoD qubes as listed above. Same in r43 (3 changed lines, unrelated) and dev-qubes.
- What a lab test should observe: on bare metal, a PoD HVM qube with several GiB of start memory opens the gap as described and then decreases one PoD GFN. Measure how long that single `XENMEM_decrease_reservation` keeps the pCPU (no -ERESTART, duration growing linearly with the gap), for example as scheduling latency of a vCPU pinned to the same pCPU, or with xentrace. XSA-27's accepted bound is 262,144 p2m updates per call. Hundreds of milliseconds or more for a few GiB would put this in the same class as XSA-27 and XSA-150.

### X44-0122-05 | xen/arch/x86/mm/p2m-pod.c:915 | duplicate upstream 41ddcfe808
- Code: `p2m_pod_zero_check()` holds up to 16 `map_domain_page()` mappings across p2m updates (p2m-pod.c:915-936). dev-qubes already has the fix, 41ddcfe808 ("x86/PoD: map one page at a time in p2m_pod_zero_check()"), backported to stable-4.22 as `47b8f2047c` (tracker `stable-4.22-after-4.22.0.tsv:66`). Also, a release build only uses the PV mapcache on hosts with more than about 5 TiB of RAM.

### X44-0122-06 | xen/arch/x86/mm/p2m-pod.c:1399 | duplicate tracker pod-order-and-chunk
- Code: a stub domain can pass an order up to 18 with `XENMEMF_populate_on_demand`, and `chunk_order` is computed once. This is exactly the tracker proof `proofs/xenproject__xen__pod-order-and-chunk` (EXP-U4-04), whose RFC went to xen-devel on 13 Dec 2026.

### X44-0122-07 | xen/arch/x86/mm/p2m-pod.c:734 | refuted
- Code: the early `goto out` would unlock without locking (p2m-pod.c:734-735, 891-892), but both callers pass a 2 MiB-aligned GFN: `decrease_reservation()` masks it (p2m-pod.c:593), and `pod_eager_reclaim()` uses GFNs that `pod_eager_record()` stored for 2 MiB populates (p2m-pod.c:1124-1128, 1152-1153). No caller reaches the path.

## XF44-0123 (p2m-pt.c, AMD NPT)

### X44-0123-01 | xen/arch/x86/mm/p2m-pt.c:174 | duplicate XSA-538
- Code: `p2m_find_entry()` puts the shifted GFN into a 32-bit index (p2m-pt.c:172-174), and r44's `p2m_pt_set_entry()` has no upper bound on the GFN (p2m-pt.c:596-599). This is XSA-538 (CVE-2026-119787, upstream 366ad1900b11). Its fix adds `if ( gfn >> (L4_PAGETABLE_SHIFT + PAGETABLE_ORDER - PAGE_SHIFT) ) return -EINVAL;`. r43 has it (`0512-xsa538.patch`, p2m-pt.c:597). The qubes-vmm-xen `main` queue behind r44 (9b0525d, 8 Dec) carries no XSA-535 to XSA-552 patch. The tracker's R4.4 XSA-gap re-check already records that the R4.4 build lacks XSA-537 and XSA-538.

### X44-0123-02 | xen/arch/x86/mm/p2m-pt.c:482 | code-note
- Code: `p2m_pt_set_entry()` keeps the AMD IOMMU in step with type changes (p2m-pt.c:747-752). Setting `p2m_ioreq_server`, whose IOMMU flags are 0 (asm/p2m.h:1030-1031), unmaps the GFN. The later lazy change back to RAM goes through `do_recalc()`, which rewrites the NPT entry with no IOMMU call (p2m-pt.c:480-506). Reached via `arch_ioreq_server_map_mem_type_completed()` (hvm/ioreq.c:252-257) and `p2m_finish_type_change()`. So the GFN stays unmapped in the IOMMU. This fails safe: the domain's own device loses DMA to that page, and no stale mapping is left. It needs a stub domain using ioreq-server types on an AMD qube with a PCI device. Domain-scoped.

### X44-0123-03 | xen/arch/x86/mm/p2m-pt.c:188 | duplicate tracker 11327-08
- Code: the same L1-teardown accounting gap as X44-0120-03, in `p2m_free_entry()` (p2m-pt.c:188-206) after `write_p2m_entry(..., 2)` (p2m-pt.c:736). Covered by the NPT part of 11327-08.

### X44-0123-04 | xen/arch/x86/mm/p2m-pt.c:815 | refuted
- Same reasoning as X44-0120-01. The lead also says `p2m_teardown()` locks only under `CONFIG_DEBUG`. In r44 that guard is `CONFIG_HVM` (p2m-basic.c:150), and the lock is taken at p2m-basic.c:160. Teardown takes it in every build.

## XF44-0124 (p2m.c)

### X44-0124-01 | xen/arch/x86/mm/p2m.c:416 | code-note
- Code: the slow path locks the p2m it was passed (`get_gfn_type_access(p2m, ...)`, p2m.c:414), but `put_gfn(p2m->domain, ...)` unlocks the domain's host p2m (p2m.c:416, asm/p2m.h:517-524). The only callers that pass another p2m are the nested walks (hap/guest_walk.c:49, 91, guest_walk.c:548, via `paging_gva_to_gfn()` at p2m.c:1655-1657). There the result is a lock imbalance: the nested p2m stays locked, and the host p2m is unlocked while not held. Nested HVM only. Unchanged in dev-qubes.

### X44-0124-02 | xen/arch/x86/mm/p2m.c:752 | code-note
- Code: the first loop clears the M2P of RAM pages already mapped in the target range (p2m.c:700-704). If `p2m_remove_entry()` then fails on the aliasing step (p2m.c:750-752, for example -ENOMEM when splitting a superpage with the domain's paging pool exhausted), `goto out` skips the M2P restore, which runs only when `p2m_set_entry()` fails (p2m.c:771-798). The old pages stay mapped with an invalid M2P entry. The aliasing branch is rarely taken: `xenmem_add_to_physmap_one()` removes the old location first, and populate and exchange use fresh pages. The M2P-driven reuse I could trace is refused by the -EXDEV check in `xenmem_add_to_physmap_one()`. Domain-scoped bookkeeping error.

### X44-0124-03 | xen/arch/x86/mm/p2m.c:1411 | duplicate X44-0116-01
- This is the missing flush already described under X44-0116-01: `p2m_flush_table_locked()` flushes only for nested HVM (p2m.c:1411-1412), and its only other caller is `p2m_reset_altp2m()`.

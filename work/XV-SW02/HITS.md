# XV-SW02: every hit checked, per lead

Each block names the lead's pattern, then every hit of the three xenidx runs with what its code shows: the lead itself, the same root cause, an existing lead or variant, or why it doesn't have the defect ("no"). "Extra" lists the greps and code reads that went past the index. The raw output of each run is in runs/<lead>.{similar,q1,q2}.tsv, with the command on its first line. The trees are /srv/lanes/xenwave/trees/r43 and r44 on aws2. Line numbers are of the lead's tree unless another tree is named.

## X43-0020-05 | verifier XV-029 | runs/X43-0020-05.*.tsv

Commands (run in /srv/lanes/xenwave with its venv python):

    xenidx.py similar r43:xen/arch/x86/hvm/hvm.c:do_altp2m_op -k 11
    xenidx.py query --tree r43 'long return value of a preemptible operation holding the restart index is assigned to an int rc before checking rc > 0 to create a hypercall continuation' -k 10
    xenidx.py query --tree r43 'multi-entry memory access operation returns its progress counter when preempted and the caller stores it in opaque and returns -ERESTART' -k 10

Pattern: a preemptible helper returns a long resume index and the caller stores it in an int before its rc > 0 continuation test, so values above INT_MAX turn negative and the continuation is lost.
- similar#1 do_altp2m_op: the lead itself (hvm.c:4601 int rc, 4848-4854).
- similar#2 compat_altp2m_op: takes do_altp2m_op()'s int result and only tests -ERESTART; same root cause, no new site.
- similar#3-#11 p2m_set_altp2m, p2m_altp2m_check, xsm_hvm_altp2mhvm_op, altp2m_vcpu_update_p2m, p2m_activate_altp2m, p2m_switch_vcpu_altp2m_by_id, p2m_init_next_altp2m, p2m_set_altp2m_mem_access, p2m_switch_domain_altp2m_by_id: altp2m helpers with int or bool results and no resume index; no.
- q1#1-#8 hypercall_cancel_continuation, continue_hypercall_on_cpu, hypercall_xlat_continuation, continue_hypercall_tasklet_handler, hypercall_create_continuation, continue_running, hypervisor_resume, __machine_restart: continuation plumbing; long results stay long (domain.c:2150 long res); no.
- q1#9 common_vcpu_op: long rc (domain.c:1851); no.
- q1#10 _pv_hypercall: unsigned long registers; no.
- q2#1 mem_access_memop: the other caller of p2m_set_mem_access(_multi)() keeps the result in long rc (common/mem_access.c:35, 69-87); no.
- q2#2, q2#4 get_reserved_device_memory (compat and native): callbacks, no resume index; no.
- q2#3 do_memory_op: long rc and unsigned long start_extent; no.
- q2#5 compat_memory_op: long rc internally; the int return matches the 32-bit compat ABI and carries no resume index; no.
- q2#6 erst_exec_move_data: ACPI APEI, no hypercall; no.
- q2#7 arch_memory_op: int rc, but every callee stored there returns int; no.
- q2#8 subarch_memory_op: long rc; no.
- q2#9 hvmemul_rmw: emulator, no continuation; no.
- q2#10 p2m_set_mem_access_multi: the callee; long rc; no.
Extra: grep for callers of p2m_set_mem_access() and p2m_set_mem_access_multi() in r43 (xen/, not arm): hvm.c:4828 (nr = 1, so never a resume index), hvm.c:4848 (the lead), common/mem_access.c:69 and :80 (long rc). No other caller.

## X43-0020-06 | verifier XV-029 | runs/X43-0020-06.*.tsv

Commands (run in /srv/lanes/xenwave with its venv python):

    xenidx.py similar r43:xen/arch/x86/hvm/hvm.c:do_altp2m_op -k 11
    xenidx.py query --tree r43 'guest frame number range end clamped with min() against the maximum physical address in bytes computed from cpuid maxphysaddr' -k 10
    xenidx.py query --tree r43 'gfn upper bound check that mixes page frame numbers with the physical address width without shifting by PAGE_SHIFT' -k 10

Pattern: a frame number (gfn) is clamped or bounds-checked against a limit computed in bytes from an address width (cpuid maxphysaddr or paddr_bits) without PAGE_SHIFT.
- similar#1 do_altp2m_op: the lead itself (hvm.c:4789-4792).
- similar#2-#11 compat_altp2m_op, p2m_set_altp2m, p2m_altp2m_check, xsm_hvm_altp2mhvm_op, altp2m_vcpu_update_p2m, p2m_activate_altp2m (max_remapped_gfn init only), p2m_switch_vcpu_altp2m_by_id, p2m_init_next_altp2m, p2m_set_altp2m_mem_access, p2m_switch_domain_altp2m_by_id: no address-width bound; no.
- q1#1 guest_rsvd_bits: masks a PTE (byte address) with maxphysaddr; units right; no.
- q1#2, #5, #6, #8 guest_l4e/l1e/l2e/l3e_get_gfn: paddr >> PAGE_SHIFT; right; no.
- q1#3 hap_gva_to_gfn, q1#4 hvm_map_guest_frame_ro, q1#7 _hvm_map_guest_frame, q1#9 hvm_map_guest_frame_rw, q1#10 xenoprof_shared_gmfn_with_guest: no width bound; no.
- q2#1 gfn_valid: shifts by maxphysaddr - PAGE_SHIFT (paging.h:336); right; no.
- q2#2 _gva_to_gfn (shadow none), q2#3 gfn_max, q2#4 _gfn, q2#5 gfn_x, q2#6 hap_p2m_ga_to_gfn, q2#7 hap_gva_to_gfn, q2#9 guest_l4e_get_gfn, q2#10 gfn_to_paddr: conversions with PAGE_SHIFT, no width bound; no.
- q2#8 get_upper_mfn_bound: paddr_bits - PAGE_SHIFT (mm.c:6694); right; no.
Extra: grep for every maxphysaddr, paddr_bits and hap_paddr_bits use in r43 xen/ (x86 and common). All shift frame numbers by width - PAGE_SHIFT or compare byte addresses (hvm.c:1065, 2442; svmdebug.c:125; mm.c:4658; domctl.c:429; cpu/mtrr/main.c:330, 560; dom0_build.c:485; pci_amd_iommu.c:373), except hvm/mtrr.c:586 -> V-SW02-01. hvm/mtrr.c:452-455 masks an MTRR MSR value (a byte address), which is right.

## X43-0022-02 | verifier XV-029 | runs/X43-0022-02.*.tsv

Commands (run in /srv/lanes/xenwave with its venv python):

    xenidx.py similar r43:xen/arch/x86/i387.c:vcpu_restore_fpu_nonlazy -k 11
    xenidx.py query --tree r43 'context switch defers restoring the incoming vCPU'"'"'s extended FPU state until a device-not-available trap, leaving the previous vCPU'"'"'s register state loaded' -k 10
    xenidx.py query --tree r43 'lazy switching of per-vCPU processor state where the hardware keeps the previous domain'"'"'s values until first use' -k 10

Pattern: on a context switch, processor state that is switched lazily (here the lazy xstate components under CR0.TS) stays loaded from the previous vCPU, and an instruction that doesn't trap (XGETBV with ECX=1) observes it.
- similar#1 vcpu_restore_fpu_nonlazy: the lead itself (i387.c:209-210).
- similar#2-#11 vcpu_restore_fpu_lazy, _vcpu_save_fpu, vcpu_save_fpu, vcpu_xsave_mask, fpu_xsave, vcpu_init_fpu, fpu_fxrstor, fpu_xrstor, xrstor, save_fpu_enable: the save/restore halves of the same lazy-FPU mechanism; same root cause, no new site.
- q1#1, #2, #4, #5, #7, #8 vcpu_save_fpu, _vcpu_save_fpu, vcpu_destroy_fpu, vcpu_restore_fpu_nonlazy, vcpu_init_fpu, save_fpu_enable: same mechanism; no new site.
- q1#3 hvmemul_get_fpu: calls the fpu_dirty_intercept hook so the vCPU's own state is loaded before emulation (emulate.c:2512-2513); no.
- q1#6 svm_ctxt_switch_from, q1#9 svm_fpu_leave: set CR0.TS in the VMCB for lazy mode; part of the same mechanism; no new site.
- q1#10, q2#3 __context_switch: the caller of the lead (domain.c:2070); same root cause.
- q2#1 paravirt_ctxt_switch_to: loads debug registers only when DR7 is active (domain.c:1958-1959), but a PV guest's debug-register reads are emulated from v->arch.dr[], not read from hardware; TSC_AUX is written on every switch (1961-1962); no.
- q2#2 context_switch, q2#4 __sync_local_execstate, q2#6 sync_vcpu_execstate, q2#8 startup_cpu_idle_loop: switch plumbing; no lazily held state; no.
- q2#5 pv_vcpu_initialise, q2#7 vmx_pi_switch_to (posted-interrupt destination update), q2#10 vpmu_switch_to (vPMU, off without the vpmu boot option): no residue a guest can read; no.
- q2#9 ctxt_switch_levelling: CPUID masking MSRs; its stale per-CPU cache is V-029-01 (XV-029), a different defect; no new site.
Extra: PKRU. RDPKRU isn't gated on XCR0.PKRU, so I checked whether a guest that sets CR4.PKE without XCR0.PKRU could read the previous vCPU's PKRU: hvm_set_cr4() forces PKRU into xcr0_accum in that case (r43 hvm.c:2562-2581, r44 hvm.c:2536), so it is saved and restored; no. Debug registers: HVM DR accesses are intercepted until __restore_debug_registers() loads the vCPU's own values (vmx.c:912, 924-929, 3124-3135; svm.c:310-317, 344-350, 1700-1705); no.

## X43-0033-02 | verifier XV-030 | runs/X43-0033-02.*.tsv

Commands (run in /srv/lanes/xenwave with its venv python):

    xenidx.py similar r43:xen/common/grant_table.c:map_grant_ref -k 11
    xenidx.py query --tree r43 'pointer into a grant status frame cached before dropping the grant table lock and used again after retaking it without full revalidation' -k 10
    xenidx.py query --tree r43 'grant table version can change between unlock and relock so a cached shared or status entry pointer refers to a freed frame' -k 10

Pattern: a pointer into the grant status (or shared) frames is computed under the grant table lock, the lock is dropped and retaken, and the pointer is used again after a revalidation that compares only the version, so a v2 -> v1 -> v2 change leaves it pointing into a freed status frame.
- similar#1 map_grant_ref: the lead itself (grant_table.c:1351-1371, XSA-517).
- similar#2 unmap_common: computes no status pointer across its lock drop (1464-1548); unmap_common_complete() (1605-1675) computes status after grant_read_lock() and uses it under the same hold; no.
- similar#3 gnttab_map_grant_ref, #5 unmap_grant_ref, #6 gnttab_unmap_grant_ref: wrappers; no.
- similar#4 grant_map_exists: searches the maptrack under the lock; no status pointer; no.
- similar#7, #11 xsm_grant_mapref (xsm.h, dummy.h): XSM hooks; no.
- similar#8 acquire_grant_for_copy: the transitive path drops rgt's lock (2711) and reuses status after re-locking (2725, 2763), but raises rgt->nr_v2_ops first (2709), and gnttab_set_version() refuses to leave v2 while nr_v2_ops is non-zero (3272-3280), so no v2 -> v1 -> v2 change fits in the window; no.
- similar#9 gnttab_release_mappings: status computed and used under one grant_read_lock() hold (3940-3997); no.
- similar#10, q2#7 release_grant_for_copy: computed and used under one hold (2539-2588); no.
- q1#1 gnttab_get_status_frames, q1#10 gnttab_map_frame_begin, q2#8 gnttab_acquire_resource: under one read or write lock hold; no.
- q1#2, q2#5 gnttab_populate_status_frames, q1#8, q2#3 gnttab_unpopulate_status_frames, q2#2 gnttab_set_version: the version-change side; they run under the write lock; no.
- q1#3, q2#1 _set_status_v1, q1#5 _set_status_v2: take the pointers from their caller; no lock drop; no.
- q1#4, q2#6 gnttab_get_status_frame_mfn, q2#4 gnttab_get_shared_frame_mfn, q1#6 grant_to_status_frames, q1#7 status_to_grant_frames, q1#9 nr_grant_frames, q2#10 shared_entry_header: helpers called with the lock held; no.
- q2#9 l3t_unlock (mm.c): page-table lock helper, unrelated; no.
Extra: upstream fix e0a0823ee0 (XSA-517) changes only map_grant_ref(); checked on the lab host's QubesOS/xen clone at 119f9b8f47.

## X43-0033-04 | verifier XV-030 | runs/X43-0033-04.*.tsv

Commands (run in /srv/lanes/xenwave with its venv python):

    xenidx.py similar r43:xen/common/grant_table.c:map_grant_ref -k 11
    xenidx.py query --tree r43 'error cleanup path ignores failure of removing the host mapping and then drops the page type and page references' -k 10
    xenidx.py query --tree r43 'return value of replace_grant_host_mapping not checked before put_page_type and put_page' -k 10

Pattern: an error or undo path ignores the failure of removing a mapping (replace_grant_host_mapping() and similar) and then drops the page and type references that mapping still holds.
- similar#1 map_grant_ref: the lead itself (grant_table.c:1336-1348).
- similar#2 unmap_common: checks replace_grant_host_mapping() < 0 and keeps the references on failure (1524-1527); no.
- similar#3 gnttab_map_grant_ref, #5 unmap_grant_ref, #6 gnttab_unmap_grant_ref, #4 grant_map_exists, #7 and #11 xsm_grant_mapref: wrappers, maptrack search and XSM hooks; no unmap call; no.
- similar#8 acquire_grant_for_copy, #10 release_grant_for_copy: copy pins; no host mapping removal; no.
- similar#9 gnttab_release_mappings: teardown drops host-map references only when gnttab_release_host_mappings(d) (translated domains, whose p2m is torn down separately; 3961-3988); by design; no.
- q1#1 cleanup_page_mappings: a failed IOMMU unmap is returned, and put_page() then leaks the page instead of freeing it; no.
- q1#2 relinquish_p2m_mapping: checks p2m_set_entry() (p2m.c:2177-2179); no.
- q1#3 guest_remove_page: drops the allocation reference only when guest_physmap_remove_page() succeeded (memory.c:421-449); no.
- q1#4 destroy_xen_mappings, q1#9 p2m_teardown, q1#10 vunmap: no page references dropped on a failed removal; no.
- q1#5 vcpu_destroy_pagetables: checks each result (mm.c:3222-3281); no.
- q1#6 unmap_guest_page, q2#7 map_guest_page (event_fifo.c): global map and unmap can't fail after the type reference; no.
- q1#7 guest_physmap_remove_page: returns its result; no.
- q1#8 hvm_unmap_guest_frame: unmap can't fail; no.
- q2#1 replace_grant_host_mapping, q2#2 create_grant_host_mapping: dispatchers; no.
- q2#3 replace_grant_p2m_mapping: checks guest_physmap_remove_page() (hvm/grant_table.c:37-66); no.
- q2#4 create_grant_p2m_mapping, q2#6 create_grant_pv_mapping, q2#5 replace_grant_pv_mapping: the callees; their own page-table page reference is dropped on every path; no.
- q2#8 map_grant_ref: the lead.
- q2#9 put_page_from_l1e, q2#10 viridian_map_guest_page: no ignored removal; no.
Extra: grep for every caller of replace_grant_host_mapping() in r43 and r44 xen/ (not arm): only map_grant_ref's undo_out (r43 1339, r44 1341, the leads) and unmap_common (r43 1524, r44 1526, which checks it).

## X43-0035-02 | verifier XV-030 | runs/X43-0035-02.*.tsv

Commands (run in /srv/lanes/xenwave with its venv python):

    xenidx.py similar r43:xen/common/grant_table.c:_cache_flush -k 11
    xenidx.py query --tree r43 'page reference taken with page_get_owner_and_reference is not released when the following owner check fails' -k 10
    xenidx.py query --tree r43 'early error return after taking a reference on a guest-supplied machine frame leaks the page reference' -k 10

Pattern: a reference taken with page_get_owner_and_reference() (or get_page()) on a frame the caller names is not dropped on an early error return.
- similar#1 _cache_flush: the lead itself (grant_table.c:3618-3623, XSA-520).
- similar#2 gnttab_cache_flush, #5 do_grant_table_op, #7 compat_grant_table_op: callers and dispatchers; take no page reference; no.
- similar#3 gnttab_flush_tlb, #4 clean_and_invalidate_dcache_va_range, #8 clean_dcache_va_range, #10 invalidate_dcache_va_range, #11 cache_flush, #6 cache_op (PV emulation), #9 hvmemul_cache_op: cache maintenance on addresses; no page reference; no.
- q1#1 page_get_owner_and_reference: the helper; no reference is taken when it returns NULL; no.
- q1#2, q2#7 steal_page: fail_put drops the reference (mm.c:4461-4462); the cleanup_page_mappings() failure path resets count_info to the allocation reference alone (4432-4433), which also gives up the one it took; no.
- q1#3 get_page: drops it when the owner doesn't match (mm.c:2568-2580); no.
- q1#4 release_pmu_ownership, #5 share_xenoprof_page_with_guest, #6 and q2#1 unshare_xenoprof_page_with_guest, #10 acquire_pmu_ownership: xenoprof is built (CONFIG_XENOPROF=y in both trees), but these only check counts and share or unshare Xen's own buffer pages (xenoprof.c:184-221); no reference on a frame the caller names; no.
- q1#7 put_pg_owner, #8 hap_free_p2m_page, #9 put_page_alloc_ref: release helpers; no.
- q2#2 hvm_unmap_guest_frame, q2#5 _hvm_map_guest_frame: every error path after check_get_page_from_gfn() calls put_page() (hvm.c:2741-2773); no.
- q2#3 early_page_fault (entry.S), q2#4 do_early_page_fault, q2#6 _page_fault (shadow none): fault entry code; no.
- q2#8 guest_remove_page: get_page() at memory.c:399, put_page() on every path after it; no.
- q2#9 unmap_guest_page, q2#10 vcpu_destroy_pagetables: release paths; no.
Extra: grep for every caller of page_get_owner_and_reference() in r43 and r44 (x86 and common). Each drops the reference on its error paths or keeps it on purpose: mm.c get_page_from_l1e (878-884 and could_not_pin), get_page (2568), steal_page (4399), p2m.c:351, p2m.h:1054 (a foreign p2m entry keeps it until the entry goes), domain.c:1007 (soft reset, exit_put_page), pv/ro-page-fault.c:325, grant_table.c:1147 and :2868, page_alloc.c:1680, and in r44 hvm/emulate.c:193. Only _cache_flush leaks. r44's device-tree/static-shmem.c:70 is Arm only and not built.

## X43-0036-02 | verifier XV-030 | runs/X43-0036-02.*.tsv

Commands (run in /srv/lanes/xenwave with its venv python):

    xenidx.py similar r43:xen/common/grant_table.c:gnttab_acquire_resource -k 11
    xenidx.py query --tree r43 'array of frame pointers indexed by a caller-supplied frame number plus loop counter without array_index_nospec after the bounds check done in a helper' -k 10
    xenidx.py query --tree r43 'resource frame index from acquire_resource used to index grant shared or status frame arrays without a speculation barrier' -k 10

Pattern: a caller-supplied frame number is used as the base of an array index (vaddrs[frame + i]) after a bounds check done elsewhere (a helper's error code), with no array_index_nospec(), so a mispredicted check lets one load go far past the array.
- similar#1, q2#1 gnttab_acquire_resource: the lead itself (grant_table.c:4295-4296).
- similar#2, q2#2 _acquire_resource, similar#11, q2#4 acquire_resource, similar#3, q2#6 gnttab_resource_max_frames, q2#7 resource_max_frames: dispatch and limits; acquire_resource only indexes its own 32-entry mfn_list with a bounded count; no.
- similar#4, q1#9, q2#5 gnttab_get_shared_frame_mfn and similar#8, q2#3 gnttab_get_status_frame_mfn: clamp with array_index_nospec() (4217, 4186); no.
- similar#5, q2#10 gnttab_map_frame_begin: goes through those two clamped helpers; no.
- similar#6 gnttab_setup_table, similar#10, q2#9 gnttab_get_status_frames: index shared_raw[i] / status[i] in a loop from 0 bounded by a checked nr_frames (2127-2153, 3421-3438); a mispredicted check would need dozens of speculative iterations, each with a guest copy, to leave the array, and the status path needs grant v2, which Qubes patch 1015 turns off; not the one-step out-of-range base of the lead; no.
- similar#7 gnttab_grow_table: writes new entries up to a count the callers bound by max_grant_frames; no load through a caller-chosen base; no.
- similar#9 grant_table_init: allocation; no.
- q1#1 extend_frame_table, q1#7 cleanup_frame_table, q1#10 init_frametable, q1#8 _pfn: frame-table setup and type helpers; no caller index; no.
- q1#2 acquire_vmtrace_buf: frame + i only goes into arithmetic (memory.c:1217), not into an array; no.
- q1#3, q1#5 array_index_mask_nospec (x86 and common): the clamp itself; no.
- q1#4 do_bug_frame, q1#6 dump_guest_backtrace: unrelated; no.
- q2#8 ioreq_server_get_frame: picks the page with a switch on idx (ioreq.c:815-834); no array; no.

## X43-0038-01 | verifier XV-031 | runs/X43-0038-01.*.tsv

Commands (run in /srv/lanes/xenwave with its venv python):

    xenidx.py similar r43:xen/arch/x86/mm.c:get_page_from_l1e -k 11
    xenidx.py query --tree r43 'set a flag bit in page type_info without holding a type reference while another path updates type_info with a non-atomic read modify write' -k 10
    xenidx.py query --tree r43 'mark a page non-coherent when a foreign domain maps it writable with a write-combining cache attribute' -k 10

Pattern: a flag in page->u.inuse.type_info is set atomically (set_bit) by a path that holds no type reference, while another path assumes it owns type_info and updates it with a plain read-modify-write, so one of the two updates can be lost.
- similar#1, q2#1 get_page_from_l1e: the lead itself (mm.c:1029-1031).
- similar#2-#6, #8, #10 put_page_from_l1e, get_page_from_l2e/l3e/l4e, put_page_from_l4e/l2e/l3e: page-table reference helpers; no flag set without a type reference; no.
- similar#7 mod_l1_entry: calls get_page_from_l1e(); same root cause; no new site.
- similar#9 map_guest_l1e, similar#11 map_pages_to_xen: page-table walks for Xen's own mappings; no type_info update; no.
- q1#1 _put_page_type: updates with cmpxchg loops (2838, 2865); no.
- q1#3 _put_final_page_type: plain updates (2766, 2773, 2780) but only on PV page-table types, which a foreign writable WC mapping can't hold (it would need a writable type reference, 1008); no.
- q1#2 put_page_type, #4 put_page_and_type_preemptible, #5 put_page_and_type, #6 put_pt_page, #8 get_page_type, #9 put_page_type_preemptible, #10 shadow_prepare_page_type_change: wrappers; no.
- q1#7 l3t_unlock: unrelated lock helper; no.
- q2#2 hap_write_p2m_entry_post, q2#3, q2#6 paging_mark_dirty/paging_mark_pfn_dirty (paging.h), q2#4 paging_mark_dirty, q2#9 paging_mark_pfn_dirty, q2#7 hvm_mapped_guest_frames_mark_dirty: log-dirty bitmaps, not type_info; no.
- q2#5 mark_pv_pt_pages_rdonly: dom0 build at boot, no concurrency; no.
- q2#8 put_page_and_type_preemptible: wrapper; no.
- q2#10 share_xen_page_with_guest: plain writes (500-502) before the owner is set, when the page's count is 0 and no mapping can take a reference; no.
Extra: grep for every atomic and plain update of u.inuse.type_info in r43 xen/arch/x86, xen/common and xen/drivers. The plain ones are in validate_page (2648-2679) and _put_final_page_type (PV page-table types only), cleanup_page_mappings (2500, a page with no references), relinquish_memory (domain.c:2303-2350, page tables of a dying PV domain), dom0 and PV setup code (pv/dom0_build.c, pv/domain.c:131, p2m.c:455, mm.c:274), steal_page (4446, count 0), and _get_page_type at 3113 and 3123. 3123 is X43-0040-05; 3113 -> V-SW02-02 (refuted).

## X43-0039-03 | verifier XV-031 | runs/X43-0039-03.*.tsv

Commands (run in /srv/lanes/xenwave with its venv python):

    xenidx.py similar r43:xen/arch/x86/mm.c:demote_l4_table -k 11
    xenidx.py query --tree r43 'per-domain counter incremented only when page table promotion completes but decremented on demotion of a partially validated table' -k 10
    xenidx.py query --tree r43 'accounting counter decremented in a teardown path without a matching increment on the failed setup path' -k 10

Pattern: a per-domain counter is raised only when setup completes (promote_l4_table() on full success) but lowered by every teardown, including the teardown of a partially set-up object, so it drifts below the real count.
- similar#1, q1#1 demote_l4_table: the lead itself (mm.c:1996-2000).
- similar#4, q1#4 promote_l4_table: the increment side (1840-1845); same root cause.
- similar#2, q1#7 demote_l2_table: its rc >= 0 block only clears PGT_pae_xen_l2 (1898-1902), a flag, not a counter; no.
- similar#3, q1#6 demote_l3_table, similar#5 demote_l1_table, similar#6, q1#2 promote_l1_table, similar#7, q1#9 promote_l2_table: keep no counter; no.
- similar#8 get_page_from_l4e, similar#11 put_page_from_l4e, similar#10 mod_l4_entry, similar#9 setup_compat_l4: no per-domain counter; no.
- q1#3 devalidate_page: dispatches to the demote functions; no counter of its own; no.
- q1#5 shadow_blow_tables_per_domain: stub; no.
- q1#8 domain_tot_pages, q1#10 domain_adjust_tot_pages: page accounting adjusted with signed deltas by callers that pair them; no.
- q2#1, #6 dec_linear_entries, q2#2, #4 dec_linear_uses: paired with inc_linear_entries()/inc_linear_uses() in the linear page-table macros, with rollback on failure (mm.c:715-734) and on put (2756-2757, 2870-2871); no.
- q2#3 atomic_dec, q2#5 atomic_dec_and_test: primitives; no.
- q2#7 xenoprof_arch_counter, q2#8 setup_num_counters: profiling counter setup; no.
- q2#9 domain_outstanding_dec (xenstored): paired with domain_outstanding_inc() on the reply path; a request stays outstanding until its last watch event is delivered (core.c:219-241, 1116, 3133-3139); no.
- q2#10 dec_nr_runnable (credit): paired with inc_nr_runnable() at the runqueue insert and remove sites (credit.c:312, 330, 1683, 1958); no.

## X43-0040-01 | verifier XV-031 | runs/X43-0040-01.*.tsv

Commands (run in /srv/lanes/xenwave with its venv python):

    xenidx.py similar r43:xen/arch/x86/mm.c:_get_page_type -k 11
    xenidx.py query --tree r43 'IOMMU map failure during a page type change drops the type reference of a page that is not yet validated, hitting BUG_ON in put_page_type' -k 10
    xenidx.py query --tree r43 'error path calls _put_page_type without the partial flag on a page that does not have PGT_validated set' -k 10

Pattern: an error path after a page's type count was raised, but before PGT_validated was set, drops the type reference with _put_page_type(page, 0, NULL), which BUG()s on a page that isn't validated unless its owner is dying.
- similar#1, q1#5, q2#9 _get_page_type: the lead itself (mm.c:3092-3096).
- similar#2, q1#1, q2#1 _put_page_type: holds the BUG_ON the lead hits (2814-2816); no new site.
- similar#3, q1#6, q2#5 validate_page, similar#4, q1#4, q2#3 _put_final_page_type: on failure they reset type_info themselves or set PGT_partial with its reference (2648-2679, 2766-2780); no _put_page_type() on an unvalidated page; no.
- similar#5, q1#7 get_page_type, similar#10 get_page_type_preemptible, similar#8 get_page_and_type: return success only after validation; no.
- similar#6 get_page_and_type_from_mfn: handles -ERESTART and -EINTR with PTF_partial_set and PTF_retain_ref_on_restart (1065-1118); no.
- similar#7, q1#2, q2#4 put_page_type, q2#10 put_page_type_preemptible, q1#8, q2#8 put_page_and_type_preemptible, q1#9, q2#7 put_page_and_type: release a reference taken by a successful get, so the page is validated; no.
- similar#9, q2#6 devalidate_page: demotion dispatcher; no.
- similar#11 relinquish_memory: teardown of a dying domain, where the BUG_ON accepts unvalidated pages (is_dying); no.
- q1#3 guest_physmap_add_page: no type reference; no.
- q1#10 intel_iommu_map_page: the IOMMU side that can fail; no type reference; no.
- q2#2 put_pt_page: _put_page_type() with the caller's partial flags on page-table pages (1247-1267); no.
Extra: grep for every _put_page_type() call in r43 mm.c: 1261 (put_pt_page), 3094 (the lead), 3152 (put_page_type), 3169 (put_page_type_preemptible), 3186 (put_old_guest_table, which passes PTF_partial_set when the state is partial). Upstream's fix f78ced6adb (in dev-qubes) adds PTF_recovery at the lead's call site only (dev-qubes mm.c:3107).

## X43-0040-03 | verifier XV-031 | runs/X43-0040-03.*.tsv

Commands (run in /srv/lanes/xenwave with its venv python):

    xenidx.py similar r43:xen/arch/x86/mm.c:vcpumask_to_pcpumask -k 11
    xenidx.py query --tree r43 'guest-supplied vcpu id compared with d->max_vcpus and then used to index d->vcpu[] without array_index_nospec or domain_vcpu' -k 10
    xenidx.py query --tree r43 'bitmap of vcpus read from guest memory converted to a physical cpu mask by indexing the domain vcpu array' -k 10

Pattern: a guest-chosen vCPU number is checked with a plain comparison against d->max_vcpus and then used for d->vcpu[] without array_index_nospec() or domain_vcpu(), followed by a load through the pointer (a Spectre v1 gadget).
- similar#1, q2#1 vcpumask_to_pcpumask: the lead itself (mm.c:3442-3446).
- similar#2, q2#2 cpumask_of, #6 cpumask_copy, #7 cpumask_set_cpu, #10 __cpumask_set_cpu, similar#3, q2#7 xenctl_bitmap_to_cpumask, #4, q2#3 cpumask_to_xenctl_bitmap, similar#9, q2#4 vector_allocation_cpumask_phys, q2#6 cpu_mask_to_apicid_phys: cpumask helpers; no vCPU array; no.
- similar#5 vpmask_set, #8, q2#9 vpmask_fill, #11 hv_vpset_to_vpmask (viridian): build the vCPU mask, capped at HVM_MAX_VCPUS (viridian.c:553-573); no array load; no.
- q1#1, q2#5 domain_vcpu: the clamped helper; no.
- q1#2, q2#10 choose_hwdom_vcpu: index is the CPU number modulo max_vcpus; not guest data; no.
- q1#3 hvm_girq_dest_2_vcpu_id: returns the id of a vCPU it found by walking the vCPU list; no.
- q1#4 unit2vcpu_cpu: scheduler-internal index; no.
- q1#5 vcpu_create: dom0 or Xen chooses vcpu_id; no attacker; no.
- q1#6 is_pv_vcpu, #8 is_hvm_vcpu, #9 default_initialise_vcpu, #7 sched_setup_dom0_vcpus, #10 dom0_max_vcpus: no guest index; no.
- q2#8 flush_vcpu: no index; no.
Extra: grep for every ->vcpu[...] index in r43 xen/ (x86 and common). Guest- or stub-domain-reachable sites with the same shape are already recorded: hvm/dm.c:306 inject_event() (lead X44-0138-04, XV-003 V-003-05, XV-012 V-012-11), cpu/vpmu.c:570-573 and 618-621 pvpmu_init()/pvpmu_finish() (lead X44-0027-06, XV-003 code-note), hvm.c:4732 and 4754 altp2m notify (X43-0020-04 / X44-0038-04). Viridian send_ipi() (viridian.c:796-798) is reachable by any HVM qube (Qubes' libvirt template sets <viridian/> for non-PV qubes and the HVCALL_SEND_IPI dispatch doesn't check HVMPV_hcall_ipi), but its index comes from for_each_set_bit() over the first max_vcpus bits, so it is a set bit below max_vcpus or the loop's end value; that is the loop-exit misprediction every bitmap walk has, not a guest-chosen far index; not this pattern. Indexes stored by Xen after validation (event-channel notify_vcpu_id, event_fifo last_vcpu_id, maptrack vcpu, poll_mask bits, round_robin_prev_vcpu, domain.c:1904 which is the caller's own vcpu_id) and the dom0-only sites (domctl, HVM context load, vmce restore, scheduler domctls) are left out: no less-privileged caller chooses them.

## X43-0040-04 | verifier XV-031 | runs/X43-0040-04.*.tsv

Commands (run in /srv/lanes/xenwave with its venv python):

    xenidx.py similar r43:xen/arch/x86/mm.c:do_mmu_update -k 11
    xenidx.py query --tree r43 'XSM dummy hook skips the privilege check when the foreign domain is dom_io, letting an unprivileged domain act on DOMID_IO pages' -k 10
    xenidx.py query --tree r43 'machine to phys M2P table entry updated for a frame owned by another domain without checking that the caller may manage that frame' -k 10

Pattern: the dummy XSM policy skips its owner check when the foreign domain is the system domain dom_io (xsm_mmu_update(), dummy.h:657), and the MMU_MACHPHYS_UPDATE call passes no page-table owner, so an unprivileged PV domain writes M2P entries of frames dom_io owns.
- similar#1 do_mmu_update: the lead itself (mm.c:4220-4258); its page-table path (4103) passes pt_owner, which is always checked; no second site.
- similar#2 do_mmuext_op: xsm_mmuext_op() uses xsm_default_action() on the foreign domain, which refuses dom_io for an unprivileged caller (3498-3510); no.
- similar#3 __do_update_va_mapping: xsm_update_va_mapping() is the same default action (4488); no.
- similar#4 ptwr_emulated_update, #5 mod_l1_entry, #11 mod_l2_entry, #9 update_intpte, #8 _get_page_type, #10 map_pages_to_xen, #7 p2m_pt_set_entry: no XSM decision; MMIO frames of dom_io are checked with iomem_access_permitted() in get_page_from_l1e(); no.
- similar#6 xsm_mmu_update (xsm.h): the hook wrapper; no.
- q1#1 xsm_domctl, #5 xsm_ioport_permission, #6 xsm_iomem_permission, #10 xsm_irq_permission, #8 and #9 (xsm.h wrappers): xsm_default_action() with no system-domain exception; no.
- q1#2 domid_is_unprivileged (xenstored): unrelated; no.
- q1#3, #4 iommu_do_domctl: domctl, dom0; no.
- q1#7 arch_iommu_use_permitted: treats dom_io as the quarantine owner, not an XSM bypass; no.
- q2#1 hwdom_fixup_p2m: hardware domain only; no.
- q2#2 set_shared_p2m_entry: CONFIG_MEM_SHARING is off; no.
- q2#3 set_typed_p2m_entry, #4 set_foreign_p2m_entry, #10 set_identity_p2m_entry, #5 replace_grant_p2m_mapping, #9 audit_p2m: write INVALID_M2P_ENTRY or no M2P at all; no.
- q2#6 share_hotadd_m2p_table, #7 setup_compat_m2p_table: M2P setup by Xen; no.
- q2#8 p2m_add_foreign: xsm_map_gmfn_foreign() applies the default action to the foreign domain, so dom_io is refused (p2m.c:1903); no.
Extra: grep of dummy.h for dom_io, dom_xen and dom_cow: the only system-domain exception is xsm_mmu_update() (657). Grep of every set_gpfn_from_mfn() call with a real value in r43: p2m.c (576, 747, 771, 777), p2m-pod.c:1248 and physmap.c:47 write entries for the domain's own pages; mem_sharing.c and mem_paging.c are not built; pv/dom0_build.c:42 is boot; mm.c:4254 is the lead.

## X43-0040-05 | verifier XV-031 | runs/X43-0040-05.*.tsv

Commands (run in /srv/lanes/xenwave with its venv python):

    xenidx.py similar r43:xen/arch/x86/mm.c:_get_page_type -k 11
    xenidx.py query --tree r43 'non-atomic read modify write of page type_info sets PGT_validated while another CPU can set bits in the same word with set_bit' -k 10
    xenidx.py query --tree r43 'page type_info updated with a plain or-assignment instead of an atomic operation after the type count was taken' -k 10

Pattern: the other side of X43-0038-01: _get_page_type() updates type_info with a plain read-modify-write (|= PGT_validated) while get_page_from_l1e() may set _PGT_non_coherent with a locked set_bit and no type reference, so the bit can be lost.
- similar#1, q1#8, q2#5 _get_page_type: the lead itself (mm.c:3123); its other plain update at 3113 is V-SW02-02 (refuted, see VARIANTS.md).
- similar#2, q1#1, q2#1 _put_page_type: cmpxchg loops (2838, 2865); no.
- similar#3, q1#4 validate_page: plain updates (2653-2676), but only for PV page-table and descriptor types, which the no-reference set_bit (external-paging owners only) never meets; no.
- similar#4, q1#2, q2#2 _put_final_page_type: the same, PV page-table types only (2766-2780); no.
- similar#5, q1#10, q2#7 get_page_type, similar#7, q1#3, q2#3 put_page_type, similar#8 get_page_and_type, similar#10 get_page_type_preemptible, q2#4 put_page_and_type, q2#8 put_page_and_type_preemptible, q2#6 shadow_prepare_page_type_change, q1#6 put_pt_page: wrappers; no.
- similar#6 get_page_and_type_from_mfn: wrapper around the reference helpers; no plain update; no.
- similar#9 devalidate_page: no type_info update of its own; no.
- similar#11 relinquish_memory: plain updates (domain.c:2303-2350) only on the page tables of a dying PV domain; the _PGT_pinned changes are atomic; no.
- q1#5, q2#9 l3t_unlock, q1#9 l3t_lock, q1#7 page_lock_unsafe: cmpxchg loops; no.
- q2#10 p2m_change_type_one: changes the p2m type, not type_info; no.
Extra: the type_info grep of X43-0038-01 covers this lead too.

## X43-0041-01 | verifier XV-031 | runs/X43-0041-01.*.tsv

Commands (run in /srv/lanes/xenwave with its venv python):

    xenidx.py similar r43:xen/arch/x86/mm.c:get_mfn_from_pfn -k 11
    xenidx.py query --tree r43 'early error return after rcu_lock_domain_by_any_id skips rcu_unlock_domain and leaks the domain reference' -k 10
    xenidx.py query --tree r43 'allocation failure path returns -ENOMEM without unlocking the domain that was locked earlier in the function' -k 10

Pattern: an early return after rcu_lock_domain_by_any_id() (or another RCU domain lookup) skips the rcu_unlock_domain() at the function's exit label, leaking the domain reference.
- similar#1 get_mfn_from_pfn: the lead itself (mm.c:4721-4731, Qubes patch 1200).
- similar#2 mfn_to_gfn, #3 set_gpfn_from_mfn, #4 map_domain_gfn, #5 dbg_hvm_va2mfn, #6 get_page_from_mfn, #7 xen_map_to_mfn, #8 p2m_pt_get_entry, #9 dbg_pv_va2mfn, #10 domain_page_map_to_mfn, #11 __copy_mfn_to_guest_offset: frame lookups; take no RCU domain reference; no.
- q1#1 rcu_lock_domain_by_any_id, #2 rcu_lock_domain_by_id, #3 rcu_unlock_domain, #5 rcu_lock_domain, #7 rcu_lock_current_domain, #9 get_domain, #10 get_domain_by_id: the helpers; no.
- q1#4 rcu_lock_remote_domain_by_id, #6 rcu_lock_live_remote_domain_by_id: unlock before each error return (domain.c:985-986, 1000-1001); no.
- q1#8 gnttab_copy_lock_domain: keeps the reference on success on purpose; gnttab_copy_unlock_domains() drops it; no.
- q2#1 libxl__alloc_failed, #3 alloc_domain and #5 find_or_alloc_domain (xenstored), #2 unlock_page_alloc, #4 lock_page_alloc, #6 hap_domctl, #7 hap_set_allocation, #8 alloc_domain_struct, #9 allocate_domain_resources, #10 hap_alloc: allocation code; no RCU domain reference; no.
Extra: scan of every r43 hypervisor function (not arm) that calls rcu_lock_domain_by_id(), rcu_lock_domain_by_any_id(), rcu_lock_remote_domain_by_id(), rcu_lock_live_remote_domain_by_id(), get_domain_by_id() or rcu_lock_domain(), listing each return after the lock with no unlock in the three lines before it: 42 functions. I read each flagged window. All return only on the failed-lock path, after the unlock, or keep the reference on purpose (get_pg_owner, gnttab_copy_lock_domain, xenoprof add_active_list). The one real early-return leak besides the lead is do_domctl's XEN_DOMCTL_createdomain branch (domctl.c:662, 667, 672, Qubes patch 1011), which leaks domctl_lock rather than a domain reference; it is already lead X43-0012-01 (XF43-0012), so not recorded again.

## X43-0041-02 | verifier XV-031 | runs/X43-0041-02.*.tsv

Commands (run in /srv/lanes/xenwave with its venv python):

    xenidx.py similar r43:xen/arch/x86/mm.c:get_mfn_from_pfn -k 11
    xenidx.py query --tree r43 'get_gfn_query result checked for INVALID_MFN and the error path jumps out without calling put_gfn' -k 10
    xenidx.py query --tree r43 'gfn lock taken by get_gfn is not released on an error branch inside a loop over guest frame numbers' -k 10

Pattern: get_gfn*() takes the gfn lock (the p2m lock for translated domains), and an error branch leaves the function without the matching put_gfn(), so the lock stays held.
- similar#1 get_mfn_from_pfn: the lead itself (mm.c:4741-4746, Qubes patch 1200).
- similar#2, q1#5 mfn_to_gfn, #3 set_gpfn_from_mfn, #6 get_page_from_mfn, #7 xen_map_to_mfn, #8 p2m_pt_get_entry, #9 dbg_pv_va2mfn, #10 domain_page_map_to_mfn, #11 __copy_mfn_to_guest_offset: take no gfn lock; no.
- similar#4 map_domain_gfn: every early return follows its own put or happens before the lookup (guest_walk.c:533-576); no.
- similar#5, q1#7 dbg_hvm_va2mfn: puts on the INVALID_MFN path and returns with the lock held otherwise, for its caller to release (gdbsx.c:41-51); no.
- q1#1, q2#7 get_gfn_query_unlocked: takes no lock; no.
- q1#6 p2m_get_gfn_type_access, q1#8 p2m_put_gfn, q1#9 get_gfn_type, q1#10 put_gfn: the helpers; no.
- q1#2, q2#10 _gva_to_gfn (shadow none), q1#3, q2#1 _gfn, q1#4, q2#3 gfn_x, q2#2, #4, #5, #6, #8, #9 guest_l*e_get_gfn: conversions; no lock; no.
Extra: scan of every r43 hypervisor function (not arm) that calls get_gfn(), get_gfn_query(), get_gfn_unshare(), get_gfn_type() or get_gfn_type_access(), listing each return, goto, break or continue after the call and before the next put: 9 functions. arch_domain_soft_reset, p2m_add_foreign, xenmem_add_to_physmap_one, nestedhap_walk_L0_p2m, hap_update_paging_modes and hvm_hap_nested_page_fault leave through labels that put; vpci_make_msix_hole puts after its switch and on its error path (msix.c:671, 678); p2m_altp2m_get_or_propagate returns with the gfn locked on purpose and hvm_hap_nested_page_fault releases it. Only the lead leaks. do_mca's inject path (mce.c:1523-1528) is the correct form of the same code.

## X43-0066-02 | verifier XV-033 | runs/X43-0066-02.*.tsv

Commands (run in /srv/lanes/xenwave with its venv python):

    xenidx.py similar r43:tools/libs/light/libxl_device.c:remove_device -k 11
    xenidx.py query --tree r43 'libxl asynchronous operation may complete synchronously and free the nested ao, after which the caller still uses its gc' -k 10
    xenidx.py query --tree r43 'use after free of a nested ao gc when device removal completes before the initiating function returns' -k 10

Pattern: an asynchronous libxl operation started on a nested ao can complete synchronously (its early-error path calls the completion callback, which frees the nested ao), and the code that started it keeps using the nested ao's gc afterwards.
- similar#1, q2#1 remove_device: the lead itself (libxl_device.c:1758, 1771-1772; and backend_watch_callback 1855).
- similar#2 libxl__initiate_device_generic_remove: the callee whose out path completes synchronously (1109-1153); the lead's root cause.
- similar#3, q2#6 libxl__device_destroy, similar#4 libxl__devices_destroy, similar#5 libxl_device_pci_remove, #8 libxl__device_pci_remove_common, #11 do_pci_remove, q2#9 libxl_device_pci_destroy: top-level aos; libxl__ao_complete() defers destroying a top-level ao until the initiating call has returned, so synchronous completion is safe; no nested ao; no.
- similar#6, q2#7 device_backend_callback, #7, q2#5 devices_remove_callback, #9, q2#3 device_hotplug_done, #10, q2#2 device_backend_cleanup, q2#4 device_hotplug_clean: callbacks on the completion side; they don't use a gc after calling aodev->callback; no.
- q1#1, q2#8 libxl__nested_ao_free, q1#9 libxl__nested_ao_create: the nested ao helpers; only xl devd uses them; no.
- q1#2, q2#10 libxl__ao__destroy, q1#3 libxl__ao_inprogress_gc, q1#5 libxl__ao_complete, q1#6 libxl_ao_abort, q1#7 ao__check_destroy, q1#8 libxl__ao_create: the top-level ao machinery, which guards synchronous completion; no.
- q1#4 domain_unpause_ao_done, q1#10 domain_suspend_empty_cb: complete a top-level ao; no.
Extra: grep for libxl__nested_ao_create() and libxl__nested_ao_free() in r43 tools: only xl devd's backend_watch_callback() creates one (1786), and device_complete() (1572) and qemu_xenpv_spawn_outcome() (1583) free it. The add path (add_device(), 1674-1724) can also complete synchronously (libxl__wait_device_connection() on a watch-registration error, or a failed QEMU spawn), but after that add_device() only touches the heap-allocated dguest and returns 0, and backend_watch_callback() returns without using gc (1848-1861); no use after free there.

## X43-0066-04 | verifier XV-033 | runs/X43-0066-04.*.tsv

Commands (run in /srv/lanes/xenwave with its venv python):

    xenidx.py similar r43:tools/libs/light/libxl_device.c:remove_device -k 11
    xenidx.py query --tree r43 'reference count decremented before destroying the backend, and on destroy failure the count is not restored so a retry underflows' -k 10
    xenidx.py query --tree r43 'decrement a shared qemu backend reference counter for qdisk and 9pfs devices when a device is removed in xl devd' -k 10

Pattern: a shared reference count (xl devd's pvqemu_refcnt) is changed before the operation it accounts for succeeds, and the failure path doesn't restore it, so a retry runs on a wrong count.
- similar#1, q2#1 remove_device: the lead itself (libxl_device.c:1738-1742).
- similar#2, q2#6 libxl__initiate_device_generic_remove, #3, q1#5, q2#3 libxl__device_destroy, #4, q1#10, q2#5 libxl__devices_destroy, #5, q2#10 libxl_device_pci_remove, #8 libxl__device_pci_remove_common, #11 do_pci_remove, #6, q1#4 device_backend_callback, #7 devices_remove_callback, #9 device_hotplug_done, #10, q1#1, q2#2 device_backend_cleanup: device removal paths; no shared counter; no.
- q1#2, q2#4 libxl__destroy_qemu_xenpv_backend: the destroy the lead guards; no counter of its own; no.
- q1#3, q2#9 device_destroy_be_watch_cb, q1#7 libxl__wait_for_backend, q1#6 dm_destroy_cb, q1#9 devices_destroy_cb, q2#7 pci_remove_qmp_device_del, q2#8 libxl__device_disk_local_initiate_detach: no shared counter; no.
- q1#8 ao__check_destroy: ao->manip_refcnt is paired by libxl__ao_manip_enter()/leave(); no.
Extra: grep for pvqemu_refcnt in r43 tools: besides the lead, only add_device() (1698, 1706) uses it. Its increment before the spawn result is known -> V-SW02-03 (duplicate X43-0066-04).

## X43-0067-02 | verifier XV-034 | runs/X43-0067-02.*.tsv

Commands (run in /srv/lanes/xenwave with its venv python):

    xenidx.py similar r43:tools/libs/light/libxl_disk.c:disk_eject_xswatch_callback -k 11
    xenidx.py query --tree r43 'sscanf result not checked when parsing a guest-writable xenstore path, leaving the output buffer uninitialized before strcmp' -k 10
    xenidx.py query --tree r43 'parse a backend path read from a frontend xenstore node with sscanf into a fixed-size stack buffer' -k 10

Pattern: sscanf() runs on a string read from xenstore and its return value isn't checked, so a missing node (NULL) or a string that doesn't match leaves the outputs unset or crashes, and the code goes on to use them.
- similar#1 disk_eject_xswatch_callback: the lead itself (libxl_disk.c:55-58).
- similar#2 libxl_evenable_disk_eject: checks its reads with libxl__xs_read_checked(); no sscanf; no.
- similar#3 libxl__evdisable_disk_eject, #5 libxl_evdisable_disk_eject, #11 libxl__ev_xswatch_register: no parsing; no.
- similar#4 xswait_xswatch_callback, #6 dm_resume_xswatch_cb, #8 device_destroy_be_watch_cb: check the read result before using it (libxl_aoutils.c:75, libxl_dom_suspend.c:732-735); no sscanf; no.
- similar#7 backend_watch_callback: atoi() on checked reads; its path parse goes through libxl__parse_backend_path(), which checks sscanf's count; no.
- similar#9 cdrom_insert_ejected: no sscanf; no.
- similar#10 watchfd_callback: checks sscanf's count (libxl_event.c:702); no.
- q1#1 check_store_path (xenstored), q1#3 libxl__xs_read, q1#6 libxl__xs_read_checked: no parse of the value; no.
- q1#2 strmaxcmp, #4 strsubcmp, #5 strncmp (boot cmdline.c), #7 cmdline_strcmp, #8 hypfs_get_path_user, #9 split_string (EFI), #10, q2#5 parse_dom0_nodes: hypervisor string helpers, not xenstore; no.
- q2#1 libxl__parse_backend_path, q2#3 libxl__backendpath_parse_domid: check sscanf's count (libxl_device.c:130, 446); no.
- q2#2 libxl__device_pci_from_xs_be: unchecked sscanf on a possibly NULL dev-%d (libxl_pci.c:2515), already lead X44-0241-08 (dom0-only crash); no new entry.
- q2#4 libxl_string_to_backend, q2#9 libxl__device_backend_path: no sscanf; no.
- q2#6 libxl__disk_from_xenstore, q2#7 libxl__nic_from_xenstore: check each read; no sscanf; no.
- q2#8 parse_pci, q2#10 parse_pci_seg: hypervisor command-line parsing; no.
Extra: grep for every sscanf() in r43 tools/libs/light whose result isn't assigned or tested: libxl_disk.c:55 (the lead), libxl_pci.c:2515 (X44-0241-08) and libxl_pci.c:256 -> V-SW02-04 (code-note).

## X43-0067-03 | verifier XV-034 | runs/X43-0067-03.*.tsv

Commands (run in /srv/lanes/xenwave with its venv python):

    xenidx.py similar r43:tools/libs/light/libxl_disk.c:disk_eject_xswatch_callback -k 11
    xenidx.py query --tree r43 'libxl event allocated with NEW_EVENT before xenstore reads and leaked on early return paths' -k 10
    xenidx.py query --tree r43 'xenstore watch callback returns early without freeing an event it already allocated' -k 10

Pattern: a NOGC libxl event (NEW_EVENT) is allocated before reads that can fail, and the early returns after those reads neither report nor free it.
- similar#1 disk_eject_xswatch_callback: the lead itself (libxl_disk.c:41-53).
- similar#2 libxl_evenable_disk_eject: its NOGC allocations belong to the evgen and are freed by libxl__evdisable_disk_eject() on the error path (128-130, 136-149); no leaked event; no.
- similar#3 libxl__evdisable_disk_eject, #5 libxl_evdisable_disk_eject, #9 cdrom_insert_ejected, #11 libxl__ev_xswatch_register: no event allocated; no.
- similar#4, q2#7 xswait_xswatch_callback, #6 dm_resume_xswatch_cb, #8 device_destroy_be_watch_cb, #10, q2#1 watchfd_callback: their early returns come before any allocation (libxl_aoutils.c:76, libxl_dom_suspend.c:736, libxl_device.c:1428, libxl_event.c:695); no.
- similar#7 backend_watch_callback: the NOGC dguest is kept in the guest list on purpose; its nested-ao leaks are X43-0066-01 and X43-0066-03; no new site.
- q1#1 libxl__event_new, q1#7 libxl_event_free: the helpers; no.
- q1#9 libxl__event_occurred: both branches queue the event (1640-1658); no.
- q1#2, q2#8 osevent_hook_pre_alloc, q1#5 osevent_hook_failed_alloc: the nexus goes on a list; no.
- q1#4 libxl_console_add_xenstore, q1#6 libxl__ctx_evtchn_init, q1#8 libxl_device_events_handler: no event allocated before a failing read; no.
- q2#2 libxl__ev_xswatch_deregister, q2#4 watches_check_fd_deregister, q2#6 libxl__watch_slot_contents, q2#9 libxl__set_watch_slot_contents: watch-slot helpers; no.
- q1#3 handle_event (xenstored), q2#3 destroy_watch, q2#10 do_unwatch (xenstored), q1#10 allocate_event_log (AMD IOMMU): unrelated; no.
Extra: grep for every NEW_EVENT() in r43 tools/libs/light: libxl_create.c:1485, libxl_domain.c:904 and :988, and libxl_event.c:2114 hand the event to libxl__ao_progress_report() or libxl__event_occurred() straight away; only libxl_disk.c:41 (the lead) has returns in between.

## X43-0067-04 | verifier XV-034 | runs/X43-0067-04.*.tsv

Commands (run in /srv/lanes/xenwave with its venv python):

    xenidx.py similar r43:tools/libs/light/libxl_disk.c:libxl_evenable_disk_eject -k 11
    xenidx.py query --tree r43 'event generation struct allocated with malloc and memset without calling libxl__ev_xswatch_init, so error cleanup deregisters watch slot 0' -k 10
    xenidx.py query --tree r43 'xenstore watch structure not initialised before an error path calls deregister on it' -k 10

Pattern: an object holding a libxl event member whose "unregistered" value isn't zero (libxl__ev_xswatch slotnum -1) is zero-allocated without its _init() call, and an error path then tests or deregisters it as if it were registered.
- similar#1 libxl_evenable_disk_eject: the lead itself (libxl_disk.c:90-91, 128-130).
- similar#2 libxl__evdisable_disk_eject: the deregister the lead reaches (141-142); same root cause.
- similar#3 libxl_evdisable_disk_eject: wrapper; no.
- similar#4 disk_eject_xswatch_callback: no event member set up; no.
- similar#5 cdrom_insert_ejected, #8 cdrom_insert_qmp_connected, #9 cdrom_insert_done, #10 cdrom_insert_lock_acquired: the cdrom insert state's members are initialised by libxl_cdrom_insert() before use, and libxl__ev_time is safe when zeroed (func NULL); no.
- similar#6 libxl__device_disk_local_initiate_detach, #11 local_device_detach_cb, #7 libxl_vdev_to_device_disk: no event member; no.
- q1#1 libxl__ev_xswatch_init, #4 libxl__ev_xswatch_isregistered, #10 libxl__ev_evtchn_init (zero is its unregistered value): the helpers; no.
- q1#2, q2#5 libxl__ev_xswatch_register, q1#3, q2#1 libxl__ev_xswatch_deregister, q1#6 libxl__watch_slot_contents, q1#8 libxl__set_watch_slot_contents, q1#7 watchfd_callback, q2#2 watches_check_fd_deregister: the watch machinery; no.
- q1#5 libxl__xswait_init, q1#9 xswait_xswatch_callback: initialised; no.
- q2#8 time_deregister, q2#9 libxl__ao_abortable_deregister, q2#10 domaindeathcheck_callback: other event types, initialised by their owners; no.
- q2#3 destroy_watch, q2#4 do_unwatch, q2#6 do_reset_watches, q2#7 do_watch: xenstored's own watches; unrelated; no.
Extra: grep of every libxl__ev_xswatch_register() site in r43 tools/libs/light against libxl__ev_xswatch_init(): all are initialised except the lead and xl devd's ddomain.watch (libxl_device.c:1899), which nothing reads before the register fills it in and which is never deregistered; no. The same check for libxl__ev_fd (fd -1 means unregistered): every register site has its init. For libxl__ev_child (pid -1 means unused): every libxl__ev_child_fork() target is initialised except ddms->destroyer (libxl_dm.c:3590, never tested with libxl__ev_child_inuse(); no) and the openpty child -> V-SW02-05 (code-note).

## X43-0072-05 | verifier XV-034 | runs/X43-0072-05.*.tsv

Commands (run in /srv/lanes/xenwave with its venv python):

    xenidx.py similar r43:tools/libs/light/libxl_dom_suspend.c:libxl__domain_suspend_dispose -k 11
    xenidx.py query --tree r43 'suspend state dispose function does not release the suspend event channel and lock file acquired by xc_suspend_evtchn_init_exclusive' -k 10
    xenidx.py query --tree r43 'event channel port bound on a shared xenevtchn handle during setup is never unbound in the cleanup function' -k 10

Pattern: a cleanup or dispose function doesn't release resources that the matching init acquired (here the lock file descriptor and the suspend port bound on the shared CTX->xce by xc_suspend_evtchn_init_exclusive()).
- similar#1, q1#10 libxl__domain_suspend_dispose: the lead itself (libxl_dom_suspend.c:118-134).
- similar#6, q1#4 libxl__domain_suspend_init_inner: the acquiring side (44, 55-56); same root cause.
- similar#2, q1#3 domain_suspend_common_guest_suspended, #3 domain_suspend_common_done, #4 libxl__domain_suspend, q1#5 domain_suspend_common_wait_guest_evtchn: the suspend flow that reaches the dispose; same root cause; no new site.
- similar#5 dm_resume_dispose: the resume state holds no suspend channel; no.
- similar#7 domain_suspend_empty_cb, #10 domain_suspend_cb: completion callbacks; no resource; no.
- similar#8 libxl_evdisable_domain_death, #9 libxl__evdisable_domain_death, #11 libxl__domain_destroy: release what they own; no.
- q1#1, q2#3 evtchn_free, q1#2 evtchn_write_unlock, q1#6, q2#1 free_xen_event_channel, q1#9 double_evtchn_unlock, q2#2 alloc_unbound_xen_event_channel, q2#4 evtchn_alloc_unbound, q2#5 evtchn_close, q2#9 check_free_port, q2#10 evtchn_bind_vcpu: hypervisor event-channel code, not libxl state; no.
- q1#7 libxl__ctx_evtchn_init: closes its handle on failure (968); no.
- q1#8, q2#6 and q2#8 xsm_evtchn_close_post/xsm_evtchn_unbound: XSM hooks; no.
- q2#7 libxl__ev_evtchn_cancel: cancels a wait; no resource; no.
Extra: grep for every xc_suspend_evtchn_init_exclusive(), xc_suspend_evtchn_init_sane() and xc_suspend_evtchn_release() in r43 tools: besides the lead, libxl_dom_save.c:465 releases for dsps but not for dsps->dm_dsps (already the lead's path D), xg_suspend.c:183-184 releases on its own error path, and xen-hptool releases on both paths (hptool.c:141-145, 241). xg_suspend.c and tools/misc are outside the wave's scope (tools-selection.tsv).

## X43-0072-06 | verifier XV-034 | runs/X43-0072-06.*.tsv

Commands (run in /srv/lanes/xenwave with its venv python):

    xenidx.py similar r43:tools/libs/light/libxl_dom_suspend.c:libxl__domain_suspend_init_inner -k 11
    xenidx.py query --tree r43 'event channel port read from a guest-writable xenstore node parsed with atoi without validation' -k 10
    xenidx.py query --tree r43 'waiting for a suspend event drains pending events from a shared event channel handle used for other domains' -k 10

Pattern: a value from a guest-writable xenstore node (device/suspend/event-channel) is parsed with atoi() and no validation and used as an event-channel port, and the suspend waits on the shared CTX->xce handle.
- similar#1, q2#6 libxl__domain_suspend_init_inner: the lead itself (libxl_dom_suspend.c:48-63).
- similar#2 libxl__domain_suspend_init, #3, q2#8 libxl__domain_suspend, #4, q2#2 domain_suspend_callback_common, #5, q2#3 domain_suspend_common_guest_suspended, #9, q2#4 libxl__domain_suspend_dispose, #11 libxl__domain_suspend_callback, q2#1 domain_suspend_common_wait_guest_evtchn: the same suspend flow; same root cause; no new site.
- similar#6 domain_suspend_cb, #7 domain_suspend_empty_cb, #8 libxl_domain_suspend_only, #10 libxl_domain_suspend: the callers; no parse; no.
- q1#1 get_xenbus_evtchn (xenstored posix.c): strtoul() on a dom0-local /proc or sysfs file; no guest input; no.
- q1#2 libxl__device_channel_from_xenstore, q1#6 libxl__nic_from_xenstore: read libxl's dom0-owned /libxl path and dom0- or backend-owned nodes; the parsed values (devid and the like) aren't bound as ports; no.
- q1#3 pci_info_xs_read: dom0-owned libxl path; no.
- q1#4 do_read, q1#5 read_node, q1#7 read_node_helper (xenstored): store internals; no.
- q1#8 libxl__xs_read_checked, q1#9 libxl__xs_read: helpers; no.
- q1#10 parse_dom0_nodes: hypervisor command line; no.
- q2#5 vm_event_disable: hypervisor vm_event; unrelated; no.
- q2#7 libxl__ev_evtchn_wait: asynchronous wait on the shared handle, without draining other ports; no.
- q2#9 handle_event (xenstored): its own event channel; no.
- q2#10 domain_suspend_common_pvcontrol_suspending: compares the guest-writable control/shutdown value with strcmp(); nothing parsed into a number; no.
Extra: grep for every atoi() in r43 tools/libs/light and tools/libs/store/xs.c. The values come from dom0-owned nodes (the /libxl path, image/, memory/, PCI backend directories), from xl devd's own backend directory in the driver domain, or are compared with state constants. The only guest-writable value used as an event-channel port is xs_suspend_evtchn_port() (xs.c:1408), the lead. xc_await_suspend() is called only by xc_suspend_evtchn_init_exclusive() and xen-hptool.

## X43-0079-06 | verifier XV-035 | runs/X43-0079-06.*.tsv

Commands (run in /srv/lanes/xenwave with its venv python):

    xenidx.py similar r43:tools/libs/light/libxl_pci.c:pci_add_qmp_query_pci_cb -k 11
    xenidx.py query --tree r43 'QMP query-pci reply slot and function values from the device model used without validation to set the virtual devfn' -k 10
    xenidx.py query --tree r43 'libxl trusts integers in a JSON reply from QEMU to update device configuration stored in xenstore' -k 10

Pattern: values from a device model's QMP reply (here query-pci's slot and function) are stored into libxl's device state without validation, and that state later decides something dom0 trusts (here whether a PCI reset runs).
- similar#1, q1#1 pci_add_qmp_query_pci_cb: the lead itself (libxl_pci.c:1365-1381; XV-025 and XV-035 refuted it for Qubes).
- similar#2 pci_remove_qmp_query_cb: compares QEMU's qdev_id strings with the expected id to see whether the device is gone (2176-2183); stores nothing; no.
- similar#3 pci_add_qmp_device_add_cb, #5 pci_remove_qmp_device_del_cb, #11 pci_remove_qmp_device_del, #4 pci_add_qmp_device_add, #8 do_pci_add: send libxl's own values to QEMU; no.
- similar#6 set_vcpuonline_qmp_query_hotpluggable_cpus: QEMU's CPU driver string goes back to QEMU in device_add; no dom0 state; no.
- similar#7 qmp_parse_query_cpus, #9 set_vcpuonline_qmp_query_cpus_parse: QEMU's CPU index goes into a bitmap through libxl_bitmap_set(), which rejects out-of-range and negative indexes (libxl_utils.c:694-699); no.
- similar#10, q1#4 qemu_pci_add_xenstore: qemu-traditional xenstore path, X43-0079-04; no new site.
- q1#2 get_slot, #3 vpci_read_val, #6 vpci_assign_device, #8 vpci_read, #9 vpci_portio_read, #7 pci_physdev_op: hypervisor vPCI and physdev code; no QMP; no.
- q1#5 pciback_dev_has_slot, #10 sysfs_dev_get_device: dom0 sysfs; no.
- q2#1 libxl__int_parse_json, #2 json_callback_number, #3 libxl__json_object_get_integer, #4 libxl__uint64_parse_json, #5 libxl__uint32_parse_json, #6 libxl__object_from_json, #7 libxl__uint8_parse_json, #8 libxl__uint16_parse_json, #9 libxl__hwcap_parse_json, #10 libxl__set_domain_configuration: JSON helpers and libxl's own stored configuration, not QMP replies; no.
Extra: grep for every value libxl takes from a QMP reply in r43 (libxl_qmp.c, libxl_pci.c, libxl_domain.c, libxl_disk.c, libxl_dm.c). The others feed matching, logging, version checks, or values sent back to QEMU (fdset-id). query-chardev's filename (libxl_dm.c:3266-3281) becomes the guest's serial tty path, which dom0's console client opens. But device_model_spawn_outcome() runs that query only for QEMUs libxl starts in dom0 (3202-3213): a non-stub-domain HVM's QEMU (not a Qubes configuration) and a stub domain's dom0 PV-backend QEMU. A stub domain's own QEMU never gets it; no.

## X43-0082-02 | verifier XV-035 | runs/X43-0082-02.*.tsv

Commands (run in /srv/lanes/xenwave with its venv python):

    xenidx.py similar r43:tools/vchan/vchan-socket-proxy.c:data_loop -k 11
    xenidx.py query --tree r43 'on socket end of file the proxy loops writing the buffer to the vchan and blocks in libxenvchan_wait with no timeout' -k 10
    xenidx.py query --tree r43 'blocking wait for a peer event channel notification inside a drain loop that the peer can stall forever' -k 10

Pattern: the dom0 client proxy blocks in libxenvchan_wait() (xenevtchn_pending() with no timeout) inside a drain loop, so a peer that never consumes or never notifies stalls it for good.
- similar#1, q1#1 data_loop: the lead itself (vchan-socket-proxy.c:353-356); its other wait (328) runs after select() reported the vchan readable; no new site.
- similar#2, q1#9 main: the untimed wait at 515-516 is on the server branch, which runs inside the stub domain, not in dom0; the client branch's exits (539-550) happen only on dom0-local errors or when the stub domain is gone; no.
- similar#3, q1#3 discard_buffers: loops only while data is ready; no wait; no.
- similar#4, q1#6 connect_vchan: waits for the stub domain's vchan with no timeout, already X43-0082-08; it returns NULL only on dom0-local errors or when the stub domain is dead or dying (262-268); no new site.
- similar#5, q1#8 libxenvchan_read, #6 libxenvchan_recv, #10, q1#5 libxenvchan_send, q1#4 libxenvchan_write: wait only in blocking mode by design; the proxy leaving ctrl->blocking unset is X43-0082-04; no new site.
- similar#7 libxenvchan_data_ready, #8 do_recv, #9, q1#2 vchan_wr, q1#7 socket_wr: no wait; no.
- similar#11 console_loop (xenconsole client): select() with no timeout on an interactive terminal, by design; no.
- q1#10, q2#3 libxenvchan_wait: the primitive; no.
- q2#1 libxl__ev_evtchn_wait, #4 libxl_event_wait, #6 domain_suspend_common_wait_guest_evtchn, #10 evtchn_fd_callback: libxl's event loop, asynchronous and with timeouts where needed; no.
- q2#2 default_xen_notification_fn, #5 notify_via_xen_event_channel, #7 evtchn_is_busy, #9 evtchn_is_pending, #8 do_poll: hypervisor event-channel code; do_poll takes a guest timeout; no.

## X43-0082-03 | verifier XV-035 | runs/X43-0082-03.*.tsv

Commands (run in /srv/lanes/xenwave with its venv python):

    xenidx.py similar r43:tools/vchan/vchan-socket-proxy.c:data_loop -k 11
    xenidx.py query --tree r43 'reconnect marker byte detection in data read from the vchan, with buffer contents carried over to the next client connection' -k 10
    xenidx.py query --tree r43 'per-connection buffer sizes are not reset when a new client connects to the proxy' -k 10

Pattern: a proxy that serves one client after another over a persistent channel keeps per-connection buffer state (insiz, outsiz, the reconnect-marker handling meant for server mode) from one client session in the next.
- similar#1, q1#2 data_loop: the lead itself (vchan-socket-proxy.c:377-403).
- similar#2, q1#8 main: the client loop (534-569) calls data_loop() per accepted client without resetting insiz or outsiz; the lead's root cause; no new site.
- similar#3, q1#5, q2#6 discard_buffers: the reset the client path doesn't call (280-292); no.
- similar#4, q1#6 connect_vchan, #9 vchan_wr: no buffer state of their own; no.
- similar#5, q1#10 libxenvchan_read, #6, q1#9 libxenvchan_recv, #7, q1#7 libxenvchan_data_ready, #8, q1#1 do_recv, #10 libxenvchan_send, q2#9 libxenvchan_buffer_space: ring accessors; no session state; no.
- similar#11 console_loop: one session per run; no.
- q1#3 readchn, q2#10 ignore_connection (xenstored domain.c), q1#4 read_state_buffered_data, q2#3 add_buffered_data, q2#4 conn_free_buffered_data, q2#5 new_connection, q2#7 new_buffer (xenstored core.c): buffered data belongs to one connection object and is freed with it; no carry-over; no.
- q2#1 xenoprof_op_get_buffer, #2 xenoprof_reset_buf, #8 xenoprof_buf_space: hypervisor profiling buffers; unrelated; no.

## X43-0082-05 | verifier XV-035 | runs/X43-0082-05.*.tsv

Commands (run in /srv/lanes/xenwave with its venv python):

    xenidx.py similar r43:tools/vchan/vchan-socket-proxy.c:data_loop -k 11
    xenidx.py query --tree r43 'read returns -1 with EAGAIN and the code adds the return value to the buffer size because it checks if (ret) instead of ret > 0' -k 10
    xenidx.py query --tree r43 'negative return value of a read or write call accumulated into a buffer length counter' -k 10

Pattern: a read() (or write()) that may return -1 with EAGAIN is added to a buffer size because the code tests if (ret) instead of if (ret > 0).
- similar#1 data_loop: the lead itself (vchan-socket-proxy.c:345-365); its vchan read exits on ret < 0 before using it (371-374); no second site.
- similar#2 main, #3 discard_buffers, #4 connect_vchan: no read accumulation; no.
- similar#5, q1#2 libxenvchan_read, #6, q1#3 libxenvchan_recv, #7 libxenvchan_data_ready, #8, q1#5 do_recv, #10, q1#8 libxenvchan_send, q2#5 libxenvchan_write, q1#6, q2#1 fast_get_buffer_space, q2#2 libxenvchan_buffer_space, q2#6 raw_get_buffer_space: ring index arithmetic on unsigned sizes, no read() result; no.
- similar#9 vchan_wr: adjusts insiz only when ret > 0 (115-117); no.
- similar#11 console_loop (xenconsole client): handles len == 0 and len == -1 before using len (220-253); no.
- q1#1 readfd (xenstored posix.c): turns EAGAIN into 0, then reads 0 as end of connection (209-222); nothing negative is added; a separate behaviour, not this pattern; no.
- q1#4 libxl__self_pipe_eatall: drains until EAGAIN; no accumulation; no.
- q1#7 qmp_ev_callback_readable: returns on r < 0 and r == 0 before rx_buf_used += r (libxl_qmp.c:1569-1588); no.
- q1#9 readchn (xenstored domain.c), q1#10 do_read (xenstored core.c): ring reads with unsigned lengths; no.
- q2#3 FSE_readNCount (zstd), q2#4 hvmemul_do_io_buffer, q2#8 xenoprof_op_get_buffer, q2#9 do_console_io, q2#10 xen_hypercall_console_write: hypervisor code; no read() result; no.
- q2#7 libxl_read_exactly: loops until the whole length is read and fails on error; no.
Extra: in vchan-socket-proxy.c the only "if (ret)" accumulation is line 364. The stub domain's own copy of the proxy is the same file (already audit/phase2/stubdom-virt.md F3, per XV-035).

## X43-0082-06 | verifier XV-035 | runs/X43-0082-06.*.tsv

Commands (run in /srv/lanes/xenwave with its venv python):

    xenidx.py similar r43:tools/vchan/vchan-socket-proxy.c:socket_wr -k 11
    xenidx.py query --tree r43 'write to a socket fails and the long-running proxy calls exit(1) instead of closing only that connection, with SIGPIPE left at its default' -k 10
    xenidx.py query --tree r43 'busy loop retrying a non-blocking socket write on EAGAIN without waiting for the descriptor to become writable' -k 10

Pattern: a long-running dom0 proxy treats a per-connection error as fatal for the whole process (exit(1) on a failed vchan or socket operation, SIGPIPE left at its default), and spins on EAGAIN.
- similar#1, q1#1, q2#2 socket_wr, similar#2 vchan_wr: the lead itself (vchan-socket-proxy.c:108-111, 121-133).
- q1#9 data_loop: the lead's other exits (325 select, 347 socket read, 374 vchan read); same root cause.
- similar#3, q1#4, q2#1 writefd, similar#6, q1#3, q2#4 socket_can_write, q1#6 destroy_fds (xenstored posix.c): xenstored ignores SIGPIPE (posix.c:343-344) and closes only the failing connection; no.
- similar#4, q2#6 libxenvchan_write, #7 wr_ring, #8 do_send, #10, q2#9 libxenvchan_send: return errors to the caller; no exit; no.
- similar#5, q2#7 write_sync: xenconsole client, one session per process; no.
- similar#9, q2#5 datacopier_writable, q2#10 qmp_ev_callback_writable: report errors through callbacks (libxl_aoutils.c:336-345, libxl_qmp.c:1448-1514); no.
- similar#11 write_messages (xenstored core.c): per-connection handling; no.
- q1#2, q2#3 libxl__self_pipe_wakeup: self-pipe write; no.
- q1#5 connect_socket, q1#8, q2#8 set_nonblocking, q1#7 main: setup paths of the proxy; their exits are before any client or are covered by X43-0082-07; no new site.
- q1#10 ignore_connection (xenstored): closes one connection; no.
Extra: grep for exit() in the proxy and in xenconsoled's io.c, and for SIGPIPE in xenstored, xenconsoled, the proxy and libxl. xenconsoled exits only on allocation failure (io.c:329, 867). Proxy exits: 86 (usage), 111, 128, 325, 347, 374 (the lead), 480 (startup), and 289 in discard_buffers() -> V-SW02-06 (duplicate X43-0082-06).

## X43-0082-07 | verifier XV-035 | runs/X43-0082-07.*.tsv

Commands (run in /srv/lanes/xenwave with its venv python):

    xenidx.py similar r43:tools/vchan/vchan-socket-proxy.c:main -k 11
    xenidx.py query --tree r43 'failed write of a one-byte reconnect marker breaks out of the accept loop so the proxy daemon exits' -k 10
    xenidx.py query --tree r43 'per-connection error inside a server accept loop terminates the whole service instead of closing that connection' -k 10

Pattern: a per-connection failure inside a daemon's accept loop (here the one-byte reconnect-marker write) breaks out of the loop and ends the whole service, instead of closing only that connection.
- similar#1, q1#3 main: the lead itself (vchan-socket-proxy.c:552-559). Its other client-branch exits: accept() failure (539-543) and connect_vchan() returning NULL (546-550), which happen only on dom0-local errors or when the stub domain is gone (connect_vchan 262-268); data_loop() never returns non-zero (398, 406); the server branch (513-533) runs inside the stub domain; no new site.
- similar#2, q1#10 connect_vchan: keeps waiting while the stub domain lives (X43-0082-08); no.
- similar#3, q1#4, q2#5 data_loop, #10 vchan_wr, #11 discard_buffers: exit(1) on per-connection errors, X43-0082-06 and V-SW02-06; no new site here.
- similar#4 usage, #5 connect_socket, #9 listen_socket: startup and stub-domain-side helpers; no.
- similar#6 libxenvchan_client_init, #7 libxenvchan_server_init, #8 init_xs_srv, q2#10 libxenvchan_close: library setup and teardown; return errors; no.
- q1#1, q2#1 accept_connection (xenstored): returns on a failed accept() and keeps serving (posix.c:257-272); no.
- q1#2, q2#2 ignore_connection, q1#5 handle_output, q1#6, q2#4 destroy_conn, q1#7 send_ack, q1#8 writefd, q2#6 new_connection, q2#7 send_error (xenstored): per-connection handling; no.
- q1#9, q2#3 qmp_ev_connect, q2#8 qmp_ev_lock_aquired: libxl QMP client; reports errors to the caller; no.
- q2#9 ioreq_server_destroy: hypervisor; unrelated; no.

## X44-0295-02 | verifier XV-038 | runs/X44-0295-02.*.tsv

Commands (run in /srv/lanes/xenwave with its venv python):

    xenidx.py similar r44:xen/common/sched/null.c:null_schedule -k 11
    xenidx.py query --tree r44 'trylock the schedule lock of the processor a unit was on without checking after locking that the unit still belongs to that processor' -k 10
    xenidx.py query --tree r44 'assign a unit from the scheduler wait queue to a free pcpu using a schedule lock taken with trylock on a possibly stale resource' -k 10

Pattern: a CPU number read from a unit (sched_unit_master(unit)) without holding that unit's lock is passed to pcpu_schedule_trylock(), which only rechecks that the CPU's lock pointer didn't change, not that the unit still belongs to that CPU.
- similar#1, q2#2 null_schedule: the lead itself (null.c:902-913).
- similar#2, q2#5 null_unit_wake, #4 null_unit_sleep, #6 unit_deassign, #7 null_unit_migrate, #10 null_unit_remove, #9 null_switch_sched: run with the unit's schedule lock held (taken by the core through unit_schedule_lock(), or by themselves at 535), so the CPU they read can't move; no trylock; no.
- similar#3, q2#8 null_unit_insert: reuses cpu after re-locking, which is X44-0295-03; no new site here.
- similar#5 sched_idle_schedule, #8 do_schedule, #11 csched_schedule: run on the local CPU under its own lock; no.
- q1#1, q2#1 sched_lock (the lock macros in private.h): unit_schedule_lock() re-evaluates i->res->master_cpu after locking and retries if the lock differs (private.h:226-251); pcpu_schedule_trylock() (285-295) is safe for fixed CPUs; no.
- q1#2 pcpu_schedule_lock, q1#3 _rspin_trylock, #4 _nrspin_trylock, #6 _spin_trylock, #7 pcidevs_trylock_unsafe, #8 pcidevs_trylock: lock primitives; no.
- q1#5, q2#9 rt_res_pick_locked, q2#7 csched_res_pick, q2#10 pick_res: pick a resource with the unit's lock held; no.
- q1#9, q2#4 csched_switch_sched, q2#3 cpupool_assign_cpu_locked: CPU add or switch, on a fixed CPU; no.
- q1#10 vcpu_sleep_nosync_locked: asserts the lock is held; no.
- q2#6 sched_wait_rendezvous_in: locks its own CPU (2585); no.
Extra: grep for every pcpu_schedule_trylock() and pcpu_schedule_lock*() call in r44 xen/common/sched. Only two trylocks exist: null.c:902 (the lead) and credit.c:1801, which uses a fixed peer CPU and takes only units on that CPU's runqueue under its lock. Every pcpu_schedule_lock*() call locks a fixed CPU: smp_processor_id() (core.c:529, 2622, 2689; rt.c:913), a pCPU argument during CPU add or remove (core.c:3159, 3340), or a dump iterator (core.c:3466, credit.c:1350, 2084, null.c:964). None is a CPU taken from a unit.

## X44-0295-03 | verifier XV-038 | runs/X44-0295-03.*.tsv

Commands (run in /srv/lanes/xenwave with its venv python):

    xenidx.py similar r44:xen/common/sched/null.c:null_unit_insert -k 11
    xenidx.py query --tree r44 'scheduler insert caches the chosen cpu and its per-cpu private data before dropping the lock and uses them after taking the unit lock again' -k 10
    xenidx.py query --tree r44 'unit resource can change between spin_unlock and unit_schedule_lock so the cpu derived earlier is stale' -k 10

Pattern: a scheduler function caches a CPU number and that CPU's private data (derived from unit->res) before dropping a lock, and uses them after taking the unit's lock again, although unit->res may have changed in between.
- similar#1, q1#3 null_unit_insert: the lead itself (null.c:477-519).
- similar#3, q1#2 csched_unit_insert (credit), #4, q1#1 csched2_unit_insert (credit2), #8, q1#7 rt_unit_insert (rt): drop and retake the lock like the lead, but after re-locking they work from the unit's current state (runq_insert(), runq_assign(), the rt queues); rt's cached cpu (smp_processor_id()) is used only for the first lock and unlock pair (rt.c:908-915); no.
- similar#2 null_unit_wake, #6 null_unit_sleep: cache cpu while the core holds the unit's lock for the whole call; dropping prv->waitq_lock doesn't release it (629-631, 665); no.
- similar#7 unit_assign: sets res under the locks its callers hold; no.
- similar#9 null_schedule: X44-0295-02; no new site.
- similar#10 null_unit_remove: reads cpu after taking the unit's lock (535, 556-557); no.
- similar#11 null_unit_check, #5, q1#4 sched_insert_unit, q1#8 sched_alloc_unit: no lock drop; no.
- q1#5, q2#2 csched_switch_sched, q1#10 csched2_switch_sched, q2#9 null_switch_sched, q1#9 schedule_cpu_add: CPU switching on a fixed CPU; no.
- q1#6, q2#1 sched_lock: the lock macros; unit_schedule_lock() re-reads the unit's CPU (private.h:226-251); no.
- q2#3 sched_idle_unit, #4 sched_switch_units, #5 sched_unit_move_locked, #8 unit_context_saved, #10 sched_context_switched: core switching with the locks held; no.
- q2#6 csched2_context_saved: takes the unit's lock and reads the CPU under it (2314-2319); no.
- q2#7 csched_unit_sleep: runs with the unit's lock held by the core; no.

## X44-0301-02 | verifier XV-039 | runs/X44-0301-02.*.tsv

Commands (run in /srv/lanes/xenwave with its venv python):

    xenidx.py similar r44:xen/drivers/char/ehci-dbgp.c:ehci_dbgp_setup -k 11
    xenidx.py query --tree r44 'debug port number read from the EHCI HCSPARAMS register used to index port_status[port - 1] without checking for zero' -k 10
    xenidx.py query --tree r44 'hardware register field used as an index into a memory-mapped register array without a bounds check against the number of ports' -k 10

Pattern: a field read from device registers (the EHCI debug port number from HCSPARAMS) is used as an index into memory-mapped registers (port_status[port - 1]) without checking it against 0 or the port count.
- similar#1, q1#3 ehci_dbgp_setup: the lead itself (ehci-dbgp.c:1098-1108).
- similar#3 ehci_dbgp_external_startup, #8, q1#5 ehci_reset_port: the port_status[port - 1] uses the lead names (806-829, 889-929); same root cause.
- similar#2, q1#7 ehci_dbgp_init, #9, q1#10 ehci_dbgp_init_preirq: the 12-bit debug-register offset from the PCI capability is added to a single mapped page (1325, 1343-1351); already noted in XF44-0301 FINDINGS.md:178; no new entry.
- similar#4, q1#4 default_set_debug_port, #6, q1#1 nvidia_set_debug_port, #7, q1#8 detect_set_debug_port, #5 ehci_dbgp_startup, q1#2 ehci_wait_for_port, #11 find_dbgp: no register-derived index; no.
- similar#10, q1#6 dbc_reset_debug_port and q1#9 dbc_do_reset_debug_port (xhci-dbc.c): the hardware-supplied capability offsets, port_offset and port_count aren't checked against the controller's port count or the mapping (781-846); XF44-0306 already records them under lead X44-0306-02 as the same bug as its capability walk (FINDINGS.md:80); a port_offset of 0 makes the loop run no times; no new entry.
- q2#1 vpci_get_register, #9 vpci_read, q2#2 apic_mem_read, q2#3 g2m_portio_read, #8 g2m_portio_find_and_lock, q2#4 hvm_get_reg, q2#5, #6 get_reserved_device_memory, q2#7 mcfg_ioremap, q2#10 hvmemul_get_seg_reg: hypervisor register emulation and MMCONFIG mapping, not device-supplied indexes into a fixed mapping; no.

## X44-0301-03 | verifier XV-039 | runs/X44-0301-03.*.tsv

Commands (run in /srv/lanes/xenwave with its venv python):

    xenidx.py similar r44:xen/drivers/char/ehci-dbgp.c:ehci_dbgp_external_startup -k 11
    xenidx.py query --tree r44 'USB control transfer returns fewer bytes than the descriptor size but the code accepts any positive length and reads uninitialised fields' -k 10
    xenidx.py query --tree r44 'descriptor read into an uninitialised stack structure where a short reply is accepted' -k 10

Pattern: a USB transfer that returns fewer bytes than the structure it fills is accepted as success (ret > 0), and the code then reads fields the device never wrote (stack bytes of dbgp_desc).
- similar#1 ehci_dbgp_external_startup: the lead itself (ehci-dbgp.c:935-952); its other control messages (957 SET_ADDRESS, 971 SET_FEATURE) receive no data; no second site.
- similar#2 ehci_dbgp_setup, #3 ehci_dbgp_startup, #4 ehci_dbgp_init, #5 ehci_reset_port, #6 dbgp_op, #7 detect_set_debug_port, #8 default_set_debug_port, #9 ehci_dbgp_resume, #10 nvidia_set_debug_port, #11 __find_dbgp: no data received into a structure; no.
- q1#1 dbgp_control_msg: copies min(size, ret) bytes (674-678); the acceptance of short replies is in its caller, the lead; no new site.
- q1#2 dbgp_bulk_read: issues the read; the console path that uses it (1290) copies exactly the returned byte count; no.
- q1#3 xhci_trb_norm_len, #4 xhci_trb_tfre_len, #8 xhci_trb_norm_set_len, #5 dbc_rx_trb (xhci-dbc.c): the received length comes from a hardware residual guarded only by an ASSERT (643-648), already lead X44-0306-04; no new entry.
- q1#6 do_control_check (xenstored), q1#7, q2#5 vpci_read (vpci.h), q2#2 vpci_read, q2#3 guest_cmd_read, q2#6 vpci_portio_read, q1#9 efi_memory_descriptor_len, q1#10 compat_update_descriptor, q2#1 pv_emul_read_descriptor, q2#4 _hvm_read_entry, q2#7 readchn, q2#8 qmp_ev_callback_readable, q2#9 get_reserved_device_memory, q2#10 libxl__recvmsg_fds: not short device transfers into a fixed structure, or they check the length before use (_hvm_read_entry checks d->length; readchn and the QMP reader copy the bytes they got); no.

## X44-0301-04 | verifier XV-039 | runs/X44-0301-04.*.tsv

Commands (run in /srv/lanes/xenwave with its venv python):

    xenidx.py similar r44:xen/drivers/char/ehci-dbgp.c:dbgp_wait_until_done -k 11
    xenidx.py query --tree r44 'helper returns 0 without writing its output parameter in the idle state, and the caller tests the uninitialised value' -k 10
    xenidx.py query --tree r44 'retry loop on NAK reads an uninitialised pid output parameter from a completion check' -k 10

Pattern: a helper returns success without writing its output parameter in one state (dbgp_check_for_completion() returns 0 in the idle state without setting *ppid), and the caller tests the unset value.
- similar#1, q2#5 dbgp_wait_until_done: the lead itself (ehci-dbgp.c:555-586).
- similar#2, q2#1 dbgp_wait_until_complete, #3, q2#2 dbgp_check_for_completion: the helpers the lead calls (448-529); same root cause.
- similar#4 ehci_wait_for_port, #5 _ehci_dbgp_poll, #6 ehci_dbgp_flush, #7 ehci_dbgp_check_release, #8 ehci_dbgp_tx_ready, #9 ehci_dbgp_suspend, #10 dbgp_breathe, #11 dbgp_op: no output parameter read after a call that may skip writing it; no.
- q1#1 default_idle, #2 default_dead_idle, #3 mwait_idle_init, #4 arch_init_idle_domain, #5 sched_guest_idle, #6 core_parking_helper, #7 mwait_idle_with_hints, #8 spec_ctrl_enter_idle, #10 is_idle_unit: CPU idle code the word "idle" matched; unrelated; no.
- q1#9 libxl__save_helper_inuse, q2#3 libxl__ao_complete, q2#9 libxl__self_pipe_wakeup, q2#10 libxl__self_pipe_eatall: no output parameter; no.
- q2#4 read_seqcount_retry, #7 _read_seqcount_retry, q2#6 erst_timedout, q2#8 ns16550_delayed_resume: no output parameter; no.
Extra: grep for every dbgp_check_for_completion() and dbgp_wait_until_complete() call in r44 ehci-dbgp.c: all others pass NULL for ppid (1182, 1184, 1192, 1225, 1266, 1588), so only the lead reads the output.

## X44-0096-02 | verifier XV-PILOT-C | runs/X44-0096-02.*.tsv

Commands (run in /srv/lanes/xenwave with its venv python):

    xenidx.py similar r44:xen/common/grant_table.c:map_grant_ref -k 11
    xenidx.py query --tree r44 'error cleanup path ignores failure of removing the host mapping and then drops the page type and page references' -k 10
    xenidx.py query --tree r44 'return value of replace_grant_host_mapping not checked before put_page_type and put_page' -k 10

Pattern: the same as X43-0033-04 in r44: map_grant_ref()'s undo_out ignores a failed replace_grant_host_mapping() and then drops the page and type references.
The 31 hits name the same functions as the X43-0033-04 runs. For each one I compared the r44 body with r43: 24 are byte-identical, so the X43-0033-04 judgments carry over. The seven that differ:
- similar#2 unmap_common: only the rc type changed (int16_t); it still checks replace_grant_host_mapping() < 0 (r44 1526); no.
- similar#8 acquire_grant_for_copy: only the rc type changed; no host mapping removal; no.
- q1#3 guest_remove_page: put_page() now comes before put_gfn() (r44 lacks XSA-535 patch 1, already recorded in tracker proofs/QubesOS__qubes-vmm-xen__rdevel-4.22.0-xsa-gap and XV-014), but the allocation reference is still dropped only when guest_physmap_remove_page() succeeded; not this pattern; no.
- q2#3 replace_grant_p2m_mapping: tests p2m_is_grant() instead of the exact grant type, and still checks guest_physmap_remove_page(); no.
- q1#1 cleanup_page_mappings, q1#2 relinquish_p2m_mapping, q1#5 vcpu_destroy_pagetables and the rest: identical to r43; see X43-0033-04.
- similar#1, q2#8 map_grant_ref: the lead itself (r44 1338-1349).
Extra: the replace_grant_host_mapping() caller grep of X43-0033-04 covers r44 too: only undo_out (1341, the lead) and unmap_common (1526, checked).

## X44-0096-03 | verifier XV-PILOT-C | runs/X44-0096-03.*.tsv

Commands (run in /srv/lanes/xenwave with its venv python):

    xenidx.py similar r44:xen/common/grant_table.c:map_grant_ref -k 11
    xenidx.py query --tree r44 'pointer into a grant status frame cached before dropping the grant table lock and used again after retaking it without full revalidation' -k 10
    xenidx.py query --tree r44 'grant table version can change between unlock and relock so a cached shared or status entry pointer refers to a freed frame' -k 10

Pattern: the same as X43-0033-02 in r44: a status pointer computed before map_grant_ref() drops the grant lock is reused after a version-only revalidation (XSA-517).
The 31 hits name the same functions as the X43-0033-02 runs. 25 r44 bodies are byte-identical to r43, so those judgments carry over. The six that differ:
- similar#2 unmap_common, similar#8 acquire_grant_for_copy: only the rc type changed. The copy path still raises nr_v2_ops before its lock drop (r44 2711), and gnttab_set_version() still refuses to leave v2 while it is non-zero (r44 nr_v2_ops check in the case 2 branch); no.
- q1#9, q2#3 gnttab_unpopulate_status_frames: calls guest_physmap_remove_page() instead of gnttab_set_frame_gfn() and runs under the write lock; no.
- q1#10 gnttab_map_frame_begin: no longer records the frame gfn; runs under one write-lock hold; no.
- q2#2 gnttab_set_version: takes the write lock before the version test; the version-change side; no.
- similar#1 map_grant_ref: the lead itself (r44 1353-1373).

# XV-PILOT-C: similar code for the leads of XF44-0096 and XF44-0140

No lead was refuted, so each one had a `xenidx.py similar` run and two `query` runs, 26 runs in all, `-k 12` on r44 with 4 threads. X44-0096-01, -02 and -03 are all in `map_grant_ref()`, so they share its similar run. The raw output is in `xenidx-runs.txt` in this lane dir. I read the top hits of each run, and in some cases grepped every caller of the relevant function. One new location came out of it, listed first, followed by the hits I checked and set aside.

## LEAD V-PILOT-01 | xen/arch/x86/hvm/emulate.c:506 | hvmemul_acquire_page() sends -EPERM from check_get_page_from_gfn() to ASSERT_UNREACHABLE(), reachable through the unchecked second page in hvmemul_do_io_addr()

VERDICT V-PILOT-01: duplicate tracker work/XK-e2e2/kits/03-gnttab-eperm (named below the patch's `---`; reach path added here)

The switch at `emulate.c:496-510` has the same gap as `get_paged_frame()` (X44-0096-04). It has no `-EPERM` case, so a `p2m_mmio_direct` frame lands on `ASSERT_UNREACHABLE()` (506) and falls through to `X86EMUL_UNHANDLEABLE`.

How a guest reaches it: `hvmemul_rep_ins()`, `hvmemul_rep_outs()` and `hvmemul_rep_movs()` check the p2m type of the first buffer page only (`emulate.c:1855-1857`, `1938`, `2019`). When one repetition spans two pages, `hvmemul_do_io_addr()` acquires the adjacent page (`ram_gmfn ± 1`, line 563) with no type check. If that page is `p2m_mmio_direct`, the guest has a path to the assertion. Examples are the VMX APIC access page at gfn 0xfee00, with guest RAM right below or above it, or a passthrough BAR next to RAM in a driver domain.

- Effect: an assertion failure in a debug build only. The Qubes release build returns `X86EMUL_UNHANDLEABLE`, so the guest's own instruction fails. References stay balanced: `check_get_page_from_gfn()` drops its page before returning `-EPERM`, and `out:` releases the first page.
- Same code upstream: `staging` `4d908c5ec8` and `dev-qubes` have the same switch, and r43 is the same.
- Earlier record: the held RFC kit for X44-0096-04 says "hvmemul_acquire_page() ... has the same switch without a -EPERM case. I didn't try to reach it", and `work/XK-review-carbon/SUMMARY.md:29` repeats that note.

## Hits checked and set aside

X44-0096-01, -02 and -03 (`map_grant_ref()`):

- `unmap_common()` (1410-1604) checks the result of `replace_grant_host_mapping()` (1526-1529). `unmap_common_complete()` and `release_grant_for_copy()` recompute `status` from the ref (`&shared_entry_v1(rgt, ref).flags`, from XSA-501), so they don't carry a stale header pointer.
- `acquire_grant_for_copy()` (2599-2909) drops the lock for transitive grants only after raising `rgt->nr_v2_ops` (2711). `gnttab_set_version()` refuses a v2 to v1 switch while that count is nonzero (3276-3283), so the saved `status` stays valid.
- `gnttab_prepare_for_transfer()` and `gnttab_transfer()` compare against the version they captured (XSA-501).
- The other hits keep no pointer into the shared or status frames across a lock drop: `gnttab_release_mappings()`, `do_grant_table_op()`, the map/unmap wrappers, the XSM hooks, `grant_table_init()`, `gnttab_setup_table()`, `nr_grant_entries()`, the `_set_status*()` helpers, `shared_entry_header()`, and the status-frame helpers.
- No undo in the query hits for -02 drops references after a failed undo of a mapping created in the same call. Those hits are `relinquish_p2m_mapping()`, `cleanup_page_mappings()`, `vcpu_destroy_pagetables()`, `hvm_unmap_guest_frame()`, `put_old_guest_table()`, the viridian and event_fifo unmap helpers, `amd_iommu_unmap_page()`, `demote_l2_table()` and the unmap primitives. Line 1526 is the only other `replace_grant_host_mapping()` call in `grant_table.c`, and it checks the result.
- The query hits for -03 are page-allocator and lock helpers and the status-frame functions. None of them holds a pointer across a grant version change. Upstream XSA-540 now keeps status frames for the lifetime of the domain.

X44-0096-04 (`get_paged_frame()`):

- I grepped every `check_get_page_from_gfn()` caller. `altp2m.c:69`, `hvm.c:2714`, `memory.c:2133` (`prepare_ring_for_helper()`) and `domain.c:1875` (`map_guest_area()`) treat any nonzero result as failure. `argo.c:1424` isn't built (`CONFIG_ARGO` off). Only `hvmemul_acquire_page()` has the same switch (V-PILOT-01).
- The other hits, `p2m_get_page_from_gfn()`, `get_page_from_gfn()`, `get_page_from_mfn*()`, `map_domain_gfn()`, `hap_p2m_ga_to_gfn()`, the MMIO helpers (`mmio_ro_do_page_fault()`, `subpage_mmio_*()`, `modify_identity_mmio()`, `unmap_mmio_regions()`, `hwdom_fixup_p2m()`) and `mc_memerr_dhandler()`, don't treat an error code as unreachable.

X44-0140-01 (`ioreq_server_alloc_pages()`):

- `arch_ioreq_server_map_pages()` rolls back only a page that was mapped in the same call. The rollback's one bad case is the race in X44-0140-02.
- `acquire_ioreq_server()` (`memory.c:1314-1347`) is the caller of `ioreq_server_get_frame()` and shares the lead's root cause.
- `hvm_add_ioreq_gfn()` and `hvm_remove_ioreq_gfn()` are covered by the #11325 and EXP-U19 records.
- I checked whether `ioreq_server_alloc_pages()` can also free an ioreq page allocated by an earlier call. It can't: a bufioreq allocation that fails after the ioreq allocation in the same call frees only the page from that call, and a page mapped from a guest frame (the lead) is the only earlier state that gets freed.
- The generic hits (`free_xen_pagetable()`, `guest_remove_page()`, `mark_page_free()`, `free_xenheap_pages()`, `hap_free_p2m_page()`, the vmap frees, the libxl and xenstored cleanup helpers, `sched_res_free()`) release only what they own.

X44-0140-02 (`ioreq_server_get_info()`):

- The similar-code hits are the ioreq server lifecycle functions. Their only unlocked use of `s->ioreq.va` is already covered by X44-0140-01, -02 and -03.
- The query hits are `unmap_domain_page*()`, `arch_domain_soft_reset()`, `relinquish_p2m_mapping()`, `cleanup_page_mappings()`, `steal_page()`, `destroy_perdomain_mapping()`, the viridian and vmce unmap helpers, and the lock helpers. None of them tears down a published shared mapping on an error path while the domain runs.

X44-0140-03 (`ioreq_send()`):

- `ioreq_send_buffered()` checks its page pointer (`if ( !pg )`), and `ioreq_broadcast()` skips disabled servers.
- The unchecked second read in `vcpu_ioreq_handle_completion()` is part of the effects listed in VERIFY.md under X44-0140-01 and -02.
- The map-helper hits (`_hvm_map_guest_frame()`, `hvmemul_map_linear_addr()`, `map_guest_area()`, the viridian map and unmap helpers, `assign_stub_page()`, `alloc_mapped_pagetable()`, `subpage_mmio_map_page()`) check their mapping before use.

X44-0140-04 (`ioreq_server_init()`):

- I grepped every `get_knownalive_domain()` user: `grant_table.c:2432`, `domain.c:2494`, `page_alloc.c:2649`, `wait.c:271` and `mm.c:507`, plus `mem_sharing.c:773`, which isn't built. Each hands the reference to a later put (the tasklet, `finish_wait()`, or the last freed page) with no early return in between.
- The xenstored hits (`init_domain()`, `domain_init()`, `domain_early_init()`) hold no reference count.
- The cleanup-label hits (libxl callbacks, `cleanup_msix()`, `cleanup_control_block()`, `vcpu_teardown()`, the decompress error helpers) don't skip a put.

X44-0140-05 (`get_ioreq_server()`):

- `acquire_ioreq_server()` passes the device model's id to the same `get_ioreq_server()`, which is the same gap.
- `ioreq_server_select()` indexes with a type that `arch_ioreq_server_get_type_addr()` computes inside Xen.
- `set_ioreq_server()`, `ioreq_server_create()` and `get_ioreq()` use ids or vCPU numbers from Xen itself, and `p2m_get_ioreq_server()` doesn't index.
- DMOP dispatch masks `op.op` (`dm.c:382`).
- `get_virq_type()` is a switch with no array index, and `hvmop_get_mem_type()` maps Xen's own p2m type.
- The other hits (the nospec helpers, `hypercall_xlat_continuation()`, `ioapic_id_to_index()`, `vm_index()`, the guest-side hypercall wrappers, `get_level_index()`, the xmalloc array helpers) bring no new device-model-controlled index.

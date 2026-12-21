# Bug-Class Checklist — X43-0001 (`xen/arch/x86/domain.c:1-1078`, tree `r43`)

## `scope.tsv` Reachability Check

`scope.tsv` marks `xen/arch/x86/domain.c` as class `G` with reachability note: "hypercall entry and dispatch, vcpu_op, sched_op, physdev_op, xen_version, multicall, the domctl subset a stub domain may use on its target (XSM_DM_PRIV), and the guest-memory copy helpers". That note describes the whole file (mainly lines 1079-2637) and omits several concrete entry paths into lines 1-1078 while over-broadly implying direct hypercall/domctl dispatch in this half:

- `init_hypercall_page` (`domain.c:187-199`): reached directly by HVM/PVH/PV64 guests via `WRMSR` to the Xen hypercall MSR (`guest_wrmsr_xen`, `arch/x86/traps.c:1047`), not listed in `scope.tsv`.
- `update_guest_memory_policy` (`domain.c:259-282`): reached on guest vCPU context switches and `VCPUOP_register_*` via `update_secondary_system_time` (`arch/x86/time.c:1691`) and `update_runstate_area` (`common/domain.c:1763`).
- `arch_vcpu_regs_init` (`domain.c:545-553`): reached by HVM/PVH guests via LAPIC INIT/SIPI (`vlapic_init_sipi_one` -> `hvm_vcpu_reset_state`, `hvm/hvm.c:4016`).
- `arch_domain_shutdown` (`domain.c:954-958`): reached by any guest via `SCHEDOP_shutdown`, triple fault, or `domain_crash` (`common/domain.c:1118`).
- `arch_domain_pause` (`domain.c:960-964`) and `arch_domain_unpause` (`domain.c:966-970`): reached by stub domains via `XEN_DMOP_*` ioreq server ops (`common/ioreq.c:660,719,1007`, `XSM_DM_PRIV`) and `HVMOP_set_param(HVM_PARAM_ACPI_S_STATE)` (`hvm/hvm.c:4081,4315`).
- `arch_domain_soft_reset` (`domain.c:972-1072`): reached by HVM qubes (including `sys-net`/`sys-usb`) via `SCHEDOP_shutdown(SHUTDOWN_soft_reset)` because Qubes dom0 `libvirt_driver_libxl.so` unconditionally calls `libxl_domain_soft_reset()` -> `XEN_DOMCTL_soft_reset`.
- Fourteen functions in lines 1-1078 (`default_dead_idle`, `play_dead`, `startup_cpu_idle_loop`, `dump_pageframe_info`, `cpu_policy_updated`, `domain_cpu_policy_changed`, `_domain_struct_bits`, `alloc_domain_struct`, `alloc_vcpu_struct`, `arch_vcpu_create`, `arch_sanitise_domain_config`, `emulation_flags_ok`, `arch_domain_create`, `arch_domain_teardown`, `arch_domain_creation_finished`) are boot/dom0-only (`XSM_PRIV`) or not built (`_domain_struct_bits`).

## Bug-Class Pass

### a. Sizes, counts, and indices from a guest
- Checked `dump_pageframe_info` (`domain.c:213-229`): `total[]` is sized `MASK_EXTR(PGT_type_mask, PGT_type_mask) + 1`, matching `MASK_EXTR(page->u.inuse.type_info, PGT_type_mask)`.
- Checked `arch_sanitise_domain_config` (`domain.c:649-738`): `max_vcpus` bounded by `HVM_MAX_VCPUS`/`MAX_VIRT_CPUS`, `vmtrace_size` checked for `[PAGE_SIZE, MB(64)]` power-of-two, `misc_flags` and `altp2m_opts` bit-masked (dom0-only).
- Checked `arch_domain_soft_reset` (`domain.c:988-996`): `for ( i = 0; i < d->nr_pirqs; i++ )` bounded by dom0-initialized `d->nr_pirqs`, rechecked in `unmap_domain_pirq_emuirq` (`arch/x86/irq.c:2856`).
- Leads: none.

### b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all array accesses in lines 1-1078: `idt_tables[cpu][X86_EXC_NMI]` (`domain.c:116`, host pCPU id), `total[index]` (`domain.c:221`, hypervisor page type), `p->basic.raw[6]` (`domain.c:371`, constant index). No guest-controlled array indexing occurs in this chunk.
- Leads: none.

### c. Guest memory double fetch and guest copy helpers
- Checked `init_hypercall_page` (`domain.c:187-199`): writes fixed `0xcc` fill and hypercall stubs to a caller-mapped writable page (`traps.c:1027-1048`); reads no guest memory.
- Checked `arch_domain_soft_reset` (`domain.c:1062`): `set_xen_guest_handle(v->arch.time_info_guest, NULL)` only clears the handle without dereferencing guest memory.
- No `copy_from_guest`, `copy_to_guest`, `__copy_*`, or `guest_handle_okay` calls appear in lines 1-1078.
- Leads: none.

### d. Locking, lock order, RCU, teardown races, and use-after-free
- Checked `dump_pageframe_info` (`domain.c:215,234,240,256`): pairs `nrspin_lock`/`nrspin_unlock` on `d->page_alloc_lock`.
- Checked `arch_domain_shutdown` (`domain.c:954-958`): called under `d->shutdown_lock` (`common/domain.c:1089-1122`); `viridian_time_domain_freeze` takes only leaf timer locks and atomic bit operations.
- Checked `arch_domain_pause` / `arch_domain_unpause` (`domain.c:960-970`): all Qubes-reachable callers (`common/ioreq.c:660,719,1007`, `hvm/hvm.c:4081`) use synchronous `domain_pause()`, and `arch_domain_unpause()` runs before `atomic_dec_and_test(&d->pause_count)` (`common/domain.c:1360-1364`). `hvm_shadow_handle_cd`'s `domain_pause_nosync` is gated on `!paging_mode_hap(v->domain)` (`vmx/vmx.c:1438`), disabled because `CONFIG_SHADOW_PAGING` is unset.
- Checked `free_domain_struct` (`515-518`), `free_vcpu_struct` (`539-542`), `arch_vcpu_destroy` (`618-632`), `arch_domain_destroy` (`930-952`): run after domain refcount reaches zero and RCU grace period completes (or `domain_create` error path before publication).
- Checked `arch_domain_soft_reset` (`domain.c:987-997, 1020-1067`): `d->event_lock` write lock is properly released before P2M operations, **but** `get_gfn_query(d, gfn_x(gfn), &p2mt)` (`domain.c:1020`) holds `p2m_lock(hostp2m)` across `unmap_guest_area(v, &v->arch.time_guest_area)` (`domain.c:1063`), which acquires `domain_lock(d)` (`common/domain.c:1672`) before `put_gfn()` at `domain.c:1067`, inverting the `domain_lock(d)` -> `p2m_lock(hostp2m)` order used by `hvm_vcpu_reset_state()` (`hvm/hvm.c:4000,4067` -> `mm/hap/hap.c:779`).
- Leads: `X43-0001-01`.

### e. Reference counts and error-path leaks/underflows
- Checked `arch_domain_create` (`domain.c:845-922`) and `arch_vcpu_create` (`domain.c:555-616`): creation failure paths unwind allocated resources (`paging_vcpu_teardown`, `vcpu_destroy_fpu`, `xfree(v->arch.msrs)`, `psr_domain_free`, `iommu_domain_destroy`, `cleanup_domain_irq_mapping`, `free_xenheap_page`, `paging_final_teardown`, `free_perdomain_mappings`).
- Checked `arch_domain_soft_reset` (`domain.c:1007-1070`):
  - `new_page = alloc_domheap_page(d, 0)` (`1029`) is freed via `free_domheap_page(new_page)` on both `guest_physmap_remove_page` (`1045`) and `guest_physmap_add_page` (`1056`) failures; `put_gfn()` balances `get_gfn_query()` on all paths after line 1020.
  - `owner = page_get_owner_and_reference(page)` (`1007`) is checked only by `ASSERT( owner == d )` (`1008`). After a guest drops `d->shared_info`'s `PGC_allocated` reference via `XENMEM_decrease_reservation` (`common/memory.c:436`), `page_get_owner_and_reference()` returns `NULL` without incrementing `count_info`, and `put_page(page)` at `domain.c:1069` underflows `count_info` from `PGC_xen_heap | 0` (`0x4000000000000000`) to `0x3fffffffffffffff`.
- Leads: `X43-0001-02`.

### f. Error paths and early returns leaving state half-updated
- Checked `arch_vcpu_create` (`domain.c:562-615`), `arch_domain_create` (`domain.c:771-923`), and `arch_domain_soft_reset` (`domain.c:972-1072`).
- In `arch_domain_soft_reset` (`domain.c:1017-1018`), when `shared_info` is not mapped in the guest physmap (`gfn == INVALID_GFN`), `goto exit_put_page;` returns `0` without running lines 1060-1064, leaving `v->arch.time_info_guest` and `v->arch.time_guest_area` active after soft reset while `domain_soft_reset()` (`common/domain.c:1494-1503`) resets all other guest areas and resumes the domain.
- Leads: `X43-0001-01`.

### g. Hypercall continuations and preemption
- Checked all loops in lines 1-1078: `play_dead` (`131`, offline CPU), `idle_loop` (`144`, executes `do_softirq()` each iteration), `dump_pageframe_info` (`216,242,249`, dom0 debug key), `domain_cpu_policy_changed` (`450`, bounded by `max_vcpus`), `_domain_struct_bits` (`477`, not built), `arch_domain_soft_reset` (`988` bounded by `d->nr_pirqs`, `1060` bounded by `max_vcpus`). None use guest-controlled loop bounds or continuation counters.
- Leads: none.

### h. `ASSERT()`-only checks and guest-reachable `BUG()`/`BUG_ON()`/`domain_crash()`/`panic()`
- Inspected every `ASSERT`, `ASSERT_UNREACHABLE`, `BUILD_BUG_ON` in lines 1-1078:
  - `148` (`ASSERT(!guest)` in `idle_loop`, offline pCPU only), `180` (`ASSERT(is_idle_vcpu(v))`, boot/AP bringup), `198` (`ASSERT_UNREACHABLE()` in `init_hypercall_page`, covered by HVM/PV64 branches), `694`, `802`, `886`, `890` (boot/dom0 domain creation).
  - `1008` (`ASSERT( owner == d )` in `arch_domain_soft_reset`): sole guard on `page_get_owner_and_reference(page)` (`1007`); compiled out because `CONFIG_DEBUG` is unset in `r43` `xen/.config`, allowing refcount underflow in `put_page()` (`1069`) and a deterministic `BUG()` host panic in `mark_page_free()` on teardown.
- Leads: `X43-0001-02`.

### i. Uninitialized data copied to a guest
- Checked `init_hypercall_page` (`domain.c:189`: full `memset(ptr, 0xcc, PAGE_SIZE)`), `arch_vcpu_regs_init` (`domain.c:547,550`: full `memset` of `user_regs` and `dr`), `arch_domain_create` (`domain.c:861`: `clear_page(d->shared_info)` before `share_xen_page_with_guest`), and `arch_domain_soft_reset` (`domain.c:1029`: `alloc_domheap_page(d, 0)` omits `MEMF_no_scrub`, so `alloc_heap_pages()` scrubs dirty pages before mapping `new_page`).
- Leads: none.

### j. 32-bit compat translation, PV/HVM/PVH differences, and other vCPU state
- Checked `#ifdef CONFIG_COMPAT` (`66`) and `#ifdef CONFIG_PV32` (`840`): `CONFIG_PV32` is unset in `r43` `xen/.config`; `is_pv_32bit_domain(d)` (`195`) is compile-time false.
- Checked PV vs HVM vs PVH handling across `init_hypercall_page` (`191-198`), `domain_cpu_policy_changed` (`299-448`), `arch_vcpu_create`/`destroy` (`585-595,628-631`), `arch_sanitise_domain_config` (`636-738`), `emulation_flags_ok` (`750-766`), `arch_domain_create`/`destroy` (`872-886,932-945`), `arch_domain_shutdown`/`pause`/`unpause` (`954-970`; `<viridian/>` is enabled for both HVM and PVH in Qubes `templates/libvirt/xen.xml`), and `arch_domain_soft_reset` (`984`, where `is_hvm_domain(d)` admits HVM and PVH in Xen while `libxl_domain_soft_reset` at `libxl_create.c:2502` restricts soft reset to `LIBXL_DOMAIN_TYPE_HVM`).
- Leads: `X43-0001-01`, `X43-0001-02`.

### k. XSM checks for stub domains and driver domains
- Checked `xen/include/xsm/dummy.h:151-173` (`CONFIG_XSM` is unset under Qubes defaults): `XEN_DOMCTL_createdomain`, `XEN_DOMCTL_destroydomain`, `XEN_DOMCTL_max_vcpus`, `XEN_DOMCTL_set_cpu_policy`, `XEN_DOMCTL_unpausedomain`, and `XEN_DOMCTL_soft_reset` all fall through to `XSM_PRIV` (dom0-only). No stub-domain (`XSM_DM_PRIV`) or driver-domain caller bypasses an XSM check in lines 1-1078; `arch_domain_soft_reset` is reached indirectly via dom0 `libvirtd` handling guest `SHUTDOWN_soft_reset`.
- Leads: none.

### l. Chunk XSA history check
- Reviewed all XSAs in `xsa-history.tsv` for `xen/arch/x86/domain.c` that touched lines 1-1078:
  - `XSA-222` (`a0cce6048d`, check `guest_physmap_remove_page` return in `arch_domain_soft_reset`, `domain.c:1039-1047`): present in `r43`.
  - `XSA-253` (`e204e60f77`, free `v->arch.msrs` in `arch_vcpu_destroy`, `domain.c:625-626`): present in `r43`.
  - `XSA-256` (`0aa6158b67`, require LAPIC in `emulation_flags_ok`, `domain.c:752-760`): present in `r43`.
  - `XSA-277` (`e7969e917c`, pair `get_gfn_query` with `put_gfn` on error paths in `arch_domain_soft_reset`, `domain.c:1020-1067`): present, but later additions (`b80d4f8d2e`, `c4630e3162`) placed the `time_info_guest`/`time_guest_area` cleanup loop inside the `get_gfn_query`..`put_gfn` critical section and after the `INVALID_GFN` early return (`X43-0001-01`).
  - `XSA-404`/`XSA-407`/`XSA-422`/`XSA-455`/`XSA-456` (spec_ctrl idle/init hooks at `domain.c:88-90, 103-106, 907`): present in `r43`.
  - `XSA-548` (`13bb384d4a`, unchecked `page_get_owner_and_reference(page)` in `arch_domain_soft_reset`, `domain.c:1007-1008, 1069`): **missing** in `r43` (`4.19.6-9`), producing `X43-0001-02`.
  - `XSA-552` (Qubes patches 513 and 514 in `r43`): touched lines 1576-1658 (`do_vcpu_op` / time area registration), outside chunk 1-1078.
- Leads: `X43-0001-01`, `X43-0001-02`.

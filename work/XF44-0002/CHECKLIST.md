# Bug-Class Checklist: X44-0002 (`xen/arch/x86/domain.c:1-1110`, tree `r44`)

Scope checked: all 1,110 lines and all 25 functions (`default_idle` through `arch_domain_creation_finished`) in `/srv/lanes/xenwave/trees/r44/xen/arch/x86/domain.c`, with callers and callees traced across `/srv/lanes/xenwave/trees/r44/xen/` and Qubes build config `/srv/lanes/xenwave/trees/r44/xen/.config` (`CONFIG_PV=y`, `CONFIG_PV32=n`, `CONFIG_HVM=y`, `CONFIG_SHADOW_PAGING=n`, `CONFIG_XSM=n`, `CONFIG_DEBUG=n`, `CONFIG_VIRIDIAN=y`, `CONFIG_HAS_SOFT_RESET=y`).

## a. Sizes, counts, and indices from a guest
- Checked `init_hypercall_page` (`domain.c:192-204`) and its guest caller `guest_wrmsr_xen` (`xen/arch/x86/msr.c:72-109`): `page_index > 0` rejected (`msr.c:77`), `memset(ptr, 0xcc, PAGE_SIZE)` and `hvm_init_hypercall_page`/`pv_ring3_init_hypercall_page` iterate `PAGE_SIZE / 32` entries within the single mapped 4 KiB page.
- Checked `dump_pageframe_info` (`domain.c:218-238`): `total[MASK_EXTR(PGT_type_mask, PGT_type_mask) + 1]` is indexed by `MASK_EXTR(page->u.inuse.type_info, PGT_type_mask)`, bounded by array size; caller is keyhandler `'q'` (`xen/common/keyhandler.c:315`).
- Checked `arch_domain_struct_memflags` (`domain.c:488-493`): `1UL << (sizeof(frame_table->v.inuse._domain) * 8)` shifts by 32 bits in 64-bit `unsigned long` (`_domain` is 32-bit PDX).
- Checked `arch_sanitise_domain_config` (`domain.c:593-740`): validates `config->max_vcpus` against `HVM_MAX_VCPUS`/`MAX_VIRT_CPUS` (`608-615`), `config->vmtrace_size` power-of-2 in `[PAGE_SIZE, MB(64)]` (`671`), `config->arch.misc_flags` (`685`), `config->altp2m.opts` (`692`, minor logging mismatch on line 695 printing `config->flags` instead of `config->altp2m.opts`), and `config->altp2m.nr` in `[1, MAX_NR_ALTP2M]` when enabled or `0` when disabled (`720-737`); dom0-only (`XEN_DOMCTL_createdomain`).
- Checked `emulation_flags_ok` (`domain.c:753-811`): iterates fixed 4-entry `configs[]` table (`ARRAY_SIZE(configs)`); dom0-only.
- Checked `arch_domain_soft_reset` (`domain.c:1019-1027`): loop `for (i = 0; i < d->nr_pirqs; i++)` bounded by dom0-configured `d->nr_pirqs`.
- Leads produced: none.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Audited every array indexing site in lines 1–1110: `this_cpu(idt)[X86_EXC_NMI]` (`domain.c:121`, constant), `total[index]` (`domain.c:226`, derived from hypervisor `page->u.inuse.type_info` under debug key `'q'`), `p->basic.raw[6].c` (`domain.c:376`, constant), `configs[i]` (`domain.c:805-808`, bounded constant-size table during dom0 domain creation).
- No guest-controlled array index is used anywhere in lines 1–1110.
- Leads produced: none.

## c. Guest memory double-fetch, private copies, `copy_from_guest`/`copy_to_guest`/`__copy_*`, `guest_handle_okay`
- Checked all 1,110 lines for guest copy helpers, guest handle dereferences, and guest page mappings:
  - None of the 25 functions invoke `copy_from_guest`, `copy_to_guest`, `__copy_*`, or `guest_handle_okay`.
  - `init_hypercall_page` (`domain.c:192-204`) writes only (`memset` and stub bytes) to a validated `PGT_writable_page` mapped by `guest_wrmsr_xen` (`msr.c:85-106`) or `XEN_DOMCTL_hypercall_init` (`domctl.c:433-449`).
  - `update_guest_memory_policy` (`domain.c:264-287`) operates on a caller-owned stack `struct guest_memory_policy` around `__copy_to_guest` in `update_secondary_system_time` (`time.c:1819-1835`) and `update_runstate_area` (`common/domain.c:2065-2105`).
  - `arch_domain_soft_reset` (`domain.c:1093`) writes `NULL` to `v->arch.time_info_guest` via `set_xen_guest_handle` without dereferencing it.
- Leads produced: none.

## d. Locking, lock ordering, RCU, teardown races, use-after-free
- Checked `dump_pageframe_info` (`domain.c:220-261`): `nrspin_lock(&d->page_alloc_lock)` paired around `page_list` and `xenpage_list`/`extra_page_list`.
- Checked `arch_vcpu_regs_init` (`domain.c:497-505`): guest-reachable caller `vlapic_init_sipi_one` pauses target vCPU (`vlapic.c:274`) and `hvm_vcpu_reset_state` holds `domain_lock(d)` and requires `!v->is_initialised` (`hvm.c:3966-3969`).
- Checked `arch_vcpu_destroy` (`domain.c:575-591`) and `arch_domain_destroy` (`domain.c:960-982`): run only from RCU callback `complete_domain_destroy` after `d->refcnt == 0` (or `domain_create` failure); `vm_event` and `msrs` are freed and NULLed before `hvm_vcpu_destroy`/`pv_vcpu_destroy` (verified neither accesses `v->arch.msrs`).
- Checked `arch_domain_shutdown`, `arch_domain_pause`, and `arch_domain_unpause` (`domain.c:984-1000`) with `viridian_time_domain_freeze`/`viridian_time_domain_thaw` (`viridian/time.c:306-330`):
  - `domain_shutdown` holds `d->shutdown_lock`; `viridian_time_domain_freeze` uses timer locks (`stop_timer`) and atomic `test_and_clear_bit(_TRC_running)`.
  - Every guest/stubdom-reachable path into `_domain_pause` under Qubes config (`HVM_PARAM_ACPI_S_STATE`, `HVM_PARAM_IDENT_PT`) uses synchronous `domain_pause(d)` (`shadow_handle_cd`'s `domain_pause_nosync` at `vmx.c:1453` is behind `paging_mode_shadow`, disabled because `CONFIG_SHADOW_PAGING` is not set).
  - `domain_unpause` calls `arch_domain_unpause(d)` prior to `atomic_dec_and_test(&d->pause_count)` waking vCPUs (`common/domain.c:1654-1658`).
- Checked `arch_domain_soft_reset` (`domain.c:1003-1103`):
  - `write_lock(&d->event_lock)` / `write_unlock(&d->event_lock)` properly paired at lines 1018–1028.
  - At line 1051, `get_gfn_query(d, gfn_x(gfn), &p2mt)` acquires `p2m_lock(p2m_get_hostp2m(d))` (write lock via `gfn_lock`, `p2m.c:306` and `mm-locks.h:331`) and holds it until `put_gfn(d, gfn_x(gfn))` at line 1098. Inside that lock scope, line 1094 calls `unmap_guest_area(v, &v->arch.time_guest_area)`, which unconditionally acquires `domain_lock(d)` (`common/domain.c:1974`) and, if `area->pg != NULL`, calls `unmap_domain_page_global()` and `put_page_and_type(pg)` while holding `p2m_lock`. Compared against all other `domain_lock(d)` sites: `hvm_vcpu_reset_state` (`hvm.c:3966` -> `4030` -> `hap.c:790`), `hvm_s3_suspend` (`hvm.c:4045` -> `4071`), `vlapic_init_sipi_one` (`vlapic.c:300`), and `default_initialise_vcpu` (`common/domain.c:2006`) acquire `domain_lock(d)` before `p2m_lock(hostp2m)`.
- Leads produced: `X44-0002-01`.

## e. Reference counts (pages, domains, RCU, grants) and error-path leaks/underflows
- Checked `arch_domain_create` (`domain.c:890-894, 946`) and `arch_domain_destroy` (`domain.c:978`): `share_xen_page_with_guest` on `d->shared_info` paired with `free_xenheap_page` on error and destroy.
- Checked `arch_domain_soft_reset` (`domain.c:1038-1100`):
  - Line 1038 calls `owner = page_get_owner_and_reference(page)` on `virt_to_page(d->shared_info)`, checks `owner == d` only via `ASSERT( owner == d )` at line 1039, and unconditionally calls `put_page(page)` at line 1100 (`exit_put_page`) even when `page_get_owner_and_reference()` returned `NULL` after `XENMEM_decrease_reservation` -> `guest_remove_page()` (`common/memory.c:549-552`) dropped `shared_info`'s reference.
  - Line 1060 `alloc_domheap_page(d, 0)` is paired with `free_domheap_page(new_page)` on lines 1076 and 1087 (verified `free_domheap_pages` / `mark_page_free` in `common/page_alloc.c:1503-1523, 2741-2818`).
  - Line 1051 `get_gfn_query()` is paired with `put_gfn()` at line 1098 on all post-query paths (`1057, 1067, 1077, 1088, 1098`).
  - On line 1048 (`if ( gfn_eq(gfn, INVALID_GFN) ) goto exit_put_page;`), skipping line 1094 leaves `v->arch.time_guest_area.pg` pinned across soft reset (later released at `domain.c:2545` during domain destruction).
- Leads produced: `X44-0002-02`, `X44-0002-01`.

## f. Error paths leaving state half-updated
- Checked `arch_vcpu_create` (`domain.c:514-573`): `fail:` frees paging, FPU, and `v->arch.msrs`; `paging_vcpu_init` (`hap_vcpu_init`) allocates nothing before `vcpu_init_fpu` at line 522.
- Checked `arch_domain_create` (`domain.c:824-953`): `fail:` marks `d->is_dying = DOMDYING_dead` and unwinds `psr`, `iommu`, `irq_mapping`, `shared_info`, `cpu_policy`, `paging_final_teardown` (when `paging_initialised`), and `free_perdomain_mappings`; caller `domain_create` destroys `d->arch.ioport_caps`.
- Checked `arch_domain_soft_reset` (`domain.c:1003-1103`):
  - Non-zero returns cause `domain_soft_reset` (`common/domain.c:1808-1809`) to call `domain_crash(d)`.
  - On the zero-return early exit at lines 1048–1049 (`if ( gfn_eq(gfn, INVALID_GFN) ) goto exit_put_page;`), `arch_domain_soft_reset` returns `0` without executing lines 1091–1095, leaving `v->arch.time_info_guest` and `v->arch.time_guest_area` populated while `domain_soft_reset` (`common/domain.c:1798-1807`) already cleared `runstate_guest`, `vcpu_info_area`, and `runstate_guest_area` and resumes the domain.
- Leads produced: `X44-0002-01`.

## g. Hypercall continuations and preemption
- Checked all loops in lines 1–1110: `play_dead` (`136`, offline CPU halt loop), `idle_loop` (`149`, calls `do_softirq()` per iteration), `dump_pageframe_info` (`221, 247, 254`, debug key `'q'`), `domain_cpu_policy_changed` (`455`, bounded by `max_vcpus`), `emulation_flags_ok` (`805`, 4 entries), `arch_domain_soft_reset` (`1019` bounded by `d->nr_pirqs`, `1091` bounded by `max_vcpus`).
- No hypercall continuation counter or unbounded guest-controlled work loop exists in lines 1–1110.
- Leads produced: none.

## h. `ASSERT()`-only checks (stripped in release builds) and reachable `BUG()`/`BUG_ON()`/`domain_crash()`/`panic()`
- Checked every `ASSERT*`, `BUG*`, `domain_crash`, and `panic` in lines 1–1110 against Qubes release config (`# CONFIG_DEBUG is not set`):
  - `domain.c:153` (`ASSERT(!guest)` in `idle_loop`, only when `cpu_is_offline(cpu)`).
  - `domain.c:185` (`ASSERT(is_idle_vcpu(v))` in `startup_cpu_idle_loop`, boot/hotplug only).
  - `domain.c:203` (`ASSERT_UNREACHABLE()` in `init_hypercall_page`, unreachable for HVM/PV64 guests).
  - `domain.c:550` (`ASSERT_UNREACHABLE()` in `arch_vcpu_create`, also sets `rc = -EOPNOTSUPP`, dom0-only).
  - `domain.c:590` (`ASSERT_UNREACHABLE()` in `arch_vcpu_destroy`, unreachable with `CONFIG_PV=y` and `CONFIG_HVM=y`).
  - `domain.c:659` (`ASSERT(vmtrace_available)` in `arch_sanitise_domain_config`, checked in common code, dom0-only).
  - `domain.c:918, 922` (`ASSERT_UNREACHABLE()` in `arch_domain_create`, dom0-only).
  - `domain.c:1039` (`ASSERT( owner == d )` in `arch_domain_soft_reset`): sole guard on `page_get_owner_and_reference(page)` before unconditional `put_page(page)` at line 1100; compiled out in release builds, allowing refcount underflow to reach `BUG()` in `put_page()` / teardown.
- Leads produced: `X44-0002-02`.

## i. Uninitialised data copied to a guest
- Checked `init_hypercall_page` (`domain.c:194`: `memset(ptr, 0xcc, PAGE_SIZE)` before writing stubs), `arch_vcpu_regs_init` (`domain.c:499, 502`: full `memset` of `user_regs` and `dr`), `arch_domain_create` (`domain.c:893`: `clear_page(d->shared_info)` before `share_xen_page_with_guest`), and `arch_domain_soft_reset` (`domain.c:1060, 1080`: `alloc_domheap_page(d, 0)` passes `memflags = 0`, without `MEMF_no_scrub`, so `alloc_heap_pages()` in `common/page_alloc.c:1116-1127` scrubs any dirty page before mapping `new_page` into the guest physmap).
- Leads produced: none.

## j. 32-bit compat translation; PV/HVM/PVH differences; state of other vCPUs
- Verified Qubes config disables `CONFIG_PV32` (`is_pv_32bit_domain` is false) while keeping `CONFIG_COMPAT=y` (32-bit HVM guests).
- Checked PV vs HVM vs PVH branching across `init_hypercall_page` (`196-203`), `domain_cpu_policy_changed` (`304-463`), `arch_vcpu_create`/`destroy` (`537-591`), `arch_sanitise_domain_config` (`595-740`), `emulation_flags_ok` (`766-803`), `arch_domain_create`/`destroy` (`904-981`), `arch_domain_shutdown`/`pause`/`unpause` (`984-1000`, where Viridian applies to both HVM and PVH on Qubes via `templates/libvirt/xen.xml:83`), and `arch_domain_soft_reset` (`1015`, where `is_hvm_domain(d)` admits both HVM and PVH qubes and `for_each_vcpu` interacts with other vCPUs' pending `vlapic_init_sipi_action` tasklets).
- Leads produced: `X44-0002-01`, `X44-0002-02`.

## k. XSM checks for stub domains and driver domains
- Audited every hypercall entry reaching lines 1–1110 under Qubes dummy policy (`# CONFIG_XSM is not set`, `xen/include/xsm/dummy.h:78-175`):
  - Dom0-only domctls (`createdomain`, `max_vcpus`, `destroydomain`, `unpausedomain`, `set_cpu_policy`, `hypercall_init`, `soft_reset`) go through `xsm_domctl(XSM_PRIV, d, op)` (`common/domctl.c:550`, `arch/x86/domctl.c:334`).
  - Stub domains (`src->target == d`) reach `domain_shutdown(d, reason)` (including `SHUTDOWN_soft_reset = 5`) via `SCHEDOP_remote_shutdown` (`common/sched/core.c:1988`, `XSM_DM_PRIV`) and `XEN_DMOP_remote_shutdown` (`hvm/dm.c:554`, `XSM_DM_PRIV`), and reach `hvm_s3_suspend`/`hvm_s3_resume` and `HVM_PARAM_IDENT_PT` via `HVMOP_set_param` (`hvm.c:4137`, `XSM_TARGET`).
  - No missing `xsm_*` check was found inside lines 1–1110.
- Leads produced: none directly (XSM entry paths documented in `X44-0002-01` and `X44-0002-02`).

## l. Chunk XSA history re-check
- Reviewed all 35 XSAs in `xsa-history.tsv` for `xen/arch/x86/domain.c` and checked every fix commit in `/srv/qubes-lab/repos/xen` to isolate those touching lines 1–1110:
  - `XSA-9` (`0c7a696651`, `arch_domain_create` AMD erratum 121 check at `836-848`): present.
  - `XSA-163` (`be18e39d2f`, `arch_vcpu_destroy` vpmu teardown moved): present.
  - `XSA-222` (`a0cce6048d`, `arch_domain_soft_reset` checking `guest_physmap_remove_page` return at `1070-1078`): present.
  - `XSA-253` (`e204e60f77`, `arch_vcpu_destroy` freeing `v->arch.msrs` at `582-583`): present.
  - `XSA-256` (`0aa6158b67`, `emulation_flags_ok` requiring LAPIC for HVM at `778-793`): present.
  - `XSA-277` (`e7969e917c`, `arch_domain_soft_reset` releasing `get_gfn_query` via `put_gfn` on all error paths at `1057, 1067, 1077, 1088, 1098`): later commits `b80d4f8d2e` and `c4630e3162` inserted the per-vCPU `time_info_guest`/`time_guest_area` cleanup loop inside `XSA-277`'s `get_gfn_query`..`exit_put_gfn` critical section and after the `INVALID_GFN` jump, introducing `X44-0002-01`.
  - `XSA-348` (`e6ebd39438`, `play_dead`/`startup_cpu_idle_loop`/`arch_domain_create`): present.
  - `XSA-404` (`e06b95c1d4`, `arch_domain_create` `spec_ctrl_init_domain` at `875`): present.
  - `XSA-548` (`13bb384d4a`, `CVE-2026-142565`, `arch_domain_soft_reset` unchecked `page_get_owner_and_reference` before `put_page` at `1038-1039, 1100`): **absent** from `r44` (`RELEASE-4.22.0` + `qubes-vmm-xen main 9b0525df4bcc`), `r43` (`4.19.6-9`), and `dev-qubes` (`119f9b8f47`), yielding `X44-0002-02`. Upstream's `xsa548.patch` also leaves `X44-0002-01` unfixed (changing `goto exit_put_page;` at line 1049 to `return 0;` while keeping lines 1091–1095 inside `get_gfn_query`..`put_gfn`).
  - The remaining 26 XSAs in `xsa-history.tsv` (`XSA-7, 12, 45, 58, 67, 77, 97, 111, 165, 193, 240, 254, 273, 293, 296, 299, 310, 407, 410, 422, 444, 455, 456, 479, 534, 552`) touched functions below line 1110 (`arch_set_info_guest`, `context_switch`, `domain_relinquish_resources`, `do_vcpu_op`), outside chunk `X44-0002`.
- Leads produced: `X44-0002-01`, `X44-0002-02`.

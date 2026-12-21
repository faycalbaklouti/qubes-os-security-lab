# Bug-Class Checklist — X44-0017 (`xen/common/domain.c:1478-2559`)

Tree: `r44` (Xen 4.22.0 + `qubes-vmm-xen` `main` `9b0525df4bcc`, release build).
Reachability note check (`scope.tsv`): `scope.tsv` lists `xen/common/domain.c` as class `G` with reachability "hypercall entry and dispatch, vcpu_op, sched_op, physdev_op, xen_version, multicall, the domctl subset a stub domain may use on its target (XSM_DM_PRIV), and the guest-memory copy helpers". For lines 1478-2559 specifically: `common_vcpu_op`, `do_vm_assist`, `map_guest_area`, `update_runstate_area`, `vcpu_info_populate`, `runstate_area_populate`, `default_initialise_vcpu`, `vcpu_reset`, `vcpu_pause`/`vcpu_pause_nosync`/`vcpu_unpause`, `_domain_pause`/`domain_pause`/`domain_unpause`, `pirq_get_info`/`free_pirq_struct`/`_free_pirq_struct`, `domain_destroy`/`complete_domain_destroy`, and `unmap_guest_area` are guest- or stubdom-reachable (directly or indirectly via `vcpu_op`, `vm_assist`, APIC INIT/SIPI, `dm_op`, `evtchn_bind_pirq`, `physdev_op`, or teardown). The remaining 15 functions in this chunk (`vcpu_{pause,unpause}_by_systemcontroller`, `domain_pause_nosync`, `{_,}domain_{pause,unpause}_by_systemcontroller{_nosync,}`, `domain_{pause,unpause}_except_self`, `domain_soft_reset`, `continue_hypercall_{on_cpu,tasklet_handler}`, `get_initial_domain_id`, `freeze_domains`, `thaw_domains`) are unreachable by untrusted guests, stubdoms, or driver domains under Qubes defaults (dom0-only `XSM_PRIV`, `CONFIG_SHADOW_PAGING=n`, altp2m disabled, `pv_shim=false`, or boot/ACPI suspend).

### a. Sizes, counts, and indices from a guest
- Checked `map_guest_area()` (`domain.c:1857-1874`): `gaddr + size - 1` page-crossing check (`PFN_DOWN(gaddr) != PFN_DOWN(gaddr + size - 1)`) catches overflow and cross-page spans for non-zero `size` (`sizeof(vcpu_info_t)`, `sizeof(struct vcpu_runstate_info)`, `sizeof(vcpu_time_info_t)`). `IS_ALIGNED(gaddr, align)` enforces 4- or 8-byte alignment.
- Checked `common_vcpu_op()` `VCPUOP_register_vcpu_info` (`domain.c:2298-2301`): `gaddr = gfn_to_gaddr(_gfn(info.mfn)) + info.offset` rejects `~gaddr == 0` and checks round-trip `gfn_x(gaddr_to_gfn(gaddr)) != info.mfn`, preventing 64-bit wraparound and `offset >= PAGE_SIZE`.
- Checked `common_vcpu_op()` `VCPUOP_set_periodic_timer` (`domain.c:2238-2242`): enforces `MILLISECS(1) <= set.period_ns <= STIME_DELTA_MAX`.
- Checked `common_vcpu_op()` `VCPUOP_set_singleshot_timer` (`domain.c:2263-2275`): compares `uint64_t set.timeout_abs_ns < NOW()` (unsigned comparison, so bit-63 values bypass the past check and become negative `s_time_t` in `set_timer()`, firing once immediately) and applies **no upper bound** on far-future positive values (`0x4000000000000000ULL .. STIME_MAX`), which overflow `stime2tsc()` (`scale_delta` left shift) in `reprogram_timer()`.
- Checked `do_vm_assist()` (`domain.c:2383`): checks `type >= BITS_PER_LONG || !test_bit(type, &valid)`.
- Checked `pirq_get_info()` (`domain.c:2403-2418`): all callers (`evtchn_bind_pirq`, `map_domain_emuirq_pirq`, `pt_irq_create_bind`, `get_free_pirq*`, `prepare_domain_irq_pirq`) validate `0 <= pirq < d->nr_pirqs`.
- Checked `vcpu_{pause,unpause}_by_systemcontroller` and `_domain_pause_by_systemcontroller` / `domain_unpause_by_systemcontroller` (`domain.c:1583-1739`): cmpxchg bounds `[0, 255]`; unreachable from guests.
- Leads: `X44-0017-02`.

### b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked `common_vcpu_op()` (`domain.c:2151-2375`): `v` is looked up by `domain_vcpu(d, vcpuid)` in `do_vcpu_op()` (`arch/x86/domain.c:1678`) and `compat_vcpu_op()` (`arch/x86/x86_64/domain.c:38`), which already uses `array_index_nospec(vcpu_id, d->max_vcpus)` (`xen/include/xen/sched.h:1094`). Inside `VCPUOP_down` (`domain.c:2206`), `d->vcpu[vcpuid]` uses `v->vcpu_id` derived from the already-sanitized `v` pointer.
- Checked `complete_domain_destroy()` (`domain.c:1498,1524`): iterates `d->max_vcpus` downwards post-RCU, not guest-indexed.
- Checked `do_vm_assist()` (`domain.c:2383`): bitmap test on stack constant `valid` after `type >= BITS_PER_LONG`, no array indexing.
- Checked `pirq_get_info()` (`domain.c:2405-2410`): uses radix tree, no raw guest-indexed array.
- Leads: none.

### c. Guest memory double fetch / unchecked handles / `copy_*_guest`
- Checked `default_initialise_vcpu()` (`domain.c:2000`): uses checked `copy_from_guest(ctxt, arg, 1)` into private allocation before passing to `arch_set_info_guest`.
- Checked `common_vcpu_op()` (`domain.c:2226,2235,2260,2294,2324,2355`): all inputs use checked `copy_from_guest` / `copy_to_guest`. `VCPUOP_register_runstate_memory_area` (`domain.c:2327`) checks `guest_handle_okay(area.addr.h, 1)` before storing `runstate_guest(v)` and calling `__copy_to_guest`. Note: in `r44`, registering a `NULL` handle still calls `__copy_to_guest(NULL, ...)` before upstream commit `8b0a70ddd2` (`xen/vcpu: ensure no write when runstate handler is NULL`); this writes only to guest VA 0 inside the caller's own address space (functional bug, no Xen isolation break).
- Checked `update_runstate_area()` (`domain.c:2065-2105`): uses `__raw_copy_to_guest` and `__copy_to_guest` on `runstate_guest(v)` previously validated by `guest_handle_okay` / `compat_handle_okay`, bracketed by `update_guest_memory_policy()`. On HVM/PVH, `copy_to_user_hvm()` always performs guest linear translation (never hypervisor memory unless `hcall_compat` + `is_compat_arg_xlat_range`, and `update_runstate_area` runs in context switch with `hcall_compat == false`). On PV64 (`CONFIG_PV32=n`), `has_32bit_shinfo(d)` is always false and `array_access_ok` validates the handle.
- Leads: none.

### d. Locking, RCU, teardown races, and use-after-free
- Checked `map_guest_area()` (`domain.c:1848-1958`) and `common_vcpu_op()` `VCPUOP_register_runstate_phys_area` (`domain.c:2346-2367`): in `r44` (`qubes-vmm-xen` `main` `9b0525df4bcc`), XSA-552 is not applied. `map_guest_area()` calls `force_update_vcpu_system_time(v)` at line 1944 even when `v != current` after releasing `domain_lock(d)`, and `VCPUOP_register_runstate_phys_area` (and `do_vcpu_op`'s `VCPUOP_register_vcpu_time_phys_area`) allow remote vCPUs to replace/unmap a target vCPU's `guest_area`. Concurrent remote `VCPUOP_register_vcpu_time_memory_area` or `VCPUOP_register_vcpu_info` races with `map_guest_area()` unmapping `v->arch.time_guest_area.map`, causing a write through an unmapped/released page (UAF / fatal page fault in debug builds).
- Checked `unmap_guest_area()` (`domain.c:1965-1989`): called only with target domain/vCPU paused (`domain_kill` after `domain_pause` + `domain_relinquish_resources`, `domain_soft_reset` after `paused_for_shutdown`); clears `area->map`/`area->pg` under `domain_lock(d)` before `unmap_domain_page_global` and `put_page_and_type`.
- Checked `complete_domain_destroy()` and `domain_destroy()` (`domain.c:1480-1562`): `atomic_cmpxchg(&d->refcnt, 0, DOMAIN_DESTROYED)` prevents double-destroy and races with `get_domain()`; `call_rcu` defers `complete_domain_destroy` until RCU readers finish.
- Checked `domain_pause_except_self()` (`domain.c:1741-1759`) and `map_guest_area()` (`domain.c:1894-1905`): both use `spin_trylock(&d->hypercall_deadlock_mutex)` returning `-ERESTART` to prevent AB-BA vCPU pause deadlocks.
- Checked `vcpu_reset()` (`domain.c:1815-1846`): calls `vcpu_pause(v)` then recursive `domain_lock(d)`; safe for both `vlapic_init_sipi_one` (calls `vcpu_pause`, `domain_lock`, then `vcpu_reset`) and `hvm_s3_suspend` (calls `domain_pause`, `domain_lock`, then `vcpu_reset`).
- Checked `common_vcpu_op()` `VCPUOP_down` (`domain.c:2191-2216`): lockless scan of `_VPF_down` across vCPUs can race if two vCPUs go down simultaneously, potentially leaving both down without triggering `domain_shutdown(SHUTDOWN_poweroff)` (self-hang of the guest only, no host impact).
- Checked `pirq_get_info()` / `free_pirq_struct()` / `_free_pirq_struct()` (`domain.c:2403-2430`): callers hold `write_lock(&d->event_lock)` for inserts/deletes; freeing is deferred via `call_rcu` for lockless `pirq_info()` readers.
- Leads: `X44-0017-01`.

### e. Reference counts (page, domain, RCU, grant)
- Checked `map_guest_area()` (`domain.c:1875-1956`): `check_get_page_from_gfn` takes a page ref; `get_page_type(PGT_writable_page)` takes a type ref (puts page on failure at line 1881); `__map_domain_page_global` failure puts page+type (line 1888); `-ERESTART` on `hypercall_deadlock_mutex` jumps to `unmap:` which unmaps page-aligned address and calls `put_page_and_type(pg)` (lines 1898-1899, 1951-1955); `-EBUSY` on already-registered `vcpu_info_area` leaves `pg`/`map` holding the new mapping and releases them at `unmap:`; successful swap releases the previous `area->pg`/`area->map` at `unmap:`.
- Checked `unmap_guest_area()` (`domain.c:1984-1988`): unmaps page-aligned VA and calls `put_page_and_type(pg)` iff `pg != NULL`.
- Checked `complete_domain_destroy()` (`domain.c:1528-1529`): calls `put_domain(d->target)` once if non-NULL.
- Checked `continue_hypercall_on_cpu()` / `continue_hypercall_tasklet_handler()` (`domain.c:2462-2467,2494-2495`): pairs `get_knownalive_domain` + `vcpu_pause_nosync` with `vcpu_unpause` + `put_domain` when `info->nest-- == 0` (unreachable from guests).
- Leads: none.

### f. Error paths leaving state half-updated
- Checked `vcpu_reset()` (`domain.c:1823-1843`): if `arch_vcpu_reset(v)` fails, `_VPF_in_reset` remains set on return (relevant for preemptible PV `vcpu_destroy_pagetables` returning `-ERESTART`, which is intentional so the reset continues on retry via `XEN_DOMCTL_setvcpucontext`; for HVM/PVH, `arch_vcpu_reset` always returns 0).
- Checked `map_guest_area()` (`domain.c:1909-1920`): `populate()` and `SWAP()` occur only when `!rc`; on `-EBUSY` neither `area->pg` nor `area->map` is modified.
- Checked `domain_unpause_by_systemcontroller()` (`domain.c:1721-1734`): if `d->pending_scrub` is non-NULL, crashes domain and frees pending scrub without unpausing (dom0-only).
- Checked `pirq_get_info()` (`domain.c:2407-2415`): frees allocated `struct pirq` via `free_pirq_struct(info)` and returns `NULL` if `radix_tree_insert` fails.
- Leads: none.

### g. Hypercall continuations and preemption
- Checked `common_vcpu_op()` (`domain.c:2164-2166,2311-2313,2362-2364`): all `-ERESTART` returns from `arch_initialise_vcpu()` and `map_guest_area()` create continuations with `"iih"` matching `(int cmd, unsigned int vcpuid, XEN_GUEST_HANDLE_PARAM(void) arg)` (post-XSA-296 fix).
- Checked loops in guest-reachable functions: `for_each_vcpu` in `_domain_pause`, `domain_unpause`, `VCPUOP_down` is bounded by `d->max_vcpus` (small, toolstack-controlled; Qubes default 2). No guest-controlled unbounded loops.
- Checked `continue_hypercall_on_cpu()` (`domain.c:2470-2511`): unreachable from guests under Qubes defaults.
- Leads: none.

### h. Debug-only `ASSERT()`s, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- Checked `domain_destroy()` (`domain.c:1549`): `BUG_ON(!d->is_dying)` — `put_domain()` only reaches refcnt 0 after `domain_kill()` drops the final creation reference with `d->is_dying = DOMDYING_dead` (or in `domain_create()` error path with `d->is_dying = DOMDYING_dead`).
- Checked `vcpu_pause()` (`domain.c:1566`) and `domain_pause()` (`domain.c:1641`): `ASSERT(v != current)` and `ASSERT(d != current->domain)`. Traced all guest/stubdom-reachable callers (`map_guest_area` checks `v != current`; `vlapic_init_sipi_one` runs in tasklet on non-origin vCPU; `hvm_set_param` rejects `d == current->domain`; `ioreq_server_*` via `dm_op` enforces `XSM_DM_PRIV` target != self; `pvpmu_finish` and `altp2m_vcpu_*` check `v != current`). None allow self-pause.
- Checked `unmap_guest_area()` (`domain.c:1972`): `ASSERT(atomic_read(&v->pause_count) | atomic_read(&d->pause_count))` — callers pause `d` or `v`.
- Checked `continue_hypercall_on_cpu()` (`domain.c:2499`): `BUG_ON(info->nest != 0)` — dom0-only/unreachable.
- Checked `domain_unpause_by_systemcontroller()` (`domain.c:1728`) and `domain_soft_reset()` (`domain.c:1809`): `domain_crash(d)` on dom0-only paths.
- Leads: none.

### i. Uninitialized data copied to a guest
- Checked `common_vcpu_op()` `VCPUOP_get_runstate_info` (`domain.c:2224-2226`) and `VCPUOP_register_runstate_memory_area` (`domain.c:2321,2339-2340`), and `update_runstate_area()` (`domain.c:2021,2053,2094`): `struct vcpu_runstate_info` has 4 bytes of internal padding after `int state` (bytes 4-7 before `uint64_t state_entry_time`). Verified that `alloc_vcpu_struct()` zeroes the entire `struct vcpu` via `clear_page(v)` (`domain.c:355`), so `v->runstate` padding is always zero, and verified in the compiled Xen 4.22 x86_64 release binary (`vcpu_runstate_get` and `update_runstate_area` disassembly) that GCC copies all 48 bytes as six 8-byte `mov` instructions (preserving the zero padding bytes from `v->runstate` into the stack local). In the compat path, `compat_vcpu_runstate_info` is 44 bytes with no padding.
- Checked `vcpu_info_populate()` (`domain.c:2122`): explicitly `memset(info, 0, sizeof(*info))` when initializing from `dummy_vcpu_info`.
- Leads: none.

### j. 32-bit compat translation; PV/HVM/PVH differences; remote vCPU state
- Checked `map_guest_area()` (`domain.c:1866-1873,1930-1944`): handles `has_32bit_shinfo(d)` alignment and `evtchn_pending_sel` width (`BUILD_BUG_ON(sizeof(*info) != sizeof(info->compat))`). Remote vCPU `force_update_vcpu_system_time(v)` at line 1944 is missing the `v == current` guard in `r44` (XSA-552).
- Checked `update_runstate_area()` (`domain.c:2027-2058,2069-2095`): uses `v->runstate_guest_area_compat` for physical area (immune to `has_32bit_shinfo` toggling) and `has_32bit_shinfo(v->domain)` for virtual handle; HVM guests can toggle `has_32bit_shinfo` via `HVM_PARAM_CALLBACK_IRQ` / hypercall page MSR, which can cause a 4-byte layout mismatch in their own virtual runstate buffer, but `copy_to_user_hvm()` constrains all writes to the guest's own linear address space.
- Checked `common_vcpu_op()` (`domain.c:2159-2372`) vs `compat_common_vcpu_op()` (`common/compat/domain.c:41-138`) and `compat_vcpu_op()` (`arch/x86/x86_64/domain.c:32-128`): `VCPUOP_set_singleshot_timer` translates `compat_vcpu_set_singleshot_timer` to native and calls `do_vcpu_op` -> `common_vcpu_op`, so both 32-bit and 64-bit guests reach the unbounded `timeout_abs_ns` path; `VCPUOP_register_runstate_phys_area` in both native (`domain.c:2346`) and compat (`arch/x86/x86_64/domain.c:77`) lacks the XSA-552 `v != current` check in `r44`.
- Leads: `X44-0017-01`, `X44-0017-02`.

### k. XSM checks for stubdoms / driver domains
- Checked every function in chunk X44-0017 that acts on a target domain (`domain_pause`, `domain_unpause`, `vcpu_reset`, `pirq_get_info`, `*_by_systemcontroller`, `domain_soft_reset`, `continue_hypercall_on_cpu`, `freeze_domains`/`thaw_domains`): XSM enforcement sits in the hypercall dispatchers (`xsm_domctl(XSM_PRIV)` for `domctl.c` ops, `xsm_dm_op(XSM_DM_PRIV)` for `dm.c` / `ioreq.c`, `xsm_hvm_param(XSM_TARGET)` with `d != current->domain` check in `hvm_allow_set_param`, `xsm_map_domain_pirq(XSM_DM_PRIV)` for `physdev.c`). Verified that `vcpu_{pause,unpause}_by_systemcontroller`, `domain_{pause,unpause}_by_systemcontroller`, and `domain_soft_reset` are behind `XSM_PRIV` (dom0-only under dummy policy) and unreachable from stubdoms or driver domains.
- Leads: none.

### l. Chunk XSA history check
Reviewed all 16 historical XSAs listed in `xsa-history.tsv` for `xen/common/domain.c` (`XSA-9, 20, 45, 60, 77, 97, 149, 275, 296, 302, 327, 344, 380, 492, 502, 552`):
- **XSA-20** (`dfa0cb6a14b3`, VCPU timer overflow DoS): fixed `VCPUOP_set_periodic_timer` by adding `set.period_ns > STIME_DELTA_MAX`, but `VCPUOP_set_singleshot_timer` in the same switch (`domain.c:2253-2278`) still lacks an upper bound on `set.timeout_abs_ns`, feeding huge future deadlines into `set_timer()` -> `reprogram_timer()` -> `stime2tsc()` (`X44-0017-02`).
- **XSA-552** (`0f55dac2b9df`, remote vCPU guest-area replacement / time-area update race): fixed in `r43` (`xen-4.19.6-9` patches `0513`/`0514`) and upstream `stable-4.22`, but **not yet present in `r44`** (`qubes-vmm-xen` `main` `9b0525df4bcc`, Xen 4.22.0-1) at `domain.c:1944` and `domain.c:2346-2367` (`X44-0017-01`).
- **XSA-327** (`3fdc211b01b2`, `VCPUOP_register_vcpu_info` alignment): preserved in `map_guest_area()` (`domain.c:1866-1873`), checking `alignof(compat_ulong_t)` / `alignof(xen_ulong_t)`.
- **XSA-296** (`0bf9f8d3e399`, `hypercall_create_continuation` format string): all three `common_vcpu_op` continuations (`domain.c:2165,2312,2363`) use `"iih"`.
- **XSA-45, 60, 77, 97, 149, 275, 302, 344, 380, 492, 502**: fixes remain intact in `r44` (`vcpu_reset` preemptibility, `complete_domain_destroy` freeing `d->vcpu`, `domain_kill` preemption/locking, `domain_soft_reset` preemption, etc.).
- Leads: `X44-0017-01`, `X44-0017-02`.

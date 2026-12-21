# Bug-Class Checklist — X43-0002 (`xen/arch/x86/domain.c:1079-2576`, tree `r43`)

## `scope.tsv` Reachability Check

`scope.tsv` assigns `r43 xen/arch/x86/domain.c` to class `G` with the generic G01 note: `"hypercall entry and dispatch, vcpu_op, sched_op, physdev_op, xen_version, multicall, the domctl subset a stub domain may use on its target (XSM_DM_PRIV), and the guest-memory copy helpers"`.

Class `G` matches the code in this chunk, because untrusted domains (HVM, PVH, driver domains, and PV64 stub domains) reach `do_vcpu_op()`, `arch_initialise_vcpu()`, `arch_vcpu_reset()`, `time_area_populate()`, `update_vcpu_time_handle()`, `context_switch()`, `__context_switch()`, `_update_runstate_area()`, and `vcpu_kick()` (and PV64 domains also reach `arch_set_info_guest()`, `load_segments()`, `save_segments()`, `paravirt_ctxt_switch_from()`, `paravirt_ctxt_switch_to()`, and the GDT helpers).

However, the `scope.tsv` reachability note overstates what this file contains: `xen/arch/x86/domain.c` does not implement hypercall entry/dispatch, `sched_op`, `physdev_op`, `xen_version`, `multicall`, guest-memory copy helpers, or any `XSM_DM_PRIV` domctl path. The only domctls calling into this chunk are `XEN_DOMCTL_setvcpucontext` (`xen/common/domctl.c:626`) and `XEN_DOMCTL_destroydomain` (`xen/common/domain.c:1033`), both gated by `XSM_PRIV` (`xen/include/xsm/dummy.h:171`, dom0 only). Two functions in this chunk (`arch_dump_domain_info()` at 2548-2551 and `arch_dump_vcpu_info()` at 2553-2558) are invoked only by the `dump_domains` debug keyhandler (`xen/common/keyhandler.c:304,338`), gated by `XSM_PRIV` / console access.

---

## Class (a): Sizes, counts, and indices from a guest

- `arch_set_info_guest()` (`domain.c:1125, 1155, 1174, 1214, 1226, 1301, 1330`): all fixed-size register/trap loops iterate over `ARRAY_SIZE(...)`.
- `arch_set_info_guest()` (`domain.c:1180-1182`): `c(ldt_base)` page alignment and `c(ldt_ents) > 8192` are checked as unsigned values (`unsigned long`), preventing negative values or 16-bit LDT limit overflow in `load_LDT()` / `svm_load_segs()` (`ents * 8 - 1 <= 65535`).
- `arch_set_info_guest()` (`domain.c:1246-1248, 1387`): `nr_gdt_frames = DIV_ROUND_UP(c(gdt_ents), 512)` computes on 64-bit `unsigned long` `c.nat->gdt_ents` and truncates the quotient to 32-bit `unsigned int nr_gdt_frames`. Values `>= ULONG_MAX - 510` wrap `n + 511` modulo 2^64, and values `(kULL << 41) + ents` (for `0 <= ents <= 7168`) truncate `nr_gdt_frames` modulo 2^32 to `<= 14`, bypassing line 1247. Line 1387 then passes `c.nat->gdt_ents` to `pv_set_gdt(..., unsigned int entries)`, which truncates to 32-bit `entries` and checks `entries > FIRST_RESERVED_GDT_ENTRY` (`7168`) at `xen/arch/x86/pv/descriptor-tables.c:82` before indexing `frames[0..nr_frames-1]` (`nr_frames <= 14`). Thus out-of-range values with bit 41+ set silently behave as `(uint32_t)gdt_ents` when the lower 32 bits are `<= 7168`, with no out-of-bounds access or memory corruption.
- `arch_set_info_guest()` (`domain.c:1184`): `v->arch.pv.vgc_flags = flags` truncates `unsigned long flags` to `unsigned int`; readers only test `VGCF_failsafe_disables_events` and `VGCF_syscall_disables_events` (`domain.c:1847,1883`, `entry.S:37`).
- `do_vcpu_op()` (`domain.c:1616`): `vcpuid` is checked in `domain_vcpu(d, vcpuid)` (`xen/include/xen/sched.h:1045-1051`) against `d->max_vcpus`.
- `do_vcpu_op()` (`domain.c:1683`): `x86_cpu_to_apicid[v->vcpu_id]` is gated by `is_hwdom_pinned_vcpu(v)` (`xen/include/xen/sched.h:1184-1188`), restricting access to pinned hardware-domain vCPUs.
- `load_segments()` (`domain.c:1807-1809, 1869-1879`): `rsp` is 16-byte aligned with `& ~0xf` and each write `rsp - 1` through `rsp - 11` goes through `put_guest()` (`access_ok()`).
- Leads produced: none.

## Class (b): Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`

- `do_vcpu_op()` (`domain.c:1616`): `domain_vcpu(d, vcpuid)` uses `array_index_nospec(vcpu_id, d->max_vcpus)` (`xen/include/xen/sched.h:1048`).
- `arch_set_info_guest()` (`domain.c:1288-1289`): `v->arch.pv.gdt_frames[i]` is indexed in the `v->is_initialised` branch (dom0-only `XEN_DOMCTL_setvcpucontext`) with `nr_gdt_frames <= 16`; `c.cmp->gdt_frames[i]` at line 1394 is compiled only for `CONFIG_COMPAT` and guarded by `is_pv_32bit_domain(d)` (`CONFIG_PV32` is disabled in `r43`).
- `paravirt_ctxt_switch_to()` (`domain.c:1954`) and `update_xen_slot_in_full_gdt()` (`domain.c:2002`): fixed compile-time indices (`root_table_offset(PERDOMAIN_VIRT_START)`, `FIRST_RESERVED_GDT_PAGE`).
- `vcpu_kick()` (`domain.c:2575`): `v->processor` is a Xen-managed pCPU index.
- Leads produced: none.

## Class (c): Guest memory reads/writes, double fetches, `__copy_*`, and `guest_handle_okay`

- `arch_set_info_guest()` (`domain.c:1090-1527`): operates on a private kernel buffer (`alloc_vcpu_guest_context()`) populated by a single `copy_from_guest()` in `default_initialise_vcpu()` (`xen/common/domain.c:1698`) or `do_domctl()` (`xen/common/domctl.c:613`). Note that across hypercall continuations (`-ERESTART`), `VCPUOP_initialise` re-executes `default_initialise_vcpu()` and performs a fresh `copy_from_guest()`, which allows a PV64 guest to change `ctrlreg[3]` between continuations (exploited in the state transition of `X43-0002-01`).
- `arch_initialise_vcpu()` (`domain.c:1538`): single `copy_from_guest(&ctxt, arg, 1)` into stack-local `struct vcpu_hvm_context`.
- `do_vcpu_op()` (`domain.c:1634-1640`): single `copy_from_guest(&area, arg, 1)` followed by `guest_handle_okay(area.addr.h, 1)` before storing `area.addr.h` via `update_vcpu_time_handle()`. Verified `access_ok()` (`xen/arch/x86/include/asm/x86_64/uaccess.h:47-52`) rejects `[1UL<<47, HYPERVISOR_VIRT_END)` for PV64 (`PERDOMAIN_ALT_VIRT_START` at PML4 slot 4 is only installed for `!is_pv_64bit_domain(d)` at `mm.c:1692`, so for PV64 it is ordinary guest VA space), and HVM uses `hvm_copy_to_guest_linear()`.
- `do_vcpu_op()` (`domain.c:1660-1666`): single `copy_from_guest(&area.addr.p, arg, 1)` before `map_guest_area()`, which verifies single-page containment, alignment, ownership, and `PGT_writable_page` (`xen/common/domain.c:1560-1588`).
- `do_vcpu_op()` (`domain.c:1687`): `copy_to_guest(arg, &cpu_id, 1)` (bounds-checked; dom0-only).
- `load_segments()` (`domain.c:1869-1879`): uses `put_guest()` (`put_guest_check` with `access_ok`), not `__put_guest()`.
- Leads produced: `X43-0002-01` (interacts with continuation re-fetch in `default_initialise_vcpu()`).

## Class (d): Locking, RCU, teardown races, and use-after-free

- `arch_set_info_guest()` (`domain.c:1352-1373`): `rspin_lock(&d->page_alloc_lock)` and `page_lock(page)` / `page_unlock(page)` are balanced on all exits (dom0 restore path only, `d != current->domain`). Callers hold `domain_lock(d)` (`default_initialise_vcpu`) or `domain_pause(d)` (`XEN_DOMCTL_setvcpucontext`).
- `arch_initialise_vcpu()` (`domain.c:1541-1543`): `domain_lock(d)` / `domain_unlock(d)` balanced around `v->is_initialised` and `arch_set_info_hvm_guest()`.
- `arch_vcpu_reset()` (`domain.c:1551-1565`): caller `vcpu_reset()` holds `vcpu_pause(v)` and `domain_lock(d)` (`xen/common/domain.c:1515-1516`).
- `time_area_populate()` (`domain.c:1568-1574`): runs inside `map_guest_area()` under `domain_lock(d)` (and `vcpu_pause(v)` when `v != current`).
- `update_vcpu_time_handle()` (`domain.c:1590-1603`): when `v != current`, trylocks `d->hypercall_deadlock_mutex`, calls `vcpu_pause(v)`, unlocks `d->hypercall_deadlock_mutex`, stores `v->arch.time_info_guest = h`, then calls `vcpu_unpause(v)`. Two remote vCPUs targeting the same `v` can pass `vcpu_pause(v)` concurrently and race on the unprotected 8-byte aligned pointer store `v->arch.time_info_guest = h` (missing `domain_lock(d)` compared to `map_guest_area()`), though `v` is paused throughout both stores and both `h` handles are already validated.
- `__context_switch()` (`domain.c:2055-2096`) and `context_switch()` (`domain.c:2114-2163`): remote `dirty_cpu` flushed with `FLUSH_VCPU_STATE` before touching `next`; IRQs disabled around `set_current(next)` and `__context_switch()`; `nd->dirty_cpumask` and `n->dirty_cpu` set before `ctxt_switch->to()` / `write_ptbase()`, `pd->dirty_cpumask` and `p->dirty_cpu` cleared after.
- `__sync_local_execstate()` (`domain.c:2188-2198`): `local_irq_save/restore` balanced around `curr_vcpu != current` check and `__context_switch()`.
- `relinquish_memory()` (`domain.c:2231, 2372`) and `domain_relinquish_resources()` (`domain.c:2502-2505`): `rspin_lock` / `nrspin_lock(&d->page_alloc_lock)` balanced on all paths; `domain_kill()` holds `domctl_lock` and has paused all vCPUs (`domain_pause(d)`).
- Leads produced: none.

## Class (e): Reference counts (`get_page`/`put_page`, `type_info`, `get_domain`/`put_domain`, `rcu_lock_domain`)

- `arch_set_info_guest()` (`domain.c:1410-1442`): `cr3_page` acquired at 1410 (`get_page_from_mfn`). On `cr3_page == v->arch.old_guest_table` (line 1414), it clears `v->arch.old_guest_table = NULL` and calls `put_page(cr3_page)` WITHOUT checking `!v->arch.old_guest_table_partial`, reusing a `PGT_partial` (partially demoted) page table as active `v->arch.guest_table` (`X43-0002-01`).
- `arch_set_info_guest()` (`domain.c:1447-1504`): assigns `v->arch.guest_table = pagetable_from_page(cr3_page)` (holding 1 general ref + 1 `PGT_root_page_table` type ref) BEFORE validating non-zero `c.nat->ctrlreg[1]`. Only `case -ERESTART:` (1463-1474) moves `v->arch.guest_table` to `v->arch.old_guest_table` and nulls `v->arch.guest_table`; `!cr3_page` (1453-1454) and `default:` (1475-1478) leave `v->arch.guest_table` set while returning `rc != 0` with `v->is_initialised == 0`. Line 1500 only puts the `ctrlreg[1]` page. A subsequent `VCPUOP_initialise` overwrites `v->arch.guest_table` at 1447, permanently leaking both references (`X43-0002-02`).
- `arch_set_info_guest()` (`domain.c:1438-1439, 1476-1477`): checks `cr3_page == current->arch.old_guest_table` on `default:` error to avoid double-putting a page whose general reference was transferred to `current->arch.old_guest_table`.
- `relinquish_memory()` (`domain.c:2236-2360`): checked general and type references for `_PGT_pinned` (`-EINTR`, `-ERESTART`, `0`), `put_page_alloc_ref()`, and `devalidate_page()` (`0`, `-EINTR`, `-ERESTART`). Observed that at lines 2312-2319 (`case -EINTR:`), if `x & PGT_partial` were ever true when `devalidate_page()` returned `-EINTR`, line 2314 sets `PGT_validated` and line 2316 calls `put_page(page)` without decrementing `type_info`; however, verified against `demote_l[234]_table()` (`mm.c:1866-2003`) and `_put_page_type()` (`mm.c:2787-2893`) that `-EINTR` from `devalidate_page()` requires concurrent `type_info` `cmpxchg`/`PGT_locked` contention on a dying domain whose vCPUs are all paused (`page_lock()` callers in `arch/x86` cannot target a dying domain's page tables from an untrusted guest).
- `domain_relinquish_resources()` (`domain.c:2449-2450, 2496-2497`): `put_domain(parent)` is under `#ifdef CONFIG_MEM_SHARING` (disabled in `r43`); `pirq_eoi_map` unmaps and calls `put_page_and_type()` once before clearing to `NULL`.
- Leads produced: `X43-0002-01`, `X43-0002-02`.

## Class (f): Error paths leaving state half-updated

- `arch_set_info_guest()` (`domain.c:1447-1504`): leaves `v->arch.guest_table` populated and `_VPF_in_reset` set on non-restart `ctrlreg[1]` failure while returning an error with `v->is_initialised == 0` (`X43-0002-02`).
- `arch_set_info_guest()` (`domain.c:1184-1297, 1379`): mutates `v->arch.pv.vgc_flags`, `v->arch.flags`, FPU state (`vcpu_setup_fpu`), `user_regs`, `trap_ctxt`, `iopl`, `eflags`, `ldt_ents`/`ldt_base`, `kernel_ss`/`sp`, `ctrlreg`, callbacks, and debug registers before validation checks at lines 1221 (`vm_assist`), 1247 (`nr_gdt_frames`), 1252 (`ctrlreg[1]`), 1295 (`-EOPNOTSUPP`), 1383, 1399 (`pv_set_gdt`), and 1503. For `!v->is_initialised` (guest `VCPUOP_initialise`), `v` cannot run (`VCPUOP_up` requires `v->is_initialised`) and a subsequent successful `VCPUOP_initialise` overwrites these fields; `v->vcpu_id == 0` (`d->vm_assist` at line 1379) is already initialized before guest start. For `v->is_initialised == 1`, only dom0 (`XEN_DOMCTL_setvcpucontext`) reaches lines 1221/1247/1295.
- `arch_set_info_guest()` (`domain.c:1402, 1503`): leaves `_VPF_in_reset` set when `ctrlreg[3]` or `ctrlreg[1]` fails; verified `_VPF_in_reset` is cleared on the next successful `arch_set_info_guest()` (1506) and prevents `v` from running while `!v->is_initialised`.
- `domain_relinquish_resources()` (`domain.c:2473-2482`): if `vcpu_destroy_pagetables(v)` returns `-ERESTART` for vCPU `k`, continuation re-runs the `for_each_vcpu` loop from vCPU 0; verified `vcpu_destroy_pagetables()`, `unmap_guest_area()`, and `vpmu_destroy()` (`vpmu_cleanup()` + `put_vpmu()`) are all idempotent, as are `pit_deinit()` and `hvm_domain_relinquish_resources()` after `PROG_done`.
- Leads produced: `X43-0002-02`.

## Class (g): Hypercall continuations and preemption

- `arch_set_info_guest()` (`domain.c:1354-1376`): dom0-only `m2p_strict` restore loop checks `hypercall_preempt_check()` every 256 pages and rotates `d->page_list`.
- `arch_set_info_guest()` (`domain.c:1382, 1414-1474`): uses `put_old_guest_table()` and `get_page_type_preemptible()`, returning `-ERESTART` to `common_vcpu_op()` (`xen/common/domain.c:1862-1864`, `"iih"` continuation). Because continuation re-fetches `ctxt` from guest memory, changing `ctrlreg[3]` away from `v->arch.old_guest_table` and back after a preempted `put_old_guest_table(v)` reaches line 1414 with `v->arch.old_guest_table_partial == true` (`X43-0002-01`).
- `update_vcpu_time_handle()` (`domain.c:1592-1593`) and `do_vcpu_op()` (`domain.c:1641-1643, 1667-1669`): `"iih"` continuation matches `(int cmd, unsigned int vcpuid, XEN_GUEST_HANDLE_PARAM(void) arg)`. No guest-controlled counter stored in continuation args.
- `relinquish_memory()` (`domain.c:2361-2365`): checks `hypercall_preempt_check()` per page and keeps progress in `list` vs `d->arch.relmem_list`.
- `domain_relinquish_resources()` (`domain.c:2388-2538`): `PROGRESS()` markers keep state in `d->arch.rel_priv` outside all loops.
- Leads produced: `X43-0002-01`.

## Class (h): `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, and `panic()`

- `load_segments()` (`domain.c:1844, 1880`): `domain_crash(n->domain, ...)` crashes only the offending PV guest domain when its failsafe callback stack cannot be written.
- `__context_switch()` (`domain.c:2039, 2040, 2044, 2065`): `ASSERT()`s are compiled out (`CONFIG_DEBUG` is off); `BUG()` at line 2065 fires only if `set_xcr0(n->arch.xcr0 ?: XSTATE_FP_SSE)` fails, and verified all guest writers to `v->arch.xcr0` (`handle_xsetbv()` at `xstate.c:975`) validate against host/domain `xcr0` policy first.
- `context_switch()` (`domain.c:2108, 2109, 2118`), `__sync_local_execstate()` (`domain.c:2194`), `sync_vcpu_execstate()` (`domain.c:2219`), `relinquish_memory()` (`domain.c:2269`): debug-only `ASSERT()`s on internal scheduler/teardown invariants.
- `relinquish_memory()` (`domain.c:2282, 2346`): `BUG()` on unexpected error codes from `put_page_and_type_preemptible()` or `devalidate_page()` (only `0`, `-EINTR`, `-ERESTART` are returned for L2/L3/L4 tables).
- `domain_relinquish_resources()` (`domain.c:2381, 2537`): `BUG_ON(!cpumask_empty(d->dirty_cpumask))` is satisfied by `domain_pause(d)` in `domain_kill()`; `default: BUG()` at 2537 covers impossible `d->arch.rel_priv` enum values.
- Indirect `BUG_ON`: `X43-0002-01` installs a `PGT_partial` page into `v->arch.guest_table`, which triggers `BUG_ON((x & PGT_partial) || ...)` in `_put_page_type()` (`xen/arch/x86/mm.c:2815`) when `v->arch.guest_table` is subsequently replaced or destroyed.
- Leads produced: `X43-0002-01` (downstream `BUG_ON` in `_put_page_type()`).

## Class (i): Uninitialized data copied to a guest

- `time_area_populate()` (`domain.c:1573`) -> `force_update_secondary_system_time()` -> `collect_time_info()` (`xen/arch/x86/time.c:1568`): `memset(u, 0, sizeof(*u))` zeroes the entire `struct vcpu_time_info` before copying to guest memory.
- `do_vcpu_op()` (`domain.c:1676-1687`): `struct vcpu_get_physid` contains only a single `uint64_t phys_id` (no padding), fully assigned before `copy_to_guest()` (and dom0-only).
- `load_segments()` (`domain.c:1869-1879`): writes explicit 64-bit register values (`ss`, `rsp`, `rflags`, `cs_and_mask`, `rip`, `gs`, `fs`, `es`, `ds`, `r11`, `rcx`) individually via `put_guest()`, with no uninitialized padding bytes.
- `_update_runstate_area()` (`domain.c:1967`): delegates to `update_runstate_area()` (`xen/common/domain.c:1714`).
- Leads produced: none.

## Class (j): 32-bit compat translation, PV vs HVM vs PVH differences, and other vCPUs

- `CONFIG_PV32` is disabled in `r43` `xen/.config`, so `is_pv_32bit_domain()` / `is_pv_32bit_vcpu()` are compile-time false; all PV32 compat branches in `arch_set_info_guest()`, `load_segments()`, `save_segments()`, and `update_xen_slot_in_full_gdt()` are inactive.
- `CONFIG_COMPAT=y` is enabled for 32-bit HVM guests: `compat_vcpu_op()` (`xen/arch/x86/x86_64/domain.c:100-125`) validates `area.addr.h.c == area.addr.p` and `compat_handle_okay()` before calling `update_vcpu_time_handle()`, and forwards `VCPUOP_send_nmi`, `VCPUOP_get_physid`, and `VCPUOP_register_vcpu_time_phys_area` to `do_vcpu_op()` (where `area.addr.p` is `uint64_t` and `struct vcpu_time_info` has identical 32/64-bit layout).
- PV vs HVM/PVH: `arch_initialise_vcpu()` (`domain.c:1533-1546`) routes HVM/PVH to `arch_set_info_hvm_guest()` and PV64 to `default_initialise_vcpu()` -> `arch_set_info_guest()`. Both `X43-0002-01` and `X43-0002-02` are strictly in the PV64 path of `arch_set_info_guest()` targeting an uninitialized secondary vCPU (`v != current`, `!v->is_initialised`).
- Other vCPUs: `update_vcpu_time_handle()` pauses remote target `v`, `do_vcpu_op(VCPUOP_register_vcpu_time_phys_area)` rejects `v != current` with `-EXDEV`, `arch_vcpu_reset()` runs under `vcpu_pause(v)` + `domain_lock(d)`, and `arch_set_info_guest()` runs on target `v` under `domain_lock(d)` while `current` is another vCPU of `d`.
- Leads produced: `X43-0002-01`, `X43-0002-02`.

## Class (k): XSM privilege checks

- `CONFIG_XSM` is disabled in `r43` `xen/.config`; `xen/include/xsm/dummy.h` governs.
- `XEN_DOMCTL_setvcpucontext` and `XEN_DOMCTL_destroydomain` fall into `xsm_domctl()` `default:` -> `XSM_PRIV` (`dummy.h:170-171`), unreachable by stub domains (`XSM_DM_PRIV`) or driver domains.
- `XEN_SYSCTL_debug_keys` (`arch_dump_domain_info`, `arch_dump_vcpu_info`) requires `XSM_PRIV` (`dummy.h:178`).
- `do_vcpu_op()` operates only on `current->domain` (`domain.c:1613`), and `VCPUOP_get_physid` additionally checks `is_hwdom_pinned_vcpu(v)` (`domain.c:1679`).
- Leads produced: none.

## Class (l): Chunk XSA history re-check

Checked `xsa-history.tsv` (35 historical XSAs touching `xen/arch/x86/domain.c`) and the two Qubes `release4.3` patches modifying this chunk (`0513-xsa552-4.19-1.patch` and `0514-xsa552-4.19-2.patch`):

- **XSA-552 (`0513`, `0514` — `update_vcpu_time_handle` 1585-1608, `do_vcpu_op` 1640-1643, 1655-1658)**: verified both fixes are applied in `r43`. `VCPUOP_register_vcpu_time_phys_area` rejects `v != current` with `-EXDEV` (1655-1657), and `VCPUOP_register_vcpu_time_memory_area` calls `update_vcpu_time_handle()`, which pauses remote `v` via `hypercall_deadlock_mutex` + `vcpu_pause(v)` and only calls `force_update_vcpu_system_time(v)` when `v == current`. Minor note: two remote vCPUs targeting the same `v` do not take `domain_lock(d)` around `v->arch.time_info_guest = h` (1600), unlike `map_guest_area()`, though `h` is a single aligned 8-byte validated handle and `v` stays paused.
- **XSA-299 (`c40b33d726`, `bf656e02d8`) & XSA-310 (`66bdc16aee`) — `old_guest_table_partial` and `PGT_partial` refcounting in `arch_set_info_guest()` and `relinquish_memory()`**:
  - XSA-299 added `v->arch.old_guest_table_partial = false` at `domain.c:1472` (`case -ERESTART:` on `ctrlreg[1]`), but left the reuse check at `domain.c:1414` (`else if ( cr3_page == v->arch.old_guest_table )`) without checking `!v->arch.old_guest_table_partial` (`X43-0002-01`) and left non-restart `ctrlreg[1]` failure paths at `domain.c:1447-1504` without rolling back `v->arch.guest_table` (`X43-0002-02`).
  - Checked XSA-299/XSA-310 fixes in `relinquish_memory()` (`domain.c:2243-2355`): `_PGT_pinned` re-setting on `-EINTR` vs `put_page()` on `-ERESTART` and `type_info++` before `PGT_partial` on `-ERESTART` are present in `r43`.
- **XSA-444 (`dc9d9aa62d`, DR0-3 breakpoint auditing in `arch_set_info_guest:1125-1127`)**: `breakpoint_addr_ok()` checks all 4 DRs before `set_debugreg()`.
- **XSA-404/407/422/455/456/479 (speculation controls and IBPB in `context_switch:2156-2162`)**: `opt_ibpb_ctxt_switch` -> `spec_ctrl_new_guest_context()` and `info->scf` update are present before `reset_stack_and_call_ind()`.
- **XSA-240/253/254/256/273/277/293/296/348/410/534/548**: verified corresponding fixes (`pv_fixup_guest_cr4`, `x86_adj_dr*_rsvd`, `is_canonical_address`, `__addr_ok(ldt_base)`, `TF_kernel_mode` PV64-only check, `put_old_guest_table(current)` before `get_page_type_preemptible`, `paging_teardown` preemption, `load_segments` failsafe checks) are intact in `r43`.
- Leads produced: `X43-0002-01`, `X43-0002-02`.

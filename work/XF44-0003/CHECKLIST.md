# Bug-Class Checklist: X44-0003 (`xen/arch/x86/domain.c:1111-2440`)

## Scope verification (`scope.tsv`)

- `scope.tsv` lists `xen/arch/x86/domain.c` in class `G` with the generic G01 reachability note: "hypercall entry and dispatch, vcpu_op, sched_op, physdev_op, xen_version, multicall, the domctl subset a stub domain may use on its target (XSM_DM_PRIV), and the guest-memory copy helpers".
- Verified against `r44` (`xen/arch/x86/domain.c:1111-2440`): class `G` matches the code because HVM, PVH, PV64 stub domains, and driver domains reach `do_vcpu_op` (`__HYPERVISOR_vcpu_op`), `arch_initialise_vcpu`, `time_area_populate`, context-switch functions, and `relinquish_memory`; HVM/PVH domains also reach `arch_vcpu_reset` via vLAPIC INIT/SIPI (`xen/arch/x86/hvm/vlapic.c:291`) and ACPI S3 (`xen/arch/x86/hvm/hvm.c:4060`).
- Two inaccuracies in the `scope.tsv` reachability note for this file:
  1. `xen/arch/x86/domain.c` implements `do_vcpu_op` and arch domain/vCPU lifecycle and context-switch helpers, not `sched_op`, `physdev_op`, `xen_version`, `multicall`, `domctl`, or guest-memory copy helpers.
  2. `XEN_DOMCTL_setvcpucontext` (`xen/common/domctl.c:645`, calling `arch_set_info_guest`) is gated by `XSM_PRIV` in `xsm_domctl` (`xen/include/xsm/dummy.h:154,173`), not `XSM_DM_PRIV`; a stub domain cannot reach `arch_set_info_guest` via `do_domctl` on its target. A PV64 domain reaches `arch_set_info_guest` only via `VCPUOP_initialise` on an uninitialised vCPU (`!v->is_initialised`), and under Qubes defaults `libxl` sets `dm_config->b_info.max_vcpus = 1` for PV64 stub domains (`tools/libs/light/libxl_dm.c:2085`), so vCPU 0 is already initialised by the toolstack.

## Class-by-class pass

### a. Sizes, counts, and indices from a guest
- Checked `arch_set_info_guest` (`domain.c:1157-1159` `ARRAY_SIZE(v->arch.dr)`, `1187` `ARRAY_SIZE(c.nat->trap_ctxt)`, `1214` `ARRAY_SIZE(c.cmp->trap_ctxt)`, `1232-1234` `ldt_base` page alignment and `ldt_ents <= 8192`, `1341-1343` `nr_gdt_frames = DIV_ROUND_UP(c(gdt_ents), 512)`, `1383` and `1488` `nr_gdt_frames <= ARRAY_SIZE(v->arch.pv.gdt_frames)`, `1396` `ARRAY_SIZE(v->arch.pv.ctrlreg)`).
  - Observed at `domain.c:1341-1343`: `c.nat->gdt_ents` is 64-bit `unsigned long` (`xen/include/public/arch-x86/xen.h:188`) while `nr_gdt_frames` is 32-bit `unsigned int`. Values `>= 0xfffffffffffffe01UL` wrap `DIV_ROUND_UP`, and values like `(512UL << 32) | k` truncate `nr_gdt_frames` to 32 bits; however `pv_set_gdt` (`xen/arch/x86/pv/descriptor-tables.c:73-83`) receives `unsigned int entries` and re-checks `entries > FIRST_RESERVED_GDT_ENTRY` (7168) before using `entries` to compute `nr_frames`, preventing out-of-bounds access.
- Checked `do_vcpu_op` (`domain.c:1678` `domain_vcpu(d, vcpuid)` bounds check against `d->max_vcpus`; `1742` `x86_cpu_to_apicid[v->vcpu_id]` gated by `is_hwdom_pinned_vcpu(v)` at `1738`).
- Checked `load_segments` (`domain.c:1867-1869` `rsp` alignment `& ~0xf` and `rsp - 1..11` passed individually to checked `put_guest`; `1829` `ldt_ents <= 8192` guarantees `ldt_ents * 8 - 1 <= 65535` in `svm_load_segs`).
- Leads produced: none.

### b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked every array indexing site in `domain.c:1111-2440`:
  - `do_vcpu_op` (`domain.c:1678`): `domain_vcpu(d, vcpuid)` (`xen/include/xen/sched.h:1091-1097`) applies `array_index_nospec(vcpu_id, d->max_vcpus)` before indexing `d->vcpu[idx]`.
  - `do_vcpu_op` (`domain.c:1742`): `x86_cpu_to_apicid[v->vcpu_id]` is reached only when `is_hwdom_pinned_vcpu(v)` (hardware domain dom0 only).
  - `arch_set_info_guest` (`domain.c:1158, 1189, 1191, 1215, 1322, 1384, 1397, 1426, 1489`): all loop indices iterate up to fixed `ARRAY_SIZE(...)` or `nr_gdt_frames <= 16` over stack/heap-copied structures rather than guest-chosen offsets.
  - `paravirt_ctxt_switch_to` (`domain.c:2018`): constant `root_table_offset(PERDOMAIN_VIRT_START)`.
  - `__sync_local_execstate` (`domain.c:2260`): `idle_vcpu[smp_processor_id()]`.
- Leads produced: none.

### c. Guest memory read twice (double fetch) and guest handle copy checks
- Checked `arch_set_info_guest` via `default_initialise_vcpu` (`xen/common/domain.c:2000`) and `compat_vcpu_op` (`xen/common/compat/domain.c:75`): each invocation copies `struct vcpu_guest_context` once into a private heap allocation, preventing concurrent double fetch within one hypercall attempt. Across `-ERESTART` hypercall continuations (`xen/common/domain.c:2165`), `default_initialise_vcpu` re-fetches `*arg` from guest memory on each retry, so a concurrent vCPU or shared-memory writer can change `c.nat->ctrlreg[3]` between continuations, enabling the state transition in `X44-0003-01`.
- Checked `arch_initialise_vcpu` (`domain.c:1634`): `copy_from_guest(&ctxt, arg, 1)` copies once into private stack storage.
- Checked `do_vcpu_op` (`domain.c:1684` `guest_handle_is_null(arg)`, `1696` `copy_from_guest(&area, arg, 1)`, `1699` `guest_handle_okay(area.addr.h, 1)`, `1719` `copy_from_guest(&area.addr.p, arg, 1)`, `1746` `copy_to_guest(arg, &cpu_id, 1)`).
- Checked `load_segments` (`domain.c:1891-1903, 1929-1939`): uses checked `put_guest()` (`put_guest_check` with `access_ok`) for every failsafe frame write and calls `domain_crash()` on any fault.
- Leads produced: `X44-0003-01`.

### d. Locking, RCU, teardown races, and use-after-free
- Checked `do_vcpu_op` (`domain.c:1691-1708`): `VCPUOP_register_vcpu_time_memory_area` writes `v->arch.time_info_guest` and calls `force_update_vcpu_system_time(v)` without requiring `v == current`, without pausing `v`, and without holding `domain_lock(d)`. Inside `update_secondary_system_time(v, &_u)` (`xen/arch/x86/time.c:1807-1814`), `v->arch.time_guest_area.map` is read and dereferenced via `write_time_guest_area(map, u)` with no lock, racing with a concurrent `VCPUOP_register_vcpu_time_phys_area` (`map_guest_area` -> `unmap_domain_page_global` + `put_page_and_type` at `xen/common/domain.c:1953-1954`) which pauses only `v` (if `v != current`), not the calling vCPU in `VCPUOP_register_vcpu_time_memory_area`.
- Checked `arch_initialise_vcpu` (`domain.c:1637-1639`): holds `domain_lock(d)` around `v->is_initialised` check and `arch_set_info_hvm_guest`.
- Checked `arch_vcpu_reset` (`domain.c:1647-1661`): caller `vcpu_reset` (`xen/common/domain.c:1820-1821`) pauses `v` and holds `domain_lock(d)`; `vcpu_end_shutdown_deferral` takes leaf lock `d->shutdown_lock`.
- Checked `time_area_populate` (`domain.c:1664-1670`): invoked by `map_guest_area` with `v` paused (if `v != current`) and `domain_lock(d)` held.
- Checked `context_switch` (`domain.c:2167-2242`), `__context_switch` (`2097-2165`), `__sync_local_execstate` (`2249-2267`), `sync_vcpu_execstate` (`2274-2287`): `dirty_cpumask` and `dirty_cpu` updates surround `ctxt_switch->to` and `write_ptbase`; remote `dirty_cpu` is synced via `FLUSH_VCPU_STATE` IPI; local IRQ masking protects `__context_switch` and `__sync_local_execstate`.
- Checked `relinquish_memory` (`domain.c:2289-2440`): holds recursive `rspin_lock(&d->page_alloc_lock)` and re-adds `page` to `relmem_list` before `put_page(page)`.
- Leads produced: `X44-0003-03`.

### e. Reference counts (pages, page types, domains, grants)
- Checked `arch_set_info_guest` (`domain.c:1477-1600`):
  - At `domain.c:1509-1513`: when `cr3_page == v->arch.old_guest_table`, `v->arch.old_guest_table` is cleared and `cr3_page` is installed directly into `v->arch.guest_table` (`domain.c:1543`) without checking `!v->arch.old_guest_table_partial`. If `put_old_guest_table(v)` at line 1517 was previously preempted (`-ERESTART`), `v->arch.old_guest_table_partial` is `true` and `cr3_page` holds `PGT_partial` (not `PGT_validated`), with its extra `get_page_light` general reference and already-demoted upper L4 slots whose L3/L2/L1 children have had their type and general refs dropped while the L4Es remain live in memory.
  - At `domain.c:1543-1600`: after `v->arch.guest_table = pagetable_from_page(cr3_page)` stores the validated kernel L4 page (holding 1 general ref + 1 `PGT_l4_page_table` type ref), failure of `c.nat->ctrlreg[1]` with any non-`-ERESTART` error (`!cr3_page` at line 1550 or `default:` at line 1571) exits at lines 1594-1600 without releasing or saving `v->arch.guest_table`, while leaving `v->is_initialised == 0`. A subsequent `VCPUOP_initialise` overwrites `v->arch.guest_table` at line 1543 without dropping the earlier page's general and type refs.
  - Checked `pv_set_gdt` / `pv_destroy_gdt` (`domain.c:1482, 1598`): `pv_set_gdt` rolls back on failure and line 1598 calls `pv_destroy_gdt(v)` on error.
  - Checked `current->arch.old_guest_table` handling (`domain.c:1477, 1534-1535, 1572-1573`): prevents double `put_page` when `_get_page_type` transferred the general ref to `current->arch.old_guest_table`.
- Checked `relinquish_memory` (`domain.c:2289-2440`): balanced `get_page`, `put_page_and_type_preemptible` (`-EINTR` re-sets `_PGT_pinned`; `-ERESTART` drops pinned general ref via `put_page`), `put_page_alloc_ref`, `devalidate_page` (`PGT_partial` type ref and general ref adjustments at `2381-2383, 2404-2418`), and final `put_page` (`2425`). Verified `d->xenpage_list` pages are pinned as `PGT_none`/`PGT_writable_page` in `share_xen_page_with_guest` (`xen/arch/x86/mm.c:494-496`) and cannot become L2/L3/L4 page tables.
- Leads produced: `X44-0003-01`, `X44-0003-02`.

### f. Error paths leaving state half-updated
- Checked `arch_set_info_guest` (`domain.c:1236-1600`):
  - On non-`-ERESTART` failure in `c.nat->ctrlreg[1]` (`domain.c:1549-1580, 1594-1600`), `v->arch.guest_table` remains populated with a refcounted L4 page (`X44-0003-02`) and `_VPF_in_reset` (`1497`) remains set while `v->is_initialised == 0`.
  - Earlier writes (`v->arch.pv.vgc_flags`, `v->arch.flags`, FPU state, `v->arch.user_regs`, `v->arch.pv.*`) occur before validation checks at lines `1316`, `1342`, `1347`, `1390`, `1470`, `1478`, `1494`, `1594`; for `VCPUOP_initialise` (`v->is_initialised == 0`), `v` cannot run until a subsequent successful call overwrites those fields, and the `v->is_initialised == 1` branch (`1355-1392`) is reachable only via dom0 `XEN_DOMCTL_setvcpucontext` (`XSM_PRIV`).
- Checked `arch_vcpu_reset` (`domain.c:1647-1661`): if `vcpu_destroy_pagetables` returns `-ERESTART`, `vcpu_reset` keeps `_VPF_in_reset` set until completion.
- Checked `do_vcpu_op` (`domain.c:1672-1759`): `VCPUOP_register_vcpu_time_memory_area` commits `v->arch.time_info_guest` only after `copy_from_guest` and `guest_handle_okay` succeed.
- Leads produced: `X44-0003-02`.

### g. Hypercall continuations and preemption
- Checked `arch_set_info_guest` (`domain.c:1440-1472` `m2p_strict` loop checks `hypercall_preempt_check()` every 256 pages, dom0-only `d != current->domain`; `1477` `put_old_guest_table(current)` propagates `-ERESTART`; `1517` `put_old_guest_table(v)` propagates `-ERESTART`; `1519` and `1553` `get_page_type_preemptible` map `-EINTR` to `-ERESTART`; callers `common_vcpu_op:2164`, `compat_vcpu_op:88`, `domctl.c:648` create continuations). Checked interaction of continuation restart with `v->arch.old_guest_table` at `1509` (`X44-0003-01`).
- Checked `do_vcpu_op` (`domain.c:1726-1728`): `VCPUOP_register_vcpu_time_phys_area` propagates `-ERESTART` from `map_guest_area` via `hypercall_create_continuation(__HYPERVISOR_vcpu_op, "iih", cmd, vcpuid, arg)`.
- Checked `relinquish_memory` (`domain.c:2310, 2374, 2427`): checks `hypercall_preempt_check()` on every page and returns `-ERESTART` cleanly from both unpinning and `devalidate_page`.
- Leads produced: `X44-0003-01`.

### h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, and `panic()` paths
- Checked every occurrence in `domain.c:1111-2440`:
  - `load_segments` (`domain.c:1904, 1940`): `domain_crash(n->domain, ...)` on guest failsafe stack fault (crashes only the offending domain, not the host).
  - `update_xen_slot_in_full_gdt` (`domain.c:2066`): `ASSERT(per_cpu(gdt_l1e, cpu).l1)` — boot invariant.
  - `__context_switch` (`domain.c:2105, 2106, 2110` ASSERTs; `2131` `if ( !set_xcr0(n->arch.xcr0 ?: XSTATE_FP_SSE) ) BUG();` — `n->arch.xcr0` is validated before storing).
  - `context_switch` (`domain.c:2174, 2175, 2184` ASSERTs — scheduler invariants).
  - `__sync_local_execstate` (`domain.c:2260` ASSERT), `sync_vcpu_execstate` (`2285` ASSERT).
  - `relinquish_memory` (`domain.c:2335` ASSERT; `2348` and `2412` `BUG()` — `put_page_and_type_preemptible` and `devalidate_page` return only `0`, `-EINTR`, `-ERESTART` for page-table types).
- Checked callee `BUG_ON` reachable from `arch_set_info_guest`: installing a `PGT_partial` page into `v->arch.guest_table` via `domain.c:1509` triggers release-build `BUG_ON((x & PGT_partial) || ...)` in `_put_page_type` (`xen/arch/x86/mm.c:2814`) when `v` switches CR3 (`new_guest_cr3`) or `d` is destroyed (`vcpu_destroy_pagetables`).
- Leads produced: `X44-0003-01`.

### i. Data copied to a guest without full initialisation (padding, partial structs)
- Checked `do_vcpu_op` (`domain.c:1735-1746`): `struct vcpu_get_physid` contains a single `uint64_t phys_id` field with no padding (and is dom0-only via `is_hwdom_pinned_vcpu`).
- Checked `time_area_populate` (`domain.c:1669`) -> `force_update_secondary_system_time` -> `collect_time_info` (`xen/arch/x86/time.c:1696`): calls `memset(u, 0, sizeof(*u))` before populating fields, zeroing `pad0` and `pad1[2]`.
- Checked `_update_runstate_area` (`domain.c:2029`) -> `update_runstate_area` (`xen/common/domain.c:2021`): copies `v->runstate` (allocated zeroed, 64-bit aligned fields).
- Checked `load_segments` (`domain.c:1891-1903, 1929-1939`): writes explicit register/selector values onto the guest stack with `put_guest`, no uninitialised struct padding.
- Leads produced: none.

### j. 32-bit compat translation, PV/HVM/PVH differences, and other-vCPU state
- Checked `CONFIG_PV32` is disabled in Qubes `r44` (`# CONFIG_PV32 is not set`), while `CONFIG_COMPAT=y` is enabled (used for 32-bit HVM hypercalls via `compat_vcpu_op`).
- Checked `arch_set_info_guest` (`domain.c:1112-1119` `CHECK_FIELD_` for `fpu_ctxt`, `1139` `compat = is_pv_32bit_domain(d)` always `false` under Qubes config; `1319-1331` HVM path reachable only via dom0 `XEN_DOMCTL_setvcpucontext` because `arch_initialise_vcpu` routes HVM to `arch_set_info_hvm_guest`; PV64 path reachable via `VCPUOP_initialise` on other vCPUs of the same domain).
- Checked `do_vcpu_op` (`domain.c:1691-1708`) and its 32-bit compat counterpart `compat_vcpu_op` (`xen/arch/x86/x86_64/domain.c:96-114`): both permit targeting another vCPU (`v != current`) for `VCPUOP_register_vcpu_time_memory_area` and invoke `force_update_vcpu_system_time(v)` without synchronization (`X44-0003-03`).
- Checked `load_segments` / `save_segments` (`domain.c:1825, 1848, 1980-1989`): checked native vs FRED GS swap logic and SVM `vmload` path.
- Leads produced: `X44-0003-01`, `X44-0003-02`, `X44-0003-03`.

### k. XSM checks for stub domains and driver domains
- Checked `do_vcpu_op` (`domain.c:1672`): operates exclusively on `current->domain` (`domain_vcpu(current->domain, vcpuid)`), so a stub domain or driver domain can target only its own vCPUs; `VCPUOP_get_physid` additionally checks `is_hwdom_pinned_vcpu(v)` (`is_hardware_domain(v->domain)`).
- Checked `XEN_DOMCTL_setvcpucontext` (`xen/common/domctl.c:605-655` -> `arch_set_info_guest` / `vcpu_reset`): gated by `xsm_domctl` with `XSM_PRIV` (`xen/include/xsm/dummy.h:154,173`), unreachable by stub domains (`XSM_DM_PRIV`) or driver domains.
- Leads produced: none.

### l. Chunk XSA history (`xsa-history.tsv`) and fix completeness
- Reviewed all 35 XSAs listed in `xsa-history.tsv` for `xen/arch/x86/domain.c`: XSA-7, XSA-9, XSA-12, XSA-45, XSA-58, XSA-67, XSA-77, XSA-97, XSA-111, XSA-163, XSA-165, XSA-193, XSA-222, XSA-240, XSA-253, XSA-254, XSA-256, XSA-273, XSA-277, XSA-293, XSA-296, XSA-299, XSA-310, XSA-348, XSA-404, XSA-407, XSA-410, XSA-422, XSA-444, XSA-455, XSA-456, XSA-479, XSA-534, XSA-548, XSA-552.
- Checked fixes in this chunk's line range (`1111-2440`):
  - XSA-7 / XSA-9 / XSA-193 (canonical checks on callbacks, FS/GS bases, LDT, RIP/RSP): present at `domain.c:1171-1195`.
  - XSA-12 / XSA-444 (debug register auditing and late commit in `arch_set_info_guest`): present at `domain.c:1150-1159, 1420-1428`.
  - XSA-67 / XSA-293 / XSA-404 / XSA-407 / XSA-422 / XSA-455 / XSA-456 (FSGSBASE, CR4 handling, IBPB/SCF/reset-stack context switch): present at `domain.c:1418, 1848-1860, 1980-1989, 2222-2228, 2241`.
  - XSA-299 (`c40b33d726`, `old_guest_table_partial` in `arch_set_info_guest`) and XSA-45 / XSA-58 / XSA-310 (preemptible pagetable teardown and `relinquish_memory`): `relinquish_memory` (`2289-2440`) handles `PGT_pinned`/`PGT_partial` properly, **but** the XSA-299 fix in `arch_set_info_guest` (`domain.c:1509-1575`) is incomplete: line 1509 reuses `v->arch.old_guest_table` without checking `!v->arch.old_guest_table_partial` (`X44-0003-01`), and the `c.nat->ctrlreg[1]` non-`-ERESTART` error paths (`1549-1575, 1594-1600`) leave `v->arch.guest_table` populated while `v->is_initialised == 0` (`X44-0003-02`).
  - XSA-552 (remote `VCPUOP_register_vcpu_time_memory_area` race with `time_guest_area`): patched in `r43` (4.19.6-9 patches `0513`/`0514`), **still unpatched in `r44`** (`domain.c:1691-1708`, `X44-0003-03`).
- Leads produced: `X44-0003-01`, `X44-0003-02`, `X44-0003-03`.

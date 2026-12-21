# Bug-Class Checklist for X44-0027

Files reviewed: `xen/arch/x86/cpu/vpmu.c:1-872` and `xen/arch/x86/cpu/vpmu_amd.c:1-599` (tree `r44`, 43 functions).

## a. Sizes, counts, and indices from a guest
- Checked `pvpmu_init` (`vpmu.c:572-575`) and `pvpmu_finish` (`vpmu.c:620-623`): `params->vcpu` (`uint32_t`) is compared against `d->max_vcpus` before indexing `d->vcpu[params->vcpu]`. No integer overflow or signedness issue architecturally, but speculative bounds-check bypass is missing (see class b).
- Checked `choose_hwdom_vcpu` (`vpmu.c:155-160`): guards `hardware_domain->max_vcpus == 0` before `% hardware_domain->max_vcpus` (host-owned values only).
- Checked `common_init` (`vpmu_amd.c:539-547`): checks `sizeof(struct xen_pmu_data) + 2 * sizeof(uint64_t) * num_counters > PAGE_SIZE`; `num_counters` is at most `F15H_NUM_COUNTERS` (6), and `amd.regs` starts at offset 104 within `struct xen_pmu_data`, using 96 bytes (ends at offset 200 <= 224 <= 4096).
- Checked `get_pmu_reg_type` (`vpmu_amd.c:91-117`) and `amd_vpmu_do_wrmsr` (`vpmu_amd.c:348-352,392`): `get_pmu_reg_type` returns `idx` in `0..5` for `MSR_AMD_FAM15H_EVNTSEL0..PERFCTR5` without checking `idx < num_counters` or `k7_counters_mirrored`. On AMD Family `0x10`/`0x12`/`0x14`/`0x16` (`num_counters == 4`), `ctrl_rsvd[4..5]` is uninitialized (`0`, though within `MAX_NUM_COUNTERS == 6` array bounds), and both `amd_vpmu_do_wrmsr` (`vpmu_amd.c:392`) and `amd_vpmu_do_rdmsr` (`vpmu_amd.c:409`) execute raw `wrmsrl`/`rdmsrl` on non-existent Fam15h MSRs. Also `amd_vpmu_do_wrmsr` never checks `type < 0`.
- Checked `amd_vpmu_load` (`vpmu_amd.c:231-232`) and `amd_vpmu_save` (`vpmu_amd.c:306-307`): `memcpy` sizes use `2 * num_counters * sizeof(ctxt->regs[0])` (`<= 96` bytes), matching `xmalloc_flex_struct(struct xen_pmu_amd_ctxt, regs, 2 * num_counters)` in `amd_vpmu_initialise` (`vpmu_amd.c:475-476`).
- Leads produced: `X44-0027-08`.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked every guest-indexed array access in both files against `xen/include/xen/sched.h:1091` (`domain_vcpu`, which applies `array_index_nospec(vcpu_id, d->max_vcpus)`):
  - `pvpmu_init` (`vpmu.c:572,575`): checks `params->vcpu >= d->max_vcpus` and indexes `d->vcpu[params->vcpu]` without `array_index_nospec()` or `domain_vcpu()`.
  - `pvpmu_finish` (`vpmu.c:620,623`): checks `params->vcpu >= d->max_vcpus` and indexes `d->vcpu[params->vcpu]` without `array_index_nospec()` or `domain_vcpu()`.
  - `amd_vpmu_do_wrmsr` (`vpmu_amd.c:348,351`): `idx` is computed from guest-controlled `msr` in `get_pmu_reg_type` via range checks (`vpmu_amd.c:93-113`) and indexes `ctrl_rsvd[idx]` without `array_index_nospec()` (bounded by caller MSR switch in `svm.c` and `emul-priv-op.c`, though without nospec clamping on the branch).
- Checked `vpmu_reg_pointer(ctxt, counters/ctrls)` (`vpmu_amd.c:191-192,213,229,268,319-320,433-434`): `ctxt` is always the private hypervisor `vpmu->context` allocation, never guest-writable `xenpmu_data`.
- Leads produced: `X44-0027-06`.

## c. Guest memory double-fetch and guest copy helpers
- Checked `do_xenpmu_op` (`vpmu.c:663,715,743`): uses checked `copy_from_guest(&pmu_params, arg, 1)`, `copy_to_guest(arg, &pmu_params, 1)`, and `copy_field_to_guest(arg, &pmu_params, val)` with return checks; no `__copy_*` or unchecked handles.
- Checked shared `xenpmu_data` accesses (PV guest-writable page mapped via `__map_domain_page_global`):
  - `amd_vpmu_load` (`vpmu_amd.c:224-244`): copies `guest_ctxt->regs[0..2*num_counters-1]` into private `vpmu->context` with `memcpy` before validating `ctrl_regs[i]` from the private copy (no double-fetch on MSR validation).
  - `do_xenpmu_op` (`vpmu.c:759,772`): single read of `xenpmu_data->pmu.l.lapic_lvtpc` passed by value to `vpmu_lvtpc_update` and masked with `APIC_LVT_MASKED`.
  - `do_xenpmu_op` (`vpmu.c:770,775`): read-modify-write on `xenpmu_data->pmu.pmu_flags`, informational to guest only; Xen's authoritative flag is `vpmu->flags` (`VPMU_CACHED`).
  - `vpmu_do_interrupt` (`vpmu.c:237-239`): in the `is_pv_32bit_vcpu(sampling)` branch (dead in Qubes since `CONFIG_PV32` is off), writes `cmp->cs = cur_regs->cs` to shared `xenpmu_data` and reads `cmp->cs` back to set `*flags |= PMU_SAMPLE_USER`; affects only the guest's own `pmu_flags` field.
- Leads produced: none.

## d. Locking, RCU, teardown races, and use-after-free
- Audited all uses of global `vpmu_lock` (`vpmu.c:40,443,466,686,726`) and per-vCPU `vpmu->vpmu_lock` (`vpmu.c:540,591`), plus lockless readers/writers (`vpmu_lvtpc_update`, `vpmu_do_msr`, `vpmu_do_interrupt`, `vpmu_save_force`, `vpmu_save`, `vpmu_load`, `vpmu_dump`, `do_xenpmu_op` `XENPMU_lvtpc_set`/`XENPMU_flush`, `cpu_callback`):
  - Lock ordering: `pvpmu_init` acquires `vpmu->vpmu_lock` then calls `put_vpmu` (`vpmu_lock`) on error; no reverse order exists.
  - `pvpmu_init` (`vpmu.c:565-614`) does not call `vcpu_pause(v)` when `v != current` and publishes `v->arch.vpmu.xenpmu_data` at line 600 before `vpmu_arch_initialise(v)` finishes (line 608), racing with lockless `XENPMU_flush`/`XENPMU_lvtpc_set` on non-atomic `vpmu->flags` (`|=` vs `&= ~`) and `hw_lapic_lvtpc`.
  - `pvpmu_finish` (`vpmu.c:624-625`) calls `vcpu_pause(v)` on another vCPU of `current->domain` without acquiring `d->hypercall_deadlock_mutex` (contrast `xen/common/domain.c:1896` `map_guest_area` and `domain_pause_except_self`), allowing two vCPUs of a PV guest to deadlock each other permanently in `vcpu_sleep_sync()`.
  - `pvpmu_finish` (`vpmu.c:624-627`) does not pause `v` or save/update `vpmu->last_pcpu` when `v == current`, so `vpmu_arch_destroy` (`vpmu.c:526-528`) sends `on_selected_cpus(cpumask_of(last_pcpu), vpmu_save_force, v, 1)` to a stale/initial/offline pCPU instead of `smp_processor_id()`.
  - `vpmu_load` (`vpmu.c:389-391`), `do_xenpmu_op(XENPMU_flush)` (`vpmu.c:771-773`), and `vpmu_save` (`vpmu.c:365-372`) run with interrupts enabled while `APIC_LVTPC` is unmasked before `arch_vpmu_load` (and after `arch_vpmu_save`), racing with `vpmu_do_interrupt` on the same pCPU; on AMD `context_load` (`vpmu_amd.c:194-198`) enables `ctrls[0]` before overwriting `counters[1..num_counters-1]`.
  - `vpmu_do_interrupt` (`vpmu.c:176-297`) accesses `sampling->arch.vpmu` (`xenpmu_data`, `flags`, `context`) in hard IRQ context with no lock when `sampling != current` (`XENPMU_MODE_ALL` or `DOMID_IDLE`), racing with other pCPUs mapped to the same dom0 vCPU (`smp_processor_id() % hardware_domain->max_vcpus`) and with `pvpmu_finish` -> `vpmu_cleanup` unmapping `xenpmu_data` and freeing `vpmu->context`.
  - `vpmu_arch_initialise` (`vpmu.c:422-423`) writes `vpmu_mode = XENPMU_MODE_OFF` without `vpmu_lock` (unknown-vendor edge case).
  - `amd_vpmu_dump` (`vpmu_amd.c:432-438`, dom0-only `'q'` keyhandler) runs without `vpmu->vpmu_lock` and dereferences `ctxt->counters`/`ctxt->ctrls` before checking `VPMU_CONTEXT_ALLOCATED`, racing with `amd_vpmu_destroy` (`vpmu_amd.c:421-425`) which frees and NULLs `vpmu->context` before `vpmu_clear`.
  - `cpu_callback` (`vpmu.c:793-807`, dom0-only `CPU_DYING`) does not check `vpmu->last_pcpu == cpu` before calling `vpmu_save_force(vcpu)`.
- Leads produced: `X44-0027-01`, `X44-0027-04`, `X44-0027-05`, `X44-0027-07`, `X44-0027-10`.

## e. Reference counts
- Checked page and page-type reference counts in `pvpmu_init` (`vpmu.c:581-606`) and `vpmu_cleanup` (`vpmu.c:548-555`): `get_page_from_gfn` + `get_page_type(PGT_writable_page)` is balanced by `put_page` (line 587) or `put_page_and_type` (lines 596, 604, 554). On `vpmu_arch_initialise` failure at line 608, `xenpmu_data` is not unmapped immediately (it stays mapped until `XENPMU_finish` or `domain_relinquish_resources` calls `vpmu_cleanup`, so no permanent domain teardown leak, but the error path leaves a stale mapping and returns 0).
- Checked `vpmu_count` tracking in `get_vpmu` (`vpmu.c:441-462`), `put_vpmu` (`vpmu.c:464-483`), `vpmu_initialise` (`vpmu.c:485-495`), `vpmu_destroy` (`vpmu.c:558-563`), and `pvpmu_init` (`vpmu.c:608-609`):
  - When `vpmu_destroy` runs on an Intel HVM/PVH vCPU with `!VPMU_CONTEXT_ALLOCATED` (e.g. `domain.c:462` when `pmu_version == 0`), `vpmu_arch_destroy` returns early without clearing `VPMU_INITIALIZED`, while `put_vpmu` decrements `vpmu_count`, breaking `vpmu_count == 0` gating in `XENPMU_mode_set` and `XENPMU_feature_set`.
  - When `pvpmu_init` fails at line 608, `put_vpmu(v)` decrements `vpmu_count` while leaving `xenpmu_data` non-NULL.
  - When `vpmu_arch_initialise` clears `vpmu_mode = XENPMU_MODE_OFF` at line 423 (unknown vendor), the caller's `put_vpmu(v)` fails to decrement `vpmu_count` because `vpmu_mode` no longer matches `SELF | HV`.
- Leads produced: `X44-0027-02`, `X44-0027-05`.

## f. Error paths leaving state half-updated
- Checked `pvpmu_init` (`vpmu.c:600-613`): if `vpmu_arch_initialise(v)` fails, `v->arch.vpmu.xenpmu_data` remains mapped, `put_vpmu(v)` clears `VPMU_AVAILABLE` and decrements `vpmu_count`, and the function returns `0`.
- Checked `vpmu_arch_destroy` (`vpmu.c:507-508`): early return on `!VPMU_CONTEXT_ALLOCATED` leaves `VPMU_INITIALIZED` (and Intel `VPMU_CPU_HAS_DS`/`BTS`) set.
- Checked `do_xenpmu_op(XENPMU_flush)` (`vpmu.c:770-778`): clears `VPMU_CACHED` and calls `vpmu_lvtpc_update` (unmasking `APIC_LVTPC`) before `vpmu_load(curr, 1)`; if `vpmu_load` returns early at `vpmu.c:384` because `!VPMU_RUNNING` (reachable on AMD when stopping one counter clears `VPMU_RUNNING` at `vpmu_amd.c:372-375`), `APIC_LVTPC` stays unmasked without loading context. On `vpmu_load` error, `vpmu_load` masks hardware `APIC_LVTPC` (`vpmu.c:393`) without updating `vpmu->hw_lapic_lvtpc`.
- Checked `amd_vpmu_load` (`vpmu_amd.c:236-244`): on invalid `ctrl_regs[i]`, resets private context via `amd_vpmu_init_regs(ctxt)` and returns `-EINVAL` before setting `VPMU_CONTEXT_LOADED` (note: `VPMU_FROZEN` was already cleared at line 208).
- Leads produced: `X44-0027-02`, `X44-0027-03`, `X44-0027-04`, `X44-0027-05`.

## g. Hypercall continuations and preemption
- Checked `do_xenpmu_op` (`vpmu.c:640-787`) and all callees (`pvpmu_init`, `pvpmu_finish`, `vpmu_load`, `vpmu_lvtpc_update`, `amd_vpmu_*`): no guest-controlled iteration counts; all loops are bounded by `num_counters <= 6` (`MAX_NUM_COUNTERS`). No hypercall continuation needed or used.
- Leads produced: none.

## h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, and `panic()` paths
- Checked every assertion and crash-capable path in the chunk:
  - `vpmu.c:305`: `ASSERT(sampling == sampled)` in `vpmu_do_interrupt` (reachable with PVH dom0 in `SELF`/`HV` mode on `DOMID_IDLE` PMI; in release builds proceeds to call `vpmu_ops.do_interrupt()` with `current` = idle vCPU).
  - `vpmu.c:411`: `ASSERT(!(vpmu->flags & ~VPMU_AVAILABLE) && !vpmu->context)` in `vpmu_arch_initialise` (reachable after the `pvpmu_init`/`XENPMU_flush` non-atomic `vpmu->flags` RMW race drops `VPMU_CONTEXT_ALLOCATED` followed by `XENPMU_finish` and re-`XENPMU_init`).
  - `vpmu.c:527` -> `xen/common/smp.c:54`: `ASSERT(cpumask_subset(selected, &cpu_online_map))` in `on_selected_cpus` (reachable via `pvpmu_finish(self)` when stale `vpmu->last_pcpu` was offlined; infinite spin holding `call_lock` in release builds).
  - `vpmu.c:552`: `ASSERT(mfn_valid(mfn))` in `vpmu_cleanup` (safe: `xenpmu_data` came from `__map_domain_page_global` on a valid GFN page).
  - `vpmu_amd.c:226,303`: `ASSERT(!has_vlapic(v->domain))` (safe: `do_xenpmu_op` blocks `has_vlapic` domains at `vpmu.c:649`).
  - `vpmu_amd.c:495`: `ASSERT(vpmu->xenpmu_data)` (safe: `pvpmu_init` verifies `xenpmu_data != NULL` at `vpmu.c:601`).
  - `vpmu_amd.c:508`: `ASSERT_UNREACHABLE()` in `amd_allocate_context` (not built: `CONFIG_MEM_SHARING` disabled).
  - `vpmu_amd.c:392,409`: raw `wrmsrl`/`rdmsrl` (no exception fixup) on non-existent `MSR_AMD_FAM15H_*` on AMD Family `0x10`/`0x12`/`0x14`/`0x16` -> unhandled `#GP` panic in ring 0.
  - `vpmu.c:187,307` -> `vpmu_intel.c:779,787`: NULL dereference of `vpmu->context` in `core2_vpmu_do_interrupt` when PMI arrives on Intel HVM/PVH vCPU before first MSR access.
- Leads produced: `X44-0027-01`, `X44-0027-05`, `X44-0027-07`, `X44-0027-08`.

## i. Uninitialized data copied to a guest
- Checked `do_xenpmu_op`:
  - `XENPMU_mode_get` (`vpmu.c:709-716`): calls `memset(&pmu_params, 0, sizeof(pmu_params))` before filling fields and calling `copy_to_guest`.
  - `XENPMU_feature_get` (`vpmu.c:742-744`): uses `copy_field_to_guest(arg, &pmu_params, val)` so only the initialized `val` field is copied.
- Checked `amd_vpmu_initialise` (`vpmu_amd.c:485-498`): initializes `ctxt->counters`, `ctxt->ctrls`, and all `2 * num_counters` register slots via `amd_vpmu_init_regs` before copying only the 8-byte header (`counters`, `ctrls`) to `xenpmu_data`.
- Checked `amd_vpmu_save` (`vpmu_amd.c:299-308`): copies `2 * num_counters * sizeof(uint64_t)` from initialized `vpmu->context` to `xenpmu_data`; however, under the mid-load IRQ race (`X44-0027-04`), `context_save` reads unzeroed hardware counter MSRs left by a previous domain into `vpmu->context` and copies them to the guest's `xenpmu_data`.
- Checked `vpmu_do_interrupt` (`vpmu.c:218-289`): writes into the guest's own pre-existing page `xenpmu_data` (unwritten fields such as `pad` or PV `cpl` hold the guest's own data, not Xen stack/heap); for non-hwdom PV guests, `vpmu_mode & XENPMU_MODE_SELF` uses `guest_cpu_user_regs()` so Xen `rip`/`rsp` are not exposed.
- Leads produced: `X44-0027-04`.

## j. 32-bit compat translation, PV vs HVM vs PVH paths, and state of other vCPUs
- Checked `CONFIG_COMPAT` (`vpmu.c:28-33,219-242,682-684`): `CHECK_pmu_cntr_pair`, `CHECK_pmu_data`, and `CHECK_pmu_params` verify binary layout identity between 32-bit and 64-bit ABIs; `hypercall-defs.c:287` routes all x86 callers directly to `do_xenpmu_op`. `CONFIG_PV32` is disabled in Qubes, so `is_pv_32bit_vcpu()` is always false.
- Checked PV vs HVM vs PVH asymmetries:
  - `do_xenpmu_op` (`vpmu.c:649`) rejects `has_vlapic` (HVM and PVH), admitting only PV domains (including Qubes PV64 stub domains and PV dom0).
  - `vpmu_lvtpc_update` (`vpmu.c:87-103`) admits `has_vlapic` (HVM and PVH) via `vlapic_reg_write` even in `XENPMU_MODE_ALL` or without `VPMU_INITIALIZED`.
  - Intel HVM/PVH allocates `vpmu->context` lazily (`!VPMU_CONTEXT_ALLOCATED` while `VPMU_INITIALIZED`), whereas AMD allocates eagerly in `amd_vpmu_initialise`; this asymmetry interacts with `vpmu_arch_destroy` (`vpmu.c:507`) and `vpmu_do_interrupt` (`vpmu.c:187`).
  - AMD SVM HVM/PVH relies on `EVNTSEL` GuestOnly (`vpmu_amd.c:355-359`) rather than Intel's VMCS `MSR_CORE_PERF_GLOBAL_CTRL` host-load-0 list, but fails to clear bit 41 (`HostOnly`), allowing HVM/PVH guests to count host/Xen events; AMD PV guests also have no `OS` (bit 17) / `HostOnly` (bit 41) restriction in `amd_vpmu_do_wrmsr` and `amd_vpmu_load`.
  - AMD `amd_vpmu_do_wrmsr` (`vpmu_amd.c:367,372-378`) has an inverted `is_msr_bitmap_on(vpmu)` check (dead code keeping SVM intercepts on) and clears `VPMU_RUNNING` when any single control MSR is disabled even while other counters remain enabled.
  - Other vCPUs: `pvpmu_init` acts on arbitrary `params->vcpu` of `current->domain` without pausing it; `pvpmu_finish` pauses another vCPU without `d->hypercall_deadlock_mutex`; `vpmu_do_interrupt` acts on `choose_hwdom_vcpu()` in `XENPMU_MODE_ALL` without synchronization across pCPUs.
- Leads produced: `X44-0027-01`, `X44-0027-02`, `X44-0027-03`, `X44-0027-05`, `X44-0027-07`, `X44-0027-09`, `X44-0027-10`.

## k. XSM checks
- Checked `do_xenpmu_op` (`vpmu.c:652`) -> `xsm_pmu_op(XSM_OTHER, current->domain, op)` (`xen/include/xsm/dummy.h:694-708`, XSM is disabled in Qubes so dummy policy applies):
  - `XENPMU_init`, `XENPMU_finish`, `XENPMU_lvtpc_set`, `XENPMU_flush` return `XSM_HOOK` (permitted for all PV domains, including PV64 stub domains and driver domains).
  - `XENPMU_mode_get`, `XENPMU_mode_set`, `XENPMU_feature_get`, `XENPMU_feature_set`, and all unknown opcodes return `XSM_PRIV` (`is_control_domain`, dom0 only — stub domains and driver domains are denied with `-EPERM`).
  - `xsm_pmu_op` executes before `copy_from_guest`.
- Leads produced: none.

## l. Chunk's own XSA history (`XSA-146`, `XSA-152`, `XSA-163`, `XSA-269`)
- **XSA-146 / XSA-152 (`95e7415843b9`, guest-triggerable console log flooding):** Checked every `printk`/`gprintk` in `vpmu.c` and `vpmu_amd.c`. All guest-reachable runtime warnings (`vpmu.c:420,431,698,732`, `vpmu_amd.c:479`) use `XENLOG_G_WARNING` or `gprintk` (rate-limited); other `printk`s are `__init` or dom0 debug keyhandler `'q'`. Fix holds in this chunk. (Minor non-security bug: `vpmu_amd.c:481` swaps `v->vcpu_id` and `v->domain->domain_id` in the format arguments.)
- **XSA-163 (`be18e39d2f69` and vPMU isolation/teardown hardening):** Checked whether the shared-page cleanup and vPMU teardown fix in `be18e39d2f69` is complete:
  - Incomplete teardown in `vpmu_arch_destroy` (`vpmu.c:507-508`, early return skips `vpmu_clear` leaving `VPMU_INITIALIZED` set; `vpmu.c:526-528`, `vpmu_save_force` sent to stale/offline `last_pcpu`).
  - Incomplete error rollback in `pvpmu_init` (`vpmu.c:608-613`, leaves `xenpmu_data` mapped and returns 0 when `vpmu_arch_initialise` fails) and missing `vcpu_pause(v)` when initializing another vCPU.
  - Incomplete isolation in `vpmu_lvtpc_update` (`vpmu.c:92`), `vpmu_load`/`context_load` (`vpmu.c:389`, `vpmu_amd.c:194-198`), and `amd_vpmu_do_wrmsr` (`vpmu_amd.c:355-359`, missing `HostOnly` bit 41 clear).
- **XSA-269 (`ea0c08bc77fe`, unvalidated guest MSR writes causing host `#GP`):** Checked all `wrmsrl`/`rdmsrl` sites in `vpmu_amd.c` (`196-197,216,272,282,392,409,459-460,551`): the same class of unvalidated hardware MSR `#GP` bug remains at `amd_vpmu_do_wrmsr` (`vpmu_amd.c:392`) and `amd_vpmu_do_rdmsr` (`vpmu_amd.c:409`), which execute raw `wrmsrl`/`rdmsrl` on non-existent `MSR_AMD_FAM15H_*` MSRs on AMD Family `0x10`/`0x12`/`0x14`/`0x16`.
- Leads produced: `X44-0027-01`, `X44-0027-02`, `X44-0027-03`, `X44-0027-04`, `X44-0027-05`, `X44-0027-07`, `X44-0027-08`, `X44-0027-09`.

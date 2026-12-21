# Bug-Class Checklist — X43-0019 (`xen/arch/x86/hvm/hvm.c:2872-4246`)

Scope note check (`scope.tsv`): `scope.tsv` marks `xen/arch/x86/hvm/hvm.c` as class `G` ("HVM/PVH emulation and VM exit handling (VMX and SVM), guest CPUID/MSR/FPU state and the instruction emulator, reached by every HVM or PVH qube; nested virtualisation and vPMU are off by default"). For this chunk specifically, that note is accurate for lines 2872-4246 with two clarifications: (1) `hvm_s3_suspend`, `hvm_s3_resume`, and the non-guest cases of `hvm_allow_set_param` are also reachable by an HVM qube's PV64 stub domain (`XSM_TARGET` -> `XSM_DM_PRIV` when `src->target == d`), not only by HVM/PVH guests or dom0; (2) `hvm_prepare_vm86_tss` is reached only on Intel VT-x when `vmx_realmode` is active (unrestricted guest off or real-mode fallback), and the `opt_hvm_fep` branch of `hvm_ud_intercept` is compiled out in Qubes (`CONFIG_HVM_FEP` is unset).

## a. Sizes, counts, and indices from a guest
- Checked selector and descriptor-table bounds in `task_switch_load_seg` (`hvm.c:2894-2917`) and `hvm_task_switch` (`hvm.c:3068,3110,3242-3252`), plus `hvm_map_entry` page-straddle guard (`hvm.c:2840`).
- Checked `limit + 1` and `base + offsetof(struct tss32, iomap)` in `hvm_prepare_vm86_tss` (`hvm.c:3034-3047`) against `hvm_set_param` clamping (`hvm.c:4390-4406`: size in `[104, 8329]`).
- Checked page-clamped loop arithmetic (`pgoff`, `count`, `addr += count`, `size -= count`) in `__hvm_copy` (`hvm.c:3377-3433`) and `is_compat_arg_xlat_range` unsigned-long bounds (`asm/x86_64/uaccess.h:19-24`) called from `copy_to_user_hvm`, `clear_user_hvm`, and `copy_from_user_hvm` (`hvm.c:3484,3498,3513`).
- Checked MTRR MSR index calculations and upper bounds in `hvm_msr_read_intercept` (`hvm.c:3619-3640`) and `hvm_msr_write_intercept` (`hvm.c:3752-3774`) against `struct mtrr_state` (`asm/mtrr.h:17,35-40`).
- Checked `op.vector >= 0x10` (`uint8_t`) and `domain_vcpu(d, op.vcpu)` in `hvmop_set_evtchn_upcall_vector` (`hvm.c:4146-4150`), and `a.index >= HVM_NR_PARAMS` in `hvmop_set_param` (`hvm.c:4435`) before `hvm_allow_set_param` (`hvm.c:4228`).
- Leads: `X43-0019-01`, `X43-0019-02`.

## b. Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`
- Checked every array indexing site in `hvm.c:2872-4246`: `guest_cr[0..4]` (`3225,4007,4019-4028`), `fixed_range_base[...]` (`3613,3620,3627`), `var_range_base[...]` (`3637`), `ctxt.seg_reg[x86_seg_cs/ss]` (`3879-3880`), `d->vcpu[0]` (`4061,4084,4108,4157`), and `d->arch.hvm.params[index]` (`4228`, guarded by `block_speculation()` at `4226`).
- Checked `hvmop_set_evtchn_upcall_vector` (`4149`): uses `domain_vcpu()`, which applies `array_index_nospec(vcpu_id, d->max_vcpus)` (`xen/sched.h:1048`).
- Found `hvm_msr_read_intercept` (`3620-3621,3627-3628`) passes `ARRAY_SIZE(v->arch.hvm.mtrr.fixed_ranges)` (`88`, the `u8` element count) instead of `NUM_FIXED_MSR` (`11`, the `uint64_t` element count) to `array_index_nospec()` when indexing `uint64_t *fixed_range_base`.
- Found `hvm_msr_write_intercept` (`3752-3773`) and its callees `mtrr_fix_range_msr_set` (`hvm/mtrr.c:413,422`) and `mtrr_var_range_msr_set` (`hvm/mtrr.c:445,464`) do not use `array_index_nospec()` at all for the same guest-controlled `msr` indices that `hvm_msr_read_intercept` hardens.
- Leads: `X43-0019-01`, `X43-0019-02`.

## c. Guest memory read twice (double fetch) and guest handle copy helpers
- Checked descriptor fetches in `task_switch_load_seg` (`hvm.c:2924`, local copy `desc = *pdesc` validated before `cmpxchg(&pdesc->b, ...)`) and `hvm_task_switch` (`hvm.c:3085`, local copy `tss_desc = *nptss_desc`; `3116,3163`, full `sizeof(tss)` copied to stack local `tss`).
- Checked `copy_to_user_hvm` (`3480-3492`), `clear_user_hvm` (`3494-3507`), and `copy_from_user_hvm` (`3509-3521`), including the `current->hcall_compat && is_compat_arg_xlat_range(...)` path (`setup_compat_arg_xlat` mapped unconditionally in `hvm_vcpu_initialise` at `hvm.c:1620`), `hvm_copy_*` wrappers (`3438-3478`), and `copy_from_guest(&op, uop, 1)` in `hvmop_set_evtchn_upcall_vector` (`4143`).
- Checked callers of `copy_from_guest` for reliance on `copy_from_guest_pv`'s zero-on-fault behavior (all HVM-reachable callers check the return value and abort on non-zero).
- Leads: none.

## d. Locking, races, RCU, teardown, and use-after-free
- Checked `hvm_task_switch` (`3062,3271`) emulation cache disable/restore pairing and `hvm_vcpu_reset_state` (`4000-4074`) recursive `domain_lock(d)` under caller `vcpu_pause(target)` (`vlapic.c:275`).
- Checked `hvm_s3_suspend` (`4077-4111`) and `hvm_s3_resume` (`4113-4123`): `hvm_s3_suspend` sets `d->arch.hvm.is_s3_suspended` at line `4085` before resetting vCPUs and emulated devices (`4092-4108`), while `hvm_s3_resume` clears `is_s3_suspended`, calls `hvm_set_guest_tsc(v, 0)`, and calls `domain_unpause(d)` without acquiring `domain_lock(d)`.
- Checked `hvm_latch_shinfo_size` (`3963-3986`): writes `d->arch.has_32bit_shinfo` with no lock or synchronization against concurrent event-channel / shared-info operations.
- Checked `hvm_allow_set_param` (`4228-4243`) and `hvm_set_param` (`4248-4422`): unlocked read of `d->arch.hvm.params[index]` before write-once check and mutation.
- Leads: `X43-0019-03`, `X43-0019-04`, `X43-0019-05`.

## e. Reference counts and mappings
- Checked `hvm_map_entry` / `hvm_unmap_entry` balance in `task_switch_load_seg` (`2877,2919,2984,3000`) and `hvm_task_switch` (`3057,3076,3081,3268-3269`), confirming `hvm_unmap_guest_frame(NULL, 0)` returns early (`hvm.c:2795`).
- Checked `get_page_from_gfn` / `put_page` balance in `hvm_translate_get_page` (`3320-3348`) across `p2m_is_paging`, `p2m_is_shared`, and `p2m_is_grant` error exits, and `__map_domain_page` / `unmap_domain_page` + `put_page` balance in `__hvm_copy` (`3386-3433`) across `p2m_ioreq_server` and `vm_event` exits.
- Checked shadow-only `put_page(pagetable_get_page(v->arch.guest_table))` in `hvm_vcpu_reset_state` (`4005-4010`, guarded by `!paging_mode_hap(d)` and `guest_cr[0] & X86_CR0_PG`, immediately nulled).
- Leads: none.

## f. Error paths leaving state half-updated
- Checked `hvm_task_switch` fault paths (`3118-3261`): Xen mappings and emulation cache are always cleaned up at `out:`; partial updates before mid-switch segment/back-link faults affect only guest architectural state.
- Checked `hvm_s3_suspend` early-exit path (`4084-4090`): releases `domain_lock(d)` and balances `domain_pause(d)` with `domain_unpause(d)`.
- Checked `hvm_allow_set_param` write-once check (`4231-4240`): returning `0` when `new_value == value` allows `hvm_set_param` (`4340-4364`) to re-set bits in `d->arch.hvm.ioreq_gfn.mask` and `legacy_mask` for GFNs currently held by active ioreq servers.
- Leads: `X43-0019-05`.

## g. Hypercall continuations and preemption
- Checked `hvmop_flush_tlb_all` (`4125-4131`): returns `-ERESTART` when `paging_flush_tlb(NULL)` returns false, converted to a continuation by `do_hvm_op` (`hvm.c:5190-5192`).
- Checked loops in the chunk: `task_switch_load_seg` (`2923-2978`, `cmpxchg` accessed-bit loop), `__hvm_copy` (`3377-3433`, bounded by caller copy length), `hvm_s3_suspend` (`4092`, bounded by `d->max_vcpus`), and `hvm_s3_resume` (`4119`, bounded by `d->max_vcpus`).
- Leads: none.

## h. ASSERT-only checks and guest-reachable BUG / BUG_ON / domain_crash / panic
- Checked every `ASSERT` and `domain_crash` in the chunk (`3037,3307,3359,3684,3793,3804,3844,3849,3930,4098`) and downstream assertions reached from the chunk.
- Verified `hvm_s3_suspend` `ASSERT(!rc)` (`4098`) cannot fire for HVM vCPUs because `arch_vcpu_reset` always returns `0` for HVM (`arch/x86/domain.c:1557-1564`), and `hvm_descriptor_access_intercept` `domain_crash(currd)` (`3849`) crashes only the faulting guest domain.
- Found `hvm_latch_shinfo_size` (`3973`) allows shrinking 2-level event-channel `max_ports` from `4096` to `1024` after ports `>= 1024` are allocated, reaching `ASSERT(port < max_ports)` in `evtchn_2l_is_pending` (`common/event_2l.c:76`, via `SCHEDOP_poll`) and `evtchn_2l_is_masked` (`common/event_2l.c:87`, via `pirq_guest_eoi`).
- Found the `hvm_s3_suspend`/`hvm_s3_resume` race reaches `ASSERT(v == current || !vcpu_runnable(v))` in `svm_set_segment_register` (`hvm/svm/svm.c:692`) on debug builds, and causes an AB-BA deadlock (`domain_lock(d)` vs `vcpu_pause(v)`) or unlocked `hpet_set()` `memset(h, 0)` timer-list crash on release builds.
- Leads: `X43-0019-03`, `X43-0019-04`.

## i. Data copied to a guest without full initialization
- Checked `struct tss32 tss` (`3006-3017,3063`) in `hvm_task_switch`: its `:16` bitfield padding holes are completely overwritten from guest memory at line `3116` (`hvm_copy_from_guest_linear(&tss, prev_tr.base, sizeof(tss), ...)`) prior to writeback at line `3153`.
- Checked `struct segment_register` (`x86_emulate.h:91-109`): tightly packed 16-byte struct with all fields assigned on all paths in `task_switch_load_seg` (`2885-2900,2986-2995`) and `hvm_vcpu_reset_state` (`4034-4057`).
- Checked `hvm_vmexit_cpuid` (`3536-3542`, `guest_cpuid` initializes `*res = EMPTY_LEAF` at `cpuid.c:41`), `hvm_rdtsc_intercept` (`3549`), and `hvm_msr_read_intercept` (`3564-3664`).
- Leads: none.

## j. 32-bit compat translation, PV/HVM/PVH differences, and other-vCPU state
- Checked `copy_to_user_hvm`, `clear_user_hvm`, and `copy_from_user_hvm` (`3480-3521`): verified `setup_compat_arg_xlat` is called for every HVM vCPU (`hvm.c:1620`), `is_compat_arg_xlat_range` bounds to `current`'s 2-page xlat area, and no unprivileged compat hypercall consumes a `XEN_GUEST_HANDLE_64`.
- Checked `hvm_latch_shinfo_size` (`3963-3986`): dynamically flips `d->arch.has_32bit_shinfo` based on whichever vCPU invokes `WRMSR(MSR_HYPERCALL)` or `HVMOP_set_param(HVM_PARAM_CALLBACK_IRQ)`, creating 64-bit-to-32-bit event-channel ABI mismatches across vCPUs.
- Checked cross-vCPU mutations in `hvm_copy_from_vcpu_linear` (`3471-3478`, caller pauses `v` at `traps.c:677-722`), `hvm_vcpu_reset_state` (`3995-4075`, caller pauses `target` at `vlapic.c:275`), `hvmop_set_evtchn_upcall_vector` (`4162-4163`), and `hvm_s3_suspend`/`hvm_s3_resume` (`4077-4123`, unserialized cross-vCPU reset/unpause race).
- Leads: `X43-0019-03`, `X43-0019-04`.

## k. XSM checks for stub domains and driver domains
- Checked `hvm_allow_set_param` (`4167-4246`): `xsm_hvm_param(XSM_TARGET, d, HVMOP_set_param)` (`4174`) falls through in `xsm_default_action` (`xsm/dummy.h:84-95`) to `XSM_DM_PRIV` (`src->target == target`), and lines `4213-4219` only reject `d == current->domain`. Thus a compromised PV64 stub domain can set toolstack-only parameters (`HVM_PARAM_IDENT_PT` acquiring global `domctl_lock`, `HVM_PARAM_VIRIDIAN`, `HVM_PARAM_MCA_CAP`, `HVM_PARAM_IOREQ_*`, `HVM_PARAM_NR_IOREQ_SERVER_PAGES`, `HVM_PARAM_STORE_PFN`, `HVM_PARAM_CONSOLE_PFN`, ring PFNs) as well as `HVM_PARAM_ACPI_S_STATE` (reaching `hvm_s3_suspend`/`hvm_s3_resume`).
- Checked `hvmop_flush_tlb_all` (`4127`) and `hvmop_set_evtchn_upcall_vector` (`4140`): operate strictly on `current->domain` with `is_hvm_domain` checks.
- Leads: `X43-0019-04`, `X43-0019-05`.

## l. Chunk XSA history (`xsa-history.tsv`)
- Reviewed all 29 XSAs listed for `xen/arch/x86/hvm/hvm.c` in `xsa-history.tsv` and inspected the commits touching functions inside `2872-4246`:
  - XSA-45 (`4939f9a6dee4`): added `rc = vcpu_reset(v); ASSERT(!rc);` in `hvm_s3_suspend` (`4097-4098`); verified `arch_vcpu_reset` always returns `0` for HVM vCPUs, while the surrounding `hvm_s3_suspend`/`hvm_s3_resume` locking remains incomplete (`X43-0019-04`).
  - XSA-63 (`6bb838e7375f`): fixed `hvm_copy_from_guest_*` error checks in `hvm_task_switch` (`3120,3171`); verified all copy return checks in `hvm_task_switch` now abort on `rc != HVMTRANS_okay`.
  - XSA-108 (`61fdda7acf3d`): bounded x2APIC MSR range in `hvm_msr_{read,write}_intercept` (subsequently moved to `guest_{rd,wr}msr`).
  - XSA-191 (`04beafa8e6c6`): added `if ( !desctab.p ) goto fault;` in `task_switch_load_seg` (`2912-2913`); verified intact (noted minor non-security omission that `case x86_seg_ldtr:` jumps past the `_SEGMENT_P` check at `2954`, affecting only the guest's own LDTR).
  - XSA-192 (`93aa42b85ae0`): passed `eflags = 0` for `x86_seg_ldtr` in `hvm_task_switch` (`3176`) and moved LDTR load before CR3; verified intact.
  - Speculative hardening commits `f178a00c30` and `93dfd72bdb` (XSA-273/Spectre-v1 series): `93dfd72bdb`'s `block_speculation()` is preserved at `4226`/`4259`, whereas `f178a00c30` introduced the wrong `ARRAY_SIZE(fixed_ranges)` (`88` vs `11`) bound in `hvm_msr_read_intercept` (`X43-0019-01`) and omitted `array_index_nospec()` on the matching MTRR write paths in `hvm_msr_write_intercept` (`X43-0019-02`).
- Leads: `X43-0019-01`, `X43-0019-02`, `X43-0019-04`.

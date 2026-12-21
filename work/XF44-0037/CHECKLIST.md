# Bug-Class Review Checklist - X44-0037

Chunk: `X44-0037` (`r44`, class `G`, `xen/arch/x86/hvm/hvm.c:2978-4456`, 33 functions).

Note on `scope.tsv`: `scope.tsv` describes `xen/arch/x86/hvm/hvm.c` as reached by every HVM or PVH qube with nested virtualisation and vPMU off by default. Code inspection shows that PV64 stub domains also reach `hvmop_set_param()`, `hvm_set_param()`, `hvm_allow_set_param()`, `hvm_allow_get_param()`, `hvm_s3_suspend()`, and `hvm_s3_resume()` via `HVMOP_set_param`/`HVMOP_get_param` because `xsm_hvm_param(XSM_TARGET, d, ...)` permits `current->domain->target == d` with `d != current->domain`.

## a. Sizes, counts and indices from a guest

Checked:
- `hvm_prepare_vm86_tss()` (`2992-3021`): `limit + 1` in `uint32_t` and `base + offsetof(struct tss32, iomap)` promoted to 64-bit `paddr_t`; verified `HVM_PARAM_VM86_TSS_SIZED` (`4350-4368`) and `HVM_PARAM_VM86_TSS` (`4336-4348`) bound the stored size to `[sizeof(struct tss32), 8329]`, keeping `limit` in `[103, 8328]` with no 32-bit wrap.
- `hvm_task_switch()` (`3023-3245`): `((tss_sel & 0xfff8) + 7) > gdt.limit` (`3041`) has maximum `0xffff`; `tr.limit < sizeof(tss) - 1` (`3083`); `errcode >= 0` (`3208`) on `int32_t`, `opsz` is 2 or 4 (`3215`).
- `__hvm_copy()` (`3328-3409`): `pgoff = addr & ~PAGE_MASK` (`3356`) is in `0..4095`; `count = min((unsigned int)PAGE_SIZE - pgoff, size)` (`3357`) is in `1..4096`; `size -= count` (`3404`) cannot underflow; `addr += count` (`3401`) operates on 64-bit `paddr_t`.
- `copy_to_user_hvm()` (`3453-3465`), `clear_user_hvm()` (`3467-3480`), `copy_from_user_hvm()` (`3482-3494`): checked `is_compat_arg_xlat_range(ptr, len)` (`xen/arch/x86/include/asm/x86_64/uaccess.h:19-24`) — `len` is `unsigned int` promoted to 64-bit `unsigned long` and `__off < 8192`, so `__off + (unsigned long)len` cannot overflow.
- `hvm_msr_read_intercept()` (`3529-3640`): `index = msr - MSR_MTRRfix16K_80000` (`3594`), `index = msr - MSR_MTRRfix4K_C0000` (`3601`), and `index = msr - MSR_IA32_MTRR_PHYSBASE(0)` (`3608`) with `(index / 2) >= MASK_EXTR(mtrr_cap, MTRRcap_VCNT)` (`3609-3610`). Checked `fixed_range_base` element type (`uint64_t *`, 11 elements = `NUM_FIXED_MSR`) against `ARRAY_SIZE(v->arch.hvm.mtrr.fixed_ranges)` (`mtrr_type[88]`, 88 bytes) at lines `3595-3596` and `3602-3603`.
- `hvm_msr_write_intercept()` (`3642-3765`): checked MTRR MSR index calculations (`3728`, `3736`, `3744-3748`) and callees `mtrr_fix_range_msr_set()` (`mtrr.c:412-433`) and `mtrr_var_range_msr_set()` (`mtrr.c:435-476`).
- `hvmop_set_evtchn_upcall_vector()` (`4096-4128`): `op.vector` is `uint8_t`, checked `< 0x10` (`4109`); `op.vcpu` checked via `domain_vcpu(d, op.vcpu)` (`4112`).
- `hvm_set_param()` (`4211-4384`): checked range bounds for `HVM_PARAM_TIMER_MODE` (`4231`), `HVM_PARAM_VIRIDIAN` (`4237`), `HVM_PARAM_ALTP2M` (`4290`), `HVM_PARAM_TRIPLE_FAULT_REASON` (`4295`), `HVM_PARAM_NR_IOREQ_SERVER_PAGES` (`4305-4306`), `HVM_PARAM_X87_FIP_WIDTH` (`4328`), `HVM_PARAM_VM86_TSS` (`4338`), `HVM_PARAM_VM86_TSS_SIZED` (`4351, 4362-4366`), and lack of validation/ordering on `HVM_PARAM_IOREQ_SERVER_PFN` (`4298-4300`) relative to `hvm_free_ioreq_gfn()` (`ioreq.c:113-120`).
- `hvmop_set_param()` (`4386-4409`): `a.index >= HVM_NR_PARAMS` (`4396`) bounds-checked on `uint32_t`.

Leads produced: `X44-0037-01`, `X44-0037-05`.

## b. Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`

Checked:
- `hvm_msr_read_intercept()` (`3588-3615`): `fixed_range_base` uses `array_index_nospec(index + 1, ARRAY_SIZE(v->arch.hvm.mtrr.fixed_ranges))` (`3595-3596`) and `array_index_nospec(index + 3, ARRAY_SIZE(v->arch.hvm.mtrr.fixed_ranges))` (`3602-3603`), where `ARRAY_SIZE(fixed_ranges)` is 88 (`uint8_t[88]`) instead of `NUM_FIXED_MSR` (11 `uint64_t` entries). `var_range_base` (`3612-3614`) uses `array_index_nospec(index, 2 * MASK_EXTR(mtrr_cap, MTRRcap_VCNT))`, matching the `2 * num_var_ranges` `uint64_t` elements allocated in `hvm_vcpu_cacheattr_init()`.
- `hvm_msr_write_intercept()` (`3724-3750`): `index = msr - MSR_MTRRfix16K_80000 + 1` (`3728`), `index = msr - MSR_MTRRfix4K_C0000 + 3` (`3736`), and `msr` (`3747-3748`) are passed to `mtrr_fix_range_msr_set()` (`mtrr.c:417`) and `mtrr_var_range_msr_set()` (`mtrr.c:449`) with no `array_index_nospec()` in either `hvm.c` or `mtrr.c`, despite `hvm_msr_read_intercept()` (`3595-3614`), `guest_wrmsr()` (`msr.c:674`), and Viridian WRMSR handlers (`viridian/synic.c:154`, `viridian/time.c:366,391`) using `array_index_nospec()` / `array_access_nospec()` for guest MSR indices.
- `hvmop_set_evtchn_upcall_vector()` (`4112`): `domain_vcpu(d, op.vcpu)` uses `array_index_nospec(vcpu_id, d->max_vcpus)` (`xen/include/xen/sched.h:1094`).
- `hvm_allow_set_param()` (`4189-4191`) and `hvm_set_param()` (`4222, 4259, 4377`): both execute `block_speculation()` before indexing `d->arch.hvm.params[index]`, after `hvmop_set_param()` (`4396`) checks `a.index >= HVM_NR_PARAMS`.

Leads produced: `X44-0037-01`, `X44-0037-02`.

## c. Guest memory double fetches and guest copy handles

Checked:
- `hvm_task_switch()` (`3058, 3089, 3136`): copies `*nptss_desc` once into local `tss_desc` before checking `tr.type`, `tr.p`, and `tr.limit`; reads old and new TSS into local stack `struct tss32 tss` via `hvm_copy_from_guest_linear()`.
- `hvm_translate_get_page()` (`3247-3322`) and `__hvm_copy()` (`3328-3409`): every guest page translation uses `paging_gva_to_gfn()` + `get_page_from_gfn()`, rejecting MMIO internal, paging, shared, grant, and `p2m_ioreq_server` writes; write-discard types (`p2m_ram_ro`) skip writes.
- `copy_to_user_hvm()` (`3453-3465`), `clear_user_hvm()` (`3467-3480`), `copy_from_user_hvm()` (`3482-3494`): check `current->hcall_compat && is_compat_arg_xlat_range(...)` before direct `memcpy`/`memset`, and otherwise translate through `hvm_copy_{to,from}_guest_linear()`.
- `hvm_ud_intercept()` (`3852-3854`): copies 5-byte `sig` into stack buffer once before `memcmp` (guarded by `opt_hvm_fep`, which is compile-time false with `CONFIG_HVM_FEP` disabled).
- `hvmop_set_evtchn_upcall_vector()` (`4106`) and `hvmop_set_param()` (`4393`): single `copy_from_guest()` into stack structs `op` and `a` before validation.

Leads produced: none.

## d. Locking, RCU, and teardown/concurrency races

Checked:
- `hvm_latch_shinfo_size()` (`3927-3952`): updates `d->arch.has_32bit_shinfo` (`3937-3938`) with no lock and without checking `d->valid_evtchns` or synchronizing against `d->event_lock`, `evtchn_2l` operations, or `update_domain_wallclock_time()` readers.
- `hvm_vcpu_reset_state()` (`3961-4038`): acquires `domain_lock(d)` (`3966-4037`); callers (`vlapic_init_sipi_one()` at `vlapic.c:274` and `hvm_s3_suspend()` at `hvm.c:4044`) pause the target vCPU/domain before calling it.
- `hvm_s3_suspend()` (`4040-4074`) vs `hvm_s3_resume()` (`4076-4086`) called from `hvm_set_param()` (`4273-4282`): `hvm_s3_suspend()` calls `domain_pause(d)` then `domain_lock(d)` and sets `d->arch.hvm.is_s3_suspended` (`4048`) before resetting vCPUs (`vcpu_reset()` -> `vcpu_pause()`) and devices (`vioapic_reset()`, `hpet_reset()`, etc.). `hvm_s3_resume()` clears `is_s3_suspended` (`4078`), updates guest TSCs (`4082-4083`), and calls `domain_unpause(d)` (`4084`) without taking `domain_lock(d)`, and `hvm_set_param()` holds no lock around `HVM_PARAM_ACPI_S_STATE`.
- `hvm_set_param()` (`4254-4264`, `HVM_PARAM_IDENT_PT`): acquires `domctl_lock_acquire()`, pauses `d`, updates CR3 on all vCPUs, unpauses `d`, and releases `domctl_lock`.
- `hvm_set_param()` (`4283-4285`, `HVM_PARAM_ACPI_IOPORTS_LOCATION`): invokes `pmtimer_change_ioport()` locklessly before storing `params[index]` at line `4377`; concurrent guest calls can desynchronize `params` from `io_handler[].portio.port` (affecting only the guest's own PM timer).
- `hvm_set_param()` (`4298-4325`): updates `d->arch.hvm.ioreq_gfn.{base,mask,legacy_mask}` without holding `d->ioreq_server.lock` and without preventing idempotent re-setting of allocated bits.
- `hvmop_set_param()` (`4399-4407`): pairs `rcu_lock_domain_by_any_id()` with `rcu_unlock_domain()` on all paths.

Leads produced: `X44-0037-03`, `X44-0037-04`, `X44-0037-05`.

## e. Reference counts

Checked:
- `hvm_task_switch()` (`3030, 3049-3056, 3240-3242`): `optss_desc` and `nptss_desc` initialized to `NULL`; `out:` unconditionally calls `hvm_unmap_entry()` (`hvm_unmap_guest_frame()`, which returns early on `NULL`, calls `unmap_domain_page()` and `put_page()` otherwise).
- `hvm_translate_get_page()` (`3293-3321`): `get_page_from_gfn()` reference is released via `put_page(page)` on all three rejection branches (`p2m_is_paging` at `3300`, `p2m_is_shared` at `3306`, `p2m_is_grant` at `3311`) and transferred to caller only on `HVMTRANS_okay`.
- `__hvm_copy()` (`3359-3406`): every successful `hvm_translate_get_page()` is balanced with `put_page(page)` on `p2m_ioreq_server` reject (`3366`), `vm_event` retry (`3375`), and loop completion (`3405`); `__map_domain_page()` (`3382`) is always balanced with `unmap_domain_page()` (`3398`).
- `hvm_vcpu_reset_state()` (`3971-3976`): shadow-mode `put_page(pagetable_get_page(v->arch.guest_table))` (`CONFIG_SHADOW_PAGING` off in Qubes).
- `hvmop_set_param()` (`4399-4407`): `rcu_lock_domain_by_any_id()` always balanced with `rcu_unlock_domain(d)`.

Leads produced: none.

## f. Error paths leaving state half-updated

Checked:
- `hvm_task_switch()` (`3158-3235`): failures after `hvm_set_cr3()` (`3191-3192`, `3232-3233`) jump to `out:` after updating guest GPRs/CR3; this only affects the guest's own vCPU state and still releases both TSS descriptor mappings and restores `hvmemul_cache`.
- `hvm_s3_suspend()` (`4047-4053`): early-return path balances both `domain_unlock(d)` and `domain_unpause(d)`.
- `hvm_set_param()` (`4211-4384`): guards `d->arch.hvm.params[index] = value` with `if ( !rc )` (`4375-4377`). However, when `HVM_PARAM_NR_IOREQ_SERVER_PAGES`, `HVM_PARAM_IOREQ_PFN`, or `HVM_PARAM_BUFIOREQ_PFN` is re-submitted with the same value (`rc == 0`), lines `4311-4312` and `4323-4324` overwrite cleared bits in `ioreq_gfn.mask`/`legacy_mask` even while active ioreq servers hold those GFNs.

Leads produced: `X44-0037-05`.

## g. Hypercall continuations and preemption

Checked:
- `hvmop_flush_tlb_all()` (`4093`) and `hvm_set_param()` `HVM_PARAM_IDENT_PT` (`4253-4255`): return `-ERESTART`, which `do_hvm_op()` (`5183-5185`) converts to `hypercall_create_continuation(__HYPERVISOR_hvm_op, "lh", op, arg)` with no mutable guest continuation counter.
- `__hvm_copy()` (`3350-3406`): loops page-by-page without preemption, relying on callers to bound `size`; all in-chunk callers pass small fixed sizes or bounded `vm86_tss` limit (`<= 8329` bytes).
- `hvm_s3_suspend()` (`4055`), `hvm_s3_resume()` (`4082`), and `hvm_set_param()` `HVM_PARAM_IDENT_PT` (`4260`): loop `for_each_vcpu(d, v)`, bounded by dom0-configured `d->max_vcpus`.

Leads produced: none.

## h. `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`

Checked:
- In-chunk `ASSERT()` sites: `3010` (`limit >= sizeof(struct tss32) - 1`, upheld by `hvm_set_param` `4346, 4351`), `3280` (`!pfinfo` for phys translation, upheld by callers), `3332` (`is_hvm_vcpu(v)`, upheld by `guest_access.h` and callers), `3660` & `3823` (`vm_event` non-NULL, guarded by `vm_event_is_enabled`), `3769` & `3781` (`v == current || !vcpu_runnable(v)`, upheld by callers), `3894` (`v == current`, upheld by callers), `4061` (`!rc` from `vcpu_reset(v)`, upheld because `arch_vcpu_reset()` always returns 0 for HVM vCPUs).
- In-chunk `domain_crash()` sites: `3828` (`hvm_descriptor_access_intercept`), `4341` & `4354` (`hvm_set_param` invalid `VM86_TSS*` from `d == curr_d`) — only crash the calling domain itself.
- Callee `ASSERT()` sites reachable from this chunk:
  - `hvm_latch_shinfo_size()` (`3937`) allows shrinking `max_evtchns(d)` below already-allocated ports, reaching `ASSERT(port < max_ports)` in `evtchn_2l_is_pending()` (`xen/common/event_2l.c:76`) and `evtchn_2l_is_masked()` (`xen/common/event_2l.c:87`).
  - `hvm_set_param()` (`4299`, `HVM_PARAM_IOREQ_SERVER_PFN`) allows updating `ioreq_gfn.base` from 0 after a GFN was allocated, reaching the `ASSERT`-only bounds check `ASSERT(i < sizeof(d->arch.hvm.ioreq_gfn.mask) * 8); set_bit(i, &d->arch.hvm.ioreq_gfn.mask);` in `hvm_free_ioreq_gfn()` (`xen/arch/x86/hvm/ioreq.c:119-120`).
  - `hvm_s3_resume()` (`4078-4084`) racing `hvm_s3_suspend()` (`4055-4071`) can resume a vCPU while `hvm_s3_suspend()` / `hvm_vcpu_reset_state()` operates on it (`ASSERT(v == current || !vcpu_runnable(v))` paths and ABBA deadlock).

Leads produced: `X44-0037-03`, `X44-0037-04`, `X44-0037-05`.

## i. Uninitialised data copied to a guest

Checked:
- `hvm_prepare_vm86_tss()` (`3018-3020`): zeroes full `limit + 1` region via `buf == NULL` and writes initialized 2-byte `iomap`.
- `hvm_task_switch()` (`3089, 3126, 3183, 3225`): preloads full `struct tss32 tss` from guest memory at `3089` before writing back bytes `offsetof(eip)..offsetof(trace)` at `3126` (so `:16` padding holes hold the guest's own old TSS bytes, not Xen stack bytes); `tss.back_link` (2B) and `errcode` (2B/4B) are initialized.
- `hvm_vmexit_cpuid()` (`3509-3515`), `hvm_rdtsc_intercept()` (`3524`), `hvm_msr_read_intercept()` (`3529-3640`): register outputs only (`guest_cpuid()` initializes `res`; `*msr_content` assigned on all `X86EMUL_OKAY` paths).
- No `copy_to_guest()` calls of structures with padding exist in `2978-4456`.

Leads produced: none.

## j. 32-bit compat translation, PV/HVM/PVH differences, and other vCPUs' state

Checked:
- `copy_to_user_hvm()` (`3453-3465`), `clear_user_hvm()` (`3467-3480`), `copy_from_user_hvm()` (`3482-3494`): checked `current->hcall_compat && is_compat_arg_xlat_range(...)` vs `copy_*_guest_pv()`. Noted that `copy_from_user_hvm()` does not zero-pad destination `to` on failure (unlike `copy_from_guest_pv()` in `copy-guest.c:48-55,138`); checked guest-reachable callers and found they check the return value and fail with `-EFAULT`.
- `hvm_copy_from_vcpu_linear()` (`3444-3451`): accesses another vCPU's linear memory, reachable only via `show_hvm_stack()` <- `vcpu_show_execution_state()` (non-current branch) <- dom0 debug key `dump_hwdom_registers()`/`dump_hwdom_action()`.
- `hvm_latch_shinfo_size()` (`3927-3952`): differs from PV `switch_compat()` (`pv/domain.c:234-248`, dom0-only and requires `domain_tot_pages(d) == 0`) by letting an HVM/PVH guest toggle `has_32bit_shinfo` dynamically by executing 32-bit compat mode at runtime.
- `hvm_vcpu_reset_state()` (`3961-4038`) and `hvm_s3_suspend()`/`hvm_s3_resume()` (`4040-4086`): modify other vCPUs' state; `hvm_s3_resume()` lacks `domain_lock(d)`.

Leads produced: `X44-0037-03`, `X44-0037-04`.

## k. XSM checks for stub domains and driver domains

Checked:
- `hvm_allow_set_param()` (`4130-4209`): calls `xsm_hvm_param(XSM_TARGET, d, HVMOP_set_param)` (`4137`) and only restricts `d == current->domain` (`4180`). With `CONFIG_XSM` disabled (`xen/include/xsm/dummy.h:84-96`), a PV64 stub domain (`current->domain->target == d`) satisfies `XSM_TARGET` (`XSM_DM_PRIV`) with `d != current->domain`, gaining write access to all non-deprecated, non-`HVM_PARAM_ALTP2M` parameters on its target HVM domain — including `HVM_PARAM_ACPI_S_STATE`, `HVM_PARAM_IOREQ_SERVER_PFN`, `HVM_PARAM_NR_IOREQ_SERVER_PAGES`, `HVM_PARAM_IOREQ_PFN`, `HVM_PARAM_BUFIOREQ_PFN`, `HVM_PARAM_IDENT_PT`, `HVM_PARAM_MCA_CAP`, `HVM_PARAM_TIMER_MODE`, `HVM_PARAM_HPET_ENABLED`, `HVM_PARAM_VPT_ALIGN`, and `HVM_PARAM_TRIPLE_FAULT_REASON`.
- `hvm_set_param()` (`4287`): `xsm_hvm_param_altp2mhvm(XSM_PRIV, d)` is unreachable because `hvm_allow_set_param()` (`4155-4156`) returns `-EEXIST` for `HVM_PARAM_ALTP2M`.
- `hvm_allow_get_param()` (`4411-4456`): uses `xsm_hvm_param(XSM_TARGET, d, HVMOP_get_param)` (`4416`); stub domain can read target HVM params only for its own paired target domain.

Leads produced: `X44-0037-04`, `X44-0037-05`.

## l. Chunk XSA history and completeness of past fixes

Checked all 29 XSAs in `xsa-history.tsv` touching `xen/arch/x86/hvm/hvm.c`, focusing on those touching lines `2978-4456` and related speculative-hardening commits:
- XSA-35 (`3fc87c0c65f8`, guest self-set of `HVM_PARAM_NESTEDHVM`): parameter now deprecated (`4166`), and `hvm_allow_set_param()` restricts self-set (`4144-4152`), but stubdom `XSM_TARGET` still reaches toolstack-only params (`X44-0037-05`).
- XSA-45 (`4939f9a6dee4`, `vcpu_reset()` preemption in `hvm_s3_suspend()`): `arch_vcpu_reset()` returns 0 for HVM vCPUs so `ASSERT(!rc)` (`4061`) holds, while concurrent `hvm_s3_resume()` remains unlocked (`X44-0037-04`).
- XSA-63 (`6bb838e7375f`, `hvm_task_switch()` guest-copy error handling): all four `hvm_copy_{from,to}_guest_linear()` calls (`3089, 3126, 3136, 3183, 3225`) check `rc != HVMTRANS_okay`.
- XSA-108 (`61fdda7acf3d`, x2APIC MSR range bounds in `hvm_msr_{read,write}_intercept()`): x2APIC MSRs moved to `guest_{rd,wr}msr()`; checked remaining MTRR MSR ranges in both intercept functions.
- XSA-192 (`93aa42b85ae0`, LDTR VM86 attrs in `hvm_task_switch()`): `task_switch_load_seg(x86_seg_ldtr, tss.ldt, new_cpl, 0)` (`3149`) still passes `0` instead of `tss.eflags`.
- Speculative hardening commits `f178a00c30` ("x86/hvm: block speculative out-of-bound accesses") and `93dfd72bdb` ("x86/hvm: add nospec to hvmop param"):
  - `93dfd72bdb` + refactor `336fbbdf61` properly guard `d->arch.hvm.params[index]` with `block_speculation()` (`4189, 4222`).
  - `f178a00c30` is **incomplete** at two sites: (1) in `hvm_msr_read_intercept()` (`3595-3596, 3602-3603`), it passed `ARRAY_SIZE(v->arch.hvm.mtrr.fixed_ranges)` (88 `uint8_t` bytes) as the upper bound for `uint64_t *fixed_range_base` (11 `uint64_t` elements); (2) in `hvm_msr_write_intercept()` (`3728-3750`), it added no `array_index_nospec()` on the MTRR fixed/variable write paths at all.

Leads produced: `X44-0037-01`, `X44-0037-02`, `X44-0037-04`, `X44-0037-05`.

# Bug-Class Checklist — X43-0006

Chunk: `X43-0006` (`r43`, class `G`), covering:
- `xen/arch/x86/oprofile/op_model_p4.c:1-721` (9 functions)
- `xen/arch/x86/oprofile/op_model_ppro.c:1-346` (11 functions)
- `xen/arch/x86/oprofile/xenoprof.c:1-106` (4 functions)

## a. Sizes, counts, and indices from a guest
- Checked `op_model_p4.c:487` (`counter_config[ctr].event` checked `<= 0 || > NUM_EVENTS` before indexing `p4_events[event - 1]`), `op_model_p4.c:402-467` (verified exact MSR loop counts against `NUM_CONTROLS_NON_HT=63` and `NUM_CONTROLS_HT2=32` for `stag=0` and `stag=1` using `msr-index.h:565-629`), and `op_model_p4.c:93,557` (`NUM_UNUSED_CCCRS` expands to `18 - 8 = 10` without parentheses, safe under `<` precedence against `p4_unused_cccr[10]`). All P4 functions are dom0-only on Intel family 0xf.
- Checked `op_model_ppro.c:311` (`arch_perfmon_setup_counters` clamps `num_counters = min_t(u8, eax.split.num_counters, OP_MAX_COUNTER)`, bounding `num_counters` to `[0, 8]` for `counter_config[8]` and `reset_value[8]`).
- Checked `op_model_ppro.c:209-227` (`ppro_is_arch_pmu_msr` widens 32-bit guest MSR index to `u64` and checks `[MSR_IA32_PERFCTR0, MSR_IA32_PERFCTR0 + num_counters)` and `[MSR_P6_EVNTSEL(0), MSR_P6_EVNTSEL(num_counters))`, so architectural `*index` is in `[0, num_counters - 1]`).
- Checked `op_model_ppro.c:111-128` (`ppro_setup_ctrs` shifts unmasked `unit_mask` and `event` into `CTRL_WRITE` via `wrmsrl`; dom0-only path).
- Checked `xen/arch/x86/oprofile/xenoprof.c:25,65` (`uint32_t counter.ind >= OP_MAX_COUNTER` unsigned check before indexing `counter_config[counter.ind]`; dom0-only path).
- Leads produced: none.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked every array indexing site across all three files against Xen's own MSR-index hardening in `xen/arch/x86/hvm/hvm.c:3620,3627,3637` and `xen/arch/x86/msr.c:288,602`.
- `op_model_ppro.c:209-227` (`ppro_is_arch_pmu_msr`), `op_model_ppro.c:258-271` (`ppro_load_msr`), and `op_model_ppro.c:273-287` (`ppro_save_msr`): `index` is computed from the guest-controlled 32-bit `ECX` MSR number (`msr_index - 0xc1` or `msr_index - 0x186`) as signed `int` and used directly to index `msrs[index].counter` / `msrs[index].control` without `array_index_nospec(index, num_counters)`.
- `xenoprof.c:28-33,68-73` (`counter_config[counter.ind]`): gated to dom0 primary profiler at `xen/common/xenoprof.c:704`.
- `op_model_p4.c` and `op_model_ppro.c` `setup_ctrs`/`check_ctrs`/`start`/`stop`: loop counters bounded by `num_counters`, dom0-only.
- Leads produced: `X43-0006-02`.

## c. Guest memory read twice (double fetch) and guest-handle copies
- Checked all `copy_from_guest` / `copy_to_guest` / `__copy_*` / `guest_handle_okay` usage across the chunk.
- `xenoprof.c:22` (`xenoprof_arch_counter`), `xenoprof.c:42` (`xenoprof_arch_ibs_counter`), and `xenoprof.c:62` (`compat_oprof_arch_counter`): each copies the guest struct once with `copy_from_guest()` into a stack local and validates/reads only the local copy. No `__copy_*` calls or double fetches.
- `op_model_p4.c` and `op_model_ppro.c` do not access guest memory directly.
- Leads produced: none.

## d. Locking, RCU, vCPU/domain teardown races, and use-after-free
- Checked `op_model_ppro.c:229-246` (`ppro_allocate_msr`) and its callers `nmi_int.c:43-57` (`passive_domain_msr_op_checks`) and `vmx.c:3409,3723`: `ppro_allocate_msr` does not acquire `vpmu->vpmu_lock`, does not check `is_passive(v->domain)` or existing `VPMU_CONTEXT_ALLOCATED` / `vpmu->context`, overwrites `vpmu->context`, and calls `vpmu_clear(vpmu)`. When `vpmu` is enabled, clearing `VPMU_CONTEXT_ALLOCATED` causes `vpmu_arch_destroy()` (`xen/arch/x86/cpu/vpmu.c:505`) to return early without running `vpmu_clear_last()` (`vpmu.c:515-518`), leaving a dangling `per_cpu(last_vcpu, pcpu)` pointer dereferenced in `cpu_callback()` (`vpmu.c:788-801`) on CPU offline / S3 suspend. Also checked lack of compiler barrier between `vpmu->context = msr_content` (line 237) and `vpmu_set(vpmu, VPMU_PASSIVE_DOMAIN_ALLOCATED)` (line 239) relative to NMI-context `ppro_check_ctrs()` (`op_model_ppro.c:140,150-158`).
- Checked `op_model_ppro.c:248-256` (`ppro_free_msr`): called from `vmx_vcpu_destroy` / `svm_vcpu_destroy` -> `passive_domain_destroy` when the vCPU is offline during teardown; omits `vpmu->context = NULL` after `xfree()`, but no later code reads `vpmu->context` before `free_vcpu_struct()`.
- Checked `xenoprof.c:79-96` (`xenoprofile_get_mode`): called in NMI context with `curr == current`; `guest_mode(regs)` guards HVM queries, and `vmx_vmcs_enter(current)` / `vmx_vmcs_exit(current)` (`vmcs.c:850,889`) take the lockless `v == current` path.
- Checked `xenoprof.c:18-76`: all three hypercall helpers execute under `xenoprof_lock` (`xen/common/xenoprof.c:712`).
- Leads produced: `X43-0006-01`.

## e. Reference counts, leaks, and underflows
- Checked all three files for `get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain_by_id`, grant map counts, and PMU ownership / heap allocations.
- No page, domain, RCU, or grant reference counts are manipulated in the chunk.
- Checked `op_model_ppro.c:229-246` (`ppro_allocate_msr`): overwriting `vpmu->context` and clearing `VPMU_CONTEXT_ALLOCATED` when VPMU is active leaks `core2_vpmu_cxt`, `vpmu->priv_context`, and prevents `core2_vpmu_destroy()` -> `release_pmu_ownership(PMU_OWNER_HVM)` from ever executing, permanently leaking PMU ownership state. Under Qubes defaults (`vpmu=0`), allocates 128 bytes/vCPU (`num_counters * 16`) on non-passive domains, freed on `vmx_vcpu_destroy`.
- Leads produced: `X43-0006-01`.

## f. Error paths leaving state half-updated
- Checked `op_model_ppro.c:234-245` (`ppro_allocate_msr`): `xzalloc_array` failure branches to `out:` before mutating `vpmu->context` or `vpmu->flags` (prints swapped `vcpu_id`/`domain_id` in `XENLOG_G_WARNING`).
- Checked `xenoprof.c:22-26,42-43,62-66`: all error returns (`-EFAULT`, `-E2BIG`) happen before writing `counter_config[]` or `ibs_config`.
- Checked `op_model_p4.c:487-491,527-530,543-546`: error returns skip programming the counter/MSR without corrupting other entries (dom0-only).
- Leads produced: none (the `printk` argument swap in `ppro_allocate_msr:244` is noted under `X43-0006-01`).

## g. Hypercall continuations and preemption
- Checked all 24 functions for hypercall continuations and guest-controlled iteration counts.
- No continuations exist in the chunk. Every loop is bounded by a small host constant (`num_counters <= 8`, `maxbind = 2`, or fixed P4 MSR ranges `<= 63`).
- Leads produced: none.

## h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, and `panic()`
- Grepped all three chunk files: none contain `ASSERT`, `BUG`, `BUG_ON`, `domain_crash`, or `panic`.
- Checked downstream assertions reachable from `xenoprofile_get_mode()` (`xenoprof.c:87,94`): `hvm_guest_x86_mode(curr)` asserts `v == current` (satisfied by all callers `p4_check_ctrs`, `ppro_check_ctrs`, `athlon_check_ctrs`), and `vmx_vmcs_enter(curr)` asserts `vmcs_pa == this_cpu(current_vmcs)` (satisfied when `guest_mode(regs)` is true during VMX NMI VMEXIT).
- Leads produced: none.

## i. Uninitialized data copied to a guest
- None of the three chunk files call `copy_to_guest()` or `__copy_to_guest()`.
- Checked `op_model_ppro.c:234` + `258-271`: `ppro_allocate_msr()` uses `xzalloc_array()`, so valid in-bounds reads in `ppro_load_msr()` return zeroed data, not uninitialized heap contents.
- Leads produced: none.

## j. 32-bit compat translation, PV/HVM/PVH differences, and other vCPUs
- Checked `xenoprof.c:58-76` (`compat_oprof_arch_counter`) against `xen/include/hypercall-defs.c:269` (`xenoprof_op: pv32=compat, pv64=do, hvm32=-, hvm64=-`) and `xen/.config` (`CONFIG_COMPAT=y`, `CONFIG_PV32` unset): compiled into `xen-syms`, unreachable via hypercall under Qubes defaults, and dom0-gated even if PV32 were enabled.
- Checked PV vs HVM/PVH reachability across the chunk: `scope.tsv` describes reachability via `xenoprof_op`, which is PV64-only (and dom0-gated for all ops reaching this chunk), whereas HVM and PVH guests on Intel VMX directly reach `op_model_ppro.c` (`ppro_is_arch_pmu_msr`, `ppro_allocate_msr`, `ppro_load_msr`, `ppro_free_msr`, and speculatively `ppro_save_msr`) via `vmx_msr_read_intercept` (`vmx.c:3409`), `vmx_msr_write_intercept` (`vmx.c:3723`), and `vmx_vcpu_destroy` (`vmx.c:681`). SVM/AMD only calls `passive_domain_destroy`, not `passive_domain_do_rdmsr`/`wrmsr`.
- Checked other-vCPU state: `ppro_allocate_msr`/`ppro_load_msr`/`ppro_save_msr` operate only on `current`; `ppro_free_msr` runs only on offline vCPU teardown; `xenoprofile_get_mode` operates on `current`.
- Leads produced: `X43-0006-01`, `X43-0006-02`.

## k. XSM checks for stub domains and driver domains
- Checked `xen/common/xenoprof.c:647-651,690-710` and `xen/include/xsm/dummy.h:268-273`: `xsm_profile(XSM_HOOK, ...)` allows calls under dummy XSM, but `do_xenoprof_op()` restricts all non-`NONPRIV_OP` operations (`counter`, `ibs_counter`, `reserve_counters`, `setup_events`, `start`, `stop`, `release_counters`, `set_active`, `set_passive`, `set_backtrace`, `reset_*`) to `xenoprof_primary_profiler`, which only `is_hardware_domain(d)` (dom0) can acquire. Neither PV64 stub domains nor HVM/PVH driver domains can reach privileged `xenoprof_op` paths.
- Checked `vmx_msr_read_intercept` -> `passive_domain_do_rdmsr` -> `ppro_allocate_msr`: MSR intercept path has no XSM or `is_passive()` gate (`X43-0006-01`).
- Leads produced: `X43-0006-01`.

## l. Chunk XSA history
- `xsa-history.tsv` lists no XSAs directly touching `op_model_p4.c`, `op_model_ppro.c`, or `xen/arch/x86/oprofile/xenoprof.c`.
- Checked subsystem XSAs on `xen/common/xenoprof.c`: `XSA-146`/`XSA-152` (guest-triggerable unrate-limited logging -> verified `op_model_ppro.c:242` uses rate-limited `XENLOG_G_WARNING`; P4 `printk` calls are dom0-only), `XSA-151` (teardown memory leak -> same class recurs in `ppro_allocate_msr` clobbering `vpmu->context` and skipping `vpmu_arch_destroy` cleanup), and `XSA-313` (uninitialized guest-visible buffer -> verified `ppro_allocate_msr` uses `xzalloc_array`).
- Leads produced: `X43-0006-01`.

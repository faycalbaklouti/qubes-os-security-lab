# Bug-Class Checklist — X44-0070 (`r44`)

Chunk scope:
- `xen/arch/x86/include/asm/msr.h:1-160` (8 functions, `rdmsrl`/`wrmsrl` macros, per-CPU `efer` and `tsc_aux`)
- `xen/arch/x86/include/asm/vpmu.h:1-146` (10 functions, `vpmu_reg_pointer` macro, `struct arch_vpmu_ops`, `struct vpmu_struct`, `VPMU_*` state flags)
- `xen/arch/x86/include/asm/xstate.h:1-174` (2 functions, `struct xsave_struct`, `struct xstate_bndcsr`, `XSTATE_*`/`XCNTXT_MASK` constants, `VCPU_{MAP,UNMAP}_XSAVE_AREA` macros)

## `scope.tsv` Reachability Check Against Code

- `xen/arch/x86/include/asm/msr.h` (`scope.tsv`: class G, HVM/PVH emulation and VM exit handling, reached by every HVM or PVH qube; nested virt and vPMU off by default):
  - Matches for HVM and PVH qubes via `xen/arch/x86/msr.c`, `hvm/vmx/vmx.c`, `hvm/svm/svm.c`, `hvm/ioreq.c`, and `domain.c`.
  - Inaccuracy/omission in `scope.tsv` note: PV64 stub domains also reach `rdmsr`, `wrmsr` (via `wrmsrl`), `wrmsrns`, `rdmsr_safe`, `read_efer`, and `wrmsr_tsc_aux` through `xen/arch/x86/pv/emul-priv-op.c`, `pv/domain.c`, and `domain.c:paravirt_ctxt_switch_to`. Meanwhile `wrmsr_safe` and `write_efer` are only reachable by host boot/CPU-hotplug/S3 or dom0-gated paths, not by HVM/PVH/PV guests.
- `xen/arch/x86/include/asm/vpmu.h` (`scope.tsv`: class G, HVM/PVH emulation; vPMU off by default):
  - Matches that vPMU is off by default (`xen/arch/x86/cpu/vpmu.c:35-36`, `opt_vpmu_enabled = 0`, `vpmu_mode = XENPMU_MODE_OFF`; `qubes-vmm-xen/xen.spec.in` does not set `vpmu` on Xen cmdline).
  - Both HVM/PVH guests and PV64 stub domains reach the check/dispatch wrappers `vpmu_is_set` (`cpuid.c:284,441`, `vmx.c:3732`, `vpmu.c:380,413,468,507`), `vpmu_do_wrmsr` (`vmx.c:3825`, `svm.c:1981`, `pv/emul-priv-op.c:1211`), `vpmu_do_rdmsr` (`vmx.c:3514`, `svm.c:1811`, `pv/emul-priv-op.c:1025`), `vpmu_switch_from` (`domain.c:2188`), and `vpmu_switch_to` (`domain.c:2235`), all of which short-circuit to no-ops/false when vPMU is off. `vpmu_set`, `vpmu_reset`, `vpmu_clear`, and `vpmu_are_all_set`'s callers do not execute when vPMU is off, and `vpmu_allocate_context` is not compiled (`CONFIG_MEM_SHARING` disabled in `xen/.config`).
- `xen/arch/x86/include/asm/xstate.h` (`scope.tsv`: class G, HVM/PVH emulation):
  - Matches for `xgetbv` (reached by HVM/PVH guests through `hvm/emulate.c:2396` -> `x86_emulate/util-xen.c:133`, not by PV stub domains which do not set `.read_xcr`).
  - `xsave_area_compressed` is reached only through dom0 `domctl` save/restore (`hvm.c:1370`, `domctl.c:1073`) and debug-only `ASSERT`s (`xstate.c:199,257`).

## Bug-Class Review

### (a) Sizes, counts, and indices from a guest
- Checked `msr.h:32-41` (`rdmsr`), `43-48` (`rdmsrl`), `50-56` (`wrmsr`/`wrmsrl`), `59-72` (`wrmsrns`), `75-113` (`rdmsr_safe`), `116-132` (`wrmsr_safe`), `149-158` (`wrmsr_tsc_aux`): 64-bit value assembly uses 64-bit `unsigned long` or `uint64_t` before `<< 32` (no 32-bit shift overflow or sign-extension); 64-bit value splitting uses `uint32_t lo = val, hi = val >> 32`; `wrmsr_tsc_aux` takes `uint32_t` matching `msr.c:627` upper-32-bit check.
- Checked `vpmu.h:26-27` (`vpmu_reg_pointer(ctxt, offset)`): audited all callers in `xen/arch/x86/cpu/vpmu_amd.c:191-434` and `vpmu_intel.c:258-753` plus allocators (`vpmu_intel.c:437-483`, `vpmu_amd.c:467-503`); confirmed `ctxt` is always Xen-private heap memory (`vpmu->context`), offsets (`counters`/`ctrls`/`fixed_counters`/`arch_counters`) are set only by Xen at allocation time, and `from_guest` copies (`vpmu_amd.c:231`, `vpmu_intel.c:414`) only copy register arrays, never the offset fields.
- Checked `xstate.h:26-44, 52-83, 116-130`: `XSTATE_AREA_MIN_SIZE` (`512 + 64 = 576`), `XSTATE_COMPACTION_ENABLED` (`1ULL << 63`), `XSTATE_ALL` (`~(1ULL << 63)`), `struct xsave_struct` field layout (`xsave_hdr.xcomp_bv` at offset 520 < 576); `xgetbv` casts `uint32_t hi` to `uint64_t` before `<< 32`; callers of `xsave_area_compressed` (`hvm.c:1317`, `domctl.c:1071`) check buffer length `>= XSTATE_AREA_MIN_SIZE` before reading `xcomp_bv`.
- Leads produced: none.

### (b) Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`
- Checked all 20 functions and macros in `msr.h`, `vpmu.h`, and `xstate.h`: none index into arrays using guest-controlled indices. Register indices in `rdmsr`, `wrmsr`, `wrmsrns`, `rdmsr_safe`, `wrmsr_safe`, and `xgetbv` are passed straight to hardware instructions (`rdmsr`/`wrmsr`/`xgetbv`). Checked guest-reachable caller `msr.c:360,674`, which already wraps `msrs->dr_mask[]` with `array_index_nospec`.
- Leads produced: none.

### (c) Guest memory read twice (double fetch) or unchecked guest handles
- Checked all 480 lines of `msr.h`, `vpmu.h`, and `xstate.h`: no `copy_from_guest`, `copy_to_guest`, `__copy_*`, or guest pointer dereferences exist in this chunk. Verified `vpmu.h:53` comment (`/* May be shared with PV guest */`) against `vpmu_intel.c:460-479` and `vpmu_amd.c:475-498`: `vpmu->context` is private Xen heap memory, separate from guest-mapped `vpmu->xenpmu_data`.
- Leads produced: none.

### (d) Locking, RCU, teardown races, use-after-free, and per-CPU state synchronization
- Checked `msr.h:134-158` (`read_efer`, `write_efer`, `wrmsr_tsc_aux`): per-CPU `efer` and `tsc_aux` are accessed locally in non-preemptive hypervisor context and not from interrupt handlers. Traced `this_cpu(efer)` across `setup.c:1168`, `smpboot.c:334`, and `acpi/power.c:252` (initialized and restored on BSP, APs, and S3 resume). Traced `this_cpu(tsc_aux)` across `msr.c:31`, `setup.c`, `smpboot.c:330-390`, `acpi/power.c:172-318`, and `acpi/wakeup_prot.S:10-138`: `this_cpu(tsc_aux)` is never reset or resynchronized with hardware `MSR_TSC_AUX` across S3 suspend/resume, AP bringup/hotplug, or boot/kexec.
- Checked `vpmu.h:77-98` (`vpmu_set`, `vpmu_reset`, `vpmu_clear`, `vpmu_is_set`, `vpmu_are_all_set`): non-atomic bitmask operations on `vpmu->flags`. Checked all callers in `vpmu.c`, `vpmu_amd.c`, and `vpmu_intel.c`: none of the mutators execute when `vpmu_mode == XENPMU_MODE_OFF` (Qubes default); when enabled, constant-mask RMW on x86 is single-instruction per-CPU and `vpmu_lock` protects lifecycle transitions in `pvpmu_init`/`vpmu_cleanup`/`get_vpmu`/`put_vpmu`.
- Checked `xstate.h:158, 172` (`VCPU_MAP_XSAVE_AREA`, `VCPU_UNMAP_XSAVE_AREA`): directmap aliases with no dynamic mapping/teardown races (ASI support not yet implemented).
- Leads produced: `X44-0070-01`.

### (e) Reference counts
- Checked all 480 lines of `msr.h`, `vpmu.h`, and `xstate.h`: no `get_page`/`put_page`, `get_domain`/`put_domain`, RCU domain locks, or grant map counts are touched in this chunk. Checked `vpmu.h:85-89` (`vpmu_clear`): masks with `VPMU_AVAILABLE` (`vpmu->flags &= VPMU_AVAILABLE`) so `put_vpmu` (`vpmu.c:468-476`) preserves its `vpmu_count` decrement on teardown.
- Leads produced: none.

### (f) Error paths leaving state half-updated
- Checked `msr.h:75-113` (`rdmsr_safe`): under `CONFIG_CC_HAS_ASM_GOTO_OUTPUT` (enabled by `xen/Kconfig:49-52` under Fedora 41 GCC 14.3.1), faulting jumps to `fault:` and returns `-EFAULT` without modifying `*val`, unlike the `#else` path which zeroes `*val`. Audited all 53 callers of `rdmsr_safe` across `r44/xen/` (`msr.c`, `pv/emul-priv-op.c`, `hvm/vmx/vmx.c`, `hvm/svm/svm.c`, `hvm/ioreq.c`, `platform_hypercall.c`, `cpu/*.c`, `acpi/cpufreq/hwp.c`, `vtd/iommu.c`, etc.) and confirmed all callers check the return value or pre-initialize `*val`.
- Checked `msr.h:116-132` (`wrmsr_safe`): returns `-EFAULT` on `#GP` without mutating state.
- Checked `msr.h:149-158` (`wrmsr_tsc_aux`): writes `*this_tsc_aux = val` only after `wrmsrns(MSR_TSC_AUX, val)`, but lacks any resync mechanism when CPU reset zeroes hardware `MSR_TSC_AUX` across S3/hotplug.
- Checked `vpmu.h:110-133` and `xstate.h:116-130`: no multi-step state updates with partial-failure paths.
- Leads produced: `X44-0070-01`.

### (g) Hypercall continuations and preemption
- Checked all 20 functions in `msr.h`, `vpmu.h`, and `xstate.h`: all are O(1) inline helpers with no loops, no unbounded work, and no hypercall continuation state.
- Leads produced: none.

### (h) `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `domain_crash()`, and host `#GP` crash paths
- Checked `msr.h:32-72` (`rdmsr`, `rdmsrl`, `wrmsr`, `wrmsrl`, `wrmsrns`): no `_ASM_EXTABLE`, so an invalid MSR or reserved/non-canonical value causes a ring-0 `#GP` host crash. Checked all 30 `rdmsr` callers, 4 direct `wrmsr` callers, 148 `wrmsrl` callers, 41 `wrmsrns` callers, and all guest-reachable `rdmsrl` callers (`msr.c`, `hvm/`, `pv/`, `domain.c`); verified guest-facing callers restrict MSR indices via switch/constants and validate feature availability, reserved bits, and canonical addresses (`msr.c:495-514,625-628,670`, `vmx.c:3680-3726`, `pv/emul-priv-op.c:920-937`).
- Checked `vpmu.h:138-142` (`vpmu_allocate_context`): contains `ASSERT_UNREACHABLE()`, but is an unreferenced `#else` stub when `CONFIG_MEM_SHARING` is off (`built=no`).
- Checked `xstate.h:116-124` (`xgetbv`): contains `ASSERT(index)` (compiled out in release builds; `CONFIG_DEBUG` is off in `xen/.config`) and executes `xgetbv` without `_ASM_EXTABLE`. Checked sole caller `x86emul_read_xcr` (`x86_emulate/util-xen.c:118-135`) and `0f01.c:58-69`: guest `CR4.OSXSAVE` is checked, `reg == 0` returns `current->arch.xcr0` without calling `xgetbv`, `reg == 1` requires `current->domain->arch.cpuid->xstate.xgetbv1`, and all other values inject `#GP` to the guest.
- Leads produced: none.

### (i) Uninitialized data copied to a guest
- Checked all 20 functions and macros: none copy structures to guest memory. Checked output-pointer functions `rdmsr_safe` (all 53 callers check return status before returning or using `*val` under `CONFIG_CC_HAS_ASM_GOTO_OUTPUT`) and `vpmu_do_rdmsr` (`vpmu.c:145` leaves `*msr_content` untouched only for `MSR_IA32_MISC_ENABLE`, which `vmx.c:3502` pre-populates via `rdmsrl` before falling through to `vpmu_do_rdmsr`).
- Leads produced: none.

### (j) 32-bit compat translation; PV, HVM, and PVH differences; other vCPUs
- Checked integer widths and register packing in `msr.h` (`rdmsr`, `rdmsrl`, `wrmsr`, `wrmsrns`, `rdmsr_safe`, `wrmsr_safe`, `wrmsr_tsc_aux`) and `xstate.h` (`xgetbv`): all use explicit 32/64-bit types and match x86-64 `EAX`/`EDX`/`ECX` ABI.
- Checked PV vs HVM vs PVH reachability: `wrmsr_tsc_aux` is called on PV (`domain.c:2026`), VMX HVM/PVH (`vmx.c:750`), SVM HVM/PVH (`svm.c:916`), and `guest_wrmsr` (`msr.c:632`), so stale `this_cpu(tsc_aux)` affects PV, HVM, PVH, and dom0 vCPUs alike after S3/hotplug. Checked `xgetbv` eager FPU/XCR0 state across `domain.c:2128-2136` and `i387.c:31-34,120-123,175-187`: hardware `XCR0` and FPU state match `current` during HVM/PVH `hvmemul_read_xcr`; PV does not wire `.read_xcr`. Checked `vpmu_do_rdmsr`/`vpmu_do_wrmsr` across VMX, SVM, and PV (`emul-priv-op.c`).
- Leads produced: `X44-0070-01`.

### (k) XSM checks
- Checked privilege gates for all non-untrusted callers of chunk functions: `wrmsr_safe` (`is_cpufreq_controller`, `is_hwdom_pinned_vcpu`, dom0 `XENPF_resource_op`), `write_efer` (host-only S3/SVM CPU up/down), `xsave_area_compressed` (`xsm_domctl` dom0-only `setvcpuextstate`/`sethvmcontext`), and `do_xenpmu_op` (`vpmu.c:649` returns `-EOPNOTSUPP` before `xsm_pmu_op` when `!opt_vpmu_enabled`). No stub domain or driver domain bypasses an XSM check via this chunk.
- Leads produced: none.

### (l) Chunk's own XSA history (`xsa-history.tsv`)
- `XSA-67` (`4b46e7be783d`) and `XSA-293` (`eccc170053e4`) on `xen/arch/x86/include/asm/msr.h`: both addressed stale/unsynchronized FS/GS base state and `%cr4.fsgsbase` handling in `msr.h` (those helpers have since moved to `asm/fsgsbase.h`). Checked remaining cached per-CPU MSR state in `msr.h` (`this_cpu(efer)` and `this_cpu(tsc_aux)`): `this_cpu(efer)` is synchronized on BSP/AP/S3, whereas `this_cpu(tsc_aux)` exhibits the stale per-CPU MSR cache defect across S3 resume, AP bringup/hotplug, and boot/kexec.
- `XSA-269` (`ea0c08bc77fe`) on `xen/arch/x86/include/asm/vpmu.h`: removed the `supported` parameter from `vpmu_do_wrmsr`/`vpmu_do_msr` after `MSR_IA32_DEBUGCTLMSR` validation was rewritten in `vmx.c:3728-3750`. Checked `vpmu.h:110-117` and `vpmu.c:105-149`: the parameter is gone and the fix is complete.
- `xen/arch/x86/include/asm/xstate.h`: no XSAs listed in `xsa-history.tsv`.
- Leads produced: `X44-0070-01`.

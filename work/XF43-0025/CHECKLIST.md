# X43-0025 Bug-Class Checklist

Chunk: `X43-0025` | Tree: `r43` (Xen 4.19.6 + `qubes-vmm-xen` `release4.3` rel 9) | Class: `G` | File: `xen/arch/x86/include/asm/msr.h:1-438` (20 inline functions, 7 macros, `struct vcpu_msrs`, and declarations).

## Scope & Reachability Note Check (`scope.tsv`)

- `scope.tsv` describes `xen/arch/x86/include/asm/msr.h` as: "HVM/PVH emulation and VM exit handling (VMX and SVM), guest CPUID/MSR/FPU state and the instruction emulator, reached by every HVM or PVH qube; nested virtualisation and vPMU are off by default".
- Corrections against `r43` code:
  - **PV64 stub domains are omitted:** Under Qubes defaults, PV64 stub domains directly reach `wrmsrl`, `wrmsr_safe` (via `guest_wrmsr` `MSR_VIRT_SPEC_CTRL` -> `set_legacy_ssbd` on legacy AMD), `rdtsc`, `rdtsc_ordered`, `__rdfsbase`, `__rdgsbase`, `__wrfsbase`, `__wrgsbase`, `read_fs_base`, `read_gs_base`, `write_fs_base`, `write_gs_base`, `write_gs_shadow`, `read_efer`, and `wrmsr_tsc_aux` through `xen/arch/x86/pv/emul-priv-op.c`, `xen/arch/x86/pv/misc-hypercalls.c`, `xen/arch/x86/pv/domain.c`, and `xen/arch/x86/domain.c` (`load_segments`, `save_segments`, `paravirt_ctxt_switch_to`).
  - **Host/dom0-only and PV-only subsets:** `write_efer` (`msr.h:271-275`) is never reached by HVM, PVH, PV stubdom, or driver domains (only dom0 ACPI S3 resume at `acpi/power.c:272` and boot/CPU hotplug/shutdown at `svm.c:103,1565`). `__rdfsbase`, `__wrfsbase`, `__wrgsbase`, `read_fs_base`, `read_gs_base`, `write_fs_base`, and `write_gs_base` are PV64-only (plus `x86_64/traps.c:read_registers` crash dumps), not HVM/PVH paths.

## Bug-Class Review

### a. Sizes, counts, and indices from a guest
- Checked `rdmsr` (`msr.h:17-20`), `rdmsrl` (`:22-27`), `wrmsr` (`:29-32`), `wrmsrl` (`:34-40`), `wrmsr_ns` (`:43-52`), `rdmsr_safe` (`:55-68`), `wrmsr_safe` (`:71-87`), `rdtsc` (`:100-107`), `wrmsr_tsc_aux` (`:282-291`): all 64-bit splits extract unsigned 32-bit `lo` and `hi = (val >> 32)` without signed shift UB; all 64-bit joins promote the high 32-bit half to `uint64_t`/`u64` before `<< 32` and OR with an unsigned 32-bit (or zero-extended 64-bit `a__`) low half.
- Checked `msr_fold` (`:89-92`): `regs->rdx` is `uint64_t` and `regs->eax` is `uint32_t` under `__XEN__` (`xen/include/public/arch-x86/xen-x86_64.h:119-125`), so `(regs->rdx << 32) | regs->eax` discards the upper 32 bits of both registers matching x86 `EDX:EAX` semantics without UB or sign-extension.
- Checked `msr_split` (`:94-98`): `regs->rdx = val >> 32; regs->rax = (uint32_t)val;` writes zero-extended 32-bit values into both 64-bit registers.
- Checked `wrmsr_tsc_aux` (`:282-291`): takes `uint32_t val`, matching the `val != (uint32_t)val` check in `msr.c:555`, and writes `hi = 0`.
- Checked `struct vcpu_msrs` (`:296-422`): uses fixed-width `uint32_t`/`uint64_t` fields and a fixed 4-element `uint32_t dr_mask[4]`. No guest-controlled counts, sizes, or array indices are computed in `msr.h`.
- Leads: none.

### b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all 438 lines of `xen/arch/x86/include/asm/msr.h`: no array subscripting occurs in the file.
- Cross-checked callers indexing `struct vcpu_msrs.dr_mask[4]` in `xen/arch/x86/msr.c:287-290` and `msr.c:601-604`: both wrap the guest-derived MSR index in `array_index_nospec(..., ARRAY_SIZE(msrs->dr_mask))`.
- Leads: none.

### c. Guest memory double fetch and `copy_{from,to}_guest` / `guest_handle_okay`
- Checked all 438 lines of `xen/arch/x86/include/asm/msr.h`: no guest memory reads/writes, guest handles, or user-pointer dereferences exist in this header. All functions operate solely on scalar register values, hardware MSRs, `struct cpu_user_regs` in hypervisor memory, and per-CPU data.
- Leads: none.

### d. Locking, RCU, vCPU/domain teardown races, UAF, and interrupt/resume state races
- Checked `read_fs_base` (`:190-200`), `read_gs_base` (`:202-212`), `read_gs_shadow` (`:214-228`), `write_fs_base` (`:230-236`), `write_gs_base` (`:238-244`), and `write_gs_shadow` (`:246-263`):
  - `write_cr4()` (`xen/arch/x86/include/asm/processor.h:289-295`) clears `X86_CR4_FSGSBASE` in `info->cr4` before updating hardware `%cr4` and sets it only after updating `%cr4`, so an interrupt/NMI cannot observe `read_cr4() & X86_CR4_FSGSBASE` true while hardware `CR4.FSGSBASE` is 0.
  - `read_gs_shadow` and `write_gs_shadow` bracket `__rdgsbase()`/`wrgsbase` with `swapgs ... swapgs` without disabling IRQs. Verified across `r43` that Xen never accesses `%gs:` in ring 0 after boot, never context-switches an active guest vCPU from an IRQ handler (`__sync_local_execstate` at `domain.c:2183` only switches when `current == idle_vcpu && this_cpu(curr_vcpu) != current`), and nested `read_registers()` in an NMI uses balanced `swapgs` pairs.
- Checked `read_efer` / `write_efer` (`:265-275`): `this_cpu(efer)` is initialized on BSP (`setup.c:1004`) and APs (`smpboot.c:331`), restored on S3 resume (`acpi/power.c:272`), and updated exclusively via `write_efer()`.
- Checked `wrmsr_tsc_aux` (`:279-291`): `this_cpu(tsc_aux)` (`msr.c:29`) is read/written on the local CPU in non-preemptive hypervisor context, so there is no concurrent-CPU race. However, `this_cpu(tsc_aux)` is never invalidated or resynchronized with hardware `MSR_TSC_AUX` across ACPI S3 suspend/resume (`acpi/power.c:enter_state`, `smpboot.c:start_secondary`, while `percpu.c:80` preserves per-CPU areas during `SYS_STATE_suspend`), across non-parked CPU offline/online (`percpu.c:80` frees and re-zeroes per-CPU areas on AMD/Hygon where `park_offline_cpus` is false), or on cold boot if firmware leaves `MSR_TSC_AUX != 0`.
- Leads: `X43-0025-01`.

### e. Reference counts
- Checked all 438 lines of `xen/arch/x86/include/asm/msr.h`: no page, domain, grant, or RCU reference counts are acquired or released.
- Leads: none.

### f. Error paths leaving state half-updated
- Checked `rdmsr_safe` (`:55-68`): `.fixup` zeroes both `lo_` and `hi_` (`xorl %0,%0; xorl %1,%1`), writes `val = 0`, and returns `-EFAULT`.
- Checked `wrmsr_safe` (`:71-87`): `.fixup` sets `rc = -EFAULT` and returns without modifying any software state.
- Checked `wrmsr_tsc_aux` (`:282-291`): updates `*this_tsc_aux = val` only after `wrmsr(MSR_TSC_AUX, val, 0)`, so an error cannot split the update during normal operation, but hardware reset during S3 resume (or zeroing of per-CPU memory on non-parked CPU offline/online) leaves `*this_tsc_aux` out of sync with hardware `MSR_TSC_AUX`.
- Checked `write_efer` (`:271-275`): writes `this_cpu(efer) = val` before `wrmsrl(MSR_EFER, val)` (unhandled `#GP` would be fatal regardless; host/dom0-only).
- Leads: `X43-0025-01`.

### g. Hypercall continuations and preemption
- Checked all 20 functions and 7 macros in `xen/arch/x86/include/asm/msr.h`: none contain loops, guest-controlled iteration counts, or hypercall continuations; all execute O(1) inline instructions.
- Leads: none.

### h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`, and unhandled `#GP`/`#UD`
- Checked `ASSERT()` in `msr.h`: only `write_tsc(val)` (`:129`, `ASSERT(!boot_cpu_has(X86_FEATURE_TSC_RELIABLE))`), which is compiled out in release builds (`CONFIG_DEBUG` not set in `r43` `xen/.config`) and only called by host time/calibration code (`time.c:1180,2090,2119,2331,2348`), never by guests.
- Checked unhandled `#GP`/`#UD` in non-safe instruction wrappers:
  - `wrmsrl` (`:34-40`): every guest-reachable caller checks CPUID policy, reserved bits, canonicality, or 32-bit bounds (`msr.c:423-443,597-606`, `vmx.c:3606`, `domain.c:1143-1145`, `traps.c:2256`, `svm.c:359`, `xstate.c:88` with `msr.c:535`).
  - `wrmsr_ns` (`:43-52`): only called via `wrpkrs`/`wrpkrs_and_cache` (`prot-key.h:75,82`) with fixed `MSR_PKRS`, `hi = 0`, and `val == (uint32_t)val` gated by `cp->feat.pks` (`msr.c:484`); `WRMSRNS` (`0f 01 c6`) is alternative-patched only when `X86_FEATURE_WRMSRNS` is present.
  - `__rd{fs,gs}base` / `__wr{fs,gs}base` (`:146-188`) and `{read,write}_{fs,gs}_{base,shadow}` (`:190-263`): every caller checks `read_cr4() & X86_CR4_FSGSBASE` before FSGSBASE instructions and every guest-facing write path checks `is_canonical_address()` (`vmx.c:3588`, `domain.c:1143-1145`, `pv/emul-priv-op.c:1068`, `pv/misc-hypercalls.c:178,184,195`).
  - `wrmsr_tsc_aux` (`:282-291`): callers guard on `cpu_has_msr_tsc_aux` (`vmx.c:733`, `svm.c:951`, `domain.c:1961`) or `cp->extd.rdtscp || cp->feat.rdpid` (which requires hardware support via `cpufeatureset.h` `/*A`) and 32-bit bounds (`msr.c:553-556`).
  - `rdpmc` (`:133-136`): unused macro (zero callers in `r43`).
- Leads: none.

### i. Uninitialised data copied to a guest
- Checked `msr_split` (`:94-98`): overwrites full 64-bit `regs->rdx` and `regs->rax` with 32-bit zero-extended halves; `vmx.c:4525` and `svm.c:2096` zero-initialize `msr_content` and only call `msr_split` on `X86EMUL_OKAY`.
- Checked `rdmsr_safe` (`:55-68`): zeroes `lo_`, `hi_`, and `val` on fault.
- Checked `struct vcpu_msrs` (`:296-422`): allocated via `xzalloc(struct vcpu_msrs)` (`msr.c:33`); never copied as a raw struct to guest memory (only individual MSR values are extracted by `guest_rdmsr`/`domctl`).
- Leads: none.

### j. 32-bit compat translation; PV vs HVM vs PVH differences; state of other vCPUs
- Verified `CONFIG_PV32` is disabled and `CONFIG_COMPAT=y` is enabled in `r43` `xen/.config`.
- `msr_fold` (`:89-92`) and `msr_split` (`:94-98`) match x86 architectural `EDX:EAX` semantics for both 64-bit and 32-bit/compat HVM guests.
- Cross-checked PV64 vs HVM/PVH paths:
  - `wrmsr_tsc_aux` (`:282-291`) is shared across PV64 (`domain.c:1962`), VMX HVM/PVH (`vmx.c:734`), SVM HVM/PVH (`svm.c:952`), and `guest_wrmsr` (`msr.c:560`), so the stale `this_cpu(tsc_aux)` defect affects PV64, PVH, HVM, and dom0 vCPUs alike.
  - `{read,write}_{fs,gs}_base` serve PV64 guests (`pv/emul-priv-op.c`, `pv/misc-hypercalls.c`, `pv/domain.c`), while HVM accesses FS/GS bases via VMCS/VMCB; `write_gs_shadow` serves both VMX HVM (`vmx.c:728,3596`) and PV64 (`pv/emul-priv-op.c:1076`, `pv/misc-hypercalls.c:187`), while SVM uses `vmcb->kerngsbase`.
- Checked other vCPUs: every helper in `msr.h` acts strictly on local pCPU state; `guest_wrmsr` guards live hardware MSR writes with `v == curr` (`msr.c:432,443,559,606`).
- Leads: `X43-0025-01`.

### k. XSM
- No `xsm_*` checks live inside `msr.h`'s low-level register helpers.
- Cross-checked privileged callers of `msr.h` helpers under Qubes default dummy policy (`CONFIG_XSM` not set):
  - `write_efer` (`:271-275`): only via dom0 `XENPF_enter_acpi_sleep` (`xsm_platform_op`) or host boot/CPU hotplug/shutdown.
  - `wrmsr_safe` (`:71-87`): hardware writes in `msr.c:485`, `pv/emul-priv-op.c:1110-1166`, and `platform_hypercall.c:198` are gated by `is_cpufreq_controller`, `is_hwdom_pinned_vcpu`, or `xsm_platform_op` (dom0 only); only `set_legacy_ssbd` (`cpu/amd.c:709`, reached from `MSR_VIRT_SPEC_CTRL`) is guest-reachable and flips only the single `SPEC_CTRL_SSBD` bit on legacy AMD CPUs.
- Leads: none.

### l. Chunk's own XSA history (`XSA-67`, `XSA-293`)
- **XSA-67** (`4b46e7be783d`): removed stale cached PV FS/GS base reads in `emulate_privileged_op()` by adding `{rd,wr}{fs,gs}base` helpers in `msr.h` and reading live hardware state. Verified `read_fs_base`/`read_gs_base` (`msr.h:190-212`) and callers (`pv/emul-priv-op.c:547,550,905,911`, `domain.c:1916-1931`, `pv/domain.c:525-530`, `pv/misc-hypercalls.c:244`) read live hardware bases and keep `arch.pv` shadow copies synchronized on transitions.
- **XSA-293** (`eccc170053e4`, `b2dd00574a`): stopped leaving `%cr4.FSGSBASE` enabled behind a 64-bit PV guest's back by replacing `cpu_has_fsgsbase` with `read_cr4() & X86_CR4_FSGSBASE` in `msr.h:190-263` and making `info->cr4` updates interrupt-safe in `write_cr4()` (`processor.h:289`). Verified every call to `__rd{fs,gs}base` and `__wr{fs,gs}base` in `r43` (`msr.h:195,207,221,233,241`, `domain.c:1788-1793,1916-1919`) checks `read_cr4() & X86_CR4_FSGSBASE`, and `pv_make_cr4()` (`pv/domain.c:224-225`) honors the 64-bit PV guest's `CR4.FSGSBASE` choice.
- **Same-class check (stale per-CPU cached register state in `msr.h`):** audited the other per-CPU cached MSRs in `msr.h` (`this_cpu(efer)` at `:265` and `this_cpu(tsc_aux)` at `:279`). `this_cpu(efer)` is synchronized on BSP boot, AP startup, and S3 resume, whereas `this_cpu(tsc_aux)` has no resynchronization on S3 resume, CPU hotplug, or boot, producing `X43-0025-01`.
- Leads: `X43-0025-01`.

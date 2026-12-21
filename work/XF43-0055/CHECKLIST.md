# Bug-Class Checklist — X43-0055 (tree r43)

Scope reviewed:
- `xen/arch/x86/include/asm/processor.h:1-521` (26 functions plus macros/constants including Qubes patch `1018-x86-Use-Linux-s-PAT.patch` at lines 68-78)
- `xen/arch/x86/include/asm/regs.h:1-33` (1 function `read_sregs` plus macros `guest_mode` and `read_sreg`)

## Scope Reachability Note Check (`scope.tsv`)

- `xen/arch/x86/include/asm/processor.h`: `scope.tsv` lists class `G` with 168 compile-unit uses and examples `cpu/amd.c`, `cpu/common.c`, `cpu/mtrr/generic.c`. The class `G` is accurate, but the example files in `scope.tsv` are misleading for `processor.h`'s own inline functions: in `cpu/amd.c` and `cpu/common.c` the calls to `processor.h` helpers (`cpuid*`, `stts`, `enable_each_ist`, `enable_nmis`, `get_cpu_family`) execute at boot/CPU bringup, and `cpu/mtrr/generic.c` runs on dom0 MTRR update IPIs (though those IPIs can interrupt a running guest). The direct guest-reachable call sites of `processor.h` inlines are in `pv/emul-priv-op.c`, `pv/misc-hypercalls.c`, `pv/domain.c`, `xstate.c`, `i387.c`, `domain.c`, `flushtlb.c`, `cpuid.c`, `traps.c`, `hvm/vmx/vmx.c`, `hvm/vmx/vmcs.c`, `hvm/svm/svm.c`, `hvm/emulate.c`, and `hvm/ioreq.c`.
- `xen/arch/x86/include/asm/regs.h`: `scope.tsv` lists class `G` with 2 compile-unit uses (`domain.c`, `x86_64/traps.c`), which matches the two call sites of `read_sregs` (`domain.c:1910`, `x86_64/traps.c:46`); the header's `guest_mode()` and `read_sreg()` macros are additionally expanded across `traps.c`, `pv/emul-priv-op.c`, `pv/emul-gate-op.c`, and `x86_emulate.c`.

## Bug-Class Pass

### a. Sizes, counts and indices from a guest
- Checked `cpu_nr_siblings()` (`processor.h:125-128`) and `cpu_to_core`/`cpu_to_socket` (`processor.h:120-121`): `cpu_data[cpu]` is indexed only by pCPU IDs from `credit2.c:884,911` (`rqd->active` cpumask) during boot/hotplug/dom0 cpupool ops.
- Checked `cpuid_count()`, `cpuid()`, `cpuid_{eax,ebx,ecx,edx}()`, `cpuid_count_{ebx,edx}()` (`processor.h:131-224`): leaf/subleaf arguments are compile-time constants in all callers.
- Checked `cr3_pa()` (`processor.h:250-253`) and `cr3_pcid()` (`processor.h:255-258`): `X86_CR3_ADDR_MASK` (`x86-defns.h:49`, `PAGE_MASK & PADDR_MASK`) cleanly isolates bits 51:12 without truncation or sign extension.
- Checked `set_ist()` (`processor.h:352-359`): `ist` is stored into 8-bit `idt->ist` (`desc.h:125`) and all callers (`processor.h:363-366,371-374`, `crash.c:63,135`) pass constants `0..4` (`<= IST_MAX`).
- Checked `get_cpu_family()` (`processor.h:471-491`): `uint8_t fam = (raw >> 8) & 0xf; if (fam == 0xf) fam += (raw >> 20) & 0xff;` can wrap `uint8_t` only if `base_fam == 0xf` and `ext_fam >= 0xf1`; all callers (`cpu/common.c:355,440`, `hvm/ioreq.c:287`) pass host CPUID leaf 1 EAX or dom0-configured `d->arch.cpuid->basic.raw_fms`, never guest-controlled values. Optional `model`/`stepping` pointers are NULL-checked at lines 479 and 488.
- Checked macros in `processor.h:21-78` (including Qubes patch `1018-x86-Use-Linux-s-PAT.patch` at lines 68-78): `XEN_MSR_PAT` uses `_AC(..., ULL)` shifts, is statically validated against `_PAGE_*` by `BUILD_BUG_ON` in `mm.c:6702-6765`, and is consumed dynamically via shift/mask in `mm.c:955`, `hvm/mtrr.c:79`, and `pv/emul-priv-op.c:929`.
- Checked `regs.h:guest_mode()` (`regs.h:7-17`): unsigned subtraction `diff = (uintptr_t)guest_cpu_user_regs() - (uintptr_t)(r)` falls back to `(r)->cs != __HYPERVISOR_CS` on wrap or IST frames.
- Leads produced: none.

### b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked every array subscript in both headers: `cpu_data[_cpu]` (`processor.h:120,121,127`) and `&idt[X86_EXC_*]` (`processor.h:363-366,371-374`). None are indexed by guest-controlled values.
- Leads produced: none.

### c. Guest memory read twice (double fetch) and guest handle copy helpers
- Checked all 554 lines of `processor.h` and `regs.h`: neither file dereferences guest pointers, uses guest handles, or calls `copy_from_guest`/`copy_to_guest`/`guest_handle_okay`.
- Leads produced: none.

### d. Locking, interrupt re-entrancy, RCU, teardown races, and use-after-free
- Checked `write_cr4()` (`processor.h:265-296`) and its callers (`pv/emul-priv-op.c:840`, `flushtlb.c:102,103,150,163`, `cpu/mtrr/generic.c:466,494`, `smpboot.c:364`, `pv/dom0_build.c:1066,1073`, `tboot.c:363`, `machine_kexec.c:183`): `write_cr4()` updates `info->cr4` in two steps around `mov %[val], %%cr4` (lines 289, 291, 295) without disabling IRQs. When `pv/emul-priv-op.c:write_cr:840` calls `write_cr4(pv_make_cr4(curr))` with IRQs enabled (re-enabled by `entry.S:879`) to transition `CR4.FSGSBASE` from `0 -> 1`, a nested interrupt calling `do_tlb_flush()` (`flushtlb.c:100-104`, via `invalidate_interrupt()` IPI at `smp.c:248-256`) or `mtrr/generic.c:prepare_set`/`post_set` (`mtrr/generic.c:464-466,494`) between line 291 and line 295 reads `info->cr4` with `FSGSBASE=0`, writes `FSGSBASE=0` back to hardware `%cr4`, and returns to line 295 where `info->cr4 = val` records `FSGSBASE=1` while hardware `%cr4` has `FSGSBASE=0`. The next `{rd,wr}{fs,gs}{base,shadow}()` or `save_segments()`/`load_segments()` executes an FSGSBASE instruction in ring 0 and triggers a fatal `#UD` panic (`traps.c:1232`).
- Checked `stts()` (`processor.h:304-307`) and `write_cr0()` (`processor.h:233-236`): checked all `write_cr0`/`clts` callers across `r43`; no interrupt handler leaves host `CR0` changed across return (`mtrr/generic.c:454,490` restores `CR0.CD` before returning), and `CR0` has no per-CPU shadow copy.
- Checked `read_cr0()`/`write_cr0()`/`clts()` ordering with FPU/XSAVE asm in `xstate.c:984-1064` and `i387.c:206-304`: control-flow branches (`cpu_has_xsavec`, `curr->fpu_dirtied`) and out-of-line `xrstor()` calls prevent compiler reordering of FPU instructions across `clts()`/`write_cr0()`.
- Checked `write_cr3()` (`processor.h:245-248`): includes `"memory"` clobber; callers hold IRQs disabled in `flushtlb.c:93,125` and `pv/domain.c:483` (shadow path).
- Checked `set_ist()` / `enable_each_ist()` / `disable_each_ist()` (`processor.h:352-375`): `ACCESS_ONCE(idt->ist) = ist` performs an atomic single-byte write to per-pCPU `idt_tables[cpu]` ordered after `svm_vmload_pa(host_vmcb)` (`svm.c:912-915`) and before guest `VMLOAD` (`svm.c:944`).
- Checked `enable_nmis()` (`processor.h:413-451`): called in `vmx_vmexit_handler` (`vmx.c:4133`) with NMIs blocked and IRQs disabled (`local_irq_enable()` follows at `vmx.c:4146`), and in boot/kexec with IRQs off.
- Checked `read_sregs()` (`regs.h:25-31`): reads hardware `ds/es/fs/gs` into caller-owned `struct cpu_user_regs` before segment modification (`domain.c:1910`) or during register dump (`x86_64/traps.c:46`).
- Leads produced: `X43-0055-01`.

### e. Reference counts
- Checked all functions in `processor.h` and `regs.h`: none acquire or release page, domain, grant, or RCU references.
- Leads produced: none.

### f. Error paths that leave state half-updated
- Checked all 27 functions in `processor.h` and `regs.h`: none have error return paths or multi-resource cleanup paths (the transient half-updated `info->cr4` window in `write_cr4()` is an interrupt-reentrancy race recorded under `d` and `l` as `X43-0055-01`).
- Leads produced: none.

### g. Hypercall continuations and preemption
- Checked all functions in `processor.h` and `regs.h`: none implement loops, continuations, or unbounded work (`rep_nop()` at `processor.h:389-392` emits a single `PAUSE` instruction).
- Leads produced: none.

### h. `ASSERT()`-only checks and guest-reachable `BUG()`/`BUG_ON()`/`domain_crash()`/`panic()`
- Checked `write_cr4()` (`processor.h:271,273`): `ASSERT(!(val & X86_CR4_PGE) || !(val & X86_CR4_PCIDE))` and `ASSERT(!(val & X86_CR4_PCIDE))` are debug assertions of invariants already maintained by `pv_make_cr4()` (`pv/domain.c:206-209`) and `switch_cr3_cr4()` (`flushtlb.c:146-163`).
- Checked `set_ist()` (`processor.h:355`): `ASSERT(ist <= IST_MAX)` checks constant caller arguments `0..4`.
- Checked `regs.h:guest_mode()` (`regs.h:11,14`): debug assertions on stack frame offset and `__HYPERVISOR_CS`; release builds evaluate `!diff || ((r)->cs != __HYPERVISOR_CS)`.
- Checked for `BUG`/`BUG_ON`/`domain_crash`/`panic` in both headers: none directly in the headers (note that `X43-0055-01` in `write_cr4()` leads to a ring-0 `#UD` panic in `traps.c:1232`).
- Leads produced: `X43-0055-01` (indirect `#UD` panic consequence).

### i. Uninitialised data copied to a guest
- Checked `read_sregs()` (`regs.h:25-31`): `regs->{ds,es,fs,gs}` are `uint16_t` (`xen-x86_64.h:187-190`), matching 16-bit `mov %%sreg, %0`; adjacent `_pad3..6` are zeroed at vCPU allocation (`domain.c:save_segments`) and `read_registers` (`x86_64/traps.c:46`) prints to console rather than copying to guests.
- Checked `read_sreg()` (`regs.h:19-23`): `mov %%sreg, %0` into 32-bit `unsigned int __sel` architecturally zero-extends the 16-bit selector to 32/64 bits.
- Checked `cpuid*` (`processor.h:131-224`) and `read_cr0`/`read_cr2`/`read_cr4`: full-width register writes or zero-extended return values.
- Leads produced: none.

### j. 32-bit compat translation, PV/HVM/PVH differences, and cross-vCPU/pCPU state
- Checked `CONFIG_PV32` in `r43` `xen/.config`: disabled.
- Checked PV64 vs HVM/PVH handling of CR4 (`processor.h:265-296`, `pv/emul-priv-op.c:838-842`, `pv/domain.c:147-228`): only PV64 domains (Qubes HVM stub domains, or PV64 domains) directly update host hardware `CR4.FSGSBASE` through `write_cr4()` with IRQs enabled, creating the cross-pCPU TLB-flush IPI race (`X43-0055-01`). HVM/PVH guests virtualize CR4 in VMCS/VMCB.
- Checked Intel VMX vs AMD SVM IST handling (`processor.h:352-375`): `enable_each_ist`/`disable_each_ist` are invoked only on AMD SVM (`svm.c:915,944`) because VMX saves/restores host TR across VMEXIT; ordering relative to `svm_vmload_pa` was verified.
- Checked `XEN_SYSCALL_MASK` (`processor.h:62-64`): clears `AC|VM|RF|NT|DF|IF|TF` on 64-bit `SYSCALL`; PV guests always run with hardware `IOPL=0` (`pv/emul-priv-op.c:1360`).
- Leads produced: `X43-0055-01`.

### k. XSM checks
- Checked both headers for privileged operations without XSM checks: neither header contains hypercall dispatchers or XSM calls directly. Verified XSM/privilege gates on dom0-only callers of `cpu_nr_siblings`, `cpuid*`, `cr3_pa`, and `set_in_cr4` (`xsm_do_mca(XSM_PRIV)` at `mce.c:1366`, `xsm_domctl` for `gdbsx` and `hvm_save`/`hvm_load`, `xenoprof_primary_profiler` at `xenoprof.c:734` + `xsm_profile`, `XEN_PLATFORM_OP` `XSM_PRIV` for ACPI/MTRR/microcode, and `XSM_PRIV` for cpupool sysctls).
- Leads produced: none.

### l. Chunk XSA history (`xsa-history.tsv`)
- `XSA-173` (`8b17648339ba`, shadow superpage GFN width): `processor.h` only declares `paddr_bits`/`hap_paddr_bits`; `CONFIG_SHADOW_PAGING` is disabled in `r43`.
- `XSA-260` (`5d37af364dc1`, `#DB` IST for PV `MOV SS`/`POP SS`): checked `IST_DB`/`IST_MAX` (`processor.h:347,349`), `enable_each_ist` (`processor.h:366`), and `disable_each_ist` (`processor.h:374`); `#DB` IST is consistently included in both enable and disable paths.
- `XSA-293` (`eccc170053e4`, PV64 `CR4.FSGSBASE` handling and two-step `write_cr4()`): checked `processor.h:265-296` and callers. The XSA-293 two-step update in `write_cr4()` handled interrupts that only *read* `info->cr4`, but missed interrupts that *write* CR4 via `read_cr4()`/`write_cr4()` (`do_tlb_flush()` in `flushtlb.c:100-104` and `mtrr/generic.c:464-466,494`), leaving `info->cr4.FSGSBASE=1` while hardware `CR4.FSGSBASE=0` (`X43-0055-01`).
- `XSA-305` (`070e8ce9d3ac`, TSX Async Abort): `processor.h:493-495` contains only `extern`/`void` declarations for `opt_tsx`, `rtm_disabled`, `tsx_init`.
- `XSA-433` (`f91c5ea97067`, Zenbleed): `processor.h` contains only function declarations for AMD/microcode mitigation controls (`processor.h:497-501`).
- `XSA-494` (`622c9a5ba95d`, `pgtable_vcpu` tracking of loaded CR3 page tables): `processor.h:384` declares `DECLARE_PER_CPU(struct vcpu *, pgtable_vcpu)`. Notably, XSA-494 resolved an analogous interrupt-induced desynchronization between per-CPU page-table tracking and hardware CR3 by disabling IRQs around updates, whereas `write_cr4()`'s `info->cr4` tracking in `processor.h:265-296` remains interruptible when called from `pv/emul-priv-op.c:840` (`X43-0055-01`).
- `XSA-534` (`49aba1155643`, XPTI mapcache mapping on >5 TiB Intel hosts): affects >5 TiB `CONFIG_BIGMEM`/mapcache XPTI setups outside `processor.h` inline functions; tracked upstream and in tracker advisory `82-LOW-OPTIN-UPSTREAM-xen-xsa-534-and-xsa-540-non-default-hosts.md`.
- Leads produced: `X43-0055-01`.

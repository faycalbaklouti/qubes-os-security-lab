# Bug-Class Checklist: X44-0081 (`xen/arch/x86/xstate.c:1-1095`, tree `r44`)

## Reachability check vs `scope.tsv`

`scope.tsv` classifies `xen/arch/x86/xstate.c` as class `G` with the note: *"HVM/PVH emulation and VM exit handling (VMX and SVM), guest CPUID/MSR/FPU state and the instruction emulator, reached by every HVM or PVH qube; nested virtualisation and vPMU are off by default."*

Verified against the `r44` code:
- Class `G` is accurate.
- In addition to every HVM and PVH qube (including driver domains), **PV64 stub domains** also reach `xstate.c` directly: `handle_xsetbv()` via PV privileged `XSETBV` emulation (`xen/arch/x86/pv/emul-priv-op.c:1296,1353` -> `x86emul_write_xcr()`), `xsave()`/`xrstor()`/`set_xcr0()` on every context switch (`xen/arch/x86/domain.c:2112,2130,2136` -> `xen/arch/x86/i387.c`), and `xstate_uncompressed_size()`/`xstate_compressed_size()` on PV `CPUID` leaf `0xd` (`xen/arch/x86/cpuid.c:473,478`). `scope.tsv` omits PV64 stubdom reachability.
- Conversely, several functions in this file are not directly callable by untrusted domains: `xstate_init()` and `setup_xstate_features()` are boot/pCPU-bringup only; `check_new_xstate()` and `xstate_check_sizes()` are not built (`CONFIG_SELF_TESTS` is off in `xen/.config`); `get_msr_xss()` has its sole caller in the unbuilt `xstate_check_sizes()`; `xstate_alloc_save_area()`/`xstate_free_save_area()` are vCPU create/destroy only; and `validate_xstate()`, `compress_xsave_states()`, `expand_xsave_states()`, `setup_xstate_comp()`, and `xsave_enabled()` are invoked only from `XSM_PRIV` (dom0) domctls (`CONFIG_MEM_SHARING` is off).
- `read_bndcfgu()` and `xstate_set_init()` are reachable only from `adjust_bnd()` (`xen/arch/x86/x86_emulate/x86_emulate.c:1204,1222`) when both host `cpu_has_mpx` and guest `vcpu_has_mpx()` are set; `X86_FEATURE_MPX` is opt-in (`/*s */` in `cpufeatureset.h:202`) and not enabled by default for HVM/PVH guests in Xen or Qubes libvirt config.

---

## Per-class checks (a–l)

### a. Sizes, counts and indices from a guest
- Checked `xstate_uncompressed_size()` (`xstate.c:615-645`) and `xstate_compressed_size()` (`xstate.c:647-677`): both iterate via `for_each_set_bit(i, ...)` over `v->arch.xcr0` (and `v->arch.msrs->xss.raw` in the compressed case) indexing `raw_cpu_policy.xstate.comp[i]`, which has `CPUID_GUEST_NR_XSTATE = 63` entries (`cpu-policy.h:66,264`). `v->arch.xcr0` is restricted by `handle_xsetbv()` (`xstate.c:978,988`) and `validate_xstate()` (`xstate.c:949,954`) to `xcr0_max` and `xfeature_mask`, which is masked to `XCNTXT_MASK` (highest bit 18, `X86_XCR0_TILE_DATA`, well below 63). `msrs->xss.raw` is constrained to `0` by `guest_wrmsr()` (`xen/arch/x86/msr.c:606`). Component sizes and offsets come from host CPUID leaf `0xd` and cannot overflow `unsigned int`.
- Checked `setup_xstate_comp()` (`xstate.c:139-167`), `expand_xsave_states()` (`xstate.c:180-236`), and `compress_xsave_states()` (`xstate.c:248-305`): `comp_offsets` has `sizeof(xfeature_mask)*8 = 64` `uint16_t` elements; loop runs `i = 2; i < xstate_features` where `xstate_features = flsl(xfeature_mask) <= 19`. Noted two latent code issues in the dead compacted path (`XSTATE_XSAVES_ONLY == 0` at `xstate.h:40`, and both callers require `XSM_PRIV`): `comp_offsets[]` is not zero-initialized on the stack before `setup_xstate_comp()`, and `fls(feature)` (`xstate.c:219,288`) takes a 32-bit `int` rather than `flsl()`. Neither can be reached while `XSTATE_XSAVES_ONLY` is 0 and `XCNTXT_MASK` stays below bit 32.
- Checked `xstate_alloc_save_area()` (`xstate.c:513-576`): `size` comes strictly from host `xsave_cntxt_size` (`XSTATE_AREA_MIN_SIZE` minimum) or `max(xstate_sizes[2..]) + XSTATE_AREA_MIN_SIZE` for idle vCPUs on `XSAVEC` hosts (`576` is already 64-byte aligned).
- Checked `handle_xsetbv()` (`xstate.c:965-1022`): `index` checked `!= 0` (`xstate.c:971`); `new_bv` checked against `~xcr0_max` and `valid_xcr0(new_bv)` (`xstate.c:988`).
- Leads produced: none.

### b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked every array index in `xstate.c`:
  - `xstate_sizes[leaf]` / `xstate_offsets[leaf]` (`xstate.c:121-132,163,226-229,295-298,541-542,1048`): `leaf` / `i` are either boot-only host CPUID indices, `ilog2(X86_XCR0_BNDCSR)` (compile-time constant 4), or dom0-only `expand_xsave_states`/`compress_xsave_states` indices inside the dead compacted path.
  - `raw_cpu_policy.xstate.comp[i]` (`xstate.c:636,666`): `i` is a bit position from `for_each_set_bit()` on `v->arch.xcr0` (already masked to `xcr0_max <= XCNTXT_MASK`, bit <= 18, and bounded by 63 because bit 63 is never set in `v->arch.xcr0`). The guest cannot supply an out-of-bounds index via a range check that speculation could bypass; bit indices come from `ffs_g` on a stored `uint64_t` already validated at `XSETBV` time.
  - `ptr->fpu_sse.x[FPU_WORD_SIZE_OFFSET]` (`xstate.c:379,410`), `hdr->reserved[i]` (`xstate.c:959`), `idle_vcpu[smp_processor_id()]` (`xstate.c:1028,1061`): fixed constants or host CPU ID.
- Leads produced: none.

### c. Guest memory double-fetch and guest handle copies
- Checked the entire file for `copy_from_guest`, `copy_to_guest`, `__copy_*`, and `guest_handle_okay`: none exist in `xen/arch/x86/xstate.c`.
- All data operated on by `xstate.c` is either in registers (passed from trap/VM-exit handlers), in Xen-allocated per-vCPU `v->arch.xsave_area` (`_xvzalloc`), or in Xen-side buffers copied by dom0-only `domctl.c` / `hvm.c` callers prior to invoking `validate_xstate()`/`compress_xsave_states()`/`expand_xsave_states()`.
- Leads produced: none.

### d. Locking, RCU, teardown races, and use-after-free
- Checked per-CPU cache accessors (`set_xcr0`, `get_xcr0`, `set_msr_xss`, `get_msr_xss` at `xstate.c:62-99`): operate only on `this_cpu(xcr0)` and `this_cpu(xss)` from non-preemptible hypervisor context.
- Checked `xsave()` (`xstate.c:307-380`), `xrstor()` (`xstate.c:382-500`), `handle_xsetbv()` (`xstate.c:965-1022`), `read_bndcfgu()` (`xstate.c:1024-1055`), and `xstate_set_init()` (`xstate.c:1057-1085`): all operate on `current` (or `p`/`n` during `__context_switch` on the local pCPU, or `idle_vcpu[smp_processor_id()]` on the local pCPU), so there is no concurrent access to `v->arch.xsave_area` or `v->arch.xcr0*`.
- Checked `expand_xsave_states()` (`xstate.c:180-236`) and `compress_xsave_states()` (`xstate.c:248-305`): callers in `domctl.c:980,1079` pause the target vCPU (`vcpu_pause(v)`); callers in `hvm.c` (`hvm_save`/`hvm_load`) pause the domain (`domain_pause(d)`).
- Checked `xstate_free_save_area()` (`xstate.c:578-581`): uses `XVFREE(v->arch.xsave_area)` only on `arch_vcpu_create()` failure or `arch_vcpu_destroy()` after the vCPU is no longer schedulable.
- Checked `VCPU_MAP_XSAVE_AREA` / `VCPU_UNMAP_XSAVE_AREA` pairing across `expand_xsave_states` (`xstate.c:182,235`), `compress_xsave_states` (`xstate.c:250,304`), `handle_xsetbv` (`xstate.c:1010,1015`), and `xstate_set_init` (`xstate.c:1075,1078`): all balanced on every return path.
- Leads produced: none.

### e. Reference counts
- Checked the entire file for `get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain*`, and grant references: `xstate.c` acquires and releases no page, domain, RCU, or grant reference counts.
- Checked memory allocations: `setup_xstate_features()` (`xstate.c:108-114`) allocates `xstate_offsets` and `xstate_sizes` once on BSP boot (if the second fails, `xstate_init:935` calls `BUG()`). `xstate_alloc_save_area()` (`xstate.c:548`) allocates `v->arch.xsave_area`, freed by `xstate_free_save_area()` (`xstate.c:580`) on every `arch_vcpu_create` fail path and `arch_vcpu_destroy`.
- Leads produced: none.

### f. Error paths that leave state half-updated
- Checked `set_xcr0()` (`xstate.c:62-75`): `*this_xcr0` is updated only after `xsetbv()` returns `true` (`xstate.c:68-71`), so a fault leaves the per-CPU cache accurate.
- Checked `handle_xsetbv()` (`xstate.c:965-1022`): `curr->arch.xcr0` and `curr->arch.xcr0_accum` are updated (`xstate.c:1002-1003`) only after `index`, `xcr0_max`, `valid_xcr0()`, and `set_xcr0(new_bv)` all succeed. If `mask` is non-zero, `clts()` is always balanced by `if ( cr0 & X86_CR0_TS ) write_cr0(cr0)` (`xstate.c:1012-1018`).
- Checked `xsave()` (`xstate.c:347-359`): if hardware skips writing `fip.addr`, `orig_fip` is restored before returning (`xstate.c:357`).
- Checked `xrstor()` (`xstate.c:408-499`): stage-1 and stage-2 fault recovery sanitize `xstate_bv`, `xcomp_bv`, `mxcsr`, and `reserved[]` before retrying, and if a 3rd fault occurs, `domain_crash(current->domain)` terminates the domain.
- Checked `read_bndcfgu()` (`xstate.c:1024-1055`) and `xstate_set_init()` (`xstate.c:1057-1085`): `CR0.TS` is saved before `clts()` and restored if originally set; in `xstate_set_init()`, `set_xcr0(xcr0 | mask)` failure returns before `clts()` or modifying `xstate->xsave_hdr`, and `xcr0` is restored afterwards.
- Leads produced: none.

### g. Hypercall continuations and preemption
- Checked all loops in `xstate.c`:
  - `setup_xstate_features()` (`xstate.c:117`): bounded by `xstate_features <= 19` (boot only).
  - `setup_xstate_comp()` (`xstate.c:156`): bounded by `xstate_features <= 19`.
  - `expand_xsave_states()` (`xstate.c:216`) and `compress_xsave_states()` (`xstate.c:285`): loop over set bits of 64-bit `valid` (at most 62 iterations; dead path while `XSTATE_XSAVES_ONLY == 0`).
  - `xrstor()` (`xstate.c:408`): fault-recovery loop executes at most 3 iterations (`faults` = 0 -> 1 -> 2 -> 3 -> `domain_crash` and `return`).
  - `xstate_alloc_save_area()` (`xstate.c:540`): bounded by `xstate_features <= 19`.
  - `xstate_uncompressed_size()` (`xstate.c:634`) and `xstate_compressed_size()` (`xstate.c:664`): `for_each_set_bit` over at most 62 bits (in practice <= 11 bits in `XCNTXT_MASK`).
  - `validate_xstate()` (`xstate.c:958`): fixed 6 iterations (`ARRAY_SIZE(hdr->reserved)`).
- No unbounded loops or continuation state exist in `xstate.c`.
- Leads produced: none.

### h. Release-stripped `ASSERT()` checks, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- Audited every `ASSERT`, `BUG`, `BUG_ON`, `domain_crash`, and `panic` in `xstate.c`:
  - `setup_xstate_features()` `BUG_ON`s (`xstate.c:130-132`), `xstate_init()` `BUG`/`BUG_ON`s (`xstate.c:889,896-897,910,930-931,935`), `xstate_alloc_save_area()` `BUG_ON(size < XSTATE_AREA_MIN_SIZE)` (`xstate.c:530`): boot/pCPU init invariants on host CPUID, unreachable by guests.
  - `check_new_xstate()`/`xstate_check_sizes()` `BUG`/`BUG_ON`/`panic` (`xstate.c:691-777,855`): not built (`CONFIG_SELF_TESTS` is off).
  - `expand_xsave_states()`/`compress_xsave_states()` `BUG_ON`s (`xstate.c:189,191,225,226,255,256,294,295`) and `ASSERT`s (`xstate.c:166,199,257`): dom0 `XSM_PRIV` callers only (`domctl.c` and `hvm.c` enforce `xsave_enabled`/`xcr0_accum != 0`, exact size, and uncompressed format before calling).
  - `xrstor()` `domain_crash(current->domain)` (`xstate.c:497`): only crashes the offending guest domain after 3 consecutive `XRSTOR` faults (cannot occur from normal host state; in `xstate_set_init()` with `v = idle_vcpu`, `xsave_hdr` is zeroed and `mxcsr` is `MXCSR_DEFAULT`, so `xrstor` cannot fault).
  - `handle_xsetbv()` `domain_crash(curr->domain)` (`xstate.c:983,996`): only crashes the calling domain if `xcr0_max` exceeds `xfeature_mask` (cannot happen under `recalculate_xstate()`) or hardware unexpectedly rejects an already-validated `new_bv` (all `XCNTXT_MASK` dependencies are checked in `valid_xcr0()`).
  - `xstate_uncompressed_size()`/`xstate_compressed_size()` `ASSERT`s (`xstate.c:620,639,651,668`): stripped in release builds, but callers (`handle_xsetbv`, `validate_xstate`, `guest_wrmsr`, `recalculate_xstate`) guarantee `xcr0 <= XCNTXT_MASK <= X86_XCR0_STATES` and `xss == 0`, so every set bit `i` has valid host `raw_cpu_policy.xstate.comp[i]` entries.
  - `xstate_set_init()` `ASSERT_UNREACHABLE()` (`xstate.c:1066`) and `BUG()` (`xstate.c:1084`): guarded by `if ( ~xfeature_mask & mask ) return;` so release builds still bail safely; line 1084 only runs `set_xcr0(xcr0)` to restore a previously active hardware `xcr0` value (and sole caller `adjust_bnd` already verified `xcr0` has `BNDREGS`, so `~xcr0 & mask` is 0).
- Leads produced: none.

### i. Uninitialized data copied to a guest
- Checked `xstate_alloc_save_area()` (`xstate.c:548`): uses `_xvzalloc(size, __alignof(*save_area))`, zero-initializing the entire save area before initializing `fcw`, `ftw`, and `mxcsr`.
- Checked `expand_xsave_states()` (`xstate.c:205-206`): zeroes the entire destination beyond `XSTATE_AREA_MIN_SIZE` before copying components (and in the active uncompressed path at line 195 copies the zero-allocated `v->arch.xsave_area` to dom0).
- Checked `xsave()` (`xstate.c:307-380`) and `xrstor()` (`xstate.c:382-500`): `xrstor()` executes `fnclex; ffree %st(7); fildl ptr->fpu_sse` when `cpu_bug_fpu_ptrs` is set (pre-Fam17h AMD without `RSTR_FP_ERR_PTRS`) to scrub previous-guest x87 FIP/FDP/FOP pointers (XSA-52 / XSA-172). `handle_xsetbv()` (`xstate.c:1001-1019`) zeroes newly enabled non-FP/SSE extended states in hardware via `xrstor(curr, mask)` so prior domains' YMM/ZMM/PKRU/BND register contents cannot leak (XSA-62). Note: the microarchitectural cross-domain FPU/AVX state/frequency side-channel in `i387.c`/`xstate.h` (`fpu_xrstor` using `xcr0_accum` rather than `xfeature_mask`, and lazy FPU on `r43`) is outside `xstate.c` and already tracked (`qubes-issues#11369`).
- Leads produced: none.

### j. 32-bit compat translation; PV vs HVM vs PVH differences; other vCPUs' state
- `CONFIG_PV32` is disabled in Qubes `xen/.config` (`# CONFIG_PV32 is not set`), and `xstate.c` has no 32-bit compat translation code.
- Checked PV vs HVM/PVH differences in callers of `xstate.c`:
  - `handle_xsetbv()`: PV64 reaches it via `pv/emul-priv-op.c:1296` -> `x86_emulate` (`0f01.c:71-82`, which checks `CR4.OSXSAVE` and `mode_ring0()`) -> `x86emul_write_xcr()`. HVM/PVH reaches it via VMX `EXIT_REASON_XSETBV` (`vmx.c:4804`, hardware checks `CR4.OSXSAVE` and CPL==0 before VM exit), SVM `VMEXIT_XSETBV` (`svm.c:2964`, hardware checks `CR4.OSXSAVE`, Xen checks `vmcb_get_cpl(vmcb)`), HVM instruction emulation (`0f01.c:71-82`), `hvm_set_cr4()` for `CR4.PKE` (`hvm.c:2540-2554`), and `guest_wrmsr()` for `MSR_IA32_BNDCFGS` (`msr.c:584-596`).
  - Checked `xsave()` FIP width handling (`xstate.c:325-379`): PV64 and HVM use `v->domain->arch.x87_fip_width` (0, 4, or 8, validated in `hvm.c:4328`), with safe auto-detection via `bad_fip` poison.
  - Checked `arch_set_info_hvm_guest()` (`xen/arch/x86/hvm/domain.c:250-288`, outside this chunk): noted an out-of-chunk interaction where an HVM/PVH guest using `VCPUOP_initialise` to bring up an AP with `CR4.PKE=1` sets `guest_cr[4]` directly without going through `hvm_set_cr4()`'s `X86_XCR0_PKRU` forcing (`hvm.c:2540`), leaving `v->arch.xcr0_accum` without `X86_XCR0_PKRU` until `XSETBV`. That defect, if relevant, lives in `xen/arch/x86/hvm/domain.c`, not in `xen/arch/x86/xstate.c`.
- Checked state of other vCPUs: `xstate.c` only operates on `current`/`v` (when `v` is paused by dom0 or being switched on the local pCPU) and `idle_vcpu[smp_processor_id()]`.
- Leads produced: none.

### k. XSM checks for stub domains and driver domains
- Checked every entry point reaching `xstate.c`:
  - `XEN_DOMCTL_getvcpuextstate`, `XEN_DOMCTL_setvcpuextstate`, `XEN_DOMCTL_gethvmcontext`, `XEN_DOMCTL_gethvmcontext_partial`, `XEN_DOMCTL_sethvmcontext`: all pass through `xsm_domctl(XSM_PRIV, d, op)` at `xen/common/domctl.c:550`, which under dummy XSM (`xen/include/xsm/dummy.h:97-100,151-175`) allows only `is_control_domain(src)` (dom0). Neither a PV64 stub domain (`XSM_DM_PRIV`) nor a driver domain can invoke them.
  - `XSETBV`, `CPUID 0xd`, `CR4.PKE`, `MSR_IA32_BNDCFGS`, and context switches operate solely on `current` (the caller's own vCPU).
- Leads produced: none.

### l. Chunk's own XSA history (XSA-52, XSA-53, XSA-62, XSA-172)
- **XSA-52 (`8dcf9f011345`) & XSA-172 (`7bd9dc3adfbb`)** — AMD pre-Fam17h x87 FIP/FDP/FOP leak on `XRSTOR`:
  - Checked `xrstor()` (`xstate.c:396-401`): `if ( cpu_bug_fpu_ptrs && !(ptr->fpu_sse.fsw & ~ptr->fpu_sse.fcw & 0x003f) )` executes `fnclex; ffree %st(7); fildl %0`.
  - Verified XSA-172's ES calculation (`fsw & ~fcw & 0x003f`) is intact and `X86_BUG_FPU_PTRS` is set on AMD CPUs lacking `X86_FEATURE_RSTR_FP_ERR_PTRS` (`xen/arch/x86/cpu/amd.c:1110-1111`).
  - **Non-security functional regression noted**: commit `d2a95f1c3ef9` (2018) dropped the `(mask & ptr->xsave_hdr.xstate_bv & X86_XCR0_FP)` guard from `xstate.c:396`. Consequently, when `handle_xsetbv()` calls `xrstor(curr, mask)` (`xstate.c:1016`) with `mask & X86_XCR0_X87 == 0` on a pre-Fam17h AMD CPU, `xrstor()` runs `fnclex; ffree %st(7); fildl ptr->fpu_sse` and clobbers the calling guest's own live x87 FPU stack without restoring x87 afterwards. This is a guest self-corruption correctness bug on pre-Zen AMD hardware only (no cross-domain leak, no Xen memory corruption, no host crash; the Xen RIP/VA loaded by `fildl` into FIP/FDP is the same intentional XSA-52 scrub already executed on every context switch on pre-Fam17h AMD).
- **XSA-53 (`c6ae65db36b9`)** — `#GP` recovery on `XRSTOR`:
  - Checked `xrstor()` (`xstate.c:408-499`): `_ASM_EXTABLE(1b, 2b)` catches faults on both `xrstor` and `xrstors` (32-bit and 64-bit forms), runs 2-stage sanitization (clearing `xstate_bv`, invalid `mxcsr` bits, `xcomp_bv`, and `reserved[]`, then full reset to `MXCSR_DEFAULT` / `xstate_bv = 0`), and calls `domain_crash(current->domain)` on a 3rd fault. Complete and intact.
- **XSA-62 (`63a75ba0de81`)** — cross-domain leak when guest enables new `XCR0` bits in `handle_xsetbv()`:
  - Checked `handle_xsetbv()` (`xstate.c:1001-1019`) including the `r44` eager-FPU simplification (`4b9851c645` / `7eb3d8420d`): whenever `new_bv` enables any non-FP/SSE bit not previously in `curr->arch.xcr0_accum`, `mask = (new_bv & ~curr->arch.xcr0_accum) & ~XSTATE_FP_SSE` is non-zero; `handle_xsetbv()` saves live `MXCSR` (`stmxcsr`) and invokes `xrstor(curr, mask)`. Because every path writing `xsave_area->xsave_hdr.xstate_bv` (`xstate_alloc_save_area`, `vcpu_reset_fpu`, `vcpu_setup_fpu`, `fpu_xsave`, `validate_xstate`) never sets bits outside `xcr0_accum | XSTATE_FP_SSE`, `xstate_bv` is guaranteed 0 for every bit in `mask`, so hardware `XRSTOR` initializes each newly enabled component to its architectural init state. Subsequent context switches save/restore all bits in `xcr0_accum | XSTATE_FP_SSE`. Complete and intact in `xstate.c`.
- Leads produced: none.

# Findings: X44-0081 (`xen/arch/x86/xstate.c:1-1095`, tree `r44`)

No leads.

## Why the bug-class pass found no security leads

All 24 functions in `xen/arch/x86/xstate.c` were audited in source order against the Qubes OS threat model (untrusted HVM/PVH qube, PV64 stub domain, or PCI-passthrough driver domain) and re-checked across bug classes (a)–(l):

1. **Guest-reachable entry points are strictly validated and fault-safe.**
   - `handle_xsetbv()` (`xstate.c:965-1022`), `valid_xcr0()` (`xstate.c:583-613`), `set_xcr0()` (`xstate.c:62-75`), and `xsetbv()` (`xstate.c:44-60`): reject non-zero XCR indices, enforce `new_bv` against the domain's CPUID policy `xcr0_max` and host `xfeature_mask` (subset of `XCNTXT_MASK`, max bit 18), enforce architectural XCR0 dependency rules, catch hardware `#GP` on `xsetbv` via `_ASM_EXTABLE`, update per-CPU `xcr0` cache only on success, and zero newly enabled non-FP/SSE extended states in hardware via `stmxcsr` + `xrstor(curr, mask)` (preserving XSA-62).
   - `xsave()` (`xstate.c:307-380`) and `xrstor()` (`xstate.c:382-500`): operate on Xen-allocated, 64-byte-aligned per-vCPU save areas (`_xvzalloc`); `xrstor()` recovers from guest-corrupted FPU/MXCSR state via `_ASM_EXTABLE` and a bounded 2-stage sanitizer falling back to `domain_crash(current->domain)` (preserving XSA-53), and scrubs AMD pre-Fam17h x87 FIP/FDP pointers via `cpu_bug_fpu_ptrs` (preserving XSA-52 / XSA-172).
   - `xstate_uncompressed_size()` (`xstate.c:615-645`) and `xstate_compressed_size()` (`xstate.c:647-677`): iterate only over bits of validated `v->arch.xcr0` (bit <= 18) and `v->arch.msrs->xss.raw` (forced to `0` by `guest_wrmsr`), safely indexing `raw_cpu_policy.xstate.comp[63]` with host CPUID offsets/sizes.
   - `set_msr_xss()` (`xstate.c:85-94`): guarded by `cpu_has_xsaves` and receives only `0` for guests (`xen/arch/x86/msr.c:606`).
   - `read_bndcfgu()` (`xstate.c:1024-1055`) and `xstate_set_init()` (`xstate.c:1057-1085`): only reachable when opt-in MPX (`X86_FEATURE_MPX`, disabled by default in Xen HVM/PV policies and Qubes libvirt config) is enabled; both use the properly sized per-pCPU `idle_vcpu` save area and preserve `CR0.TS` and `XCR0`.
2. **State-serialization, init, and self-test helpers are unreachable or not built.**
   - `validate_xstate()`, `compress_xsave_states()`, `expand_xsave_states()`, `setup_xstate_comp()`, and `xsave_enabled()` are reachable only from dom0 `XSM_PRIV` domctls (`CONFIG_MEM_SHARING` is off).
   - `xstate_init()`, `setup_xstate_features()`, `xstate_alloc_save_area()`, and `xstate_free_save_area()` are boot, pCPU bringup, or vCPU creation/teardown only.
   - `check_new_xstate()` and `xstate_check_sizes()` are compiled out (`CONFIG_SELF_TESTS` is disabled in `xen/.config`), leaving `get_msr_xss()` with no built callers.
3. **Non-security observations documented in `CHECKLIST.md` (not security leads):**
   - `xrstor()` (`xstate.c:396-401`): commit `d2a95f1c3ef9` dropped the `mask & X86_XCR0_X87` guard on the `cpu_bug_fpu_ptrs` workaround, so `handle_xsetbv()` calling `xrstor(curr, mask)` on pre-Fam17h AMD CPUs clobbers the calling guest's own live x87 stack without restoring x87. This is a guest self-corruption correctness bug on pre-Zen AMD CPUs with no cross-domain or host security impact.
   - `expand_xsave_states()` / `compress_xsave_states()` (`xstate.c:184,219,225,252,288,294`): in the dead compacted-format path (`XSTATE_XSAVES_ONLY == 0` at `xstate.h:40`, dom0-only `XSM_PRIV`), `comp_offsets[]` is uninitialized on the stack for unset `xcomp_bv` bits and `fls(feature)` truncates 64-bit masks to 32 bits. Both are unreachable today.
   - Out-of-chunk note (`xen/arch/x86/hvm/domain.c:250-288`, `arch_set_info_hvm_guest()`): `VCPUOP_initialise` allows an HVM/PVH guest to initialize an AP with `CR4.PKE=1` without calling `hvm_set_cr4()`'s `X86_XCR0_PKRU` forcing (`hvm.c:2540`), which belongs to the `hvm/domain.c` chunk rather than `xstate.c`.
   - `scope.tsv` reachability refinement: PV64 stub domains also reach `xstate.c` (`handle_xsetbv`, `xsave`/`xrstor`/`set_xcr0`, `xstate_{un,}compressed_size`), in addition to HVM/PVH qubes.

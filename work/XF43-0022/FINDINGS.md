# Findings — X43-0022 (`xen/arch/x86/i387.c:1-397`, tree `r43`)

## LEAD X43-0022-01 | xen/arch/x86/i387.c:51 | fpu_fxrstor() skips X86_BUG_FPU_PTRS scrub after .fixup clears fpu_ctxt and retries fxrstor

- **Path from attacker to the line**:
  1. PV64 guest with at least 2 vCPUs calls `HYPERVISOR_vcpu_op(VCPUOP_initialise, vcpuid, &ctxt)` with `ctxt.flags |= VGCF_I387_VALID` and a crafted 512-byte `ctxt.fpu_ctxt` (`fsw = 0x0001`, `fcw = 0x0000`, `mxcsr = 0xffffffff`):
     - `do_vcpu_op()` -> `common_vcpu_op()` (`xen/common/domain.c:1857-1861`)
     - `arch_initialise_vcpu()` (`xen/arch/x86/domain.c:1529-1546`) -> `default_initialise_vcpu()` (`xen/common/domain.c:1689-1705`)
     - `arch_set_info_guest()` (`xen/arch/x86/domain.c:1197-1199`) -> `vcpu_setup_fpu()` (`xen/arch/x86/i387.c:352-356`), which runs `memcpy(fpu_sse, data, sizeof(*fpu_sse))` without validating `mxcsr` or `fsw`/`fcw`.
  2. Guest starts that vCPU via `HYPERVISOR_vcpu_op(VCPUOP_up, vcpuid, NULL)` (`xen/common/domain.c:1868-1884`).
  3. When that vCPU is scheduled in on a pCPU whose previous vCPU (another domain or dom0) used x87 instructions and on a host with `cpu_bug_fpu_ptrs && !cpu_has_xsave`:
     - Either `__context_switch()` (`xen/arch/x86/domain.c:2070`) -> `vcpu_restore_fpu_nonlazy()` (`xen/arch/x86/i387.c:227`) -> `fpu_fxrstor(v)` (if `fully_eager_fpu` is true),
     - Or on the guest's first FPU instruction (`#NM`): `do_device_not_available()` (`xen/arch/x86/traps.c:1902`) -> `vcpu_restore_fpu_lazy()` (`xen/arch/x86/i387.c:264`) -> `fpu_fxrstor(v)` (`xen/arch/x86/i387.c:40-107`).
  4. (Secondary non-guest-controlled path: a dom0 `XEN_DOMCTL_setvcpucontext` or HVM migration `hvm_load_cpu_ctxt` passing a corrupted `fpu_ctxt` reaches the same `fpu_fxrstor()` code.)

- **What the attacker controls and what goes wrong**:
  The attacker controls all 512 bytes of `v->arch.fpu_ctxt` passed through `VCPUOP_initialise` (`VGCF_I387_VALID`). By setting an unmasked pending x87 exception (`fsw & ~fcw & 0x003f != 0`, e.g., `fsw = 0x0001`, `fcw = 0x0000`) together with any reserved bit set in `mxcsr` (e.g., `mxcsr = 0xffffffff`, which fails `mxcsr & ~mxcsr_mask == 0`), the attacker bypasses the `X86_BUG_FPU_PTRS` scrub (XSA-52 / XSA-172 workaround) via the XSA-53 `.fixup` retry path:

  ```c
  /* xen/arch/x86/i387.c:51-106 */
  if ( cpu_bug_fpu_ptrs &&
       !(fpu_ctxt->fsw & ~fpu_ctxt->fcw & 0x003f) )
      asm volatile ( "fnclex\n\t"
                     "ffree %%st(7)\n\t" /* clear stack tag */
                     "fildl %0"          /* load to clear state */
                     : : "m" (*fpu_ctxt) );

  switch ( __builtin_expect(fpu_ctxt->x[FPU_WORD_SIZE_OFFSET], 8) )
  {
  default:
      asm volatile (
          "1: " REX64_PREFIX "fxrstor (%2)\n"
          ".section .fixup,\"ax\"   \n"
          "2: push %%"__OP"ax       \n"
          "   push %%"__OP"cx       \n"
          "   push %%"__OP"di       \n"
          "   mov  %2,%%"__OP"di    \n"
          "   mov  %1,%%ecx         \n"
          "   xor  %%eax,%%eax      \n"
          "   rep ; stosl           \n"
          "   pop  %%"__OP"di       \n"
          "   pop  %%"__OP"cx       \n"
          "   pop  %%"__OP"ax       \n"
          "   jmp  1b               \n"
          ".previous                \n"
          _ASM_EXTABLE(1b, 2b)
          :
          : "m" (*fpu_ctxt), "i" (sizeof(*fpu_ctxt) / 4), "R" (fpu_ctxt) );
      break;
  case 4: case 2:
      /* identical .fixup clearing *fpu_ctxt and jumping to 1b */
  ```

  Consequences:
  - `shown`: At `i387.c:51-52`, `!(fpu_ctxt->fsw & ~fpu_ctxt->fcw & 0x003f)` is false because `fsw & ~fcw & 0x003f != 0`, so `fnclex; ffree %st(7); fildl %0` does not run.
  - `shown`: At `i387.c:68` (or `88`), `fxrstor` faults `#GP(0)` on reserved bits in `mxcsr`. `_ASM_EXTABLE(1b, 2b)` transfers execution to `.fixup`, which executes `xor %eax, %eax; rep; stosl` to zero all 512 bytes of `*fpu_ctxt` (clearing `fsw = 0`, `fcw = 0`, `mxcsr = 0`), then executes `jmp 1b` directly back to `fxrstor` without running the `cpu_bug_fpu_ptrs` scrub.
  - `inferred` (architectural behavior of pre-Fam17h AMD CPUs without `RSTR_FP_ERR_PTRS`, documented in XSA-52 / XSA-172 / `amd.c:1150-1154`): The retried `fxrstor` loads the zeroed block (`fsw = 0`, `ES = 0`), so hardware does not overwrite `FIP`, `FDP`, or `FOP`. The previous vCPU's (another domain's or dom0's) x87 last instruction pointer, last data pointer, and opcode remain live in the x87 registers and become readable by the attacking vCPU (e.g., via `FXSAVE`/`FNSTENV`).
  - `shown` (secondary code-quality/compiler-contract defect in the same inline asm, `i387.c:42, 83-84, 103-104`): `fpu_ctxt` is declared `const` and passed only as an input operand (`: "m" (*fpu_ctxt)`) with no `"+m" (*fpu_ctxt)` output operand or `"memory"` clobber, even though `.fixup` overwrites all 512 bytes of `*fpu_ctxt` via `rep ; stosl`. (By contrast, `xrstor()` in `xstate.c:421` uses `: [mem] "+m" (*ptr)`.)

- **Preconditions under Qubes defaults**:
  1. Host CPU must be an AMD CPU without `X86_FEATURE_RSTR_FP_ERR_PTRS` (`cpu_bug_fpu_ptrs` set at `xen/arch/x86/cpu/amd.c:1153-1154`, i.e., AMD pre-Family 17h / pre-Zen) AND must not use XSAVE (`!cpu_has_xsave`, i.e., AMD Family 0Fh/10h/11h/12h/14h, or AMD Family 15h/16h booted with `xsave=0`). Note: modern Qubes OS 4.3 hardware (AMD Zen 1-5 / Fam17h-1Ah and all Intel CPUs) has `RSTR_FP_ERR_PTRS` (or is Intel) AND has `XSAVE`, so `fpu_fxrstor()` is not executed on modern CPUs under default Xen boot options.
  2. Attacker must run in a **PV64 domain with `max_vcpus >= 2`** (so vCPU >= 1 is initially uninitialised and accepts `VCPUOP_initialise`). Under Qubes OS defaults:
     - AppVMs are PVH (and HVM/PVH `VCPUOP_initialise` goes to `arch_set_info_hvm_guest()`, which does not accept `fpu_ctxt`).
     - HVM device-model stub domains (`<vm>-dm`) are PV64, but `libxl` sets `dm_config->b_info.max_vcpus = 1` (`tools/libs/light/libxl_dm.c:2329`), so vCPU 0 is already initialised at boot and `VCPUOP_initialise` returns `-EEXIST`.
     - Only a non-default multi-vCPU PV64 guest (if configured by the user) reaches `VCPUOP_initialise` with `VGCF_I387_VALID` on an uninitialised vCPU.
  3. XSM is off by default; `VCPUOP_initialise` on a domain's own vCPU requires no extra privilege.
  4. Could not establish whether any non-standard Qubes configuration creates multi-vCPU PV64 guests or whether AMD Family 10h/12h/14h hosts still run Qubes OS 4.3 (Qubes 4.3 requires IOMMU/AMD-Vi and 64-bit HVM/SVM, which Family 10h/15h/16h may have, though Family 15h/16h have XSAVE enabled by default).

- **Decisive observation for a lab test**:
  On an AMD CPU with `X86_BUG_FPU_PTRS` and `xsave=0` (or no XSAVE), run a victim domain on a pinned pCPU that executes an x87 instruction producing distinct known `FIP`/`FDP`/`FOP` values (with no unmasked exception pending), then context-switch to a 2-vCPU PV64 test domain whose vCPU 1 was initialised via `VCPUOP_initialise` with `VGCF_I387_VALID`, `fsw = 0x0001`, `fcw = 0x0000`, and `mxcsr = 0xffffffff`. On first FPU save (`FXSAVE` or `FNSTENV`) in vCPU 1, check whether the observed `FIP`/`FDP`/`FOP` match the victim domain's values (leak confirmed) instead of Xen's scrubbed `fildl` address/opcode (which would appear if `fsw = 0` or if `.fixup` ran the scrub before `jmp 1b`).

- **Duplicate search**:
  - Upstream `git log -L 39,105:xen/arch/x86/i387.c` in `/srv/qubes-lab/repos/xen` (4.23-unstable): the bug is **NOT fixed** upstream; the latest change to `fpu_fxrstor()` is `729953c4f3` (`x86: Use asm_inline for ALTERNATIVE() and EXTABLE`), and `fpu_fxrstor()` at `xen/arch/x86/i387.c:39-105` still runs the `cpu_bug_fpu_ptrs` scrub only before `switch` and jumps directly to `1b` from `.fixup`, still with input-only `"m" (*fpu_ctxt)`.
  - `xsa-history.tsv`: lists `XSA-52` (CVE-2013-2076), `XSA-53` (CVE-2013-2077), and `XSA-172` (`7bd9dc3adfbb`, CVE-2016-3159) on `xen/arch/x86/i387.c`. None of them placed the scrub inside the fault-recovery retry path.
  - Tracker grep (`/srv/qubes-lab/tracker`): no existing advisory, finding, or proof mentions the `fpu_fxrstor()` `.fixup` bypass of `X86_BUG_FPU_PTRS` (only an unrelated `XF44-0072` finding in `x86_emulate/blk.c` and a `xen-devel` mail subject `[PATCH 3/4] x86/i387: Rework fpu_fxrstor() given a newer toolchain baseline` appear).

- **Whether the other tree (`r44`) has the same code**:
  Yes. `r44:xen/arch/x86/i387.c:39-105` has the exact same defect (lines 50-55 run the `cpu_bug_fpu_ptrs` scrub once before the `switch`, lines 65-103 clear `*fpu_ctxt` in `.fixup` and `jmp 1b` without scrubbing, and lines 81-82 / 101-102 omit `"+m"`/`"memory"`).

- **Variants (`xenidx.py` search)**:
  - Ran `xenidx.py similar r43:xen/arch/x86/i387.c:fpu_fxrstor -k 10` and `xenidx.py query --tree r43 "fxrstor xrstor fixup clears FPU save area and retries without clearing x87 exception pointers" -k 10`.
  - Top hits checked:
    1. `xen/arch/x86/xstate.c:xrstor` (`r43:373-491`, `r44:382-500`, rank 2 / score 0.9152 in `similar`, rank 3 / score 0.8550 in `query`): Places the identical `cpu_bug_fpu_ptrs && !(ptr->fpu_sse.fsw & ~ptr->fpu_sse.fcw & 0x003f)` scrub **outside** the `for (prev_faults = faults = 0; ; ...)` fault-retry loop (`xstate.c:387-392`). When `XRSTOR` faults on `mxcsr`, `case 1` (`xstate.c:457`) clears `ptr->xsave_hdr.xstate_bv &= ~mask` and retries `XRSTOR` without re-running the scrub. Unlike `FXRSTOR` (which always loads from memory with `fsw = 0`), `XRSTOR` with `xstate_bv[0] == 0` invokes architectural x87 init-state semantics (which sets `FIP = 0, FDP = 0, FOP = 0` on AMD CPUs, as reflected by Xen's pre-`d2a95f1c3e` guard `mask & xstate_bv & X86_XCR0_FP`). Unless pre-Fam17h AMD CPUs have an erratum where `XRSTOR` with `xstate_bv[0] == 0` fails to clear `FIP/FDP/FOP`, `xrstor()` is not directly vulnerable on retry, though moving the scrub inside the loop / checking after reset would be cleaner; `xrstor()` does properly declare `[mem] "+m" (*ptr)`.
    2. `xen/arch/x86/i387.c:fpu_xrstor` (rank 3 / 0.8947): wrapper calling `xrstor()`.
    3. `xen/arch/x86/x86_emulate/blk.c:x86_emul_blk` (rank 6 / 0.7999): `blk_fxrstor` validates `mxcsr & ~mxcsr_mask` before `fxrstor` and has no `.fixup`; its separate in-place overwrite issue is already recorded in `XF44-0072`.
    4. `xen/arch/x86/i387.c:fpu_fxsave`, `fpu_xsave`, `vcpu_save_fpu`, `vcpu_restore_fpu_lazy`, `vcpu_restore_fpu_nonlazy`, `x86_emulate/0fae.c:x86emul_0fae`: no fault-retry `fxrstor`/`xrstor` pattern.

- **Optional features, modes, or parameters**:
  - `xsave` Xen boot option (`xen/arch/x86/xstate.c:840-841`): defaults to `true` (`use_xsave = true`); not disabled in `qubes-vmm-xen/config` (`CONFIG_CMDLINE="ept=exec-sp spec-ctrl=unpriv-mmio"`). Guest cannot change it.
  - Host CPU `X86_BUG_FPU_PTRS` (`!X86_FEATURE_RSTR_FP_ERR_PTRS`, `xen/arch/x86/cpu/amd.c:1153-1154`) and `!cpu_has_xsave`: hardware-determined (pre-Fam17h AMD without XSAVE, or Fam15h/16h with `xsave=0`). Guest cannot change it.
  - PV64 domain with `max_vcpus >= 2`: Qubes default AppVMs are PVH (`qubes-core-admin`), and PV64 stub domains have `max_vcpus = 1` (`tools/libs/light/libxl_dm.c:2329`). Guest cannot increase `max_vcpus`.

- **Ratings**:
  - `defect: high` — Clear, verifiable bypass of the XSA-52 / XSA-172 cross-domain x87 pointer scrub (`i387.c:51-56`) via the XSA-53 `.fixup` retry loop (`i387.c:69-82, 89-102`), directly shown in source and still present in both `r43` and `r44`/upstream (plus input-only `"m"` constraint on memory overwritten by `.fixup`).
  - `trigger under Qubes defaults: low` — Requires both legacy pre-Fam17h AMD hardware without XSAVE (or `xsave=0`) AND a multi-vCPU PV64 guest (Qubes default qubes are PVH/HVM and PV64 stub domains have `max_vcpus = 1`).

---

## LEAD X43-0022-02 | xen/arch/x86/i387.c:209 | vcpu_restore_fpu_nonlazy() leaves prior domain XINUSE/SIMD state live on AMD CPUs (lazy FPU default in r43)

- **Path from attacker to the line**:
  1. Victim domain (dom0 or another qube) executes SSE/AVX/AVX-512 instructions on pCPU `k`, leaving hardware `XINUSE` bits (`XMM`/`YMM`/`ZMM`/`OPMASK`) set and vector values in the hardware SIMD register file.
  2. Victim vCPU `p` is scheduled out: `__context_switch()` (`xen/arch/x86/domain.c:2046`) -> `vcpu_save_fpu(p)` (`xen/arch/x86/i387.c:294-298`) -> `_vcpu_save_fpu(p)` (`i387.c:274-292`) -> `fpu_xsave(p)` (`i387.c:134-150`) -> `xsave(p, mask)` (`xen/arch/x86/xstate.c:298-371`). `XSAVE`/`XSAVEOPT` copies registers to memory without clearing the hardware SIMD registers or resetting `XINUSE`.
  3. Attacker vCPU `n` (any HVM, PVH, or PV64 qube, including unprivileged ring-3 code inside it) is scheduled in on pCPU `k`:
     - `__context_switch()` (`xen/arch/x86/domain.c:2064`) calls `set_xcr0(n->arch.xcr0 ?: XSTATE_FP_SSE)` (loading the attacker's `XCR0`, e.g., `0x7`, `0xe7`, or `0x2e7`).
     - `__context_switch()` (`xen/arch/x86/domain.c:2070`) calls `vcpu_restore_fpu_nonlazy(n, false)` (`xen/arch/x86/i387.c:206-244`).
  4. Because `vcpu_init_fpu()` (`i387.c:311`) set `n->arch.fully_eager_fpu = opt_eager_fpu`, and `should_use_eager_fpu()` (`xen/arch/x86/spec_ctrl.c:964-1037`) returns `false` on all AMD CPUs (as well as listed Intel Atom and Knights models), `vcpu_restore_fpu_nonlazy()` skips restoring lazy XSTATE (`X87`/`SSE`/`YMM`/`ZMM`/`OPMASK`).
  5. Upon resuming the attacker vCPU (with `CR0.TS=1` in host/guest shadow CR0), the attacker executes unintercepted `XGETBV(ECX=1)` (ring 3, requires only `CR4.OSXSAVE=1` and CPUID `XGETBV1`), which does **not** raise `#NM` when `CR0.TS=1`.

- **What the attacker controls and what goes wrong**:
  The attacker controls its own `XCR0` (via `XSETBV`, up to `cpu_policy_xcr0_max`, which includes `SSE`/`YMM`/`AVX-512` on supporting CPUs) and chooses to execute `XGETBV(ECX=1)` before executing any FPU/SIMD instruction that would trigger `#NM`.

  ```c
  /* xen/arch/x86/i387.c:206-244 */
  void vcpu_restore_fpu_nonlazy(struct vcpu *v, bool need_stts)
  {
      /* Restore nonlazy extended state (i.e. parts not tracked by CR0.TS). */
      if ( !v->arch.fully_eager_fpu && !v->arch.nonlazy_xstate_used )
          goto maybe_stts;

      ASSERT(!is_idle_vcpu(v));

      /* Avoid recursion */
      clts();

      if ( v->arch.fully_eager_fpu || (v->arch.xsave_area && xstate_all(v)) )
      {
          if ( cpu_has_xsave )
              fpu_xrstor(v, XSTATE_ALL);
          else
              fpu_fxrstor(v);
  ...
      }
      else
      {
          fpu_xrstor(v, XSTATE_NONLAZY);
          need_stts = true;
      }

   maybe_stts:
      if ( need_stts )
          stts();
  }
  ```

  And `xstate_all(v)` (`xen/arch/x86/include/asm/xstate.h:40, 125-135`):
  ```c
  #define XSTATE_XSAVES_ONLY         0
  ...
  static inline bool xstate_all(const struct vcpu *v)
  {
      return (v->arch.xsave_area->xsave_hdr.xcomp_bv &
              XSTATE_COMPACTION_ENABLED) &&
             (v->arch.xcr0_accum & XSTATE_LAZY & ~XSTATE_FP_SSE);
  }
  ```

  Consequences:
  - `shown`: When `v->arch.fully_eager_fpu == false` (default on all AMD CPUs in `r43`), if `!v->arch.nonlazy_xstate_used`, line 209 jumps straight to `maybe_stts` and restores nothing.
  - `shown`: Even when `v->arch.nonlazy_xstate_used == true` (such as default Fedora PVH qubes with `CR4.PKE=1` / PKRU enabled), `XSTATE_XSAVES_ONLY` is `0` (`xstate.h:40`), so `XSTATE_COMPACTION_ENABLED` is never set in `xcomp_bv` and `xstate_all(v)` is always `false`. Line 222 therefore always takes the `else` branch at line 237 (`fpu_xrstor(v, XSTATE_NONLAZY)`), restoring only PKRU/MPX and leaving `X87`, `SSE`, `YMM`, and `AVX-512` state untouched.
  - `shown`: `XEN_CPUFEATURE(XGETBV1, 4*32+2)` is marked `A` (exposed to all PV and HVM guests by default, `xen/include/public/arch-x86/cpufeatureset.h:181`), and `XGETBV` is not intercepted in VMX/SVM and does not check `CR0.TS`.
  - `shown` (architectural x86 `XGETBV(ECX=1)` semantics): Ring-3 code in the attacker vCPU directly reads `XCR0 & XINUSE` reflecting the **previous domain's** in-use FPU/SSE/YMM/ZMM components (cross-VM information leak of crypto/SIMD execution activity and cross-VM covert channel), and prior domain's hardware SIMD register contents remain physically resident in the register file until `#NM`.

- **Preconditions under Qubes defaults**:
  - Host CPU is any AMD CPU with `XGETBV1` (all AMD Zen 1/2/3/4/5 CPUs, Family 17h-1Ah) or an Intel Atom/Knights CPU with `XGETBV1` where `should_use_eager_fpu()` returns `false`.
  - Default Qubes OS 4.3 `qubes-vmm-xen` `CONFIG_CMDLINE="ept=exec-sp spec-ctrl=unpriv-mmio"` (`qubes-vmm-xen/config:105`) does not override `spec-ctrl=eager-fpu=1`.
  - Attacker runs in **any** default Qubes qube (PVH AppVM, HVM qube, driver domain, or PV64 stubdom), even at unprivileged ring 3, sharing a pCPU with a victim domain (default Qubes shares pCPUs across all qubes and dom0).
  - XSM is off; no privilege or special config required.

- **Decisive observation for a lab test**:
  On a bare-metal AMD Qubes OS 4.3 (`r43`) host booted with default Xen command line (`eager-fpu=0`), run a victim qube toggling AVX2 (`YMM`) usage vs idle on a shared pCPU while an unprivileged ring-3 process in a separate PVH qube executes `XGETBV(ECX=1)` immediately after returning from a scheduler wait (without touching SSE/AVX instructions first). Observe bit 2 (`YMM`) of `XGETBV(ECX=1)` tracking the victim qube's AVX2 activity with `eager-fpu=0`, and dropping to zero cross-VM correlation when booted with `spec-ctrl=eager-fpu=1` (or on `r44`).

- **Duplicate search**:
  - Upstream `git log` in `/srv/qubes-lab/repos/xen`: **fixed** in upstream Xen commit `70a6abd2cd` (`x86: Always use eager-fpu`, Mar 2026) and `47d7556925` (`x86/traps: Remove lazy FPU support`), which removed lazy FPU altogether. Still **unfixed** in `r43` (Xen 4.19.6-9).
  - `xsa-history.tsv`: `XSA-267` (`243435bf67e8` / `146dfe9277`) introduced `fully_eager_fpu` / `should_use_eager_fpu()`, enabling eager FPU only on Intel Family 6 (non-Atom/Knights).
  - Tracker grep (`/srv/qubes-lab/tracker`): **ALREADY KNOWN / DUPLICATE** — previously found, bare-metal verified, and tracked in `/srv/qubes-lab/tracker/audit/tcb/novel-microarchitectural-flaws-qubes-xen.md`, `/srv/qubes-lab/tracker/work/EXP-11369-SIDECHAN/`, and [QubesOS/qubes-issues#11369](https://github.com/QubesOS/qubes-issues/issues/11369). Do **not** submit a duplicate issue or PR for this lead.

- **Whether the other tree (`r44`) has the same code**:
  No. `r44` (Xen 4.22.0) includes commits `70a6abd2cd` and `47d7556925`, replacing `vcpu_restore_fpu_nonlazy()` / `vcpu_restore_fpu_lazy()` with unconditional eager `vcpu_restore_fpu()` (`r44:xen/arch/x86/i387.c:175-187`).

- **Variants (`xenidx.py` search)**:
  - Ran `xenidx.py similar r43:xen/arch/x86/i387.c:vcpu_restore_fpu_nonlazy -k 10` and `xenidx.py query --tree r43 "lazy FPU restore skips restoring XSTATE on context switch leaving previous domain registers live" -k 10`.
  - Top hits checked:
    1. `xen/arch/x86/i387.c:vcpu_restore_fpu_lazy` (rank 1 / 0.9178): runs only after `#NM`, when lazy restore actually happens.
    2. `xen/arch/x86/i387.c:_vcpu_save_fpu`, `vcpu_save_fpu`, `vcpu_xsave_mask` (ranks 3-5): save side; `vcpu_xsave_mask()` shares the same `xstate_all(v)` check (`i387.c:130`).
    3. `xen/arch/x86/i387.c:vcpu_init_fpu` (`i387.c:311`, rank 7 / 0.7817): assigns `v->arch.fully_eager_fpu = opt_eager_fpu` from `spec_ctrl.c:should_use_eager_fpu()`.
    4. `xen/arch/x86/i387.c:fpu_xrstor` (`i387.c:32`, rank 9 / 0.7710): even when eager FPU is active, `set_xcr0(v->arch.xcr0_accum | XSTATE_FP_SSE)` only restores components in `v->arch.xcr0_accum | XSTATE_FP_SSE`, leaving wider `YMM`/`ZMM` hardware lanes from a prior wider-`XCR0` guest physically resident (non-architectural since `XGETBV(1)` masks by `XCR0` and `handle_xsetbv()` calls `xrstor()` on newly enabled bits).
    5. `xen/arch/x86/xstate.c:handle_xsetbv` (`xstate.c:981`): when `!curr->fpu_dirtied`, masks `new_bv & ~xcr0_accum` with `XSTATE_NONLAZY`, deferring `xrstor` of newly enabled lazy components until `#NM`, which similarly exposes prior-domain `XINUSE` bits via `XGETBV(1)` under lazy FPU.

- **Optional features, modes, or parameters**:
  - `spec-ctrl=eager-fpu` Xen boot option (`xen/arch/x86/spec_ctrl.c:64, 337-338, 2276-2277`): defaults to `-1` -> `should_use_eager_fpu()` (`false` on all AMD CPUs, `true` on Intel Family 6 non-Atom/Knights). Qubes `qubes-vmm-xen/config:105` sets `CONFIG_CMDLINE="ept=exec-sp spec-ctrl=unpriv-mmio"` (does not enable `eager-fpu=1`). Guest cannot change it.
  - CPUID `XGETBV1` (`xen/include/public/arch-x86/cpufeatureset.h:181`): exposed by default to all PV and HVM/PVH guests whenever supported by host hardware (all AMD Zen 1-5 CPUs). Guest cannot add it if hardware lacks it, but can enable `CR4.OSXSAVE` and `XCR0` bits (`SSE`/`YMM`/`ZMM`) freely via `XSETBV`.

- **Ratings**:
  - `defect: high` — Real architectural cross-domain `XINUSE` information leak (and resident SIMD register state across context switch) on all AMD CPUs in `r43`, even with `CR4.PKE=1`; fixed upstream in `70a6abd2cd` (`r44`).
  - `trigger under Qubes defaults: high` — Triggerable by any unprivileged ring-3 process in any default PVH/HVM/PV64 qube on any AMD Zen 1-5 Qubes OS 4.3 host under default configuration (already tracked under `QubesOS/qubes-issues#11369` / `EXP-11369-SIDECHAN`).

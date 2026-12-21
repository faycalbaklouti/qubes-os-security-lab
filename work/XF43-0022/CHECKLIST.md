# Bug-Class Checklist — X43-0022 (`xen/arch/x86/i387.c:1-397`, tree `r43`)

## Scope and reachability note check
`scope.tsv` marks `r43:xen/arch/x86/i387.c` as class `G` with reachability note:
> HVM/PVH emulation and VM exit handling (VMX and SVM), guest CPUID/MSR/FPU state and the instruction emulator, reached by every HVM or PVH qube; nested virtualisation and vPMU are off by default

Checked against `r43` callers:
- Class `G` matches the code: every HVM and PVH qube reaches `vcpu_save_fpu`, `vcpu_restore_fpu_nonlazy`, `vcpu_restore_fpu_lazy`, `_vcpu_save_fpu`, `fpu_xsave`/`fpu_fxsave`, `fpu_xrstor`/`fpu_fxrstor`, `vcpu_xsave_mask`, `save_fpu_enable`, and `vcpu_setup_fpu` (via `__context_switch`, `vmx_fpu_enter`/`svm_fpu_enter`, `hvmemul_get_fpu`/`hvmemul_put_fpu`, and `hvm_vcpu_reset_state` on AP SIPI).
- Inaccuracy/omission in `scope.tsv`'s note: the file is **not** HVM/PVH-only. PV64 domains (including Qubes PV64 stub domains `<vm>-dm` and dom0) also reach `__context_switch` (`vcpu_save_fpu`, `vcpu_restore_fpu_nonlazy`, including the `is_pv_vcpu(v)` `CR0.TS` check at `i387.c:233`), `do_device_not_available` (`vcpu_restore_fpu_lazy`), and `VCPUOP_initialise` -> `arch_set_info_guest` (`vcpu_setup_fpu`). `vcpu_init_fpu` and `vcpu_destroy_fpu` are dom0/toolstack domain-lifecycle paths only, and `efi_rs_enter`/`efi_rs_leave` are dom0-only.

## Per-bug-class review

### a. Sizes, counts and indices from a guest
- Checked all buffer sizes, offsets, and copies across `i387.c:1-397`:
  - `fpu_fxrstor()` (`i387.c:63, 74, 84, 94, 104`): indexes `fpu_ctxt->x[FPU_WORD_SIZE_OFFSET]` (compile-time constant `511` within `char x[512]` in `asm/xstate.h:55` and `asm/i387.h:17`); `.fixup` uses constant dword count `sizeof(*fpu_ctxt) / 4` (`128` dwords = `512` bytes).
  - `fpu_fxsave()` (`i387.c:156, 158, 180, 199`): reads `v->domain->arch.x87_fip_width`, validated to `{0, 4, 8}` in `hvm_allow_set_param`/`do_hvm_op` (`hvm/hvm.c:4367`); writes `fpu_ctxt->x[FPU_WORD_SIZE_OFFSET]` (`511`); `fnstenv` writes fixed 28-byte `struct ix87_env` (`asm/i387.h:19-28`).
  - `vcpu_init_fpu()` (`i387.c:320-322`): `BUILD_BUG_ON(__alignof(v->arch.xsave_area->fpu_sse) < 16)` and fixed-size `_xzalloc(sizeof(fpu_sse), align)` (512 bytes).
  - `vcpu_setup_fpu()` (`i387.c:354, 365`): fixed `sizeof(*fpu_sse)` (`512`) `memcpy`/`memset`; callers (`domain.c:1198`, `hvm/hvm.c:1171`) pass `sizeof == 512` buffers (`c.nat->fpu_ctxt` checked by `CHECK_FIELD_`, `ctxt.fpu_regs`).
- Leads produced: none.

### b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked every array access in `i387.c`: only `fpu_ctxt->x[FPU_WORD_SIZE_OFFSET]` (`i387.c:63, 199`), which uses compile-time constant `511`. No guest-controlled array indices exist in this chunk.
- Leads produced: none.

### c. Guest memory double-fetch, `copy_from_guest` / `copy_to_guest` / `guest_handle_okay`
- Checked all memory accesses in `i387.c`: none directly read or write guest memory handles. All callers copy guest context into hypervisor buffers before calling `vcpu_setup_fpu()` (`default_initialise_vcpu` in `xen/common/domain.c:1698` copies `struct vcpu_guest_context` once into a kernel buffer before calling `arch_set_info_guest`).
- Checked inline-asm memory constraints in `fpu_fxrstor()` (`i387.c:66-105`): `.fixup` writes 512 zero bytes into `*fpu_ctxt` (`rep ; stosl`) despite `fpu_ctxt` being declared `const` and passed only as an input operand (`: "m" (*fpu_ctxt)`) without `"+m" (*fpu_ctxt)` or `"memory"` clobber. Documented under `X43-0022-01` (secondary defect in the same asm blocks).
- Leads produced: `X43-0022-01` (inline-asm constraint omission noted alongside the primary `.fixup` scrub-bypass defect).

### d. Locking, RCU, races with vCPU/domain teardown, use-after-free
- Checked execution contexts of all 13 functions:
  - `fpu_xrstor`, `fpu_fxrstor`, `vcpu_xsave_mask`, `fpu_xsave`, `fpu_fxsave`, `vcpu_restore_fpu_nonlazy`, `vcpu_restore_fpu_lazy`, `_vcpu_save_fpu`, `vcpu_save_fpu`, `save_fpu_enable`: execute on the pCPU owning `v` during `__context_switch` (IRQs disabled), `#NM`/VM-exit handling (`current`), or `efi_rs_enter`/`efi_rs_leave` (`current` with `sync_local_execstate()`). No concurrent access to `v->arch.xsave_area`/`v->arch.fpu_ctxt` while running; cross-pCPU inspection (`XEN_DOMCTL_getvcpucontext`, `XEN_DOMCTL_getvcpuextstate`, `hvm_save_cpu_ctxt`) pauses the vCPU first (`vcpu_pause(v)` / `domain_pause(d)`).
  - `vcpu_setup_fpu()`: called under `domain_lock(d)` with `v` paused or uninitialised (`domain.c:1704`, `hvm/hvm.c:4000`, `domctl.c` paused).
  - `vcpu_init_fpu()` / `vcpu_destroy_fpu()`: called during single-threaded `vcpu_create()` / `arch_vcpu_create()` failure rollback (`domain.c:570, 611`) and `domain_destroy()` after all vCPUs have stopped (`domain.c:623`).
- Leads produced: none.

### e. Reference counts
- Checked all 13 functions for page/domain/grant references and allocations:
  - `vcpu_init_fpu()` (`i387.c:313-332`): allocates either `v->arch.xsave_area` (via `xstate_alloc_save_area`) with `v->arch.fpu_ctxt` aliasing `&v->arch.xsave_area->fpu_sse`, or standalone `v->arch.fpu_ctxt` via `_xzalloc`. Returns `-ENOMEM` on failure without leaking.
  - `vcpu_destroy_fpu()` (`i387.c:381-387`): mirrors allocation mutually exclusively (`if (v->arch.xsave_area) xstate_free_save_area(v); else xfree(v->arch.fpu_ctxt);`). `xstate_free_save_area()` nulls `v->arch.xsave_area`, and `vcpu_destroy_fpu()` is never called twice for the same vCPU (on `arch_vcpu_create` failure `v` is not linked into `d->vcpu[]`, so `arch_vcpu_destroy` does not run).
- Leads produced: none.

### f. Error paths leaving state half-updated
- Checked `fpu_fxrstor()` (`i387.c:51-106`): on `fxrstor` `#GP` fault, `.fixup` zeroes `*fpu_ctxt` (clearing `fsw` and `fcw` to 0) and jumps directly to `1b` (`fxrstor`) without re-running the `X86_BUG_FPU_PTRS` scrub at lines 51-56. If the faulting image had `(fsw & ~fcw & 0x003f) != 0` and reserved bits in `mxcsr`, the initial scrub was skipped and the retried `fxrstor` loads an image with no pending x87 exception (`ES=0`), leaving prior-domain `FIP`/`FDP`/`FOP` unscrubbed on affected AMD CPUs.
- Checked `vcpu_init_fpu()` (`i387.c:313-334`): on OOM from `xstate_alloc_save_area()`, returns `rc` with both pointers `NULL`; on OOM from `_xzalloc()`, returns `-ENOMEM` with `v->arch.fpu_ctxt == NULL`.
- Checked `vcpu_setup_fpu()` (`i387.c:358-362`): if `arch_set_info_guest()` fails after copying guest `fpu_ctxt` (e.g., invalid `gdt_ents`), `v->is_initialised` stays `0`, so the vCPU cannot run until a later `VCPUOP_initialise` calls `vcpu_setup_fpu()` again. Even if the second call omits `VGCF_I387_VALID` on an XSAVE host, `xstate_bv` is set to `0` (hardware init state on `XRSTOR`).
- Leads produced: `X43-0022-01`.

### g. Hypercall continuations and preemption
- Checked all 13 functions: none contain loops (other than the single `.fixup` `rep ; stosl` over 128 dwords and `jmp 1b` back to `fxrstor`, which cannot fault a second time because `*fpu_ctxt` is 16-byte-aligned kernel memory with `mxcsr == 0` after zeroing and `CR0.TS == 0`, `CR0.EM == 0`). No hypercall continuations or guest-controlled loop bounds exist in this chunk.
- Leads produced: none.

### h. Release-build `ASSERT()` checks, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- Checked every `ASSERT()` in `i387.c` (`CONFIG_DEBUG` is disabled in `r43` `xen/.config`):
  - `i387.c:27` `ASSERT(v->arch.xsave_area)` in `fpu_xrstor` and `i387.c:140` in `fpu_xsave`: callers guard with `if (cpu_has_xsave)` (`i387.c:224, 261, 284`) and `vcpu_init_fpu` fails vCPU creation if `xstate_alloc_save_area` returns `-ENOMEM`.
  - `i387.c:33, 36, 146, 149` `ASSERT(ok)` after `set_xcr0(...)`: `v->arch.xcr0` and `v->arch.xcr0_accum` are validated by `handle_xsetbv()` (`xstate.c:961-965`) and `validate_xstate()` (`xstate.c:920-927`), and `XSTATE_FP_SSE` (`0x3`) is valid on all XSAVE CPUs (`xstate.c:870`).
  - `i387.c:118` `ASSERT(v->arch.nonlazy_xstate_used)` in `vcpu_xsave_mask`: guaranteed by `_vcpu_save_fpu()` early return at `i387.c:276` (`if (!v->fpu_dirtied && !v->arch.nonlazy_xstate_used) return false;`).
  - `i387.c:139` `ASSERT(mask)` in `fpu_xsave`: `vcpu_xsave_mask()` only returns non-zero constants (`XSTATE_ALL`, `XSTATE_LAZY`, `XSTATE_NONLAZY`).
  - `i387.c:212, 251, 279` `ASSERT(!is_idle_vcpu(v))`: `__context_switch()` guards `!is_idle_domain(pd/nd)` (`domain.c:2042, 2059`); `efi_rs_leave()` on idle vCPU hits early exit at `i387.c:209` because idle vCPUs never call `vcpu_init_fpu()` (`fully_eager_fpu == 0`, `nonlazy_xstate_used == 0`); `#NM` / VMX / SVM / HVM emulation never run for idle vCPUs.
  - `i387.c:259` `ASSERT(!v->arch.fully_eager_fpu)` in `vcpu_restore_fpu_lazy`: when `fully_eager_fpu` is true, `vcpu_restore_fpu_nonlazy()` sets `v->fpu_dirtied = 1`, so `vcpu_restore_fpu_lazy()` returns early at `i387.c:256` (e.g., on PV `CR0.TS` `#NM` trap).
  - `i387.c:348` `ASSERT(!xsave_area || xsave_area == v->arch.xsave_area)` in `vcpu_setup_fpu`: verified across all 3 callers (`domain.c:1197`, `hvm/hvm.c:1170`, `hvm/hvm.c:4014`).
  - No `BUG()`, `BUG_ON()`, `domain_crash()`, or `panic()` in `i387.c`.
- Leads produced: none.

### i. Uninitialised data copied to a guest / cross-domain register state leakage
- Checked `vcpu_init_fpu()` (`i387.c:313-332`) and `vcpu_setup_fpu()` (`i387.c:337-378`): both allocate/clear save areas via `_xzalloc()` / `memset(..., 0, ...)`, leaving no uninitialised kernel heap bytes in `fpu_ctxt` or `xsave_area`.
- Checked `fpu_fxsave()` (`i387.c:183-187`): `fnstenv` writes all 28 bytes of `struct ix87_env`, and only `fcs`/`fds` are stored into `fpu_ctxt`; byte 511 (`FPU_WORD_SIZE_OFFSET`) holds only `4` or `8`.
- Checked hardware register/metadata isolation across context switch:
  1. `fpu_fxrstor()` (`i387.c:51-106`): XSA-52/XSA-172 scrub bypass via `.fixup` retry leaks previous domain's x87 `FIP`/`FDP`/`FOP` on AMD CPUs with `X86_BUG_FPU_PTRS` and `!cpu_has_xsave`. -> `X43-0022-01`.
  2. `vcpu_restore_fpu_nonlazy()` (`i387.c:206-244`) with `vcpu_init_fpu()` (`i387.c:311`): on AMD CPUs (and Intel Atom/Knights) where `opt_eager_fpu` defaults to `0` in `r43`, lazy FPU skips restoring lazy XSTATE (`X87`/`SSE`/`YMM`/`ZMM`) on schedule-in — even when `nonlazy_xstate_used == 1` (`CR4.PKE=1`), because `XSTATE_XSAVES_ONLY == 0` makes `xstate_all(v)` always `false` (`i387.c:222`). Prior domain's `XINUSE` bitmap is architecturally readable via unintercepted `XGETBV(ECX=1)` (which does not raise `#NM` when `CR0.TS=1`), and hardware SIMD registers remain resident until `#NM`. -> `X43-0022-02`.
  3. Noted (non-architectural / out-of-scope microarchitectural observation): in `fpu_xrstor()` (`i387.c:32`), even with `eager-fpu=1`, setting `XCR0 = v->arch.xcr0_accum | XSTATE_FP_SSE` before `xrstor()` does not overwrite upper `YMM`/`ZMM` lanes when switching from a wider-`XCR0` guest to a narrower-`XCR0` guest; however, `XGETBV(1)` masks by `XCR0`, AVX/AVX-512 instructions `#UD` while clear in `XCR0`, and `handle_xsetbv()` (`xstate.c:974-997`) initializes newly enabled components via `xrstor()` before returning to the guest.
- Leads produced: `X43-0022-01`, `X43-0022-02`.

### j. 32-bit compat translation; PV vs HVM vs PVH differences; state of other vCPUs
- Checked `CONFIG_PV32` (off in `r43` `xen/.config`) and `CONFIG_COMPAT` (on): `i387.c` itself has no compat-translation code; `arch_set_info_guest()` checks `fpu_ctxt` layout identity via `CHECK_FIELD_` (`domain.c:1084`).
- Checked 32-bit guest code running inside 64-bit HVM/PVH/PV guests: `fpu_fxsave()` (`i387.c:180-191`) and `fpu_fxrstor()` (`i387.c:63-105`) handle 32-bit vs 64-bit `FIP`/`FDP` selector preservation via `FPU_WORD_SIZE_OFFSET` (`4`/`2` vs `8`). Note `fpu_fxsave()`'s early return at `i387.c:173-174` on `cpu_bug_fpu_ptrs && !(fpu_ctxt->fsw & 0x0080)` leaves `x[511]` unchanged, which is harmless because `fpu_fxrstor()` scrubs FIP/FDP when `ES == 0`.
- Checked PV vs HVM/PVH differences:
  - PV guests can pass arbitrary 512-byte `fpu_ctxt` via `VCPUOP_initialise` (`VGCF_I387_VALID` -> `vcpu_setup_fpu()`) when bringing up vCPU >= 1, whereas HVM/PVH `VCPUOP_initialise` uses `arch_set_info_hvm_guest()` which does not accept `fpu_ctxt`.
  - PV guests handle `CR0.TS` via `v->arch.pv.ctrlreg[0]` (`i387.c:233`, `traps.c:1904`), whereas HVM/PVH guests handle `CR0.TS` and `#NM` interception via `vmx_fpu_enter`/`vmx_fpu_leave` and `svm_fpu_enter`/`svm_fpu_leave`.
  - Lazy FPU (`vcpu_restore_fpu_nonlazy`, `X43-0022-02`) affects all three (HVM, PVH, and PV64) on AMD CPUs.
- Checked state of other vCPUs: `vcpu_setup_fpu()` runs on another vCPU (`target` on HVM AP SIPI or PV AP `VCPUOP_initialise`) only while `domain_lock(d)` is held and `!target->is_initialised` (paused/down).
- Leads produced: `X43-0022-01` (PV `VCPUOP_initialise` path), `X43-0022-02` (PV/HVM/PVH lazy FPU path).

### k. XSM checks
- `i387.c` implements internal arch helpers and has no direct hypercall entry points or XSM hooks. All privileged callers (`XEN_DOMCTL_setvcpucontext`, `XEN_DOMCTL_getvcpucontext`, `XEN_DOMCTL_getvcpuextstate`, `XEN_DOMCTL_setvcpuextstate`, `hvm_load_cpu_ctxt`, `efi_rs_enter`/`efi_rs_leave`) enforce dom0 privilege checks in their respective hypercall handlers (`do_domctl`, `do_platform_op`).
- Leads produced: none.

### l. Chunk's own XSA history (`xsa-history.tsv`)
Checked all six historical XSAs listed for `xen/arch/x86/i387.c`:
- **XSA-52** (`CVE-2013-2076`, AMD FIP/FDP/FOP leak on `(F)XRSTOR`) and **XSA-172** (`CVE-2016-3158` / `CVE-2016-3159`, `7bd9dc3adfbb`, bypass of XSA-52 check via `FSW.ES` vs `fsw & ~fcw & 0x003f`) combined with **XSA-53** (`CVE-2013-2077`, `c6ae65db36b9`, fault recovery on corrupted `fpu_ctxt` from `VCPUOP_initialise`): **the XSA-52/XSA-172 fix in `fpu_fxrstor()` (`i387.c:51-106`) is incomplete** because the scrub executes once before `fxrstor`, while the XSA-53 `.fixup` handler zeroes `*fpu_ctxt` (turning a skipped-scrub faulting image into `fsw=0, fcw=0`) and jumps directly back to `1: fxrstor` without scrubbing. -> `X43-0022-01`.
- **XSA-62** (`xsa-history.tsv` cites `5238678b8fec`; related 2013 `i387.c` XCR0/nonlazy fixes `10b2b21a24`, `7d8b5dd984`): checked `fpu_xrstor`/`fpu_xsave` `set_xcr0` error handling and `nonlazy_xstate_used` tracking (`vcpu_xsave_mask`, `_vcpu_save_fpu`, `vcpu_restore_fpu_nonlazy`). `set_xcr0` inputs are validated in `handle_xsetbv`/`validate_xstate` and nonlazy state is saved/restored when `nonlazy_xstate_used` is set.
- **XSA-165** (`CVE-2015-8555`, `81818b3f2775`, `fninit` failing to clear `ST(n)`/`XMMn`): `fpu_init()` remains removed; `vcpu_init_fpu()` zero-initializes `fpu_ctxt` with `FCW_DEFAULT`/`MXCSR_DEFAULT`, and `vcpu_restore_fpu_lazy()` always loads via `fpu_xrstor()` or `fpu_fxrstor()`. Fix is complete.
- **XSA-267** (`CVE-2018-3665`, LazyFPU, `146dfe9277`, `243435bf67e8`): `r43` still enables `fully_eager_fpu` only on Intel Family 6 (excluding Atom/Knights), leaving lazy FPU active by default on all AMD CPUs (`i387.c:209, 222, 311`). This leaves the cross-VM `XINUSE` architectural leak via `XGETBV(ECX=1)` active in `r43` (fixed in `r44` via `70a6abd2cd`). -> `X43-0022-02`.
- Leads produced: `X43-0022-01`, `X43-0022-02`.

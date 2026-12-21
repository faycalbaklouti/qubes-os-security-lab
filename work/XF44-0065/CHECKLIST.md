# Bug-Class Checklist — Chunk X44-0065 (`xen/arch/x86/i387.c:1-254`, tree `r44`)

Scope note check (`scope.tsv`): `scope.tsv` lists `xen/arch/x86/i387.c` as class `G` with the generic G02 reachability note ("reached by every HVM or PVH qube; nested virtualisation and vPMU are off by default"). Code review confirms every HVM and PVH qube reaches `vcpu_restore_fpu`, `vcpu_save_fpu`, `fpu_xrstor`/`fpu_fxrstor`, `fpu_xsave`/`fpu_fxsave`, and `vcpu_reset_fpu` (via LAPIC INIT+SIPI). In addition, PV64 stub domains reach `vcpu_restore_fpu` (including the PV-only `CR0.TS` branch at `i387.c:185-186`) and `vcpu_save_fpu` (`clts()` at `i387.c:198`), and any multi-vCPU PV domain reaches `vcpu_setup_fpu` and `vcpu_reset_fpu` via `VCPUOP_initialise` (`default_initialise_vcpu` -> `arch_set_info_guest`). Conversely, `vcpu_init_fpu` (`i387.c:207-210`) and `vcpu_destroy_fpu` (`i387.c:241-244`) are only reached from dom0/boot vCPU creation (`arch_vcpu_create`) and post-RCU domain teardown (`arch_vcpu_destroy`).

## a. Sizes, counts and indices from a guest
- Checked `i387.c:62` and `i387.c:168`: fixed constant index `FPU_WORD_SIZE_OFFSET` (`511`, defined in `xen/arch/x86/include/asm/i387.h:17`) into `fpu_ctxt->x[512]`.
- Checked `i387.c:82` and `i387.c:102`: `.fixup` `rep ; stosl` count is compile-time immediate `sizeof(*fpu_ctxt) / 4` (`512 / 4 = 128` dwords = 512 bytes), matching `sizeof(fpusse_t)`.
- Checked `i387.c:216` (`vcpu_reset_fpu`) and `i387.c:232-233` (`vcpu_setup_fpu`): `*xsave_area` copies/zeroes `sizeof(struct xsave_struct)` (`576` bytes = `XSTATE_AREA_MIN_SIZE`); `xstate_alloc_save_area` (`xen/arch/x86/xstate.c:525,530`) guarantees allocation size `>= XSTATE_AREA_MIN_SIZE` and 64-byte alignment; `*(const fpusse_t *)data` reads `512` bytes from kernel buffers of exact size `512` (`vcpu_guest_context.fpu_ctxt` and `hvm_hw_cpu.fpu_regs`).
- Checked `i387.c:131-168` (`fpu_fxsave`): `v->domain->arch.x87_fip_width` (`uint8_t`) is validated to `{0, 4, 8}` in `hvm_set_param` (`xen/arch/x86/hvm/hvm.c:4328`).
- Leads produced: none.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all array accesses in `i387.c:1-254`: only constant index `FPU_WORD_SIZE_OFFSET` (`511`) at lines `62` and `168`.
- Checked `i387.c:62`: `switch ( __builtin_expect(fpu_ctxt->x[FPU_WORD_SIZE_OFFSET], 8) )` has only two cases (`case 4: case 2:` and `default:`), compiled to a conditional branch (`i387.o`), not a jump table or indexed load.
- Checked `i387.c:185`: `is_pv_vcpu(v)` expands with `evaluate_nospec` (`lfence` verified in `i387.o` disassembly of `vcpu_restore_fpu`).
- Leads produced: none.

## c. Guest memory double fetch, `copy_*_guest`, `guest_handle_okay`
- Checked entire chunk `i387.c:1-254`: no `copy_from_guest`, `copy_to_guest`, `__copy_*`, or guest-handle operations appear in `i387.c`.
- Checked `vcpu_setup_fpu` (`i387.c:228-238`) callers: `default_initialise_vcpu` (`xen/common/domain.c:2000`), `compat_vcpu_op` (`xen/common/compat/domain.c:75`), `do_domctl` (`xen/common/domctl.c:632`), and `hvm_load_cpu_ctxt` (`xen/arch/x86/hvm/hvm.c:1187`) all copy guest data into a private Xen kernel buffer before passing `data` to `vcpu_setup_fpu`.
- Leads produced: none.

## d. Locking, races, RCU, vCPU/domain teardown, use after free
- Checked `vcpu_restore_fpu` (`i387.c:175-187`) and `vcpu_save_fpu` (`i387.c:193-204`) and their callees `fpu_xrstor`, `fpu_fxrstor`, `fpu_xsave`, `fpu_fxsave`: all callers (`__context_switch` at `xen/arch/x86/domain.c:2112,2136`; `hvmemul_get_fpu`/`hvmemul_put_fpu` at `xen/arch/x86/hvm/emulate.c:2530,2569,2618`; `efi_rs_enter`/`efi_rs_leave` at `xen/common/efi/runtime.c:102,164`) run on the pCPU owning the vCPU's live execution state (`per_cpu(curr_vcpu, cpu)` or `current`).
- Checked `vcpu_reset_fpu` (`i387.c:212-226`) and `vcpu_setup_fpu` (`i387.c:228-238`) callers: `vlapic_init_sipi_one` pauses `target` (`xen/arch/x86/hvm/vlapic.c:274`) and `hvm_vcpu_reset_state` holds `domain_lock(d)` and checks `!v->is_initialised` (`xen/arch/x86/hvm/hvm.c:3966-3969`); `default_initialise_vcpu` holds `domain_lock(d)` and checks `!v->is_initialised` (`xen/common/domain.c:2006-2008`, where `_VPF_down` prevents scheduling); `do_domctl`, `hvm_s3_suspend`, and `hvm_load_cpu_ctxt` hold `domain_pause(d)`.
- Checked `VCPU_MAP_XSAVE_AREA` / `VCPU_UNMAP_XSAVE_AREA` pairing in `i387.c:214,225,230,237`: properly paired (currently directmap macros in `xen/arch/x86/include/asm/xstate.h:158,172`).
- Checked `vcpu_destroy_fpu` (`i387.c:241-244`): called only on `arch_vcpu_create` error unwind (`xen/arch/x86/domain.c:568`, before vCPU is schedulable) and `arch_vcpu_destroy` (`xen/arch/x86/domain.c:580`) from `complete_domain_destroy` (`xen/common/domain.c:1503`, after domain kill, vCPU execstate sync, refcount zero, and RCU grace period); `xstate_free_save_area` uses `XVFREE` (`xen/arch/x86/xstate.c:580`), nulling `v->arch.xsave_area`.
- Leads produced: none.

## e. Reference counts
- Checked `i387.c:1-254`: no page, domain, or grant reference counts are acquired or released in any function of this chunk.
- Leads produced: none.

## f. Error paths leaving state half-updated
- Checked `fpu_fxrstor` (`i387.c:39-105`): when `fxrstorq`/`fxrstor` raises `#GP` on a corrupted `fpu_ctxt` (e.g. reserved bits set in `mxcsr`), the `.fixup` block (`i387.c:67-80` and `87-100`) zeroes all 512 bytes of `*fpu_ctxt` (clearing `fsw` and `fcw` to `0`) and jumps directly back to `1b` (`fxrstorq`/`fxrstor`) without re-evaluating the `cpu_bug_fpu_ptrs` check at `i387.c:50-55`. If the pre-fault block had `fsw & ~fcw & 0x003f != 0`, the pre-check skipped `fnclex; ffree %st(7); fildl`, and the post-fixup retry executes `fxrstor`/`fxrstorq` with `fsw == 0`, leaving the prior vCPU's x87 FIP/FDP/FOP in hardware registers on pre-Fam17h AMD CPUs (`LEAD X44-0065-01`). Also noted that `.fixup` modifies `*fpu_ctxt` without `"+m"` or `"memory"` clobber in the inline asm constraints (`i387.c:81-82,101-102`), though in `r44` `vcpu_restore_fpu` does not read `*fpu_ctxt` afterwards.
- Checked `fpu_xrstor` (`i387.c:31-35`) and `fpu_xsave` (`i387.c:120-124`): `set_xcr0` failure is only checked with `ASSERT(ok)` (no-op in non-debug builds); however all writers of `v->arch.xcr0` and `v->arch.xcr0_accum` (`handle_xsetbv`, `validate_xstate`) restrict them to hardware-supported valid XCR0 subsets, and `XSTATE_FP_SSE` is always valid when `cpu_has_xsave` is true.
- Checked `fpu_xsave` (`i387.c:120`) and `vcpu_setup_fpu` (`i387.c:234`) interaction with `validate_xstate` (`xen/arch/x86/xstate.c:947`): `fpu_xsave` ORs `XSTATE_FP_SSE` (`0x3`) into XCR0 when saving, which causes `xsave_hdr.xstate_bv` to have `X86_XCR0_SSE` set even if a guest only enabled `X86_XCR0_X87` (`0x1`) via `XSETBV(0, 1)`; `validate_xstate` (`xstate.c:947`) checks `hdr->xstate_bv & ~xcr0_accum` and rejects restore with `-EINVAL` (non-security functional save/restore inconsistency owned by `xstate.c:validate_xstate`, not a security defect under the threat model).
- Checked `fpu_fxsave` (`i387.c:142-143`): early return when `cpu_bug_fpu_ptrs && !(fpu_ctxt->fsw & 0x0080)` skips updating `fpu_ctxt->x[FPU_WORD_SIZE_OFFSET]`; harmless because `fpu_fxrstor` clears FIP/FDP/FOP and neither 32-bit nor 64-bit `fxrstor` loads FIP/FDP when no unmasked exception is pending. Also checked `fnstenv` at `i387.c:154` masking hardware FCW exception bits: `hvmemul_get_fpu` (`xen/arch/x86/hvm/emulate.c:2531-2540`) explicitly restores `fcw` via `fldcw`, `hvmemul_put_fpu` and `efi_rs_leave` call `vcpu_restore_fpu`, and `__context_switch` switches away from `p`.
- Checked `vcpu_init_fpu` (`i387.c:207-210`): propagates `-ENOMEM` from `xstate_alloc_save_area` cleanly to `arch_vcpu_create` (`xen/arch/x86/domain.c:522`).
- Leads produced: `X44-0065-01`.

## g. Hypercall continuations and preemption
- Checked `i387.c:1-254`: no loops or guest-controlled iteration counts. The `.fixup` jump to `1b` in `fpu_fxrstor` (`i387.c:78,98`) runs at most once because zeroing all 512 bytes clears all `mxcsr` reserved bits and `xsave_area` is 64-byte aligned, so the second `fxrstor`/`fxrstorq` cannot `#GP`.
- Leads produced: none.

## h. `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- Checked all `ASSERT()` statements in `i387.c`:
  - `i387.c:32,35` (`fpu_xrstor`) and `i387.c:121,124` (`fpu_xsave`): `ASSERT(ok)` on `set_xcr0(...)` (compiled out under Qubes `# CONFIG_DEBUG is not set`; `ok` is upheld by `handle_xsetbv`/`validate_xstate` invariants).
  - `i387.c:177` (`vcpu_restore_fpu`) and `i387.c:195` (`vcpu_save_fpu`): `ASSERT(!is_idle_vcpu(v))` (all callers exclude idle vCPUs: `domain.c:2108,2125`, `efi/runtime.c:101,163`, HVM `current` in `hvm/emulate.c`).
- Checked for `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()` in `i387.c`: none present directly in `i387.c`.
- Checked `vcpu_restore_fpu` (`i387.c:175-187`) missing `clts()`: verified across all callers (`__context_switch`, `hvmemul_put_fpu`, `efi_rs_leave`) and all `stts()`/`write_cr0()` sites that host `CR0.TS` is always 0 when `vcpu_restore_fpu` is entered, so `xrstor`/`fxrstor` cannot raise `#NM`.
- Leads produced: none.

## i. Data copied to a guest not fully initialised / information leaks
- Checked `vcpu_reset_fpu` (`i387.c:216-223`) and `vcpu_setup_fpu` (`i387.c:232-235`): compound literal assignment zeroes the entire 576-byte `struct xsave_struct` (`memset(..., 0, 0x240)` verified in `i387.o`), leaving no uninitialized padding or reserved header fields. `xsave_area->data[]` beyond 576 bytes is zero-allocated in `xstate_alloc_save_area` (`_xvzalloc`, `xstate.c:548`) and only holds the same vCPU's own prior extended state; `xstate_bv` is reset to `X86_XCR0_X87` or `XSTATE_FP_SSE` so `xrstor` initializes extended components.
- Checked `fpu_fxrstor` (`i387.c:50-104`): `.fixup` bypass of the `cpu_bug_fpu_ptrs` clearing sequence leaks the previous vCPU's x87 FIP/FDP/FOP registers across domains on affected AMD CPUs (`LEAD X44-0065-01`).
- Checked `fpu_xrstor` (`i387.c:23-36`): restores `v->arch.xcr0_accum | XSTATE_FP_SSE` (not full host `xfeature_mask`), leaving higher XSTATE components untouched if `v` has never enabled them; architecturally isolated because hardware `#UD`s on disabled XCR0 features, `XGETBV(ECX=1)` masks `XINUSE` with `XCR0`, and `handle_xsetbv` (`xstate.c:1001-1019`, also invoked on `CR4.PKE` in `hvm.c:2540` and `MSR_IA32_BNDCFGS` in `msr.c:584`) runs `xrstor(curr, mask)` to initialize newly enabled components before returning to guest.
- Leads produced: `X44-0065-01`.

## j. 32-bit compat translation; PV vs HVM vs PVH; state of other vCPUs
- Checked Qubes config (`trees/r44/xen/.config`): `CONFIG_PV=y`, `CONFIG_HVM=y`, `CONFIG_COMPAT=y`, `# CONFIG_PV32 is not set`.
- Checked `vcpu_setup_fpu` (`i387.c:228`) compat safety: `xen/arch/x86/domain.c:1116` enforces compile-time `CHECK_FIELD_(struct, vcpu_guest_context, fpu_ctxt)` between native and compat structs.
- Checked PV vs HVM/PVH differences: `vcpu_restore_fpu` (`i387.c:185-186`) calls `stts()` only for PV vCPUs (`is_pv_vcpu(v)`); `vcpu_save_fpu` (`i387.c:198`) calls `clts()` for PV guests that set `CR0.TS`; `vcpu_setup_fpu` is reachable via `VCPUOP_initialise` only for PV guests (`arch_initialise_vcpu` routes HVM/PVH to `arch_set_info_hvm_guest`); `vcpu_reset_fpu` is reachable via LAPIC INIT+SIPI for HVM/PVH and `VCPUOP_initialise` for PV.
- Checked `fpu_fxsave`/`fpu_fxrstor` (`i387.c:62,131-168`): 32-bit vs 64-bit `fip_width` handling preserves 32-bit `FCS`/`FDS` selectors without corrupting 64-bit pointers.
- Leads produced: none.

## k. XSM
- Checked `i387.c:1-254`: no XSM checks reside in `i387.c`. Verified callers: `XEN_DOMCTL_max_vcpus`, `XEN_DOMCTL_setvcpucontext`, `XEN_DOMCTL_sethvmcontext`, and `XEN_DOMCTL_get/setvcpuextstate` are gated by `xsm_domctl` (dummy policy: dom0 only); guest-reachable paths (`VCPUOP_initialise`, LAPIC INIT+SIPI, HVM emulation, context switch) only affect `current` or another vCPU of the caller's own domain.
- Leads produced: none.

## l. The chunk's own XSA history (`xsa-history.tsv`)
- `XSA-52` (CVE-2013-2076, `8dcf9f011345`) & `XSA-172` (CVE-2016-3158 / CVE-2016-3159, `7bd9dc3adfbb`): AMD pre-Fam17h `(F)XRSTOR` does not overwrite FIP/FDP/FOP unless `fsw & ~fcw & 0x003f != 0`. Checked `fpu_fxrstor` (`i387.c:50-104`): **fix is incomplete** because the XSA-53 `#GP` `.fixup` handler zeroes `*fpu_ctxt` (`fsw = 0`) and retries `fxrstor`/`fxrstorq` without rerunning the `cpu_bug_fpu_ptrs` clearing block (`LEAD X44-0065-01`). Also checked the sibling site in `xrstor()` (`xen/arch/x86/xstate.c:396-499`), where `cpu_bug_fpu_ptrs` is likewise outside the retry loop (noted as a variant in `FINDINGS.md`, with the difference that Stage 1 clears `xstate_bv` to `0`).
- `XSA-53` (CVE-2013-2077, `c6ae65db36b9`): `#GP` recovery on corrupted `(F)XRSTOR` blobs via `VCPUOP_initialise`. Both `fpu_fxrstor` and `xrstor` have extable recovery preventing hypervisor `#GP` crash, but in `fpu_fxrstor` the recovery path interacts with `XSA-52`/`XSA-172` to produce `LEAD X44-0065-01`.
- `XSA-62` (CVE-2013-1442, `63a75ba0de81`): initializing newly enabled XSTATE components on `XSETBV`. Verified `handle_xsetbv` (`xen/arch/x86/xstate.c:1001-1019`) runs `xrstor(curr, mask)` and `fpu_xrstor`/`fpu_xsave` (`i387.c:31,120`) save/restore `xcr0_accum | XSTATE_FP_SSE`.
- `XSA-165` (CVE-2015-8555, `81818b3f2775`): `fpu_init()` using `fninit` (which left ST(n)/XMMn stale) has been removed; `xstate_alloc_save_area` allocates a zeroed area with default control words and `vcpu_restore_fpu` always restores via `fpu_xrstor`/`fpu_fxrstor`.
- `XSA-267` (CVE-2018-3665, `243435bf67e8`): lazy FPU speculative leak past `#NM`. In `r44` (Xen 4.22), lazy FPU mode has been removed entirely (`70a6abd2cd`..`1792bb9a99`); `vcpu_restore_fpu` (`i387.c:175-187`) eagerly restores FPU/XSTATE on every context switch to a non-idle vCPU.
- Leads produced: `X44-0065-01`.

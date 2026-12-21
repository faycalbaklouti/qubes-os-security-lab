# Bug-Class Checklist: X44-0080 (`xen/arch/x86/x86_emulate/x86_emulate.h:1-838`, tree r44)

Reviewed all 838 lines (10 inline functions, 6 struct definitions, 4 enums, opcode/return-code macros, and prototypes) in `xen/arch/x86/x86_emulate/x86_emulate.h` across every bug class.

## a. Sizes, counts and indices from a guest (overflow, truncation, signedness, off-by-one, missing upper bound)
- Checked `enum x86_segment` (`x86_emulate.h:33-49`) and `is_x86_user_segment` (`x86_emulate.h:51-56`): casts `enum x86_segment` to `unsigned int idx` before `idx <= x86_seg_gs` (5), rejecting negative values as well as system/non-segment values (`tr=6..none=11`). Checked callers passing guest ModRM `modrm_reg & 7` (`x86_emulate.c:1980-1981, 1997-1999`).
- Checked `is_x86_system_segment` (`x86_emulate.h:57-60`): `seg >= x86_seg_tr && seg < x86_seg_none` bounds both ends (6..10), covering `tr`, `ldtr`, `gdtr`, `idtr`, and linear system access `x86_seg_sys` (10) used to set `PFEC_implicit` in `hvm/emulate.c:1396,1489,1543,1600,1744` while `hvm/emulate.c:954` short-circuits `x86_seg_sys`/`x86_seg_none` before `hvm_vcpu_virtual_to_linear`.
- Checked `x86emul_invpcid_aux` (`x86_emulate.h:173-178`), `x86emul_invpcid_pcid` (`x86_emulate.h:180-183`), and `x86emul_invpcid_type` (`x86_emulate.h:185-188`): caller `x86_emulate.c:6285` validates `mmvalp->xmm[0] & ~0xfff` (`uint64_t` with sign-extended 64-bit mask covering bits 12..63) and `x86_emulate.c:6288-6307` restricts `dst.val` to `0..3` before packing `(type << 12) | pcid`. Unpacking uses unsigned `& 0xfff` and `>> 12`.
- Checked `decode_gpr` (`x86_emulate.h:707-723`) and `cpu_user_regs_gpr_offsets` (`x86_emulate.c:1098-1117`): `BUILD_BUG_ON` enforces power-of-two array size (16 on `CONFIG_X86_64=y`), `modrm &= 15` masks arbitrary guest ModRM/SIB/EVEX indices (`0..31`) to `0..15`, and all 16 GPR offsets in `struct cpu_user_regs` (`xen-x86_64.h:165-194`) are `<= 152` (fit in `uint8_t`).
- Checked `X86EMUL_OPC*` macros (`x86_emulate.h:616-660`): `X86EMUL_OPC_EXT_MASK` is `0xffff0000U`, base opcode cast to `uint8_t`, extension values (`0x0f`, `0x0f38`, `0x0f3a`, `5`, `6`, `0x8f08..0x8f0a`) fit in 16 bits, and `X86EMUL_OPC_MASK` covers bits 0..7, 8..9, and 12..13.
- Checked `struct x86_event` (`x86_emulate.h:64-73`), `x86_emul_hw_exception` (`x86_emulate.h:807-817`), and `x86_emul_pagefault` (`x86_emulate.h:819-830`): `vector` (`int16_t`) receives only hypervisor `X86_EXC_*` constants (0..31); `error_code` (`int32_t`) receives `X86_EVENT_NO_EC` (-1), `0`, `sel & 0xfffc`, or `PFEC_*` flags; `cr2` is full 64-bit `unsigned long`.
- Leads: none.

## b. Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`
- Checked the only array indexing operation in the chunk: `cpu_user_regs_gpr_offsets[modrm]` in `decode_gpr` (`x86_emulate.h:720-722`). `modrm &= ARRAY_SIZE(cpu_user_regs_gpr_offsets) - 1` (`& 15`) is an unconditional branchless mask (no prior `if (modrm < 16)` branch in any caller in `decode.c`, `x86_emulate.c`, `0fae.c`, `hvm/hvm.c`, or `hvm/vmx/vvmx.c` that could allow value-range optimization to elide it), bounding the index to `0..15` both architecturally and speculatively.
- Checked lines `694-698`: under `__XEN__` (all hypervisor builds, with `CONFIG_SPECULATIVE_HARDEN_ARRAY=y`), `<xen/nospec.h>` supplies `array_access_nospec`; the unhardened fallback macro at line 697 is compiled only outside `__XEN__` (userspace test/fuzz harnesses).
- Checked `is_x86_user_segment` (`51-56`) and `is_x86_system_segment` (`57-60`): boolean predicates only; they do not index arrays.
- Leads: none.

## c. Guest memory double fetch or unchecked guest handle copies
- Inspected all 10 functions (`51-56`, `57-60`, `173-178`, `180-183`, `185-188`, `707-723`, `769`, `807-817`, `819-830`, `832-836`) and `struct x86_emulate_ops` (`204-539`). None of the code in `x86_emulate.h` dereferences guest memory or calls `copy_from_guest`, `copy_to_guest`, `__copy_*`, or `guest_handle_okay`; memory callback prototypes only declare interfaces implemented in `hvm/emulate.c`, `pv/emul-priv-op.c`, and `pv/ro-page-fault.c`.
- Leads: none.

## d. Locking, RCU, teardown races, and use-after-free
- Checked all 10 functions: none acquire, release, or rely on locks or RCU; all operate on caller-owned local/register/vCPU-local structures.
- Checked `x86_emulate_free_state` (`x86_emulate.h:768-772`) together with `x86_decode_insn` (`decode.c:22-58`), `x86emul_decode` (`decode.c:1015`), and callers (`hvm/svm/emulate.c:82,158`, `pv/emul-priv-op.c:1465`): `x86_decode_insn` returns a static per-CPU `struct x86_emulate_state` used synchronously within a single non-preemptible VM exit or trap handler and zeroed with `memset` at the start of every `x86emul_decode`, so the `NDEBUG` empty inline free helper introduces no UAF or cross-CPU race.
- Leads: none.

## e. Reference counts (`get_page`/`put_page`, `get_domain`/`put_domain`, RCU domain locks, grant maps)
- Checked all 838 lines: no page, domain, or grant reference counts are acquired, dropped, or manipulated anywhere in `x86_emulate.h`.
- Leads: none.

## f. Error paths leaving state half-updated
- Checked all state-mutating functions in the chunk (`x86_emul_hw_exception:807-817`, `x86_emul_pagefault:819-830`, `x86_emul_reset_event:832-836`):
  - `x86_emul_reset_event` clears `ctxt->event_pending = false` and zeroes the entire `ctxt->event` struct via `(struct x86_event){}` (`x86_emulate.h:834-835`).
  - `init_context` (`private.h:805-809`) calls `x86_emul_reset_event` at entry to `x86_emulate` (`x86_emulate.c:1281`) and `x86_decode_insn` (`decode.c:36`), and all callers that squash an exception (`hvm/emulate.c:2647`, `pv/emul-priv-op.c:1053`, `x86_emulate.c:1180,1210,1416,2930,5104`, `0f01.c:207`, `0fae.c:59`) call `x86_emul_reset_event` before continuing.
  - `x86_emul_hw_exception` and `x86_emul_pagefault` write all fields read by `hvm_inject_event`/`vmx_inject_event`/`svm_inject_event`/`pv_inject_event` for `X86_ET_HW_EXC` and `#PF` respectively.
- All other 7 functions do not mutate shared or context state.
- Leads: none.

## g. Hypercall continuations and preemption
- Checked all 10 functions: no loops, recursion, guest-controlled iteration counts, or hypercall continuations exist in `x86_emulate.h`.
- Leads: none.

## h. `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `domain_crash()`, or `panic()` reachable by guests
- Checked all 3 `ASSERT()` sites in `x86_emulate.h` (note Qubes builds define `NDEBUG`, disabling `ASSERT()`):
  1. `x86emul_invpcid_aux` (`x86_emulate.h:176`): `ASSERT(!(pcid & ~0xfff))` is backed by runtime guest validation at its sole caller `x86_emulate.c:6285` (`generate_exception_if(mmvalp->xmm[0] & ~0xfff, X86_EXC_GP, 0)`).
  2. `x86_emul_hw_exception` (`x86_emulate.h:810`): `ASSERT(!ctxt->event_pending)` — traced all direct callers (`util-xen.c`, `hvm/emulate.c`, `pv/emul-priv-op.c`) and `generate_exception_if` (`private.h:481-487`); callers return `X86EMUL_EXCEPTION` immediately after setting an event, or explicitly check `!ctxt->event_pending` / call `x86_emul_reset_event` before raising a replacement exception.
  3. `x86_emul_pagefault` (`x86_emulate.h:822`): `ASSERT(!ctxt->event_pending)` — traced all callers in `hvm/emulate.c`, `pv/emul-priv-op.c`, and `pv/ro-page-fault.c`; each raises `#PF` once and immediately returns `X86EMUL_EXCEPTION` (or `ERR_PTR(~X86EMUL_EXCEPTION)`).
- Checked `decode_gpr` (`x86_emulate.h:711-712`): `BUILD_BUG_ON` is compile-time only. No `BUG()`, `BUG_ON()`, `domain_crash()`, or `panic()` exists in this chunk.
- Leads: none.

## i. Uninitialized data copied to a guest (padding, partial structures)
- Checked all structs defined in `x86_emulate.h`: `struct x86_event` (`64-73`), `struct segment_register` (`79-97`, where `pad:4` completes the 16-bit `attr` union with no inter-field holes), `struct x86_emul_fpu_aux` (`99-104`), `struct x86_emulate_ops` (`204-539`), `struct x86_emulate_ctxt` (`543-598`), and `struct x86_emulate_stub` (`661-672`).
- Grepped `xen/arch/x86/` for `copy_to_guest` / `__copy_to_guest` referencing these types: none are copied directly into guest memory. `struct x86_event` is zero-initialized by `x86_emul_reset_event` and consumed internally by event injection (`hvm_inject_event`, `pv_inject_event`).
- Leads: none.

## j. 32-bit compat translation, PV/HVM/PVH path differences, and other vCPUs' state
- Checked `xen/.config` for r44: `CONFIG_X86_64=y`, `CONFIG_HVM=y`, `CONFIG_PV=y`, `CONFIG_PV32` not set (`pv/emul-gate-op.c` not compiled), `CONFIG_SHADOW_PAGING` not set (`mm/shadow/hvm.c` not compiled). `X86_NR_GPRS` is 16 (`x86_emulate.h:21`).
- Checked 16-bit/32-bit/VM86 HVM guest paths calling `decode_gpr`: `struct cpu_user_regs` always uses the 64-bit hypervisor layout, and operand/address size truncation is handled by callers (`x86_emulate.c`, `decode.c`).
- Checked `scope.tsv` reachability note against the code: `scope.tsv` states `"reached by every HVM or PVH qube; nested virtualisation and vPMU are off by default"`, which omits PV64 domains. In r44 (`CONFIG_PV=y`), PV64 stub domains also reach `x86_emulate.h` via `xen/arch/x86/pv/emulate.h:8` in `pv/emul-priv-op.c` (`is_x86_user_segment`, `x86_emulate_free_state`, `x86_emul_hw_exception`, `x86_emul_pagefault`, `x86_emul_reset_event`, plus `x86_emulate` -> `decode_gpr`), `pv/ro-page-fault.c` (`x86_emul_pagefault`, `x86_emulate`), and `pv/emul-inv-op.c` (`x86_emulate`). The `G` class assignment remains accurate.
- Checked cross-vCPU state access: none of the code in `x86_emulate.h` accesses another vCPU's state.
- Leads: none.

## k. XSM checks for stub domains and driver domains
- Checked all 838 lines: `x86_emulate.h` defines only emulator types, macros, and inline helpers; it implements no hypercalls or privileged management operations requiring `xsm_*` checks.
- Leads: none.

## l. Chunk XSA history (`XSA-190`) and upstream / r43 comparison
- Checked `xsa-history.tsv`: `XSA-190` (commit `3ab81e01104d`, *"x86emul: honor guest CR0.TS and CR0.EM"*) touched `x86_emulate.h` by adding `X86EMUL_FPU_wait` to `enum x86_emulate_fpu_type` (`x86_emulate.h:148`).
- Checked `enum x86_emulate_fpu_type` (`x86_emulate.h:146-156`) and every reference to `X86EMUL_FPU_*` across `xen/arch/x86/`: ordering (`fpu`, `wait`, `mmx`, `xmm`, `ymm`, `opmask`, `zmm`, `none`) matches the range comparisons in `x86_emulate.c:356,393,408` and the `CR0.TS`/`CR0.EM`/`CR0.MP` checks in `x86_emulate.c:415-420`, with `X86EMUL_FPU_wait` kept distinct from `X86EMUL_FPU_fpu` and `X86EMUL_FPU_mmx`.
- Checked `r43` vs `r44` diff of `x86_emulate.h`: differences are adding `x86_seg_sys` (`x86_emulate.h:47`), moving `enum x86_event_type` to `X86_ET_*` constants (`x86_emulate.h:66,813,825`), and adding `bool explicit` to `ops->write_msr` (`x86_emulate.h:481`).
- Checked upstream `git log` on `xen/arch/x86/x86_emulate/x86_emulate.h` in `/srv/qubes-lab/repos/xen`: the only two commits after r44 (`72b05c267e` renaming system segment enumerators and `e1060c760d` collapsing the `cr2`/`pending_dbg` union into `data` for FRED) are marked *"No functional change"*.
- Leads: none.

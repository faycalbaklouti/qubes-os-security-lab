# Bug-Class Checklist — X44-0075

Chunk: `X44-0075` (`r44`, class `G`, 1,347 lines, 12 functions):
- `xen/arch/x86/x86_emulate/fpu.c:1-489`
- `xen/arch/x86/x86_emulate/private.h:1-858`

## Scope and Reachability Note Audit

`scope.tsv` lists both `xen/arch/x86/x86_emulate/fpu.c` and `xen/arch/x86/x86_emulate/private.h` as class `G` with note:
"HVM/PVH emulation and VM exit handling (VMX and SVM), guest CPUID/MSR/FPU state and the instruction emulator, reached by every HVM or PVH qube; nested virtualisation and vPMU are off by default".

**Correction to `scope.tsv` reachability note:** Both files are also reached by **PV64 domains** (including Qubes PV64 Linux stub domains such as `sys-net-dm` and `sys-usb-dm`, as well as dom0) via `pv_ro_page_fault()` -> `ptwr_do_page_fault()` (`xen/arch/x86/pv/ro-page-fault.c:287`, with `ptwr_emulate_ops`, `validate = pv_emul_is_mem_write`) when `VMASST_TYPE_writable_pagetables` is enabled via `do_vm_assist()` (`xen/common/domain.c:2378`, permitted by `PV64_VM_ASSIST_MASK` at `xen/arch/x86/include/asm/domain.h:782,790`), and via `pv_emulate_privileged_op()` (`xen/arch/x86/pv/emul-priv-op.c:1393`, using `private.h` helpers). Specifically, `x86_insn_is_mem_write()` (`xen/arch/x86/x86_emulate/util.c:194-238`) returns `true` for memory-writing x87 opcodes `0xd9 /2,/3,/6,/7`, `0xdb /1,/2,/3,/7`, `0xdd /1,/2,/3,/6,/7`, and `0xdf /1,/2,/3,/6,/7`, so a PV64 kernel reaches `x86emul_fpu()` directly on a write `#PF` to a read-only L1 pagetable page.

---

## Bug-Class Pass

### (a) Sizes, counts, and indices from a guest
- Checked `truncate_word` / `truncate_ea` (`private.h:453-459`): `byte_width` is always `ad_bytes` or `op_bytes` in `{1, 2, 4, 8}`; when `_width == sizeof(unsigned long)` (8 on x86_64) it returns `__ea` directly without shifting by 64.
- Checked `mkec()` (`private.h:476-479`): bounds-checks `e < 32` before `1u << e`.
- Checked `is_aligned()` (`private.h:811-833`): checks power-of-two size via `ASSERT(!(size & (size - 1)))`; verified all five call sites pass non-zero power-of-two constants (`16`, `64`) or SIMD `op_bytes` (`16`, `32`, `64`) so `size - 1` cannot underflow.
- Checked `read_ulong()` (`private.h:847-856`): verified all callers pass `bytes` in `{1, 2, 4, 8}` (`<= sizeof(unsigned long)`).
- Checked `emulate_fpu_insn_memdst` / `emulate_fpu_insn_memsrc` / `emulate_fpu_insn_stub` / `emulate_fpu_insn_stub_eflags` (`fpu.c:33-76`): stub lengths are 1-2 opcode bytes plus optional 4-byte `endbr64` (`private.h:698-699`) plus 1-byte `ret` (or 5-byte `jmp __x86_return_thunk` if `CONFIG_RETURN_THUNK`), max 11 bytes vs `STUB_BUF_SIZE / 2 >= 64` bytes (`asm/stubs.h:22-23`, `private.h:690`).
- Checked memory operand sizes in `x86emul_fpu()` (`fpu.c:122-467`): 2/4/8-byte accesses target `src->val` / `dst->val` (`unsigned long`, 8 bytes); 10-byte `fld m80fp` / `fbld` / `fstp m80fp` / `fbstp` target `*mmvalp` (64 bytes).
- **Found defect:** `fpu.c:428-435` (`case 0xdf:` -> `case 0xe0:` `/* fnstsw %ax */`) passes `b = 0xdf`, `s->modrm_reg & 7 = 4`, and `dst->val` (8 bytes) into `emulate_fpu_insn_memdst()`. That macro constructs ModRM `((4) & 7) << 3 = 0x20`, encoding `df 20` (`fbld (%rax)`), which reads **10 bytes** (80-bit packed BCD) from `&dst->val` (8 bytes on `x86_emulate()`'s stack) — a 2-byte out-of-bounds kernel stack read into guest `ST(0)` (`dst->orig_val` low 16 bits, which is uninitialized stack memory).
- Leads produced: **X44-0075-02**.

### (b) Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Grepped all array/subscript expressions in `fpu.c` and `private.h`:
  - `fpu.c` contains no array lookups indexed by guest values (only compound literals `(uint8_t[]){ ... }` copied into the stub buffer, and switch statements on `ctxt->opcode`, `s->modrm`, `s->modrm_reg & 7`).
  - `private.h` contains only fixed struct member declarations (`raw[2]`, `raw[3]`, `xmm[2]`, `ymm[4]`, `zmm[8]`, `data32[16]`, `fpreg[8]`, `xmm[16][2]`, `rsvd[6]`, `avl[6]`) and no guest-indexed array dereferences.
- Checked `invoke_stub()` (`private.h:721`): executes `block_speculation()` (`lfence`) before `INDIRECT_CALL %[stub]` (SCSB).
- Leads produced: none.

### (c) Guest memory double-fetch, private copy, `copy_*_guest`, `guest_handle_okay`
- Neither `fpu.c` nor `private.h` calls `copy_from_guest` / `copy_to_guest` directly; all guest memory reads/writes go through `ops->read`, `ops->write`, or `ops->blk`.
- Checked every `ops->read` and `ops->blk` in `fpu.c`:
  - `fpu_memsrc32` (`fpu.c:122`), `fpu_memsrc16` (`fpu.c:206`), `fpu_memsrc80` (`fpu.c:289`), `fpu_memsrc64` (`fpu.c:328`): single `ops->read` into local `src->val` or `*mmvalp`, then the stub reads that private hypervisor buffer.
  - `fldenv`/`fnstenv` (`fpu.c:195`), `frstor`/`fnsave` (`fpu.c:377`): single `ops->blk` call; `blk.c:72-248` copies into local `fpstate` on stack before `fldenv`/`frstor` (for 32-bit `blk_fld`, `memcpy` into `fpstate.env`; note 16-bit `blk_fld` in `blk.c:108-139` reads `env->*` fields from mapped guest memory directly, which is outside this chunk).
  - `case 0xde:` default (`fpu.c:416-419`): `opcode_table[0xde]` sets `SrcMem16`, so `x86_emulate.c:1347-1368` performs a single `read_ulong(..., 2, ...)` into `src.val` before calling `x86emul_fpu()`.
- Checked `read_ulong()` (`private.h:847-856`): single `ops->read` call.
- Leads produced: none.

### (d) Locking, lock ordering, RCU, vCPU/domain teardown races, use-after-free
- Neither `fpu.c` nor `private.h` acquires/releases locks or uses RCU directly; all operations execute synchronously in current vCPU context (`current`), using per-CPU emulation stubs (`this_cpu(stubs)`).
- Checked `get_stub()` / `put_stub()` (`private.h:688-710`) and `x86emul_fpu()` (`fpu.c:92, 481-488`): `x86emul_fpu()` has its own local `struct x86_emulate_stub stub = {}`. On stub exception, `invoke_stub()` jumps to `emulation_stub_failure:` (`fpu.c:486-487`), which returns `X86EMUL_stub_failure` **without** calling `put_stub(stub)`. In `x86_emulate()` (`x86_emulate.c:8373`), `put_stub(stub)` operates on `x86_emulate()`'s separate local `stub` (whose `.ptr` is `NULL` and `.func` is `NULL`), leaking the `map_domain_page()` mapping in non-directmap configurations (debug builds / PV mapcache) and passing `stub.func == NULL` to `gprintk(XENLOG_INFO, "  stub: %15ph\n", stub.func)` at `x86_emulate.c:8391-8392`.
- Leads produced: **X44-0075-03**.

### (e) Reference counts and leaks on error paths
- No `get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain`, or grant refcounts in this chunk.
- Checked FPU state lifecycle (`get_fpu` in `private.h:766-770` paired with `put_fpu` in `x86_emulate.c:428-497, 8347, 8372`) and stub mapcache mapping (`get_stub`/`put_stub` in `private.h:688-710` and `fpu.c:481-488`):
  - **Found critical defect:** `get_fpu(type)` (`private.h:766-770`) assigns `fpu_type = (type)` **before** `x86emul_get_fpu()` checks `!ops->get_fpu` (`x86_emulate.c:353`), `!ops->put_fpu` (`line 390`), `!ops->read_cr` (`line 392`), or CR0.EM/CR0.TS (`lines 413-421`). When `type == X86EMUL_FPU_fpu` and `x86emul_get_fpu()` fails (e.g., because `ops->get_fpu == NULL` in `ptwr_emulate_ops`, `mmio_ro_emulate_ops`, `mmcfg_intercept_ops`, or `hvm_shadow_emulator_ops`), `x86_emulate()` jumps to `done:` and calls `put_fpu(X86EMUL_FPU_fpu, false, state, ctxt, ops)`. Because `state->fpu_ctrl` is still `false`, `put_fpu()` enters the `else if (unlikely(type == X86EMUL_FPU_fpu) && !state->fpu_ctrl)` branch (`x86_emulate.c:437-494`) and unconditionally invokes `ops->put_fpu(ctxt, X86EMUL_FPU_none, &aux)` without checking `ops->put_fpu != NULL`, causing an immediate **hypervisor NULL function pointer call (host crash / DoS)** reachable from any PV64 domain (including Qubes PV64 stub domains).
  - Additionally, in HVM/PVH domains where `ops->put_fpu` is `hvmemul_put_fpu`, when `x86emul_get_fpu(X86EMUL_FPU_fpu)` fails with `#NM` (because `CR0.EM=1` or `CR0.TS=1`), `put_fpu()` still runs the `!state->fpu_ctrl` branch and overwrites the guest's `FIP`/`FDP`/`FOP` even though the instruction raised `#NM` and never executed.
  - Also checked `fpu.c:486-487` (`emulation_stub_failure:` omits `put_stub(stub)`).
- Leads produced: **X44-0075-01**, **X44-0075-03**.

### (f) Error paths that leave state half-updated
- Checked every error exit in `x86emul_fpu()`:
  - **Found defect (`fpu_memdst80`, `fpu.c:295-302`):** For `0xdb /7` (`fstp m80fp`) and `0xdf /6` (`fbstp m80dec`), `fpu_memdst80:` executes `emulate_fpu_insn_memdst(b, s->modrm_reg & 7, *mmvalp)` (which sets `*insn_bytes = 2` and pops the x87 register stack in host FPU hardware) and then performs `ops->write(...)` directly inside `x86emul_fpu()` **without** setting `dst->type = OP_MEM`. When `ops->write()` fails (e.g., `#PF`, `X86EMUL_RETRY` for MMIO IOREQ round-trip, or `X86EMUL_UNHANDLEABLE`), `x86emul_fpu()` jumps to `done:` and `x86_emulate()` executes `put_fpu(fpu_type, insn_bytes > 0 && dst.type == OP_MEM, state, ctxt, ops)` (`x86_emulate.c:8372`). Because `dst.type` is still `OP_NONE`, `failed_late` is `false`, so `hvmemul_put_fpu()` does **not** back out the FPU stack pop (`vcpu_restore_fpu()` from the latched pre-instruction state) and instead latches the already-popped FPU state and updates `FIP`/`FDP`/`FOP`. On an MMIO `X86EMUL_RETRY` (or faulted write), the instruction is re-executed after IOREQ completion with `ST(0)` already popped, corrupting the guest's x87 stack and writing the wrong value (`ST(1)` / stack underflow) on retry.
  - Checked `fldenv`/`fnstenv` (`fpu.c:183-202`) and `frstor`/`fnsave` (`fpu.c:365-384`): `s->fpu_ctrl = true` is set *after* `ops->blk()` succeeds. If `ops->blk()` fails (e.g., `#PF` or `X86EMUL_RETRY`), `s->fpu_ctrl` remains `false`, so `put_fpu()` at `x86_emulate.c:8372` overwrites guest `FIP`/`FDP`/`FOP` even for control instructions (`fnstenv`/`fnsave`) or faulted `fldenv`/`frstor`. (Related consequence of `put_fpu()`'s `failed_late` / `fpu_ctrl` handling; noted under X44-0075-01 and X44-0075-04.)
  - Checked `fpu_check_write()` (`fpu.c:24-31`): inline `asm ( "fnstsw %0" : "=am" (fsw) );` lacks `volatile` and any input/memory dependency. GCC can treat it as a pure computation and hoist or CSE it across FPU state changes (verified with GCC 13.3 `-O2`), potentially checking stale `FSW.ES` and failing to suppress or wrongly suppressing memory writeback on FPU exceptions.
- Leads produced: **X44-0075-01**, **X44-0075-04**, **X44-0075-05**.

### (g) Hypercall continuations and preemption
- Neither `fpu.c` nor `private.h` implements hypercall continuations or guest-controlled loops; all functions in this chunk execute in O(1) bounded time per emulated instruction.
- Leads produced: none.

### (h) `ASSERT()`-only checks (gone in release builds), `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- Checked all `ASSERT`, `ASSERT_UNREACHABLE`, `BUG`, `EXPECT` in `fpu.c` and `private.h`:
  - `private.h:24-25`: explicitly `#undef BUG` and declares `void BUG(void)` to prevent accidental `BUG()` use in the emulator.
  - `private.h:351`: `ASSERT(s->caller)` in `check_state()` — debug-only internal ownership check; compiled out in release builds.
  - `private.h:467-474`: `EXPECT(p)` — runs `ASSERT_UNREACHABLE()` in debug builds and `goto unhandleable;` safely in release builds.
  - `private.h:691`: `ASSERT(!(stb).ptr)` in `get_stub()` — safe; in `x86emul_fpu()`, every stub macro pairs `get_stub`/`put_stub` before returning (except `emulation_stub_failure:`, which returns immediately from the function, discarding the local `stub`).
  - `private.h:818`: `ASSERT(!(size & (size - 1)))` in `is_aligned()` — all callers pass powers of two (16, 32, 64).
  - `fpu.c:121` (`case 0xd8:` default) and `fpu.c:327` (`case 0xdc:` default): `ASSERT(s->ea.type == OP_MEM)`. Checked against switch cases: `0xc0..0xff` are exhaustively covered by cases (`0xc0..0xc7`, `0xc8..0xcf`, `0xd0..0xd7`, `0xd8..0xdf`, `0xe0..0xe7`, `0xe8..0xef`, `0xf0..0xf7`, `0xf8..0xff`), so `default:` is only reached when `modrm < 0xc0`, i.e., `s->modrm_mod != 3`, where `decode.c:1630,1680` guarantees `s->ea.type == OP_MEM`. Also checked `goto fpu_memsrc32` (`fpu.c:175,248,280`) and `goto fpu_memsrc64` (`fpu.c:354,463`): all are preceded by `generate_exception_if(s->ea.type != OP_MEM, X86_EXC_UD)`. Safe.
  - `fpu.c:469` and `fpu.c:475`: `ASSERT_UNREACHABLE(); return X86EMUL_UNHANDLEABLE;` — unreachable because `s->modrm_reg & 7` covers `0..7` exhaustively and `x86_emulate.c:2071-2072` only dispatches `0x9b` and `0xd8..0xdf`; still returns safely in release builds.
  - **Checked indirect `domain_crash()` / host panic paths:**
    - `private.h:768` (`get_fpu`) -> `x86_emulate.c:493` causes an immediate host `#PF` panic (NULL function pointer call) from PV64 `ptwr_do_page_fault` (Lead **X44-0075-01**).
    - `fpu.c:486-487` (`emulation_stub_failure`) -> `x86_emulate.c:8391-8392` passes `x86_emulate()`'s uninitialized-to-NULL `stub.func` to `gprintk(XENLOG_INFO, "  stub: %15ph\n", stub.func)` whenever a stub in `x86emul_fpu()` raises any exception other than `#MF` or `#XM` (e.g., `#UD` on an undocumented/unsupported stub opcode such as `0xd9 0xd8`, `0xdf 0xd0`, `0xdb 0xe0`, or `fcmov`/`fcomi` when `vcpu_has_cmov` is set on a host without CMOV — though all x86-64 hosts have CMOV). Under `guest_loglvl=all` (non-default on Qubes release builds, where `XENLOG_GUEST_UPPER_THRESHOLD == 2` filters out `XENLOG_INFO`), `vsprintf.c:377` dereferences `hex_buffer[0]` at address `NULL`, causing a hypervisor panic (Lead **X44-0075-03**).
- Leads produced: **X44-0075-01**, **X44-0075-03**.

### (i) Uninitialised data copied to a guest
- Checked `fpu.c:428-435` (`case 0xdf:` -> `case 0xe0:` `/* fnstsw %ax */`):
  - `dst` is declared at `x86_emulate.c:1272` as `struct operand dst = { .reg = PTR_POISON };` — wait: in C, designated initializer `{ .reg = PTR_POISON }` zero-initializes all other members (`type`, `bytes`, `val`, `orig_val`, `mem`)! Wait — let's double-check that! Yes, `dst.val` is 0 and `dst.orig_val` is 0 when initialized by `{ .reg = PTR_POISON }`, UNLESS `dst` was modified before `x86emul_fpu()`. At `x86_emulate.c:1425-1435`, `opcode_table[0xdf]` is `ImplicitOps|ModRM|Mov` (`DstImplicit`), so only `dst.type = OP_NONE` runs before `x86emul_fpu()`. Thus `dst.val` (8 bytes) and `dst.orig_val` (8 bytes) are zero-initialized (within the same `struct operand`, not uninitialized stack rubble!). However, `fbld (%rax)` still performs a 10-byte read across the end of `dst->val` (8 bytes) into `dst->orig_val` (bytes 8-9), loading `0.0` (packed BCD 0) onto the x87 stack instead of storing FSW into `dst->val`, corrupting `ST(0)` and returning `0` in `%ax` instead of the FPU status word (and raising `#IS` stack overflow if x87 stack is full, or `#MF` if an unmasked FPU exception is pending — whereas `fnstsw` is a non-waiting control instruction that must never raise `#MF` or touch the x87 stack!).
  - Wait: what about `struct x86_emulate_ctxt` in `init_context()` (`private.h:805-809`)? `ctxt->event = (struct x86_event){};` zeroes all fields; `ctxt->retire.raw = 0;` zeroes the entire union.
  - Checked `read_ulong()` (`private.h:854`): zeroes `*val` before partial `ops->read()`.
  - Checked `dst->val` in `fpu_memdst16` / `fpu_memdst32` / `fpu_memdst64` (`fpu.c:181,216,363`): `dst->bytes` matches the exact number of bytes written by the x87 instruction (2, 4, 8), and `x86_emulate.c:8332` writes only `dst.bytes`.
  - Checked `fpu_memdst80` (`fpu.c:297-300`): `*mmvalp` is filled with `0xaa` at `x86_emulate.c:1320`, `emulate_fpu_insn_memdst` writes all 10 bytes (unless an FPU exception occurred, in which case `fpu_check_write()` suppresses the write), and `ops->write` writes 10 bytes.
- Leads produced: **X44-0075-02** (precision corrected: 2-byte cross-field OOB read from `dst->val` into `dst->orig_val` within `struct operand`, plus wrong instruction semantics: pushes onto x87 stack and raises `#MF` instead of non-waiting `fnstsw %ax`).

### (j) 32-bit compat translation; PV vs HVM vs PVH differences; state of other vCPUs
- Checked PV vs HVM vs PVH differences:
  - PV64 reaches `x86emul_fpu()` via `ptwr_do_page_fault()` (`ptwr_emulate_ops`, `.get_fpu = NULL`, `.put_fpu = NULL`) and dom0 via `mmio_ro_do_page_fault()` (`mmio_ro_emulate_ops` / `mmcfg_intercept_ops`). HVM/PVH reaches `x86emul_fpu()` via `hvm_emulate_ops` (`.get_fpu = hvmemul_get_fpu`, `.put_fpu = hvmemul_put_fpu`). This PV-vs-HVM asymmetry directly triggers Lead **X44-0075-01** (`get_fpu` -> `put_fpu` NULL call on PV64).
  - Checked 16-bit vs 32-bit vs 64-bit modes in `fpu.c`:
    - `fldenv`/`fnstenv` (`fpu.c:196-197`) and `frstor`/`fnsave` (`fpu.c:378-379`): choose `x87_env32` vs `x87_env16` by `s->op_bytes > 2`, and pass `in_protmode(ctxt, ops)` in `s->rex_prefix` (for real/vm86 vs protected mode format).
    - `is_aligned()` (`private.h:820-832`): in 64-bit mode (`mode_64bit()`), segments ES/CS/SS/DS have zero base; FS/GS read segment base via `ops->read_segment`. In 16/32-bit compat/real modes, all segments read base via `ops->read_segment`.
    - `in_realmode()` / `in_protmode()` (`private.h:492-512`): in PV mode where `ops->read_cr == NULL`, `in_realmode()` returns `false` and `in_protmode()` returns `true` (correct for PV64; note `CONFIG_PV32` is off in Qubes).
    - `private.h:37-45, 119-131, 649-655`: `#ifdef __i386__` branches are userspace test-harness only (`CONFIG_X86_64=y` in Xen).
- Checked state of other vCPUs: neither `fpu.c` nor `private.h` touches remote vCPUs.
- Leads produced: **X44-0075-01**.

### (k) XSM checks for stub domains and driver domains
- Instruction emulation executes within the calling vCPU's own architectural context; no privileged cross-domain or host hypercall operations exist in `fpu.c` or `private.h`.
- However, `do_vm_assist(VMASST_CMD_enable, VMASST_TYPE_writable_pagetables)` (`xen/common/domain.c:2378`) has no privilege/XSM restriction for any PV64 domain (including Qubes PV64 stub domains), making Lead **X44-0075-01** reachable by an untrusted stub domain under Qubes defaults (XSM off).
- Leads produced: **X44-0075-01** (reachability).

### (l) Chunk's own XSA history
- `xsa-history.tsv` lists two XSAs touching files in this chunk:
  1. **XSA-469 (CVE-2024-28956)** — commit `2eb1132f7963` (`xen/arch/x86/x86_emulate/fpu.c`): Indirect Target Selection (ITS) mitigation replacing raw `0xc3` (`ret`) in stubs with `place_ret()`.
     - Verified fix completeness in `fpu.c`: all four stub macros (`emulate_fpu_insn_memdst`, `emulate_fpu_insn_memsrc`, `emulate_fpu_insn_stub`, `emulate_fpu_insn_stub_eflags`, `fpu.c:33-76`) call `place_ret(_p)` and contain zero raw `0xc3` bytes.
     - Verified `private.h:690`: `BUILD_BUG_ON(STUB_BUF_SIZE / 2 < MAX_INST_LEN + 1)` was not updated to include `4` bytes of `endbr64` + `5` bytes of `jmp __x86_return_thunk`, though `STUB_BUF_SIZE / 2` is at least 64 bytes (`asm/stubs.h:22-23`), so no buffer overflow occurs in practice. Also checked `private.h:736`: `"m" (*(uint8_t(*)[MAX_INST_LEN + 1])stub.ptr)` covers 16 bytes; all stubs in `fpu.c` are at most 11 bytes (`4 + 2 + 5`) and `place_ret()` is an out-of-line call acting as a compiler memory barrier before `invoke_stub()`.
  2. **XSA-470 (CVE-2025-27465)** — commit `b9f83119750f` (`xen/arch/x86/x86_emulate/private.h`): Fix extable registration in `invoke_stub()` by placing `.Lret%=:` immediately after `INDIRECT_CALL %[stub]` and jumping to `.Lskip%=:` past `post` on exception.
     - Verified fix completeness in `private.h:718-739`: `.Lret%=:` is directly after `INDIRECT_CALL %[stub]`, `_ASM_EXTABLE(.Lret%=, .Lfix%=)` registers `.Lret%=`, and `.Lfix%=:` pops `%[exn]` and jumps to `.Lskip%=:` after `post`.
     - Checked same defect class (exception recovery / stub failure handling in `invoke_stub()` and its `emulation_stub_failure:` targets): found that when `invoke_stub()` inside `x86emul_fpu()` jumps to `emulation_stub_failure:` (`fpu.c:486-487`), it skips `put_stub(stub)` and returns `X86EMUL_stub_failure` to `x86_emulate.c:8378`, where `x86_emulate()`'s own `stub` is still zero-initialized (`stub.func == NULL`, `stub.ptr == NULL`), causing `gprintk(XENLOG_INFO, "  stub: %15ph\n", stub.func)` at `x86_emulate.c:8391-8392` to dereference `NULL` if `guest_loglvl` permits `INFO` (and the exact same missing `put_stub(stub)` + NULL `stub.func` exists in `x86_emul_rmw()` at `x86_emulate.c:8615-8616`).
- Leads produced: **X44-0075-03**.

# Bug-Class Checklist: Chunk X44-0079

Chunk: `xen/arch/x86/x86_emulate/x86_emulate.c:8402-8696` (tree `r44`, Xen 4.22.0 + Qubes `main` queue; functions `x86_emul_rmw`, `build_assertions`, `x86_emulate_wrapper`).

## a. Sizes, counts, and indices from a guest

- Checked `bytes` and `s->op_bytes` across `x86_emul_rmw()` (`x86_emulate.c:8415-8618`).
  - Caller `x86_emulate()` sets `op_bytes = dst.bytes` immediately before calling `ops->rmw(..., dst.bytes, ...)` (`x86_emulate.c:8131-8133`); `hvmemul_rmw()` forwards `bytes` unchanged (`xen/arch/x86/hvm/emulate.c:1557,1568`) and guards `if ( rc != X86EMUL_OKAY || !bytes )` (`hvm/emulate.c:1540`) plus `if ( bytes > sizeof(data) ) return X86EMUL_UNHANDLEABLE` on the stack-buffer path (`hvm/emulate.c:1564-1565`).
  - Checked all 26 `rmw_*` assignments in `x86_emulate.c`: `ByteOp` instructions have `dst.bytes == 1`; non-`ByteOp` instructions have `dst.bytes` in `{2, 4, 8}`; `_nobyte` operations (`btc`/`bts`/`btr`/`shld`/`shrd`) never set `ByteOp` (`decode.c:260-261,265-267,273,279-280`); `rmw_cmpccxadd` requires `mode_64bit()` (`x86_emulate.c:6832`) and rejects legacy `0x66`/REX before VEX (`decode.c:1136`), so `s->op_bytes` is `4` (`vex.w == 0`) or `8` (`vex.w == 1`), matching the 32-bit/64-bit `CMPccXADD` stub memory width.
  - Checked `rmw_btc`, `rmw_bts`, `rmw_btr` (`x86_emulate.c:8465-8467`): although register-form x86 `bt{c,s,r} %reg, (%mem)` interprets `%reg` as a signed bit offset that can index far outside `[dst, dst + bytes)`, every opcode reaching `rmw_btc`/`rmw_bts`/`rmw_btr` (`0x0f 0xab`, `0x0f 0xb3`, `0x0f 0xbb`, `0x0f 0xba` Grp8) carries `DstBitBase` (`decode.c:265,273,279,280`), and `x86_emulate.c:1485` masks `src.val &= (op_bytes << 3) - 1` before `ea.val = src.val` (`x86_emulate.c:8130`), keeping the bit index within `0 .. (bytes * 8 - 1)`.
  - Checked `rmw_cmpccxadd` stub buffer length (`x86_emulate.c:8496-8503`): `get_stub()` writes at most 4 bytes for `endbr64` (`private.h:696-700`), `rmw_cmpccxadd` writes 5 bytes (`buf[0..4]`), and `place_ret(&buf[5])` writes 1 or 5 bytes (`alternative.c:163-177`), totaling at most 14 bytes inside `STUB_BUF_SIZE / 2 >= 64` bytes (`stubs.h:22-23`, `STUB_BUF_SHIFT >= 7`).
  - Checked `rmw_not` (`8518-8540`), `rmw_xadd` (`8556-8582`), `rmw_xchg` (`8584-8602`): inline asm operand sizes match `s->op_bytes` (`1, 2, 4, 8`); passing `"+m" (*dst)` with `unsigned long *dst` passes the address to the sized instruction (`notb`/`xadd %b`/`xchg %b`, etc.) without wider loads/stores.
  - `build_assertions()` (`8621-8639`) and `x86_emulate_wrapper()` (`8646-8695`) perform no guest size/index arithmetic (and neither is compiled into `xen-syms`).
- Leads produced: none.

## b. Guest-controlled array indices without nospec barriers

- Checked all guest-derived indexing inside `x86_emul_rmw()` (`8415-8618`):
  - `s->vex.reg` passed to `decode_vex_gpr(s->vex.reg, ctxt->regs, ctxt)` (`x86_emulate.c:8510`): `decode_vex_gpr()` (`x86_emulate.c:1148-1153`) computes `~vex_reg & (mode_64bit() ? 0xf : 7)`, and `decode_gpr()` (`x86_emulate.h:707-723`) applies `modrm &= ARRAY_SIZE(cpu_user_regs_gpr_offsets) - 1` (power-of-two bitmask explicitly documented as an `array_access_nospec()` stand-in, enforced by `BUILD_BUG_ON` at `x86_emulate.h:711-712`).
  - `switch ( s->rmw )` (`8443`) and `switch ( s->op_bytes )` (`8519,8558,8585`) dispatch over internal emulator enum/size values derived during instruction decode rather than raw guest array indices.
  - `build_assertions()` and `x86_emulate_wrapper()` contain no guest-indexed arrays.
- Leads produced: none.

## c. Guest memory double fetch and guest handle checks

- Checked how `x86_emul_rmw()` accesses guest memory (`ptr` / `dst`):
  - `x86_emul_rmw()` never calls `copy_from_guest` / `copy_to_guest` / `__copy_*`.
  - When `hvmemul_rmw()` maps guest RAM (`mapping != NULL`, `hvm/emulate.c:1550-1559`), `x86_emul_rmw()` executes a single x86 RMW instruction (`COND_LOCK(...)`, `xchg`, `cmpccxadd`, shifts) directly against `mapping`. The guest memory contents are data operands to the CPU instruction, not sizes/indices/pointers fetched into Xen control flow.
  - When `hvmemul_rmw()` takes the MMIO / `known_gla` path (`mapping == NULL`, `hvm/emulate.c:1560-1571`), `linear_read()` copies into a local stack `unsigned long data = 0`, `x86_emul_rmw()` operates on `&data`, and `linear_write()` writes back.
  - In `rmw_cmpccxadd`, `s->vex`, `ctxt->opcode`, `s->ea.val`, and `ctxt->regs` are read from Xen's decoded `state`/`ctxt`, not re-fetched from guest memory.
- Leads produced: none.

## d. Locking, RCU, concurrency, and teardown races

- Checked locking and concurrency across `x86_emul_rmw()` (`8415-8618`):
  - `x86_emul_rmw()` acquires no spinlocks or RCU read locks.
  - Guest RAM pages passed in `mapping` have page references held by `hvmemul_map_linear_addr()` (`hvm/emulate.c:720,754`) until `hvmemul_unmap_linear_addr()` (`hvm/emulate.c:1558`), preventing page teardown/free races during `x86_emul_rmw()`.
  - `rmw_cmpccxadd` writes to the per-CPU stub page (`this_cpu(stubs.addr)` / `this_cpu(stubs.mfn)` in `private.h:692-694`). Xen is non-preemptible across `x86_emul_rmw()` (no `schedule()` or softirq processing between `get_stub()` and `put_stub()`), so no other vCPU shares the per-CPU stub slot concurrently.
  - Wait/lock side effect on error path: when `x86_emul_rmw()` returns `X86EMUL_stub_failure` to `x86_emulate()` -> `gprintk()` (`x86_emulate.c:8391-8392`), `vprintk_common()` acquires `rspin_lock(&console_lock)` with `local_irq_save(flags)` (`xen/drivers/char/console.c:1013-1017`) immediately before `vsnprintf()` dereferences `NULL` (`stub.func`).
- Leads produced: `X44-0079-01` (fault happens inside `vprintk_common` while `console_lock` is held with IRQs disabled).

## e. Reference counts and mapping cleanup on error paths

- Checked `get_stub(stub)` / `put_stub(stub)` in `x86_emul_rmw()` (`8488-8515`, `8614-8617`):
  - `get_stub(stub)` (`private.h:693`) calls `map_domain_page(_mfn(this_cpu(stubs.mfn)))`; `put_stub(stub)` (`private.h:707`) calls `unmap_domain_page(stub.ptr)`.
  - In `rmw_cmpccxadd`, `struct x86_emulate_stub stub = {};` is scoped inside `case rmw_cmpccxadd:` (`8490`). If `invoke_stub()` (`8506`) faults, it jumps to `emulation_stub_failure:` (`8615-8616`), bypassing `put_stub(stub)` (`8513`) and returning `X86EMUL_stub_failure`. (For HVM/PVH callers on x86-64, `map_domain_page()` returns directmap VA at `domain_page.c:73,78`, where `unmap_domain_page()` returns immediately at `domain_page.c:176`; the missing `put_stub(stub)` is still an uncleaned mapping path if ever called in PV mapcache context.)
  - Checked `hvmemul_rmw()` caller cleanup (`hvm/emulate.c:1557-1558`): `hvmemul_unmap_linear_addr()` always runs after `x86_emul_rmw()` returns (even on `X86EMUL_stub_failure`), dropping page refs and `vunmap`ping.
- Leads produced: `X44-0079-01`.

## f. Error paths leaving state half-updated

- Checked all error returns in `x86_emul_rmw()` (`8415-8618`):
  - `default:` (`8604-8606`) returns `X86EMUL_UNHANDLEABLE` without modifying `*dst`, `s->ea.val`, or `*eflags`.
  - `rmw_cmpccxadd` (`8505-8514`, `8615-8616`):
    - `*eflags &= ~EFLAGS_MASK` (`8505`) mutates the shadow `&_regs.eflags` (not `ctxt->regs->eflags`, which is only committed on `X86EMUL_OKAY`).
    - On stub exception, `goto emulation_stub_failure` skips `put_stub(stub)` (`8513`) and returns `X86EMUL_stub_failure` (`8616`) to `x86_emulate()` (`8136-8137`), which jumps to `emulation_stub_failure:` (`8378`) where `x86_emulate()`'s own `stub` was never populated (`stub.func == NULL`), causing `gprintk("%15ph", stub.func)` (`8391-8392`) to dereference `NULL` in `vsprintf.c:377`.
  - On `hvmemul_rmw()`'s `mapping == NULL` path (`hvm/emulate.c:1566-1570`), `linear_write()` is gated on `rc == X86EMUL_OKAY`, so guest memory is not updated on error.
- Leads produced: `X44-0079-01`.

## g. Hypercall continuations and preemption

- Checked `x86_emul_rmw()`, `build_assertions()`, and `x86_emulate_wrapper()`:
  - None of the three functions is a hypercall handler, contains loops, or performs unbounded work. Each `x86_emul_rmw()` call executes a single scalar RMW instruction on 1–8 bytes and returns immediately.
- Leads produced: none.

## h. ASSERT-only checks, BUG/BUG_ON, domain_crash, and panic paths

- Checked every `ASSERT`, `ASSERT_UNREACHABLE`, `BUG_ON`, and fault path in `8402-8696`:
  - `ASSERT(bytes == s->op_bytes)` (`8425`): enforced in release builds by `x86_emulate.c:8131` (`op_bytes = dst.bytes`) and `hvmemul_rmw()` forwarding `bytes` unchanged.
  - `ASSERT(!s->lock_prefix)` in `SHIFT` (`8458`), `rmw_shld` (`8543`), `rmw_shrd` (`8550`): enforced in release builds by `generate_exception_if(lock_prefix, X86_EXC_UD)` at `x86_emulate.c:2283` (`grp2`, also reached from `0xd0..0xd3` at `2450,2454`) and `x86_emulate.c:5140` (`shld`/`shrd`).
  - Note on `rmw_cmpccxadd` and `s->lock_prefix`: neither `decode.c:1136`, `x86_emulate.c:6832`, nor `x86_emul_rmw:8488` rejects `0xF0` (`LOCK`) before VEX `CMPccXADD` (architectural `#UD`), so `LOCK CMPccXADD` emulates as `CMPccXADD` without `#UD`; this is an emulation inaccuracy rooted outside this chunk (`decode.c:1136` / `x86_emulate.c:6832`) with no host crash, memory corruption, leak, or privilege impact.
  - `ASSERT_UNREACHABLE()` (`8605`) + `return X86EMUL_UNHANDLEABLE` (`8606`): every non-`rmw_NONE` member of the `rmw` enum (`private.h:271-297`, 26 values) has a `case` in `x86_emul_rmw()`, and `x86_emulate.c:8128` guards on `state->rmw != rmw_NONE`.
  - `place_ret(&buf[5])` (`8503`): calls `BUG_ON((int32_t)disp != disp)` (`alternative.c:168`); stubs are mapped in `l2_xenmap[]` within 1 GB of `.text` (`stubs.h:14`), so displacement fits in `int32_t`.
  - `emulation_stub_failure:` (`8615-8616`): returns `X86EMUL_stub_failure` -> `x86_emulate.c:8136-8137` -> `x86_emulate.c:8391-8392` (`gprintk` `%15ph` on `NULL` `stub.func` -> Ring-0 `#PF` -> `panic("FATAL PAGE FAULT")`), and even if `stub.func` were non-NULL, non-`#UD`/`#MF`/`#XM` faults hit `domain_crash(current->domain)` (`8395`).
  - Note on Intel split-lock `#AC` at CPL 0: `x86_emul_rmw()` executes `LOCK`-prefixed instructions (`COND_LOCK`, `xchg`, `cmpccxadd`) directly on `mapping` (`hvmemul_map_linear_addr` preserves guest sub-page offset, including cache-line-straddling offsets). Xen defines `MSR_TEST_CTRL` / `TEST_CTRL_SPLITLOCK_DETECT` (`msr-index.h:27-28`) and blocks guest access (`msr.c:134,437`), but never clears bit 29 at boot. Under Intel power-on defaults bit 29 is 0; if host BIOS/firmware sets bit 29, a cache-line-straddling guest RAM access in `x86_emul_rmw()` raises Ring-0 `#AC` (`fatal_trap()` on non-stub `COND_LOCK`/`xchg`, and `extable_fixup()` -> `emulation_stub_failure` -> NULL dereference on `rmw_cmpccxadd`).
  - `x86_emulate_wrapper()` (`8646-8695`) contains only `ASSERT()` checks, excluded in release builds (`#ifndef NDEBUG`, `CONFIG_DEBUG` unset in `xen/.config:140`).
- Leads produced: `X44-0079-01`.

## i. Data copied to a guest not fully initialised

- Checked all values written back to guest memory (`*dst`), guest registers (`s->ea.val`), and guest `*eflags` in `x86_emul_rmw()` (`8415-8618`):
  - `hvmemul_rmw()` zero-initializes `unsigned long data = 0` (`hvm/emulate.c:1562`) on the stack-buffer path.
  - `s->ea.val` is initialized from `src.val` (`x86_emulate.c:8130`), and for `rmw_cmpccxadd`/`rmw_xchg`/`rmw_xadd` writeback (`x86_emulate.c:8148-8154`), 1/2/4-byte writes explicitly truncate/zero-extend (`uint8_t`, `uint16_t`, `uint32_t`).
  - `*eflags` only updates bits in `EFLAGS_MASK` (`OF|SF|ZF|AF|PF|CF`) from the emulated instruction's architectural result via `_PRE_EFLAGS`/`_POST_EFLAGS`.
  - No uninitialized stack or heap bytes from Xen are exposed to the guest.
- Leads produced: none.

## j. 32-bit compat translation; PV, HVM, and PVH differences; other vCPUs

- Checked `#ifdef __x86_64__` branches in `x86_emul_rmw()` (`8431,8487,8533,8577,8594,8614`):
  - Xen hypervisor builds only for 64-bit x86-64 (`__x86_64__` defined); `#else` branches apply only to 32-bit user-space `tools/tests/x86_emulator`.
  - Checked 16-bit and 32-bit HVM/PVH guest modes: `op_bytes` is 1, 2, or 4 (never 8 unless 64-bit mode with REX.W/VEX.W); `rmw_cmpccxadd` is gated on `mode_64bit()` (`x86_emulate.c:6832`).
  - Checked PV vs HVM/PVH reachability: `grep -rn '\.rmw\s*='` across `r44/xen/` confirms only `hvm_emulate_ops.rmw = hvmemul_rmw` (`xen/arch/x86/hvm/emulate.c:2700`). PV64 stub domains (`pv/emul-priv-op.c`, `pv/ro-page-fault.c`) do not provide `.rmw` and never call `x86_emul_rmw()`. Both HVM (including driver domains `sys-net`/`sys-usb`) and PVH qubes reach `x86_emul_rmw()`.
  - Checked concurrent vCPUs of the same domain: a second vCPU can race guest instruction bytes between an MMIO EPT/NPT exit and `hvm_emulate_one()`'s `insn_fetch`, causing `hvmemul_rmw()` -> `x86_emul_rmw()` to operate on arbitrary guest RAM (`mapping != NULL`) with any alignment.
- Leads produced: `X44-0079-01` (multi-vCPU RIP race provides reachability of `mapping != NULL` for `rmw_cmpccxadd` and other `rmw_*` ops).

## k. XSM checks for stub domains and driver domains

- Checked whether any function in `8402-8696` performs a privileged cross-domain or host operation requiring an `xsm_*` check:
  - `x86_emul_rmw()` operates exclusively on the calling HVM/PVH vCPU's own architectural registers/eflags and its own linear address space (already translated via `hvmemul_virtual_to_linear()` and `hvm_translate_get_page()`, which rejects `p2m_is_grant` and checks P2M permissions). No cross-domain operation or XSM check is applicable.
  - Driver domains (`sys-net`/`sys-usb`) with `p2m_mmio_direct` PCI BARs: `hvm_translate_get_page()` calls `get_page_from_gfn()`, which returns `NULL` for `p2m_mmio_direct` (not domain-owned RAM), routing through `HVMTRANS_bad_gfn_to_mfn` -> `mapping == NULL` -> `linear_read()`/`x86_emul_rmw(&data)`/`linear_write()`.
- Leads produced: none.

## l. Chunk's own XSA history

- Checked `xsa-history.tsv` for `xen/arch/x86/x86_emulate/x86_emulate.c` (`XSA-66, 105, 106, 110, 123, 186, 190, 191, 195, 196, 200, 204, 254, 375, 469, 470, 542, 551`) and `git log -L :x86_emul_rmw:xen/arch/x86/x86_emulate/x86_emulate.c` in upstream Xen:
  - **XSA-469 (`2eb1132f7963`, Indirect Target Selection)**: directly touched `x86_emul_rmw()` at line 8503, replacing `buf[5] = 0xc3` with `place_ret(&buf[5])`. Checked: `place_ret()` handles return-thunk placement within `STUB_BUF_SIZE / 2` (>= 64 bytes; max stub size here is 14 bytes). Fix is complete at this site.
  - **XSA-375 (`45f59ed88653`, Speculative Code Store Bypass)**: `invoke_stub()` (`private.h:721`) inserts `block_speculation()` before `INDIRECT_CALL %[stub]`. Checked: `rmw_cmpccxadd` (`8506`) goes through `invoke_stub()`, so SCSB protection applies to the newly added stub too. Fix is complete at this site.
  - **XSA-470 (`90b79a5f7b8a`), XSA-542 (`6cae30581854`), XSA-551 (`bc331423efe6`), and earlier XSAs**: touched `x86_emulate()` / `decode.c` / `private.h` outside lines 8402-8696. Re-checked their bug classes against `x86_emul_rmw()`: speculative register index masking (`decode_gpr` mask at `x86_emulate.h:720`), bit-offset masking (`1485`), and stub exception handling (`8488-8515`, `8614-8617`). The stub-exception handling introduced in commit `3d65f1c072` (`x86emul: support CMPccXADD`) repeated the broken split-`stub` error-return pattern from `fpu.c` (`8f196c12ee`).
- Leads produced: `X44-0079-01`.

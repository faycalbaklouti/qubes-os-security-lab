# Bug-Class Audit Checklist: X44-0183 (`xen/arch/x86/indirect-thunk.S:1-88`)

Chunk: `X44-0183` (tree `r44`, Xen 4.22.0 + qubes-vmm-xen `main`, class `G`, 88 lines, 16 assembly symbols).

## a. Sizes, counts, and indices from a guest
- Checked `xen/arch/x86/indirect-thunk.S:1-88`: pure x86-64 assembly macros (`IND_THUNK_RETPOLINE`, `IND_THUNK_LFENCE`, `IND_THUNK_JMP`, `GEN_INDIRECT_THUNK`, `.irp` at lines 64-66, and `__x86_return_thunk` at lines 70-88). None of the 16 symbols takes any size, count, or index parameter from a guest.
- Checked instruction and patch lengths against `ALTERNATIVE_2` (`xen/arch/x86/include/asm/alternative-asm.h:82-112`) and `_apply_alternatives()` (`xen/arch/x86/alternative.c:283-365`): for all 15 GPRs (`rax..rdi`, `r8..r15`), `IND_THUNK_RETPOLINE` is 11 bytes (`orig_len=11`, `pad_len=0`, plus 1-byte trailing `int3` = 12 bytes, matching `meta/r44/build/asm-functions.tsv`), `IND_THUNK_LFENCE` is 5 bytes (`rax..rdi`) or 6 bytes (`r8..r15`), and `IND_THUNK_JMP` is 2 bytes (`rax..rdi`) or 3 bytes (`r8..r15`). All replacements fit strictly within `total_len=11` and cacheline upper half `0x20..0x2b`.
- Checked `__x86_return_thunk` size (`ret` 1 byte + `int3` 1 byte = 2 bytes at section offset `0x20..0x21`) and caller stub size bounds in `xen/arch/x86/pv/emul-priv-op.c:136-141` (`BUILD_BUG_ON` and `BUG_ON` account for 5-byte `jmp __x86_return_thunk`) and `xen/arch/x86/alternative.c:163-173` (`place_ret` checks `(int32_t)disp == disp`, guaranteed within the 1 GiB `XEN_VIRT_START..XEN_VIRT_END` window).
- Leads: none.

## b. Guest-controlled array indices without nospec barriers
- Checked `xen/arch/x86/indirect-thunk.S:1-88`: no array indexing, jump tables, or memory lookups indexed by any register exist in this file. (`xen/arch/x86/arch.mk:41,60` also passes `-fno-jump-tables`.)
- Checked speculative barriers on the indirect branch and return paths themselves: `IND_THUNK_RETPOLINE` (lines 20-26) traps speculative `ret` execution on `int3`; `IND_THUNK_LFENCE` (lines 28-31) serializes with `lfence` before `jmp *%\reg`; all 15 indirect thunks and `__x86_return_thunk` end with `int3` (lines 59, 85) to halt straight-line speculation (SLS); `.balign 64` + `.fill 32, 1, 0xcc` (lines 51-52, 80-81) places every indirect jump/ret in bytes `0x20..0x2a` (upper half of a 64-byte cacheline) to mitigate Indirect Target Selection (ITS).
- Leads: none.

## c. Double fetch and guest memory access helpers
- Checked `xen/arch/x86/indirect-thunk.S:1-88`: no guest memory accesses, `copy_from_guest`, `copy_to_guest`, `__copy_*`, or `guest_handle_okay` calls exist. Only hypervisor stack slot `(%rsp)` is accessed (by `call 1f`, `mov %\reg, (%rsp)`, and `ret` at lines 21-25, and `ret` at line 84). Xen compiles with `-mno-red-zone` (`xen/arch/x86/arch.mk:31`).
- Leads: none.

## d. Locking, RCU, teardown races, and use-after-free
- Checked `xen/arch/x86/indirect-thunk.S:1-88`: stateless executable `.text` thunks with no shared mutable data, locks, or RCU state.
- Checked boot-time self-modification window (`xen/arch/x86/alternative.c:483-590`, `xen/arch/x86/setup.c:2104`): `_apply_alternatives()` patches `__x86_indirect_thunk_*` inside NMI context on the BSP before APs come online and before any domain exists, then restores `.text` to RX (`PAGE_HYPERVISOR_RX`). `CONFIG_LIVEPATCH` is disabled in `xen/.config`.
- Checked interrupt/NMI reentrancy between `call 1f`, `mov %\reg, (%rsp)`, and `ret` (lines 21-25): normal interrupts push below `%rsp` (no red zone) and NMIs switch to IST stacks, preserving `(%rsp)` across all three instructions.
- Leads: none.

## e. Reference counts
- Checked `xen/arch/x86/indirect-thunk.S:1-88`: no page, domain, or grant reference counts are acquired or released.
- Leads: none.

## f. Error paths leaving state half-updated
- Checked `xen/arch/x86/indirect-thunk.S:1-88`: no conditional branches or error-return paths exist inside any of the 16 thunks.
- Checked exception recovery when a caller uses `INDIRECT_CALL` into an emulation stub (`xen/arch/x86/x86_emulate/private.h:718-739`, `xen/arch/x86/extable.c:187-200`): by the time the stub executes and potentially faults, `__x86_indirect_thunk_*` has already completed its `ret`/`jmp *%\reg`, leaving `.Lret%=` at `(%rsp)` for `.ex_table` recovery; when the stub succeeds, `place_ret()` jumps to `__x86_return_thunk`, whose `ret` pops `.Lret%=`.
- Leads: none.

## g. Hypercall continuations and preemption
- Checked `xen/arch/x86/indirect-thunk.S:1-88`: constant-time 1-to-4 instruction thunks with no loops, no recursion, and no continuation state.
- Leads: none.

## h. ASSERT-only checks and guest-reachable BUG()/BUG_ON()/panic()
- Checked `xen/arch/x86/indirect-thunk.S:1-88`: no `ASSERT`, `BUG`, `BUG_ON`, `domain_crash`, or `panic` invocations.
- Checked the `int3` instructions (`lines 22, 52, 59, 81, 85`): line 22 is bypassed architecturally by `call 1f` (only reachable speculatively via RSB), lines 52 and 81 are unreachable pre-entry cacheline padding (`0x00..0x1f`), and lines 59 and 85 follow unconditional `ret`/`jmp *%\reg` transfers; no architectural path can execute any `int3` in this file.
- Checked `alternative.c:352-359` relative-branch fixup logic on `IND_THUNK_LFENCE` and `IND_THUNK_JMP` across all 15 GPRs (`rax..rdi` and `r8..r15`): verified via GNU `as` disassembly that `*buf` is `0x0f` (LFENCE) or `0xff`/`0x41` (JMP), never `0xe8`/`0xe9`, and for 6-byte `r8..r15` LFENCE encodings `buf[1]` is `0xae != 0xe9`, so `_apply_alternatives` never corrupts thunk bytes or triggers a panic.
- Leads: none.

## i. Uninitialized data copied to a guest
- Checked `xen/arch/x86/indirect-thunk.S:1-88`: no data is copied to any guest; all 16 GPRs and `RFLAGS` are preserved unchanged across every thunk variant (`call`/`mov`/`ret`, `lfence`/`jmp`, `jmp`, `ret`).
- Leads: none.

## j. 32-bit compat translation, PV/HVM/PVH path differences, and cross-vCPU state
- Checked `xen/arch/x86/indirect-thunk.S:1-88`: x86-64 hypervisor-internal thunks shared identically across PV64 (stubdoms), HVM, and PVH callers (`CONFIG_PV32` is disabled in `xen/.config`).
- Checked PV XPTI compatibility (`xen/arch/x86/xen.lds.S:81-86`, `xen/arch/x86/smpboot.c:864-879`): `__x86_return_thunk` is placed in `.text.entry.__x86_return_thunk` (line 71), linked inside `[_stextentry, _etextentry)` via `*(.text.entry.*)` and mapped in `common_pgt`, so `.text.entry` code running on per-CPU XPTI root page tables (e.g., `clear_bhb_tsx` in `xen/arch/x86/bhb-thunk.S:26`) can jump to `__x86_return_thunk` without faulting. Checked `.text.entry` files (`x86_64/entry.S`, `x86_64/entry-fred.S`, `bhb-thunk.S`) to confirm no code calls `__x86_indirect_thunk_*` while on XPTI `root_pgt`.
- Checked `reset_stack_and_call_ind` (`xen/arch/x86/include/asm/current.h:183-213`, `xen/arch/x86/domain.c:2241,2246`) using `INDIRECT_CALL %rbx` on PV/HVM/idle context-switch tails: resets `%rsp` to `guest_cpu_user_regs()` and unwinds SSP via `SHADOW_STACK_WORK`, and `spec_ctrl.c:1890-1901` ensures `THUNK_JMP` is active whenever CET (`CR4.CET`) is enabled.
- Leads: none.

## k. XSM checks for stub domains and driver domains
- Checked `xen/arch/x86/indirect-thunk.S:1-88`: low-level compiler/assembly call and return trampolines; no privileged operations or domain-scoped actions requiring `xsm_*` checks occur here.
- Leads: none.

## l. Chunk XSA history (`XSA-254`, `XSA-469`)
- Checked `XSA-254` (Spectre v2 / Branch Target Injection, commit `858cba0d4c6b` and follow-ups `3b7dab93f2`, `9689b1acab`, `addb336f4a`):
  - All 15 non-`%rsp` GPRs are instantiated (`lines 64-66`), matching `INDIRECT_CALL` (`asm-defns.h:35`).
  - `IND_THUNK_RETPOLINE` uses `call 1f; int3; 1: mov %\reg, (%rsp); ret` (`lines 20-26`), halting speculative RSB return with single-byte serializing `int3`.
  - `IND_THUNK_LFENCE` (`lines 28-31`) and `IND_THUNK_JMP` (`lines 33-35`) are patched via `ALTERNATIVE_2` (`lines 55-57`) with NOP padding followed by `int3` (`line 59`) to halt SLS.
  - `spec_ctrl.c:1890-1963` selects `THUNK_JMP` (with IBRS) whenever CET (`CR4.CET`) is active, preventing `#CP` under `CONFIG_XEN_SHSTK` (which is enabled later in `reinit_bsp_stack()` at `setup.c:918,2243` and AP boot at `boot/x86_64.S:45`, after `alternative_instructions()` at `setup.c:2104`) and preserving CET-IBT `endbr64` enforcement on `jmp *%\reg` targets (`CONFIG_XEN_IBT=y`, without placing `endbr64` on the thunks themselves).
- Checked `XSA-469` (CVE-2024-28956, Indirect Target Selection, commits `d293cc9da9` and `afcb4a06c7`):
  - `SYM_ALIGN` is overridden to empty (`lines 15-16`) so `FUNC()` does not disturb the explicit offset after `.fill 32, 1, 0xcc`.
  - Each of the 15 indirect thunks (`.text.__x86_indirect_thunk_\reg`, `lines 42,51-52`) and `__x86_return_thunk` (`.text.entry.__x86_return_thunk`, `lines 71,80-81`) starts with `.balign 64` + `.fill 32, 1, 0xcc`. Verified with GNU `as` + `readelf` that `sh_addralign=64` and every symbol sits at section offset `0x20`.
  - Checked `xen/arch/x86/xen.lds.S:75,81-86,99,391`, `boot/head.S:102,622`, and `efi/efi-boot.h:791`: Xen is linked and required to load on a 2 MiB boundary, preserving 64-byte cacheline alignment for every section; tracker `objdump` of a built Qubes Xen image confirms `__x86_return_thunk` at `0xffff82d040203020` (`& 0x3f == 0x20`).
  - Every indirect branch and `ret` in the file lies strictly within cacheline bytes `0x20..0x2a` (upper half `[0x20..0x3f]`): `ret` in `IND_THUNK_RETPOLINE` at `0x2a`, `jmp *%\reg` in `IND_THUNK_LFENCE` at `0x23..0x25`, `jmp *%\reg` in `IND_THUNK_JMP` at `0x20..0x22`, and `ret` in `__x86_return_thunk` at `0x20`.
  - Checked AMD BTC/SRSO interaction with `__x86_return_thunk`: Xen mitigates AMD BTC and SRSO via IBPB-on-entry / `MSR_BP_CFG.SPEC_REDUCE` (`spec_ctrl.c:958-1125`), so `__x86_return_thunk` does not need a Linux-style `srso_untrain_ret` alternative.
  - Checked `xen/arch/x86/alternative.c:354-359`: alternatives containing a trailing `RET` (`jmp __x86_return_thunk`, e.g. `xen/arch/x86/lib/memcpy.S:13`) have their 32-bit relative displacement relocated during `_apply_alternatives`.
- Leads: none.

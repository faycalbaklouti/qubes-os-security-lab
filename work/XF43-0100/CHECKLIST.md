# Bug-Class Checklist — Chunk X43-0100 (`xen/arch/x86/alternative.c:1-557`)

Full `XEN-FINDER` bug-class pass (items a–l) on the guest-reachable function `place_ret()` (`xen/arch/x86/alternative.c:151-181`, moved `BOOT` -> `G`), plus memory-safety review of all 9 remaining boot-only/unbuilt functions and file-scope static data (`k8nops`/`k8_nops`, `p6nops`/`p6_nops`, `ideal_nops`, `toolchain_nops`, `alt_todo`, `alt_done`).

## a. Sizes, counts, and indices from a guest
- `place_ret(void *ptr)` (`alternative.c:151-181`) takes no guest size/count/index parameter; a guest only influences `ptr` indirectly through the emulated instruction's stub length.
- Checked all 38 callers in `r43`: 32 in `x86_emulate()` (`x86_emulate.c:1399..8265`), 4 in `x86emul_fpu()` (`fpu.c:39,49,59,70`), 1 in `io_emul_stub_setup()` (`pv/emul-priv-op.c:129`), and 1 boot selftest in `stub_selftest()` (`extable.c:186`).
- `STUB_BUF_SIZE / 2` is 64 bytes (`STUB_BUF_SHIFT = max(L1_CACHE_SHIFT, 7) = 7` in `xen/arch/x86/include/asm/config.h:75-77`).
- In `x86_emulate()` and `x86emul_fpu()`, `get_stub(stub)` reserves 4 bytes for `endbr64` when `cpu_has_xen_ibt` is true (`x86_emulate/private.h:673-686`); the largest stub payload before `place_ret()` is 9 bytes (`x86_emulate.c:8170`, `&buf[9]`), giving offset <= 13 bytes before `place_ret()` and <= 18 bytes after a 5-byte `jmp __x86_return_thunk` (well inside 64 bytes). Every dynamic call site `&opc[insn_bytes - PFX_BYTES]` (`PFX_BYTES = 3`) and `&opc[insn_bytes - EVEX_PFX_BYTES]` (`EVEX_PFX_BYTES = 4`) has `insn_bytes` set to `PFX_BYTES + 1..4` or `EVEX_PFX_BYTES + 2..3`, never underflowing or exceeding 7 bytes.
- In `io_emul_stub_setup()`, maximum bytes before `place_ret(p)` is 4 (`endbr64`) + 11 (`prologue`) + 5 (`call`) + 9 (`IOEMUL_QUIRK_STUB_BYTES`) + 5 (`call`) + 11 (`epilogue`) = 45 bytes (minimum 35 bytes, so bit 5 `0x20` is always set and `place_ret()` writes 1 byte `0xc3`, total <= 46 bytes; even a 5-byte jump would be <= 50 <= 64 bytes, and `BUG_ON(STUB_BUF_SIZE / 2 < (p - ctxt->io_emul_stub))` checks the exact bound at `pv/emul-priv-op.c:137`).
- Displacement math in `place_ret()`: `stub_va = (this_cpu(stubs.addr) & PAGE_MASK) + (addr & ~PAGE_MASK)` is exact because `this_cpu(stubs.addr)` is 128-byte aligned (so the 64-byte emulation half never crosses a 4 KiB page) and `map_domain_page()` is 4 KiB page-aligned. `disp = (long)__x86_return_thunk - (stub_va + 5)` fits in `int32_t` because both `__x86_return_thunk` and `stub_va` (`XEN_VIRT_END - FIXADDR_X_SIZE - (cpu + 1) * PAGE_SIZE`) lie inside `[XEN_VIRT_START, XEN_VIRT_END)` (`GB(1)` = 1 GiB, `CONFIG_NR_CPUS=256`).
- Boot-only `_apply_alternatives()` checks `a->repl_len > total_len`, `total_len > sizeof(buf)` (`MAX_PATCH_LEN = 254`), and `feat >= NCAPINTS * 32` (`alternative.c:250-271`); `add_nops()` clamps `noplen` to `1..ASM_NOP_MAX` (`9`), matching the 10-entry `k8_nops` and `p6_nops` tables (`alternative.c:24-73,127-138`). No overflow or out-of-bounds access found.

## b. Guest-controlled array indices without nospec hardening
- `place_ret()` performs no array indexing (only the bit test `!(addr & 0x20)` and pointer writes). No guest-controlled array indices exist anywhere in `alternative.c`.

## c. Double fetches and guest-memory copies
- `place_ret()` and the rest of `alternative.c` never dereference guest pointers or use `copy_from_guest` / `copy_to_guest`. `place_ret()` writes only to Xen's per-CPU stub page mapped via `map_domain_page(_mfn(this_cpu(stubs.mfn)))`.

## d. Locking, RCU, teardown races, and use-after-free
- `place_ret()` operates strictly on the current pCPU's disjoint 128-byte slot in the stub page (`STUB_BUF_CPU_OFFS(cpu)` in `xen/arch/x86/smpboot.c:651`), mapped and unmapped within non-preemptive Xen hypervisor execution (`get_stub`/`put_stub` or `pv_emulate_privileged_op`). No cross-CPU race, teardown race, or UAF.
- Boot patching (`nmi_apply_alternatives`, `_apply_alternatives`, `text_poke`) runs on the BSP in NMI context before AP bringup (`setup.c:1939,1966` precede `cpu_up()` at `setup.c:1985`), avoiding SMP code-modification races.

## e. Reference counts
- No page, domain, or grant reference counting occurs in `alternative.c`.

## f. Error paths leaving state half-updated
- `place_ret()` has no error return path. Callers pre-fill the 64-byte stub with `0xcc` (`int3`) before writing the instruction and calling `place_ret()`.
- `_apply_alternatives()` validates `repl_len`, `total_len`, and `feat` before poking the site; on boot failure `nmi_apply_alternatives()` panics (`alternative.c:479-480`).

## g. Hypercall continuations and preemption
- `place_ret()` is O(1) (writes 1 or 5 bytes) with no loops or preemption points.

## h. `ASSERT()`-only checks and reachable `BUG()`/`BUG_ON()`/`panic()`
- `BUG_ON((int32_t)disp != disp)` in `place_ret()` (`alternative.c:169`): unreachable by any guest because both `__x86_return_thunk` and `stub_va` lie inside the 1 GiB `[XEN_VIRT_START, XEN_VIRT_END)` range (`|disp| < 1 GiB < 2 GiB`).
- `ASSERT(...)` and `panic(...)` in `_apply_alternatives()`, `nmi_apply_alternatives()`, and `_alternative_instructions()` are boot-only (`__init`).

## i. Uninitialized data copied to a guest
- Nothing in `alternative.c` copies data to a guest.

## j. 32-bit compat translation; PV/HVM/PVH differences; other vCPUs
- `CONFIG_PV32` is disabled in Qubes `r43` (`# CONFIG_PV32 is not set`). `place_ret()` behaves identically for HVM, PVH, and PV64 callers and touches only the current pCPU's private stub slot.

## k. XSM
- `place_ret()` is a low-level internal helper; access control for PV I/O emulation is enforced in its callers (`guest_io_okay()` and `admin_io_okay()` -> `ioports_access_permitted()` in `pv/emul-priv-op.c:207-222,369-374,476-481`).

## l. Chunk XSA history (`XSA-469` / CVE-2024-28956)
- `xsa-history.tsv` lists `XSA-469` (`afcb4a06c740` + `2eb1132f79`), which added `place_ret()` and `CONFIG_RETURN_THUNK` to mitigate Indirect Target Selection (ITS) on `RET` instructions in the lower half of a 64-byte cacheline.
- Verified completeness in `r43`:
  - `CONFIG_RETURN_THUNK` is enabled in the Qubes 4.3 build (`__x86_return_thunk` is compiled in `meta/r43/build/asm-functions.tsv:149`, aligned via `.balign 64; .fill 32, 1, 0xcc` in `xen/arch/x86/indirect-thunk.S:78-85` so its `ret` sits at cacheline offset `0x20`).
  - `place_ret()` tests `!(addr & 0x20)` on the page-aligned writable alias, which has the exact same lower 12 bits as `stub_va`; offsets `0x00..0x1f` receive a direct 5-byte `jmp __x86_return_thunk` (`0xe9 disp32`, not an indirect branch) and offsets `0x20..0x3f` receive `0xc3` (`ret`) in the safe upper cacheline half.
  - Grepped all stub writers in `r43` (`x86_emulate/`, `pv/emul-priv-op.c`, `extable.c`): no remaining raw `0xc3` writes bypass `place_ret()`.
  - Checked the `r44` difference (`eabcdd0faa`, adding `JMP __x86_return_thunk` relocation at the end of `.altinstr_replacement` in `_apply_alternatives()`): grepped `r43/xen/arch/x86/` and confirmed no `ALTERNATIVE` replacement in `r43` ends with `RET` / `jmp __x86_return_thunk` (that relocation was introduced in `r44` alongside `memset.S`).
  - Checked CET-IBT and CET-SHSTK compatibility (`CONFIG_XEN_IBT=y`, `CONFIG_XEN_SHSTK=y`): direct `jmp rel32` to `__x86_return_thunk` requires no `endbr64`, and `__x86_return_thunk`'s `ret` pops the matching shadow-stack return address pushed by `INDIRECT_CALL`.

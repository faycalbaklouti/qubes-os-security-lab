# Bug-Class Checklist — Chunk X44-0317 (r44)

Applies the full `XEN-FINDER` bug-class checklist (items a–l) to the guest-reachable function `place_ret()` (`xen/arch/x86/alternative.c:150-180`, moved `BOOT` -> `G`), and notes checks across the rest of `xen/arch/x86/alternative.c` and `xen/arch/x86/asm-macros.S`.

- **a. Sizes, counts, and indices from a guest:**
  - Checked `place_ret(void *ptr)` (`alternative.c:150-180`) and all 38 call sites across the tree: 31 in `x86_emulate()` (`x86_emulate.c:1403..8179`), 1 in `x86_emul_rmw()` (`x86_emulate.c:8503`), 4 in `x86emul_fpu()` (`fpu.c:39,49,59,70`), 1 in `io_emul_stub_setup()` (`pv/emul-priv-op.c:133`), and 1 boot selftest in `stub_selftest()` (`extable.c:187`).
  - `STUB_BUF_SIZE / 2` is 64 bytes (`STUB_BUF_SHIFT = max(L1_CACHE_SHIFT, 7) = 7` in `asm/stubs.h:22-23`). All `x86_emulate`/`fpu` stubs write at most 13 bytes before `place_ret()` (4B `endbr64` + 9B at `x86_emulate.c:8078`), so at most 18 bytes with the 5B `jmp __x86_return_thunk`. All `insn_bytes - PFX_BYTES` (`3`) and `insn_bytes - EVEX_PFX_BYTES` (`4`) offsets were audited: `insn_bytes` is always `PFX_BYTES + 1..4` or `EVEX_PFX_BYTES + 2..3`, never underflowing. `io_emul_stub_setup()` writes at most 45 bytes before `place_ret()` (4B `endbr64` + 11B prologue + 5B call + 9B quirk + 5B call + 11B epilogue; offset 45 has bit 5 set so `place_ret` writes 1B `0xc3`, total 46B, or 50B worst-case <= 64B, also guarded by `BUG_ON` at `emul-priv-op.c:141`).
  - Displacement arithmetic in `place_ret()`: `stub_va = (this_cpu(stubs.addr) & PAGE_MASK) + (addr & ~PAGE_MASK)` is exact because `this_cpu(stubs.addr)` is 128-byte aligned (never crosses a 4 KiB page) and `map_domain_page()` is 4 KiB aligned. `disp = (long)__x86_return_thunk - (stub_va + 5)` cannot overflow `int32_t` because both addresses lie within `[XEN_VIRT_START, XEN_VIRT_END)` (`GB(1)` = 1 GiB, `CONFIG_NR_CPUS=256`).
  - Checked boot-only `_apply_alternatives()` (`259-368`): validates `a->repl_len <= total_len`, `total_len <= sizeof(buf)` (`MAX_PATCH_LEN = 254`), and `feat < NCAPINTS * 32`; `add_nops()` clamps `noplen <= ASM_NOP_MAX` (`9`) against 45-byte `k8nops[]`/`p6nops[]`. No defects.

- **b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`:**
  - `place_ret()` performs no array indexing. No guest-controlled array indices exist anywhere in `alternative.c`.

- **c. Guest memory double fetch / `copy_*_guest`:**
  - `place_ret()` accesses only the Xen per-CPU stub writable mapping (`map_domain_page(_mfn(this_cpu(stubs.mfn)))`), never guest memory.

- **d. Locking, RCU, vCPU/domain teardown races, UAF:**
  - `place_ret()` uses `this_cpu(stubs.addr)` and the caller's `map_domain_page()` alias of `this_cpu(stubs.mfn)`. Xen hypervisor execution is non-preemptive (no pCPU migration between `get_stub()`/`io_emul_stub_setup()` and `place_ret()`/`put_stub()`), and interrupt/NMI/MCE handlers never touch the emulation half of `stubs`. Per-CPU stubs are allocated before CPU bring-up (`assign_stub_page()` in `smpboot.c:651`) and torn down only on CPU offline (`smpboot.c:1013`).

- **e. Reference counts:**
  - None acquired or dropped in `place_ret()`; callers handle `map_domain_page()`/`unmap_domain_page()`.

- **f. Error paths leaving state half-updated:**
  - `place_ret()` has no error return path; it unconditionally emits either 5B `0xe9 <disp32>` or 1B `0xc3` and returns the next byte pointer.

- **g. Hypercall continuations and preemption:**
  - Not a hypercall and contains no loop; O(1) constant-time write.

- **h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()` paths:**
  - `place_ret()` contains `BUG_ON((int32_t)disp != disp)` (`alternative.c:168`). Verified unreachable: `__x86_return_thunk` (`.text.entry.__x86_return_thunk`) and `stub_va` (`XEN_VIRT_END - FIXADDR_X_SIZE - (cpu + 1) * PAGE_SIZE`) are always within the 1 GiB `[XEN_VIRT_START, XEN_VIRT_END)` span (`|disp| < 1 GiB < 2 GiB`).
  - `panic()` calls in `nmi_apply_alternatives()` (`510, 517`) and `_alternative_instructions()` (`581`) are `__init` boot-only.

- **i. Uninitialised data copied to guest:**
  - `place_ret()` copies nothing to guest memory.

- **j. 32-bit compat / PV vs HVM vs PVH / other vCPUs:**
  - `CONFIG_PV32` is disabled in Qubes `xen/.config`. `place_ret()` is identical across HVM, PVH, and PV64 callers and touches only `this_cpu(stubs)` (no cross-vCPU state).

- **k. XSM:**
  - Internal stub helper, not a hypercall; callers enforce domain/I/O privilege checks (`admin_io_okay()` / `guest_io_okay()` in `pv/emul-priv-op.c`).

- **l. Chunk XSA history (`XSA-469` on `alternative.c`, `XSA-422` on `asm-macros.S`):**
  - **XSA-469 / CVE-2024-28956** (`2eb1132f79`, `afcb4a06c7`, Indirect Target Selection): Confirmed `CONFIG_RETURN_THUNK=y` is active in Qubes r44 (`__x86_return_thunk` present in `meta/r44/build/asm-functions.tsv`, `.balign 64` + 32B `0xcc` padding in `indirect-thunk.S:78-85`). Confirmed `!(addr & 0x20)` in `place_ret()` accurately reflects bit 5 of `stub_va` (same page offset), ensuring 1-byte `ret` (`0xc3`) is never emitted in bytes `0..31` of a 64-byte cacheline and is replaced there with `jmp __x86_return_thunk`. Confirmed `_apply_alternatives()` (`354-359`) relocates trailing `jmp __x86_return_thunk` in `.altinstr_replacement` blocks. Confirmed callers execute `block_speculation()` before calling stubs.
  - **XSA-422 / CVE-2022-23824** (`2b27967fb8`, IBPB/RSB): `xen/arch/x86/asm-macros.S` (3 lines) only includes `<asm/asm-defns.h>`, `<asm/alternative-asm.h>`, and `<asm/spec_ctrl_asm.h>` to produce `asm-macros.h`; it contains no functions or defects of its own.

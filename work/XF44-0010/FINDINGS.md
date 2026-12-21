# FINDINGS — X44-0010 (`xen/arch/x86/lib/copy-guest.c:1-152`)

## LEAD X44-0010-01 | xen/arch/x86/lib/copy-guest.c:50 | Undeclared 64-bit `%rax` upper-half clobber in `copy_from_guest_ll` `.fixup` via 32-bit `xchg %%eax, %[aux]`

### Attacker-to-line path
- Entry point: Any PV64 guest (under Qubes OS defaults, an HVM qube's PV64 Linux stub domain) invoking any hypercall or PV instruction-emulation trap that copies memory from guest virtual space into Xen, supplying an unmapped or non-canonical guest source address so `rep movsb` faults (`#PF` or `#GP`).
- Call chain (example hypercall path):
  1. PV64 syscall/hypercall entry (`xen/arch/x86/x86_64/entry.S`) -> `pv_hypercall()` (`xen/arch/x86/pv/hypercall.c`) -> any hypercall using `copy_from_guest*()` / `__copy_from_guest*()`, e.g., `do_dm_op()` (`xen/common/dm.c:38`) or `do_iret()` (`xen/arch/x86/pv/iret.c:58`)
  2. `raw_copy_from_guest()` / `__raw_copy_from_guest()` (`xen/arch/x86/include/asm/guest_access.h:20-35`, taking the `!is_hvm_vcpu(current)` branch)
  3. `copy_from_guest_pv()` (`xen/arch/x86/lib/copy-guest.c:132-140`, line `136`) -> `__copy_from_guest_pv()` (`xen/arch/x86/include/asm/uaccess.h:293-315`, line `314`)
  4. `copy_from_guest_ll()` (`xen/arch/x86/lib/copy-guest.c:37-65`): `rep movsb` at line `46` faults -> `handle_PF()` (`xen/arch/x86/traps.c:1789`) or `do_general_protection()` (`xen/arch/x86/traps.c:1473`) -> `extable_fixup()` redirects `%rip` via `_ASM_EXTABLE(1b, 6b)` (`copy-guest.c:57`) to label `6:` in `.fixup` (`copy-guest.c:49-55`).
  - Also compiled via `xen/arch/x86/lib/copy-unsafe.c:9,12` into `copy_from_unsafe_ll` (same `.fixup` code without `GUARD`).

### Attacker control and defect
The guest controls `from` (the guest virtual source pointer) and its page-table mappings, so it can deterministically trigger a `#PF` or `#GP` on `1: rep movsb` (`copy-guest.c:46`) and force execution into `.fixup` (`copy-guest.c:49-55`):

```c
// xen/arch/x86/lib/copy-guest.c:37-65
unsigned int copy_from_guest_ll(void *to, const void __user *from, unsigned int n)
{
    unsigned dummy;

    stac();
    asm_inline volatile (
        GUARD(
        "    guest_access_mask_ptr %[from], %q[scratch1], %q[scratch2]\n"
        )
        "1:  rep movsb\n"
        "2:\n"
        ".section .fixup,\"ax\"\n"
        "6:  mov  %[cnt], %k[from]\n"
        "    xchg %%eax, %[aux]\n"
        "    xor  %%eax, %%eax\n"
        "    rep stosb\n"
        "    xchg %[aux], %%eax\n"
        "    mov  %k[from], %[cnt]\n"
        "    jmp 2b\n"
        ".previous\n"
        _ASM_EXTABLE(1b, 6b)
        : [cnt] "+c" (n), [to] "+D" (to), [from] "+S" (from),
          [aux] "=&r" (dummy)
          GUARD(, [scratch1] "=&r" (dummy), [scratch2] "=&r" (dummy))
        :: "memory" );
    clac();

    return n;
}
```

The inline assembly does **not** list `"rax"` (or `"ax"`) in its clobber list, nor does it constrain `[aux]` to `"=&a"`. Instead, `.fixup` attempts to preserve `%rax` across `xor %%eax, %%eax; rep stosb` by swapping `%eax` into `[aux]` before the `rep stosb` and swapping it back afterward (`lines 50, 53`).

Because `dummy` is declared `unsigned` (32-bit, line `39`), the compiler emits a 32-bit register for `%[aux]` (e.g. `%edx`, `%r8d`, or `%eax`), making `xchg %%eax, %[aux]` and `xchg %[aux], %%eax` 32-bit operations. On x86-64, any 32-bit register-to-register `xchg` zero-extends the 32-bit result into the full 64-bit destination register, unconditionally clearing bits `63:32` of `%rax` (as well as bits `63:32` of `%[aux]`).

Consequences:
- **Shown (code defect in inline asm contract):** Whenever the compiler allocates `%[aux]` to a register other than `%eax` (which is permitted by `[aux] "=&r" (dummy)` and occurs whenever `%rax` is live across the inline asm), executing `.fixup` silently zeroes bits `63:32` of `%rax` even though the compiler was told `%rax` is unmodified. Even the first `xchg %%eax, %[aux]` + `xor %%eax, %%eax` + `xchg %[aux], %%eax` sequence only restores the low 32 bits of `%rax` and destroys the upper 32 bits. (Using `unsigned long dummy` with `%q[aux]` and `%%rax`, or simply replacing `[aux] "=&r" (dummy)` with `[aux] "=&a" (dummy)` and dropping both `xchg` instructions, would eliminate the defect.)
- **Shown (mitigated in the current non-LTO Qubes GCC 14.3.1 binary):** Inspection of the compiled r44 `arch/x86/lib/copy-guest.o` and r43 `arch/x86/usercopy.o` from the Qubes Fedora 41 GCC 14.3.1 build shows that:
  1. `copy_from_guest_ll` is a non-static function in `copy-guest.c` (separate translation unit, LTO disabled by `%define _lto_cflags %{nil}` in `qubes-vmm-xen/xen.spec.in:405`), so callers in other translation units call it via the SysV x86-64 ABI, where `%rax` is caller-saved (and holds the return value).
  2. Within `copy-guest.c`, `copy_from_guest_ll` is inlined only into `copy_from_guest_pv`. In both `copy_from_guest_ll` and `copy_from_guest_pv` in the compiled r44 `copy-guest.o` (and r43 `usercopy.o`), GCC 14.3.1 allocated `[aux]` to `%eax`, emitting `xchg %eax, %eax` (`87 c0`) at `.fixup+0x2` and `.fixup+0x8` (and `.fixup+0x13` and `.fixup+0x19`). Because `%eax` is an explicit output operand (`[aux]`), GCC already knows `%rax` is clobbered and does not keep any live 64-bit value in `%rax` across the asm (in `copy_from_guest_pv`, `%rax` is immediately overwritten by `mov %ecx, %eax` at `copy_from_guest_pv+0x4e`).
- **Inferred (impact under LTO, compiler/register-allocation change, or future inlining):** If Xen is built with LTO, a different compiler/flag set, or if `copy_from_guest_pv` or another caller holds a live 64-bit value (such as a hypervisor pointer) in `%rax` across the inlined asm block (demonstrated with GCC 13.3.0 `-O2` on a synthetic caller where GCC allocates `[aux]` to `%edx` and keeps a live 64-bit value in `%rax`), a guest-triggered page fault during `copy_from_guest_ll` would silently truncate `%rax` to 32 bits, causing a hypervisor crash (`#PF` on truncated pointer) or corrupted state.

### Preconditions under Qubes defaults
- Domain type: PV64 stub domain (standard for HVM qubes in Qubes OS, e.g., `sys-net`, `sys-usb`, HVM qubes; default `linux-stubdom=True` in `qubes-core-admin/templates/libvirt/xen.xml:196-197`, `qubes/vm/qubesvm.py:2512`).
- Config / build flags:
  - `CONFIG_PV=y` (`xen/.config`, Qubes default; guest cannot change).
  - `CONFIG_SPECULATIVE_HARDEN_GUEST_ACCESS=y` (`xen/.config`, Qubes default; guest cannot change).
  - LTO disabled (`%define _lto_cflags %{nil}` in `qubes-vmm-xen/xen.spec.in:405`, Qubes default; guest cannot change).
  - Compiler: Fedora 41 GCC 14.3.1-4.fc41 (Qubes build environment; guest cannot change).
- XSM: off (`# CONFIG_XSM is not set` in `xen/.config`); no privilege is needed to invoke PV64 hypercalls that call `copy_from_guest_pv` / `copy_from_guest_ll`.
- What could not be established: Whether any Qubes debug build (`xen~debug`, built with `CONFIG_DEBUG=y CONFIG_FRAME_POINTER=y CONFIG_TRACEBUFFER=y` per `xen.spec.in:500-502`) or future Fedora compiler toolchain causes GCC to allocate `[aux]` to a non-`%eax` register inside `copy_from_guest_pv` while `%rax` is live (in the release `xen-syms` inspected on `aws`, both `copy_from_guest_ll` and `copy_from_guest_pv` allocate `[aux]` to `%eax` and do not keep `%rax` live).

### Decisive observation for a lab / verification check
- Inspect the compiled `copy-guest.o` (and `xen~debug` if built) with `objdump -d -j .fixup` and check the register chosen for `xchg %eax, %<reg>`: if `%<reg>` is not `%eax` and `%rax` holds a live 64-bit value across the inline asm in the enclosing function, triggering a guest `#PF` on `copy_from_guest_ll` truncates `%rax[63:32]` to zero.
- In source/compiler verification, compiling `copy_from_guest_ll` inlined into a caller that keeps a 64-bit pointer live in `%rax` across the call (for instance under LTO or a unit harness) shows GCC emitting `xchg %eax, %edx` (leaving `%rax` assumed preserved across the asm) and zeroing `%rax[63:32]` when `.fixup` runs.

### Duplicate search
- `git log -L 37,65:xen/arch/x86/lib/copy-guest.c` in newest upstream `/srv/qubes-lab/repos/xen` (`dev-qubes`, 4.23-unstable): **not fixed**; lines 49-55 are identical to r44. Introduced in commit `2fdf5b25540f649ea8a41e4fdfb13cf399614af8` ("x86: streamline copying to/from user memory", 2016-12-16, which replaced `push %%rax` / `pop %%rax` with 32-bit `xchg %%eax, %[aux]`). Subsequent commits `4dc1815991` (2021), `67a8e5721e` (2024), `729953c4f3` (2025), and `7370966d1c` (move/split `usercopy.c` -> `lib/copy-guest.c`) left lines 50 and 53 unchanged.
- `xsa-history.tsv`: no XSA entries for `xen/arch/x86/lib/copy-guest.c` or `xen/arch/x86/usercopy.c`.
- Tracker grep (`/srv/qubes-lab/tracker`): no advisory, finding, or issue mentions this `.fixup` / `xchg` / `%rax` clobber bug (only `XEN-WAVE-SETUP` sanity logs and `EXP-U19`/`EXP-U26` call-site listings reference `copy_from_guest_ll`).
- Earlier review `EXP-U56/covered-clean.md:115` only noted that `copy-guest.c` moved from `usercopy.c` and differed from 4.19.6 by `asm_inline`; it did not audit the `.fixup` inline assembly.

### Comparison with r43
- **Yes, identical bug in r43.** In `/srv/lanes/xenwave/trees/r43/xen/arch/x86/usercopy.c:37-65`, `copy_from_guest_ll` has the exact same `.fixup` (`xchg %%eax, %[aux]` / `xchg %[aux], %%eax` with `unsigned dummy` and no `"rax"` clobber), differing only in `asm volatile` vs `asm_inline volatile`. In r43's compiled `usercopy.o`, `copy_from_guest_pv` tail-calls `copy_from_guest_ll` (rather than inlining it), and `copy_from_guest_ll` + `copy_from_unsafe_ll` both allocate `[aux]` to `%eax` (`xchg %eax, %eax`).

### Variants
- `xenidx.py similar r44:xen/arch/x86/lib/copy-guest.c:copy_from_guest_ll -k 15`: checked `copy_to_guest_ll` (`copy-guest.c:17-35`, no `.fixup`), `__copy_from_guest_pv` / `__copy_to_guest_pv` / `copy_from_unsafe` / `copy_to_unsafe` (`uaccess.h:157-392`: `get_unsafe_asm` and `put_unsafe_asm` `.fixup` blocks only touch explicitly declared output operands `[ret]` and `[val]`), `clear_guest_pv` (`copy-guest.c:97-116`, no `.fixup`), `copy_from_guest_pv` / `copy_to_guest_pv` (wrappers), and HVM/libelf/gdbsx helpers (pure C, no inline asm `.fixup`).
- `xenidx.py query --tree r44 "inline assembly fixup handler using xchg or eax register without clobbering rax" -k 15` plus tree-wide `grep -rn '\.section \.fixup'` and `grep -rn 'xchg'` across `xen/arch/x86/`:
  - `xen/arch/x86/lib/copy-unsafe.c:9,12`: `#include "copy-guest.c"` compiles the exact same buggy `.fixup` into `copy_from_unsafe_ll` (same source line).
  - `xen/arch/x86/i387.c:67-99`: `.fixup` uses `push %%"__OP"ax` / `pop %%"__OP"ax` (full 64-bit `%rax` save/restore) — clean.
  - `xen/arch/x86/cpu/amd.c:55-61`, `xen/arch/x86/include/asm/msr.h:99-107`, `xen/arch/x86/domain.c:1806-1813`: `.fixup` blocks only modify declared output operands — clean.
  - No other `.fixup` block in `xen/arch/x86/` uses `xchg` or modifies `%eax`/`%rax` without declaring or saving the full 64-bit register.

### Optional features / parameters affecting reach
- `linux-stubdom`: Qubes default `True` for HVM qubes (`qubes-core-admin/templates/libvirt/xen.xml:196`, `qubes/vm/qubesvm.py:2512`); guest cannot change it. Provides PV64 guest execution in Qubes defaults.
- `CONFIG_PV`: `y` in Qubes `xen/.config`; guest cannot change it.
- LTO (`_lto_cflags`): disabled (`%{nil}`) in `qubes-vmm-xen/xen.spec.in:405`; guest cannot change it. Because LTO is disabled and GCC 14.3.1 allocates `[aux]` to `%eax` in `copy-guest.o`, the bug is dormant in the shipped release binary.

### Ratings
- `defect: high` — Unambiguously wrong inline assembly constraint/width in `copy-guest.c:50,53`: 32-bit `xchg %%eax, %[aux]` on x86-64 zeroes `%rax[63:32]` whenever `[aux]` is not `%eax`, violating the compiler register contract with no `"rax"` clobber.
- `trigger under Qubes defaults: low` — Although any PV64 stub domain can reach `.fixup` trivially by faulting `copy_from_guest_ll`, the shipped Qubes release binaries (`r44` and `r43`, built without LTO using Fedora 41 GCC 14.3.1) allocate `[aux]` to `%eax` in both `copy_from_guest_ll` and `copy_from_guest_pv`, and external callers observe SysV ABI where `%rax` is caller-saved; no live 64-bit `%rax` value is corrupted in the shipped release binary (it would only manifest under LTO, another compiler/register allocation, or inlining into a caller holding live state in `%rax`).

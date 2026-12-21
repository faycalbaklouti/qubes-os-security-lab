# Findings — X44-0086 (`xen/arch/x86/pv/emul-inv-op.c:1-82`)

No leads.

## Why the bug-class pass found nothing

Both functions in `xen/arch/x86/pv/emul-inv-op.c` (`emulate_forced_invalid_op` at lines 15–67 and `pv_emulate_invalid_op` at lines 69–72) are short, stateless, single-vCPU `#UD` handlers for the PV forced-emulation `ud2; .ascii "xen"; cpuid` prefix:

1. **Reachability check (`scope.tsv` verification):** `scope.tsv` classifies this file as `G` with the note *"PV exception, privileged-op, descriptor and callback handling; the stub domains of HVM qubes are PV64"*. That note is accurate under Qubes defaults (`CONFIG_PV=y`, `CONFIG_PV32` disabled, `CONFIG_HVM=y`). HVM and PVH qubes handle `#UD` via VMEXIT (`hvm_ud_intercept`), whereas PV64 stub domains (and trusted dom0) reach `do_invalid_op()` (`xen/arch/x86/traps.c:1347`) -> `pv_emulate_invalid_op()` -> `emulate_forced_invalid_op()` via host `entry_UD` (`xen/arch/x86/x86_64/entry.S:916,1062`) or FRED `entry_from_pv()` (`xen/arch/x86/traps.c:2360`).

2. **Memory safety and speculative hardening:** Both guest fetches (`emul-inv-op.c:25,35`) read fixed sizes (5 bytes into `sig[5]` and 2 bytes into `instr[2]`) using `copy_from_guest_pv()` (`xen/arch/x86/lib/copy-guest.c:132-140`), which checks `access_ok()` (`asm/x86_64/uaccess.h:47-52`) and executes `guest_access_mask_ptr` (`CONFIG_SPECULATIVE_HARDEN_GUEST_ACCESS=y`, `asm/asm-defns.h:64-101`). For PV64 domains, `PERDOMAIN_ALT_VIRT_START` is never mapped (`xen/arch/x86/mm.c:1688`), so no Xen virtual address can be read architecturally or speculatively. Partial-copy fault addresses `eip + sizeof(...) - rc` cannot underflow because `rc <= n`.

3. **Output initialization and state handling:** `struct cpuid_leaf res` is unconditionally zero-initialized at entry to `guest_cpuid()` (`xen/arch/x86/cpuid.c:178`), which bounds-checks all leaf/subleaf tables with `array_access_nospec()`. On CPUID faulting (`emul-inv-op.c:45-51`), `eip` has already passed `copy_from_guest_pv`, `regs->error_code` is always `0` on `#UD` (both IDT `entry_UD` `pushq $0` and FRED hardware delivery), and `#GP(0)` is injected at the `cpuid` instruction without clearing `RF` or triggering single-step `#DB`. On completion, `pv_emul_instruction_done()` (`xen/arch/x86/pv/emulate.c:77-91`) updates `regs->rip`, clears `RF`, and injects `#DB(X86_DR6_BS)` if `TF` is set. `pv_emulate_invalid_op()` negates `EXCRET_fault_fixed` (1 -> `false`) vs `0` (`true`) to match `do_invalid_op()` (`traps.c:1347-1348`).

4. **Benign guest-only edge cases reviewed and ruled out:**
   - Executing a 2-byte `ud2` at page offset `0xffe` adjacent to an unmapped page causes `copy_from_guest_pv(sig, ..., 5)` to inject `#PF(0, next_page)` instead of `#UD`.
   - Placing `ud2; "xen"; cpuid` at `0x00007ffffffffff9` leaves `regs->rip = 0x0000800000000000` (non-canonical), and in 32-bit compatibility mode (`CS.L = 0`) placing it at `0xfffffff9` leaves `regs->rip = 0x100000000`; in both cases, `iret_to_guest` (`entry.S:961-995`) and FRED `eretu` (`traps.c:2523-2553`) catch the `#GP(0)` on guest return and deliver `#GP(0)` to the guest (the same path already used by `do_iret`).
   - Unlike `pv_emulate_privileged_op()`, `emulate_forced_invalid_op()` uses `regs->rip` directly without adding `CS.base` or checking `CS.limit` for 32-bit compatibility-mode code segments inside a PV64 guest; reads remain bounded to the guest's own active page tables (`guest_table` / `guest_table_user`) and cannot access Xen memory, another domain, or crash the host.
   - `copy_from_guest_pv()` performs a data read rather than an execute-checked fetch (same known behavior noted in `emul-priv-op.c:1330`), which cannot cross any Xen or inter-domain boundary.

5. **Comparison with `r43` and upstream (`dev-qubes`):**
   - `r44` vs `r43`: differs only by adding `#include <asm/pv/traps.h>` and splitting the string literal `"\xf\xbxen"` into `"\xf\xb" "xen"` (MISRA C:2012 Rule 4.1); behavior is identical.
   - `r44` vs upstream `/srv/qubes-lab/repos/xen`: byte-identical.
   - `xsa-history.tsv` and tracker search: no XSAs and no tracker entries reference `emul-inv-op.c`.

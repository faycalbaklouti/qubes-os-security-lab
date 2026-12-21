# Bug-Class Checklist — X44-0086 (`xen/arch/x86/pv/emul-inv-op.c:1-82`)

Chunk: `X44-0086` (tree `r44`, class `G`, 82 lines, 2 functions: `emulate_forced_invalid_op` 15–67, `pv_emulate_invalid_op` 69–72).

### a. Sizes, counts and indices from a guest
- Checked `emul-inv-op.c:17-18,22,25-29,32,35-40,53`: fixed stack arrays `sig[5]` and `instr[2]` are copied with constant sizes `sizeof(sig)` (5) and `sizeof(instr)` (2) via `copy_from_guest_pv()` (`xen/arch/x86/lib/copy-guest.c:132-140`). Return value `rc` is `unsigned int` in `[0, n]`, widened to `unsigned long`, so `eip + sizeof(sig) - rc` and `eip + sizeof(instr) - rc` cannot underflow `sizeof(...) - rc`.
- Checked 64-bit `eip` arithmetic (`emul-inv-op.c:32,53`):
  - If `regs->rip` is `0x00007ffffffffffb..0x00007fffffffffff`, `copy_from_guest_pv` faults at `0x0000800000000000` (non-canonical) and injects `#PF(0, 0x0000800000000000)` into the calling guest; `show_page_walk()` (`traps.c:329`) guards `!is_canonical_address(addr)`.
  - If `regs->rip` is `0x00007ffffffffff9` with `ud2; "xen"; cpuid` in `f9..ff`, `eip += sizeof(instr)` sets `regs->rip = 0x0000800000000000` (non-canonical). On guest return, `iret_to_guest` (`x86_64/entry.S:961-995`) or FRED `eretu` (`traps.c:2523-2553`) catches the `#GP(0)` and redirects it into guest `#GP(0)`.
  - If `regs->rip` is `0xfffffffffffffffb..0xffffffffffffffff`, wrapping past `2^64` lands at `0x0`, which is inside the guest's own low canonical VA range (`< 1UL<<47`), never Xen VA space.
- Checked `guest_cpuid(current, regs->eax, regs->ecx, &res)` (`emul-inv-op.c:55`): `regs->eax` and `regs->ecx` are 32-bit `uint32_t` leaf/subleaf parameters; `guest_cpuid()` (`cpuid.c:172-256`) bounds-checks every leaf and subleaf against `ARRAY_SIZE(...)` and policy maxima.
- Leads: none.

### b. Guest-controlled array indices without nospec barriers
- Checked `emul-inv-op.c:15-72`: the file itself performs no array indexing with guest-controlled indices (`sig` and `instr` are only passed to `copy_from_guest_pv` and `memcmp` with constant sizes 5 and 2).
- Checked callee `copy_from_guest_pv()` (`lib/copy-guest.c:135` -> `copy_from_guest_ll` `lib/copy-guest.c:44`): `CONFIG_SPECULATIVE_HARDEN_GUEST_ACCESS=y` in `xen/.config` enables `guest_access_mask_ptr` (`asm/asm-defns.h:64-101`), branchlessly turning any Xen-range pointer into a non-canonical pointer with bit 47 clear before `rep movsb`.
- Checked callee `guest_cpuid()` (`cpuid.c:201,210,217,224,228,251`): every table lookup indexed by guest `leaf`/`subleaf` uses `array_access_nospec()`.
- Leads: none.

### c. Guest memory reads, double fetch, and handle checks
- Checked `emul-inv-op.c:25,35`: both guest reads use `copy_from_guest_pv()`, which performs `access_ok(from, n)` (`lib/copy-guest.c:135`, `asm/x86_64/uaccess.h:47-52`) before `__copy_from_guest_pv()` (no unchecked `__copy_*` calls in this chunk). For PV64 domains, `PERDOMAIN_ALT_VIRT_START` is never mapped (`mm.c:1688`), so only `[0, 1UL<<47)` and `[HYPERVISOR_VIRT_END, ~0UL]` pass `access_ok` and are mapped for the guest.
- Checked private copies and double-fetch exposure (`emul-inv-op.c:25-42`): `sig[5]` is copied once into a local stack buffer and compared with `memcmp`; `instr[2]` is copied once into a local stack buffer and compared with `memcmp`. Neither byte range is re-read. Concurrent modification of guest code pages by another vCPU of the same domain between hardware `#UD`, `sig` read, and `instr` read can only choose among guest-accessible outcomes (`#PF`, `#UD`, `#GP`, or `guest_cpuid` on the same vCPU).
- Leads: none.

### d. Locking, RCU, vCPU/domain teardown races, and use-after-free
- Checked `emul-inv-op.c:15-72`: executes strictly in `current` vCPU exception context (`do_invalid_op` from `entry_UD` / FRED `entry_from_pv`). Acquires no locks and touches only `current` (`current->arch.msrs`, `current->arch.pv.trap_bounce`, `current->arch.pv.ctrlreg[2]`, `regs`).
- Checked `current->arch.msrs` lifetime (`emul-inv-op.c:20`): allocated in `arch_vcpu_create` -> `init_vcpu_msr_policy()` (`domain.c:529`, `msr.c:33-43`) for every non-idle vCPU and freed only in `arch_vcpu_destroy` (`domain.c:569,582`) after the vCPU cannot run. `msrs->misc_features_enables.cpuid_faulting` is a single bit read in `current` context.
- Leads: none.

### e. Reference counts
- Checked `emul-inv-op.c:15-72`: acquires and releases no page, domain, or grant references (`get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain*`, grant maps are absent).
- Leads: none.

### f. Error paths leaving state half-updated
- Checked every early return in `emulate_forced_invalid_op` (`emul-inv-op.c:25-51`):
  - Line 25-29 (`sig` copy fault): `regs` untouched; injects `#PF(0, eip + 5 - rc)` and returns `EXCRET_fault_fixed` (1).
  - Line 30-31 (`sig` mismatch): `regs` untouched; returns `0`, so `pv_emulate_invalid_op` returns `true` and `do_invalid_op` injects `#UD`.
  - Line 35-40 (`instr` copy fault): only local `eip` was incremented (not `regs->rip`); injects `#PF(0, eip + 2 - rc)` and returns `EXCRET_fault_fixed`.
  - Line 41-42 (`instr` mismatch): only local `eip` was incremented (`regs->rip` remains at the original `ud2`); returns `0`, injecting `#UD` at original `regs->rip`.
  - Line 45-51 (`cpuid_faulting && !guest_kernel_mode`): sets `regs->rip = eip` (pointing at `cpuid`, which already passed `copy_from_guest_pv`, so canonical), injects `#GP(regs->error_code)` without clearing `RF` or injecting single-step `#DB`, and returns `EXCRET_fault_fixed`.
- Checked `pv_emulate_invalid_op` (`emul-inv-op.c:69-72`): negates `emulate_forced_invalid_op(regs)` (`EXCRET_fault_fixed` (1) -> `false`, `0` -> `true`), matching `if ( pv_emulate_invalid_op(regs) ) pv_inject_hw_exception(X86_EXC_UD, X86_EVENT_NO_EC);` (`traps.c:1347-1348`).
- Leads: none.

### g. Hypercall continuations and preemption
- Checked `emul-inv-op.c:15-72`: not a hypercall; constant-time `#UD` trap handler with no loops, no guest-controlled iteration counts, and no continuations.
- Leads: none.

### h. ASSERT-only checks, BUG(), BUG_ON(), domain_crash(), and panic() paths
- Checked `emul-inv-op.c:15-72`: contains no `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, or `panic()`.
- Checked assertions in direct callees:
  - `pv_inject_event()` (`pv/traps.c:35-49`): for `#PF` (lines 27, 38), `error_code` is `0 != X86_EVENT_NO_EC`; for `#GP` (line 49), `regs->error_code` is `0` on both IDT (`entry_UD` pushes `$0` at `entry.S:1064`) and FRED (`#UD` pushes `0` per FRED spec), so `0 != X86_EVENT_NO_EC`; for `#DB` via `pv_emul_instruction_done` (`pv/emulate.c:89`), `error_code` is `X86_EVENT_NO_EC`.
  - `pv_inject_event()` null-handler logging (`pv/traps.c:90-98`): `gprintk` is guest-ratelimited and `show_page_walk()` checks `is_canonical_address(addr)` (`traps.c:329`); if the guest has no trap handler registered, `create_bounce_frame` calls `domain_crash()` on the calling guest only, never the host.
- Leads: none.

### i. Uninitialised data copied to a guest
- Checked `emul-inv-op.c:19,55-60`: `struct cpuid_leaf res` is uninitialised on declaration, but `guest_cpuid()` (`cpuid.c:178`) unconditionally executes `*res = EMPTY_LEAF;` at function entry before any branch or return. All four output registers (`regs->rax/rbx/rcx/rdx`) receive 32-bit zero-extended values from `res.a/b/c/d`. No stack padding or partial struct is copied to guest memory.
- Leads: none.

### j. 32-bit compat translation, PV/HVM/PVH differences, and other vCPUs
- Checked Qubes `xen/.config`: `CONFIG_PV=y`, `CONFIG_PV32` is not set, `CONFIG_HVM=y`. `emul-inv-op.c` is built unconditionally under `xen/arch/x86/pv/Makefile` (`obj-y += emul-inv-op.o`).
- Checked PV vs HVM/PVH reachability: HVM and PVH guests take VMEXIT `#UD` (`hvm_ud_intercept`), never host IDT `entry_UD` or FRED `entry_from_pv`. Only PV64 domains (under Qubes defaults: PV64 Linux stub domains of HVM qubes, plus trusted dom0) reach `do_invalid_op` -> `pv_emulate_invalid_op` -> `emulate_forced_invalid_op`. This matches `scope.tsv`.
- Checked 32-bit compatibility mode (`CS.L = 0`) inside a PV64 guest: unlike `pv_emulate_privileged_op()` (`emul-priv-op.c:1320,1374`), `emulate_forced_invalid_op()` reads directly from `regs->rip` without calling `pv_emul_read_descriptor(regs->cs, ...)` to add `CS.base`, check `CS.limit`, or mask `eip` to 32 bits. However, `copy_from_guest_pv` still enforces `access_ok` and `guest_access_mask_ptr` under the guest's own active page tables (`guest_table` / `guest_table_user`), and an out-of-limit post-increment `regs->rip = 0x100000000` is caught cleanly as `#GP(0)` on `iret_to_guest` / `eretu`. This does not cross any Xen or inter-domain security boundary.
- Checked `guest_cpuid` dependency on `#UD` vs `#GP` (`cpuid.c:358-363,396,421`): `regs->entry_vector` is `X86_EXC_UD` on both IDT (`entry.S:1065`) and FRED (`traps.c:2283`), preserving the expected PV enlightened-CPUID semantics.
- Checked other vCPUs: function operates exclusively on `current` and `regs`, with no cross-vCPU state mutation.
- Leads: none.

### k. XSM checks
- Checked `emul-inv-op.c:15-72`: `CONFIG_XSM` is not set in Qubes `xen/.config`. Emulated `cpuid` is an unprivileged guest instruction governed by the domain's `cpu_policy` and `msrs->misc_features_enables.cpuid_faulting`; no privileged hypervisor operation is exposed without an XSM check.
- Leads: none.

### l. Chunk XSA history
- Checked `/srv/lanes/xenwave/xsa-history.tsv`: `xen/arch/x86/pv/emul-inv-op.c` has no historical XSAs (`-`).
- Cross-checked adjacent PV trap/emulation XSAs (`XSA-298` GDT/LDT limit checks in `pv/emulate.c`, `XSA-446` IRQ safety in `pv/traps.c`, `XSA-260` `#DB` handling in `traps.c`, `XSA-254`/`XSA-293` speculative guest access hardening): `emul-inv-op.c` does not access GDT/LDT descriptors, runs on interrupt-safe `#UD` entry, uses `copy_from_guest_pv` with `guest_access_mask_ptr`, and delegates `#DB` injection on `TF` to `pv_emul_instruction_done` -> `pv_inject_DB(X86_DR6_BS)`.
- Leads: none.

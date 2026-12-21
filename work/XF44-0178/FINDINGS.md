# Findings — X44-0178

No leads.

## Why the bug-class pass found nothing

All 10 inline functions and surrounding definitions across `cpufeature.h`, `current.h`, `debugreg.h`, and `desc.h` (900 lines total in `r44`) are minimal low-level helpers with no direct guest memory accesses, guest-indexed arrays, reference-count operations, or error paths:

- `cpufeature.h` (`cpu_has`, `boot_cpu_has`): every call site in `r44` passes an internal `struct cpuinfo_x86 *` and either a compile-time `X86_FEATURE_*`/`X86_BUG_*` constant or a build-checked `.altinstructions` feature index (`alternative.c:329`).
- `current.h` (`get_stack_page`, `get_cpu_info_from_stack`, `get_cpu_info`, `switch_stack_and_jump`): pure stack-pointer alignment arithmetic on Xen's 32 KiB per-CPU stacks; `wait.c:126,197` pins temporary vCPU affinity so `attr_const` on `get_cpu_info()` remains valid, and `SHADOW_STACK_WORK` bounds-checks shadow-stack depth before `incsspq`.
- `debugreg.h` (`x86_bp_width`, `breakpoint_addr_ok`): the only guest-influenced parameter in the chunk is `v->arch.dr7` passed to `x86_bp_width(v->arch.dr7, i)` from `check_guest_io_breakpoint` (`pv/emul-priv-op.c:350`), where `i` is bounded `0..3` (shift `18..30`), `& 3` decodes strictly to `1/2/4/8`, and `breakpoint_addr_ok` (`__addr_ok`) excludes Xen's virtual address range.
- `desc.h` (`lgdt`, `lidt`, `lldt`, `ltr`, `_set_tssldt_desc`, `guest_gate_selector_okay`, `__fixup_guest_selector`): `lidt` and `ltr` are only invoked from boot/AP-bringup/S3-resume paths in `traps-setup.c`; `lgdt` and `lldt` only load Xen-owned descriptor pointers and constant selectors (`0` or `LDT_SELECTOR`); `_set_tssldt_desc` callers bound `limit <= 0xFFFF` (`ldt_ents <= 8192` in `mm.c:3841` and `domain.c:1233`) and clear/restore Present with `smp_wmb()`; `guest_gate_selector_okay` receives 16-bit unsigned `cs = a >> 16` from `check_descriptor` (`pv/descriptor-tables.c:243-244`).

## scope.tsv reachability check

- `cpufeature.h` (class `G`): accurate; `cpu_has` and `boot_cpu_has` run on guest-triggered paths (CPUID, MSR, HVM/PV exits) though they accept no guest-controlled values.
- `current.h` (class `G`): accurate overall (`get_cpu_info` and `get_cpu_info_from_stack` run on every guest entry/exit); `get_stack_page` is only reached in Xen stack/crash dump helpers (`traps.c:678,696,708`) on hypervisor stack pointers.
- `debugreg.h` (class `G`): accurate for PV64 stub domains (`x86_bp_width` is used only in `pv/emul-priv-op.c:350`); HVM and PVH guests do not reach it.
- `desc.h` (class `G`): file-level class `G` holds because `lgdt` (`domain.c:2080,2092`) and `lldt` (`asm/ldt.h:13,19` via `mm.c:3856`) run on PV64 stub-domain paths, while `lidt` and `ltr` are strictly `BOOT`/S3 (`traps-setup.c` only) and unreachable from any guest, stub domain, or driver domain.

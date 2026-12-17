# EXP-U71-N02 (lane/tracker note): FRED PV bounce frame leaks 64-bit `ssx` metadata onto guest stack (`entry.S:573`) and `fatal_trap()` reads stale `%cr2` (`traps.c:1133`)

Internal lane note (non-security ABI/diagnostic defects observed while auditing FRED; tracker/lane-only).

## 1. `create_bounce_frame()` pushes 64-bit FRED `ssx` instead of 16-bit `ss`

In `xen/arch/x86/x86_64/entry.S:573-576`:

```asm
movq  UREGS_ss+8(%rsp),%rax
ALTERNATIVE "", stac, X86_FEATURE_XEN_SMAP
movq  VCPU_domain(%rbx),%rdi
STORE_GUEST_STACK(rax,6)        # SS
```

Under IDT delivery, the upper 48 bits of the `ss` slot on Xen's stack are zero, so the guest stack receives `0x000000000000e02b`. Under FRED delivery, hardware stores FRED event metadata in bits 63..16 of `regs->ssx` (`sti`, `swint`, `nmi`, `vector`, `type`, `enclave`, `l`, `nested`, `insnlen`). For events that do not overwrite `regs->ssx` before `create_bounce_frame()` (every hardware exception `#UD`, `#GP`, `#PF`, `#DB`, etc., and external interrupts), `movq` copies the full 64-bit `ssx` onto the PV guest's stack frame.

Observed live on Bochs `wildcat_lake` (`rel422-sysenter-fred1` vs `rel422-sysenter-fred0` and `stg-sysenter-fred1` vs `stg-sysenter-fred0`) on a user-mode `#UD`:
- `fred=1` (FRED): `frame_ss=0x020300060000e02b` (non-zero FRED metadata: `insnlen=0`, `l=1`? `type=3` HW_EXC, `vec=6` `#UD`, `ss=0xe02b`)
- `fred=0` (IDT): `frame_ss=0x000000000000e02b`

Only the guest's own event metadata is exposed (no cross-domain leak), and `do_iret()` reads only the low 16 bits (`regs->ss = iret_saved.ss | 3`), so this is a non-security PV ABI leak/inconsistency (`movzwq UREGS_ss+8(%rsp), %rax` would match IDT). Note `domain.c:1929` (failsafe callback) already passes `uint16_t regs->ss`.

## 2. `fatal_trap()` calls `show_page_walk(read_cr2())` under FRED

In `xen/arch/x86/traps.c:1132-1133`, `fatal_trap()` checks `if ( trapnr == X86_EXC_PF ) show_page_walk(read_cr2());`. Under FRED, hardware writes the faulting address to `cpu_regs_fred_info(regs)->edata` rather than `%cr2`, so a fatal `#PF` in FRED mode walks a stale `%cr2` address during panic diagnostics. Non-security diagnostic bug.

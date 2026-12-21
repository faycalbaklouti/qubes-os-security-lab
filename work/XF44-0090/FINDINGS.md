# Findings — Chunk X44-0090 (`xen/arch/x86/traps.c:1-1478`)

## LEAD X44-0090-01 | xen/arch/x86/traps.c:1222 | `fixup_exception_return()` compares 64-bit shadow-stack CS against 16-bit `regs->cs`, triggering `BUG()` under FRED + CET-SS when `sl != 0` or `wfe != 0`

### Path from attacker / trigger to the line
- Hardware / hypervisor exception during ring-0 execution with FRED (`CR4.FRED=1`) and CET Supervisor Shadow Stacks (`CONFIG_XEN_SHSTK=y`, `CR4.CET=1`, `MSR_S_CET.SH_STK_EN=1`):
  1. `entry_FRED_R0` (`xen/arch/x86/x86_64/entry-fred.S:65-72`) -> `entry_from_xen()` (`xen/arch/x86/traps.c:2591`)
  2. One of:
     - `handle_eretu_event()` (`traps.c:2637` -> `traps.c:2584`) -> `fixup_exception_return(regs, recover, 0)`
     - `do_invalid_op()` (`traps.c:2649` -> `traps.c:1367` on `BUGFRAME_warn`/`BUGFRAME_run_fn`, or `traps.c:1375` -> `extable_fixup()`) -> `fixup_exception_return()`
     - `do_general_protection()` (`traps.c:2648` -> `traps.c:1473` -> `extable_fixup()`) -> `fixup_exception_return()`
     - `handle_PF()` (`traps.c:2647` -> `traps.c:1789` -> `extable_fixup()`) -> `fixup_exception_return()`
     - `do_int3()` (`traps.c:2651` -> `traps.c:1387` -> `extable_fixup()`) -> `fixup_exception_return()`
     - `do_trap()` (`traps.c:2663` -> `traps.c:1332` -> `extable_fixup()`) -> `fixup_exception_return()`
     - `do_device_not_available()` (`traps.c:2650` -> `traps.c:2038` -> `extable_fixup()`) -> `fixup_exception_return()`
  3. Inside `fixup_exception_return()` (`xen/arch/x86/traps.c:1187-1290`), the loop scans the shadow stack (`traps.c:1200-1276`) and compares `ptr[1] == regs->cs` (`traps.c:1222`).

### What goes wrong (code and architectural semantics)
In `xen/arch/x86/traps.c:1200-1228` and `1278-1284`:
```c
        for ( ; ptr < base; ++ptr )
        {
            ...
            if ( ptr[0] == regs->rip && ptr[1] == regs->cs )
            {
                ...
                wrss(fixup, ptr);
                ...
                goto shstk_done;
            }
        }

        /*
         * We failed to locate and fix up the shadow IRET frame.  This could
         * be due to shadow stack corruption, or bad logic above.  We cannot
         * continue executing the interrupted context.
         */
        BUG();
```

In `xen/arch/x86/include/asm/cpu-user-regs.h:49-65`, `regs->cs` is a 16-bit `uint16_t` member overlapping the 64-bit `regs->csx` / `regs->fred_cs` slot:
```c
    union {
        struct {
            uint16_t      cs;
            unsigned long :16;
            uint8_t       saved_upcall_mask; /* PV (v)rflags.IF == !saved_upcall_mask */
        };
        unsigned long     csx;
        struct {
            /*
             * Bits 0 to 31 control ERET{U,S} behaviour, and are state of the
             * interrupted context.
             */
            uint16_t      cs;
            unsigned int  sl:2;      /* Stack Level */
            bool          wfe:1;     /* Wait-for-ENDBRANCH state */
        } fred_cs;
    };
```

Under IDT delivery, the shadow-stack CS word pushed on a ring-0 exception is zero-extended 16-bit `CS` (`0x000000000000e008`), so comparing 64-bit `ptr[1]` to 16-bit `regs->cs` works. Under FRED delivery with `CR4.CET=1` and `MSR_S_CET.SH_STK_EN=1`, FRED event delivery pushes the full 64-bit augmented CS word (`regs->csx`, containing `cs` in bits 15:0, `sl` in bits 17:16, and `wfe` in bit 18) onto both the regular stack and the shadow stack (and `ERETS` performs a 64-bit comparison `checkSSCS != tempCS`).

Consequences:
- **Host panic (`BUG()` at `traps.c:1283`) whenever an extable fixup, `BUGFRAME_warn`/`BUGFRAME_run_fn`, or `handle_eretu_event()` executes while `regs->fred_cs.sl != 0` or `regs->fred_cs.wfe != 0` (`shown`):** `ptr[1]` holds `regs->csx` with bits 16–18 non-zero, whereas `regs->cs` zero-extends only bits 15:0, so `ptr[1] == regs->cs` is always false, the scan exhausts `[ssp, base)`, and `fixup_exception_return()` unconditionally crashes Xen with `BUG()`.
- **Specific SL != 0 triggers (`shown` / `inferred`):** In `init_fred()` (`xen/arch/x86/traps-setup.c:309-310`), Xen runs `#MC` at SL2 and `#DF` at SL3. Any extable-recovered fault or `WARN`/`dump_execution_state` inside SL2/SL3 (such as `show_code()` / `show_trace()` faulting on an unmapped RIP/RSP during `#MC` or `#DF` diagnostics, or `rdmsr_safe`/`wrmsr_safe` in MCE paths) pushes `sl=2` or `sl=3` into `csx` and `ptr[1]`, hitting `BUG()` instead of recovering.
- **Specific `wfe != 0` triggers (`inferred`):** With `CONFIG_XEN_IBT=y` (`MSR_S_CET.ENDBR_EN=1`), if an extable-protected instruction or emulation stub is reached via an indirect call/jump while IBT tracker is in `WAIT_FOR_ENDBRANCH` (for example, an unmapped/faulting indirect target or missing `endbr64` with an extable entry), FRED records `wfe=1` in bit 18 of both `regs->csx` and shadow-stack `ptr[1]`, causing `ptr[1] == regs->cs` to fail.
- **Guest attacker control (`inferred` / limited):** Normal guest-triggered extable faults (PV uaccess, `eretu` faults, HVM `x86_emulate` stubs) execute at `SL=0` with `wfe=0` (`get_stub()` emits `endbr64` at stub entry, `private.h:698`), where `regs->csx == regs->cs`. An untrusted guest cannot directly raise Xen's stack level to SL2/SL3 (only hardware `#MC` and host `#DF` use SL2/SL3) and cannot leave `wfe=1` on valid Xen indirect call targets (which begin with `endbr64` and clear `TRACKER` before any faulting instruction). Therefore direct guest triggering under Qubes defaults is **not established**; this is primarily a latent hypervisor correctness/reliability bug in FRED+CET-SS exception fixup (and also affects `HEAD` in upstream Xen 4.23-unstable).

### Preconditions under Qubes defaults and unknowns
- Build options in Qubes `r44` (`xen/.config`): `CONFIG_XEN_SHSTK=y`, `CONFIG_XEN_IBT=y`, `CONFIG_PV=y`, `CONFIG_HVM=y`.
- Hardware / runtime features:
  - `opt_fred` (`xen/arch/x86/traps-setup.c:25,394-395`, `docs/misc/xen-command-line.pandoc:1259-1268`): defaults to `true` on AMD FRED-capable CPUs (Zen 6) when `!pv_shim`, and `false` (tech preview, opt-in via `fred=1`) on Intel FRED-capable CPUs (Panther Lake / Diamond Rapids). Qubes does not override `fred=` in `qubes-anaconda/qubesos.conf:56` or `qubes-vmm-xen/xen.spec.in`; guests cannot change it.
  - `opt_xen_shstk` (`xen/arch/x86/setup.c:1433-1436`, `docs/misc/xen-command-line.pandoc:302-308`): defaults to `true` whenever `cpu_has_fred` / `opt_fred` is active and the CPU supports CET-SS (including under virtualization when `opt_fred` is true). Qubes does not override `cet=`; guests cannot change it.
  - `opt_xen_ibt` (`xen/arch/x86/setup.c:1446`): defaults to `true` on CPUs with `CET_IBT`. Qubes does not override `cet=`; guests cannot change it.
- Unknowns: Could not establish any unprivileged guest path in Xen that executes an extable/WARN/ERETU fixup with `SL >= 1` or `WFE == 1` on a clean Xen tree.

### Decisive observation for a lab test
On a FRED + CET-SS capable CPU (or Bochs FRED+CET-SS emulation with `fred=1 cet=shstk`), triggering an extable-protected memory fault or `WARN()` while running at FRED stack level `>= 1` (e.g., inside the SL2 `#MC` handler or an SL2 diagnostic `show_code()`/`show_trace()` call) will fail to match `ptr[1] == regs->cs` (because `ptr[1]` has bits 17:16 equal to the stack level while `regs->cs` has bits 63:16 zero) and crash with `Xen BUG at arch/x86/traps.c:1283` (or `BUG_ON(ptr[1] != regs->rip || ptr[2] != regs->cs)` at `traps.c:1211` on upstream 4.23-unstable). Using `opt_fred ? regs->csx : regs->cs` (or comparing `regs->csx` with reserved/sw bits masked appropriately for IDT vs FRED) prevents the `BUG()` and allows `ERETS` to resume at `fixup`.

### Duplicate search
- **Newest upstream Xen (`ssh aws`, `/srv/qubes-lab/repos/xen`, 4.23-unstable `HEAD`):** Still present and unfixed. Commit `08b7d5cfb2` ("x86/traps: use entry_ssp in fixup_exception_return()", 2026-11-10) and `204e45847d` ("x86/traps: reduce indentation in fixup_exception_return()") replaced the shadow-stack scan with direct `regs->entry_ssp` indexing, but kept the exact same 16-bit comparison at `xen/arch/x86/traps.c:1211`:
  `BUG_ON(ptr[1] != regs->rip || ptr[2] != regs->cs);`
  Under IDT mode, kernel frames push zero-extended 16-bit CS (while `saved_upcall_mask` in bits 39:32 of `csx` is only used for PV guest frames); under FRED mode, hardware pushes the full 64-bit `regs->csx` (`cs | (sl << 16) | (wfe << 18)` in bits 18:0, zero in bits 63:19) to both stacks.
- **`xsa-history.tsv`:** XSA-451 (`91f5f7a91549`) touched `fixup_exception_return()` for stub shadow-stack unwinding, unrelated to FRED augmented CS.
- **Tracker (`/srv/qubes-lab/tracker`):** `grep -rn "fixup_exception_return"` found only xen-devel mailing-list index entries for `08b7d5cfb2`/`204e45847d`, xenwave metadata, and `EXP-U56` (which is the separate reversed-copy bug `*cpu_regs_fred_info(regs) = *cpu_regs_fred_info(gregs)` at `traps.c:2578`). No existing advisory or lead covers this `ptr[1] == regs->cs` FRED+SHSTK defect.

### Comparison with `r43` (Xen 4.19.6)
`r43` has the same `if ( ptr[0] == regs->rip && ptr[1] == regs->cs )` at `xen/arch/x86/traps.c:870`, **but `r43` does not implement FRED** (`grep -rn 'X86_CR4_FRED\|opt_fred' r43/xen/arch/x86/` returns nothing), so `r43` is not affected.

### Variants checked
- `xenidx.py similar r44:xen/arch/x86/traps.c:fixup_exception_return -k 10`:
  - `extable_fixup` (`traps.c:1292-1313`): delegates to `fixup_exception_return()`.
  - `search_exception_table` (`extable.c:90-146`): does not read shadow stack or `regs->cs`.
  - `handle_exception` / `exception_with_ints_disabled` (`entry.S:953-995`): IDT-only `iret_to_guest` shadow-stack fixup (`wrssq %rax, 1*8(%rdi)`), does not compare CS and is unused under FRED.
  - `handle_ist_exception` (`entry.S:1138-1241`): IDT-only.
  - `do_iret` (`pv/iret.c:52-107`): guest IRET hypercall, does not touch Xen shadow stack.
- `xenidx.py query --tree r44 "shadow stack return address fixup comparing cs register under FRED" -k 10`:
  - `init_fred` (`traps-setup.c:292-319`): programs `MSR_FRED_SSP_SL0..SL3` cleanly.
  - `memguard_guard_stack` (`mm.c:6511-6536`): skips SSS tokens when `opt_fred` is true, matching FRED spec.
  - `read_gs_shadow` / `write_gs_shadow` / `__rdgs_shadow` / `__wrgs_shadow` (`fsgsbase.h`): check `X86_CR4_FRED` properly.
  - `cpu_regs_fred_info` (`traps.c:95-99`): clean offset helper.
- Direct grep for `wrss|rdssp` across `r44/xen/arch/x86/`:
  - Checked `enable_nmis()` (`xen/arch/x86/include/asm/processor.h:357-395`): constructs a synthetic `iretq` frame using `__HYPERVISOR_CS` and executes `iretq` (not `erets`); `iretq` itself is legal at CPL0 under FRED when returning to CPL0, though it uses IRET shadow-stack semantics rather than FRED `csx`, and is outside this chunk (`traps.c`).

### Feature / option defaults under Qubes OS
| Feature / Option | Qubes Default | Source | Guest-modifiable? |
|---|---|---|---|
| `CONFIG_XEN_SHSTK` | `y` | `r44/xen/.config` (`qubes-vmm-xen` `config`) | No |
| `CONFIG_XEN_IBT` | `y` | `r44/xen/.config` (`qubes-vmm-xen` `config`) | No |
| `fred` (`opt_fred`) | `true` on AMD FRED CPUs (Zen 6), `false` on Intel (opt-in `fred=1`) | `traps-setup.c:394-395`, `xen-command-line.pandoc:1262`; not overridden in `qubes-anaconda/qubesos.conf` or `qubes-vmm-xen/xen.spec.in` | No |
| `cet=shstk` (`opt_xen_shstk`) | `true` when `opt_fred` is active and CPU has CET-SS | `setup.c:1433-1436`; not overridden in Qubes config | No |

### Ratings
- **defect: high** — `fixup_exception_return()` unambiguously compares a 64-bit FRED shadow-stack augmented CS slot (containing `sl` and `wfe` in bits 16–18) against 16-bit `regs->cs`, guaranteeing a `BUG()` crash whenever a fixup runs with `sl != 0` or `wfe != 0` under FRED + CET-SS (both in `r44` Xen 4.22.0 and upstream 4.23-unstable `HEAD`).
- **trigger under Qubes defaults: low** — Although FRED + CET-SS is enabled by default on AMD Zen 6 hardware in Xen 4.22+, normal guest-induced extable/ERETU/stub fixups execute at `SL=0` with `WFE=0` (where `regs->csx == regs->cs`). Reaching `SL >= 1` requires a `#MC` (SL2) or host `#DF` (SL3), and no direct untrusted-guest path to trigger an extable/WARN fixup at `SL >= 1` or `WFE == 1` was established in this chunk.

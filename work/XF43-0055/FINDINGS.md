## LEAD X43-0055-01 | xen/arch/x86/include/asm/processor.h:289 | write_cr4() IRQ race with do_tlb_flush() desynchronizes info->cr4.FSGSBASE and panics Xen

### Path from attacker to the line

1. Outer path (IRQs enabled, PV64 guest kernel executing `MOV %reg, %cr4` to set `X86_CR4_FSGSBASE` from `0` to `1`):
   - PV64 guest kernel (ring 3 in hardware, `TF_kernel_mode` set) executes `mov %reg, %cr4`, raising `#GP(0)` -> `entry_GP` -> `xen/arch/x86/x86_64/entry.S:877-880` tests `UREGS_eflags & X86_EFLAGS_IF` (always set for PV guests, asserted at `pv/emul-priv-op.c:1355`) and executes `sti`, re-enabling hardware interrupts.
   - `xen/arch/x86/x86_64/entry.S:882`: `DISPATCH(X86_EXC_GP, do_general_protection)`.
   - `xen/arch/x86/traps.c:1314-1315`: `do_general_protection()` calls `pv_emulate_privileged_op(regs)`.
   - `xen/arch/x86/pv/emul-priv-op.c:1366`: `pv_emulate_privileged_op()` calls `x86_emulate(&ctxt.ctxt, &priv_op_ops)`.
   - `xen/arch/x86/x86_emulate/x86_emulate.c:3520-3527`: `case X86EMUL_OPC(0x0f, 0x22)` checks `mode_ring0()` (satisfied when `guest_kernel_mode(current, ctxt->regs)` sets `reg->dpl = 0` at `pv/emul-priv-op.c:575-579`) and calls `priv_op_ops.write_cr(4, val, ctxt)`.
   - `xen/arch/x86/pv/emul-priv-op.c:838-840`: `write_cr()` updates `curr->arch.pv.ctrlreg[4] = pv_fixup_guest_cr4(curr, val)` (`pv/domain.c:147-166`, allowing `X86_CR4_FSGSBASE` per `PV_CR4_GUEST_MASK` at `include/asm/pv/domain.h:68-69` when `p->feat.fsgsbase` is set) and calls `write_cr4(pv_make_cr4(curr))` with hardware IRQs still enabled.
   - `xen/arch/x86/include/asm/processor.h:265-296`: `write_cr4()` executes lines 289, 291, 295 without disabling IRQs.

2. Interrupting path (arriving after `mov %[val], %%cr4` at line 291 and before `info->cr4 = val` at line 295):
   - Primary (normal runtime, no dom0 MTRR change needed): another pCPU calls `flush_area_mask()` (`xen/arch/x86/smp.c:260-285`) with `FLUSH_TLB` or `FLUSH_TLB_GLOBAL` and `order != 0` (e.g., `flush_tlb_mask`/`flush_tlb_all`/`flush_area(NULL, FLUSH_TLB_GLOBAL)` from `mm.c:3789,3797,4547,5863,5911,6162` or `vmap`/mapcache/TLB-clock shootdowns), sending `INVALIDATE_TLB_VECTOR` IPI -> `invalidate_interrupt()` (`xen/arch/x86/smp.c:248-258`) -> `flush_area_local()` (`xen/arch/x86/flushtlb.c:193-232`) -> `do_tlb_flush()` (`xen/arch/x86/flushtlb.c:87-104`). When `!use_invpcid` and `read_cr4() & X86_CR4_PGE`, `do_tlb_flush()` executes `write_cr4(cr4 & ~X86_CR4_PGE)` (`flushtlb.c:102`) and `write_cr4(cr4)` (`flushtlb.c:103`).
   - Secondary (even when `use_invpcid == true`): dom0 MTRR reconfiguration IPI -> `prepare_set()` (`xen/arch/x86/cpu/mtrr/generic.c:464-466`) reads `cr4 = read_cr4()`, checks `if (cr4 & X86_CR4_PGE)` before `use_invpcid`, calls `write_cr4(cr4 & ~X86_CR4_PGE)`, and `post_set()` (`mtrr/generic.c:493-494`) calls `write_cr4(read_cr4() | X86_CR4_PGE)`.

3. Crash path (after `write_cr4()` returns with `info->cr4.FSGSBASE == 1` and hardware `CR4.FSGSBASE == 0`):
   - Any subsequent FS/GS base read/write on that pCPU before the next `write_cr4()`:
     - Next context switch out of the PV64 vCPU: `paravirt_ctxt_switch_from()` -> `save_segments()` (`xen/arch/x86/domain.c:1916-1919`, runs before `write_ptbase()` at `domain.c:2083`) checks `if ( read_cr4() & X86_CR4_FSGSBASE )` and executes `__rdfsbase()` (`include/asm/msr.h:151`);
     - Or guest-triggered `RDMSR`/`WRMSR` of `MSR_FS_BASE`/`MSR_GS_BASE`/`MSR_SHADOW_GS_BASE` (`pv/emul-priv-op.c:905,911,1071,1073,1076`), `HYPERVISOR_set_segment_base` (`pv/misc-hypercalls.c:179,187,196`), or `toggle_guest_mode()` (`pv/domain.c:525`) -> `read_fs_base()`/`write_fs_base()`/`read_gs_base()`/`write_gs_base()`/`write_gs_shadow()` (`include/asm/msr.h:190-255`) -> `__rdfsbase()`/`__rdgsbase()`/`__wrfsbase()`/`__wrgsbase()`.
   - Hardware raises `#UD` in Xen ring 0 because hardware `CR4.FSGSBASE == 0` -> `do_invalid_op()` (`xen/arch/x86/traps.c:1227-1232`) finds no extable entry -> `panic("FATAL TRAP: vector = %d (invalid opcode)\n", X86_EXC_UD)`.

### What the attacker controls and what goes wrong

Quoted code (`xen/arch/x86/include/asm/processor.h:265-296`):
```c
static inline void write_cr4(unsigned long val)
{
    struct cpu_info *info = get_cpu_info();
...
    /*
     * If FSGSBASE is currently or about to become clear, reflect this in
     * info->cr4 before updating %cr4, so an interrupt which hits in the
     * middle won't observe FSGSBASE set in info->cr4 but clear in %cr4.
     */
    info->cr4 = val & (info->cr4 | ~X86_CR4_FSGSBASE);

    asm volatile ( "mov %[val], %%cr4"
                   : "+m" (info->cr4) /* Force ordering without a barrier. */
                   : [val] "r" (val) );

    info->cr4 = val;
}
```
And `xen/arch/x86/flushtlb.c:98-104`:
```c
    if ( use_invpcid )
        invpcid_flush_all();
    else if ( (cr4 = read_cr4()) & X86_CR4_PGE )
    {
        write_cr4(cr4 & ~X86_CR4_PGE);
        write_cr4(cr4);
    }
```

The attacker controls the PV64 guest's `X86_CR4_FSGSBASE` bit via `MOV CR4` (`pv/emul-priv-op.c:838-840`), repeatedly toggling `CR4.FSGSBASE` from `0` to `1` and back. On a `0 -> 1` transition when `X86_CR4_PGE` is set:
1. Line 289 computes `val & (info->cr4 | ~X86_CR4_FSGSBASE)` and writes `info->cr4` with `FSGSBASE = 0, PGE = 1` (forced to memory by `"+m" (info->cr4)` at line 292).
2. Line 291 executes `mov %[val], %%cr4` (a serializing instruction), setting hardware `%cr4` to `FSGSBASE = 1, PGE = 1`. Any maskable interrupt arriving during `mov %[val], %%cr4` is delivered immediately after `mov %[val], %%cr4` finishes, before line 295 executes.
3. `invalidate_interrupt()` -> `do_tlb_flush()` reads `cr4 = read_cr4()` (`info->cr4`), which still has `FSGSBASE = 0, PGE = 1`. It calls `write_cr4(cr4 & ~X86_CR4_PGE)` and then `write_cr4(cr4)`, leaving hardware `%cr4` with `FSGSBASE = 0, PGE = 1`.
4. When the interrupt returns to line 295, the outer `write_cr4()` executes `info->cr4 = val`, overwriting `info->cr4` with `FSGSBASE = 1, PGE = 1` while hardware `%cr4` now has `FSGSBASE = 0`.

Consequences:
- `shown`: Permanent desynchronization on the affected pCPU between cached `get_cpu_info()->cr4` (`X86_CR4_FSGSBASE == 1`) and hardware `%cr4` (`X86_CR4_FSGSBASE == 0`) until another `write_cr4()` runs.
- `shown`: Execution of `rdfsbase`/`rdgsbase`/`wrfsbase`/`wrgsbase` in ring 0 without an extable fixup (`include/asm/msr.h:146-188`, `domain.c:1916-1919`) whenever `read_cr4() & X86_CR4_FSGSBASE` is checked before the next `write_cr4()`, raising `#UD` in Xen ring 0 and invoking `panic("FATAL TRAP: vector = %d (invalid opcode)\n", X86_EXC_UD)` (`traps.c:1232`), crashing the entire host.

### Preconditions under Qubes defaults

- Domain type: 64-bit PV guest with guest-kernel execution (`guest_kernel_mode(current, ctxt->regs)` at `pv/emul-priv-op.c:578`). Under Qubes OS defaults, every HVM qube (`sys-net`, `sys-usb`, etc.) runs a 64-bit PV Linux stub domain (`libxl_dm.c:2314,2326`, `qubes-core-admin/templates/libvirt/xen.xml:196-197`, `qubes-vmm-xen-stubdom-linux/linux/config/05-base:27`). Note that from a compromised QEMU userspace process inside the stubdom, reaching `MOV CR4` additionally requires kernel execution inside the stubdom (or a compromised PV64 guest kernel).
- Host CPU and Xen config for the primary `do_tlb_flush()` path:
  - Host CPU supports `FSGSBASE` (exposed to PV64 guests by default via `cpufeatureset.h:185`, flag `'A'`).
  - `use_invpcid == false` (`setup.c:1917`): true by default on bare-metal CPUs with `FSGSBASE` and without `INVPCID` — specifically AMD Zen 1 / Zen+ / Zen 2 CPUs (e.g., Ryzen 1000-4000, EPYC 7001/7002), or any host booted with `invpcid=0`.
  - `X86_CR4_PGE` set in `pv_make_cr4()` (`pv/domain.c:208-209`): requires `!d->arch.pv.pcid && !d->arch.pv.xpti && opt_global_pages`. On bare-metal AMD Zen 1 / Zen+ / Zen 2 hosts, all three hold by default (`d->arch.pv.pcid == false` without `INVPCID`, `opt_xpti_domu == 0` on AMD at `spec_ctrl.c:389-395`, and `opt_global_pages == 1` on bare metal at `pv/domain.c:174`). On Intel Ivy Bridge (also `FSGSBASE && !INVPCID`), `opt_xpti_domu` defaults to `1` (Meltdown-affected), so `PGE` is off unless `xpti=false`. On Intel Haswell+ and AMD Zen 3+, `use_invpcid == true` by default unless `invpcid=0` is set on the Xen command line (or the rarer dom0 MTRR update IPI path in `mtrr/generic.c:465-466,494` runs on an `RDCL_NO`/AMD host where `xpti=0` and `opt_pcid == PCID_XPTI` leaves `d->arch.pv.pcid == false` and `PGE == 1`).
- Interrupt source: Qubes Linux stubdoms have `max_vcpus = 1` (`libxl_dm.c:2329`), so a single stubdom cannot self-issue an `INVALIDATE_TLB_VECTOR` IPI to its own pCPU; the interrupting `flush_area_mask(..., FLUSH_TLB|FLUSH_TLB_GLOBAL)` IPI (`order != 0`) must come from another pCPU (dom0 or other qube activity triggering full TLB flushes, or a multi-vCPU PV64 domain / cooperating domains).
- XSM: XSM is off by default (dummy policy); no XSM check gates emulated `MOV CR4` in a PV64 guest.
- Could not establish from source review alone: how frequently dom0/other-qube full TLB flush IPIs (`order != 0`) land inside the `mov %cr4` window in practice on a live bare-metal AMD Zen 1/2 Qubes host when only a 1-vCPU stubdom is controlled.

### Decisive observation for a lab test

On a bare-metal host (or KVM VM) running Xen `r43` with `FSGSBASE` present, `use_invpcid == false` (either an AMD Zen 1/2 CPU without `INVPCID` or booting with `invpcid=0`), and `X86_CR4_PGE` enabled for PV64 (`xpti=false` on Intel, default on AMD): run a PV64 guest kernel loop that alternates clearing and setting `CR4.FSGSBASE` followed by an FS/GS base access (`set_segment_base` hypercall or `RDMSR MSR_FS_BASE`) while a second pCPU issues repeated full TLB flush IPIs (`do_tlb_flush()`). The decisive observation is a Xen serial console panic matching `FATAL TRAP: vector = 6 (invalid opcode)` (`traps.c:1232`) with RIP pointing to `rdfsbase`/`rdgsbase`/`wrfsbase`/`wrgsbase` inside `save_segments()`, `load_segments()`, or `read_fs_base()`/`write_fs_base()`, while the dumped `CR4` value (from `read_cr4()`, i.e. `info->cr4`) shows `X86_CR4_FSGSBASE` (bit 16) set even though the faulting instruction raised `#UD` because hardware `CR4.FSGSBASE` was 0.

### Duplicate search

- Newest upstream Xen (`ssh aws` `/srv/qubes-lab/repos/xen`, `dev-qubes` / Xen 4.23-unstable): `git log -L 248,279:xen/arch/x86/include/asm/processor.h` shows only `dffb6c488a` (`x86: PCID is unused when !PV`) since XSA-293 (`eccc170053`, 2019-03-05). `write_cr4()` (`processor.h:248-279`), `pv/emul-priv-op.c:write_cr` (`case 4:`, lines 844-848), and `flushtlb.c:do_tlb_flush()` (lines 80-105) are unchanged and still unfixed in HEAD.
- `xsa-history.tsv`: lists `XSA-173`, `XSA-260`, `XSA-293`, `XSA-305`, `XSA-433`, `XSA-494`, `XSA-534` for `processor.h`. `XSA-293` (`eccc170053`) introduced lines 289-295 and no later XSA fixed this interrupt-reentrancy race.
- Tracker (`/srv/qubes-lab/tracker`, `docs/submissions.md`, and `JUDGE-QUEUE/` on `aws`): `grep -rniE "write_cr4|fsgsbase|XSA-293"` returned zero matches. Not a duplicate.

### Comparison with r44

`trees/r44/xen/arch/x86/include/asm/processor.h:248-279` contains the exact same `write_cr4()` implementation (zero diff against `r43:265-296`). `trees/r44/xen/arch/x86/pv/emul-priv-op.c:843-848` still calls `write_cr4(pv_make_cr4(curr))` with IRQs enabled, and `trees/r44/xen/arch/x86/flushtlb.c:80-105` still has the identical `do_tlb_flush()` path. Both `r43` and `r44` are equally affected.

### Variants checked

- `xenidx.py similar r43:xen/arch/x86/include/asm/processor.h:write_cr4 -k 15`:
  - `hvm/hvm.c:hvm_set_cr4` (rank 2), `hvm/emulate.c:hvmemul_write_cr` (rank 11), `hvm/hvm.c:hvm_set_cr0` (rank 14), `hvm/svm/svm.c:svm_update_guest_cr` (rank 15): update guest VMCS/VMCB CR fields, not host `%cr4` / `info->cr4`.
  - `processor.h:set_in_cr4` (rank 3): calls `write_cr4()` only during boot/CPU bringup (`__start_xen`, `mcheck_init`, `start_vmx`, `xstate_init`), not concurrently with runtime interrupts.
  - `pv/domain.c:pv_make_cr4` (rank 4), `pv_fixup_guest_cr4` (rank 7): pure value computation helpers.
  - `pv/emul-priv-op.c:write_cr` (rank 8): the exact IRQ-enabled call site feeding `LEAD X43-0055-01` (line 840).
  - `flushtlb.c:switch_cr3_cr4` (rank 10) and `mm.c:write_ptbase` (rank 13): `switch_cr3_cr4()` holds `local_irq_save(flags)` (`flushtlb.c:125`) across all `write_cr4()`, `write_cr3()`, and `this_cpu(pgtable_vcpu)` updates, so it is protected from maskable interrupt re-entrancy.
  - `processor.h:write_cr0` (rank 9) and `write_cr3` (rank 12): no cached shadow copy in `cpu_info` (`pgtable_vcpu` is updated with IRQs disabled per XSA-494).
- `xenidx.py query --tree r43 "update per-cpu cached control register or MSR shadow variable around hardware register write without disabling interrupts" -k 15` plus manual checks of per-CPU register caches (`set_xcr0`, `set_msr_xss`, `wrpkrs_and_cache`):
  - `cpu/intel.c:update_mcu_opt_ctrl` (rank 9): boot/microcode update only, no per-CPU shadow desync.
  - `cpu/mtrr/generic.c:mtrr_wrmsr` (rank 4): runs under `set_atomicity_lock` inside dom0 MTRR update IPIs; however `prepare_set()`/`post_set()` in the same file (`mtrr/generic.c:464-466,494`) form the secondary interrupting caller of `write_cr4()` for `LEAD X43-0055-01`.
  - `pv/emul-priv-op.c:write_msr` (rank 8) and `msr.c:guest_wrmsr` (rank 10): `write_msr` calls `write_fs_base`/`write_gs_base`/`write_gs_shadow` (`pv/emul-priv-op.c:1071-1076`), which are crash consumers of `LEAD X43-0055-01` rather than separate shadow-cache races.
  - `xstate.c:set_xcr0` (lines 59-72), `xstate.c:set_msr_xss` (lines 82-91), `include/asm/prot-key.h:wrpkrs_and_cache` (lines 79-83): cache `this_cpu(xcr0)`, `this_cpu(xss)`, and `this_cpu(pkrs)` without disabling IRQs, but no interrupt or IPI handler in `r43` modifies `XCR0`, `MSR_IA32_XSS`, or `MSR_PKRS`, so none suffer the `write_cr4()` re-entrancy bug.
  - Remaining top query hits (`hvmemul_write_msr`, `vmx_msr_write_intercept`, `hvm_msr_write_intercept`, `svm_msr_write_intercept`, `svm_intercept_msr`, `vpci/msix.c:control_write`, `vvmx.c:set_shadow_control`, `vpmu*`, `x86_mc_msrinject`, `vmx_set_reg`): operate on virtualized HVM/device/vPMU state rather than host per-CPU CR shadows updated in IRQ handlers.

### Feature / mode / parameter defaults under Qubes OS

| Feature / parameter | Qubes default | Source | Guest-changeable? |
|---|---|---|---|
| HVM Linux stubdom (`type="stubdom-linux"`, 64-bit PV, 1 vCPU) | Enabled for HVM qubes (`sys-net`, `sys-usb`, etc.) | `qubes-core-admin/templates/libvirt/xen.xml:196-197`; `libxl_dm.c:2314,2326,2329`; `qubes-vmm-xen-stubdom-linux/linux/config/05-base:27` | No (toolstack-controlled) |
| PV64 guest `FSGSBASE` CPUID feature | Exposed whenever host CPU supports `FSGSBASE` | `xen/include/public/arch-x86/cpufeatureset.h:185` (flag `'A'`); `xen/arch/x86/pv/domain.c:154` | Guest can toggle `CR4.FSGSBASE` bit via `MOV CR4` once exposed |
| Xen `invpcid` option (`use_invpcid`) | Default `opt_invpcid=true` (not overridden by Qubes cmdline); `use_invpcid` is `false` on CPUs lacking `INVPCID` (AMD Zen 1/Zen+/Zen 2, Intel Ivy Bridge) and `true` on Haswell+ / Zen 3+ | `qubes-anaconda/qubesos.conf:56` (`GRUB_CMDLINE_XEN_DEFAULT` sets no `invpcid=`); `xen/arch/x86/setup.c:1917-1918` | No |
| Xen `xpti` option (`opt_xpti_domu`) | Default auto (`-1`): `0` (off) on AMD/Hygon and `RDCL_NO` Intel CPUs, `1` (on) on Meltdown-affected Intel CPUs | `qubes-anaconda/qubesos.conf:56` (no `xpti=`); `xen/arch/x86/spec_ctrl.c:384-404` | No |
| Xen `pcid` option (`opt_pcid`) | Default `PCID_XPTI` (so `d->arch.pv.pcid = d->arch.pv.xpti`; `false` whenever `!use_invpcid` or `!xpti`) | `xen/arch/x86/pv/domain.c:57,416-428` | No |
| Xen `global-pages` option (`opt_global_pages`) | Default `1` (on) on bare-metal hosts (`!cpu_has_hypervisor`), giving `X86_CR4_PGE` when `!pcid && !xpti` | `xen/arch/x86/pv/domain.c:168-180,206-209` | No |
| XSM (`CONFIG_XSM`) | Disabled (`dummy` policy) | `r43/xen/.config` | No |

### Ratings

- `defect: high` — `write_cr4()` explicitly claims interrupt safety in its comment (`processor.h:283-287`) while performing a non-atomic two-step `info->cr4` update with IRQs enabled (`pv/emul-priv-op.c:840`), and `do_tlb_flush()` (`flushtlb.c:100-104`) / `mtrr/generic.c` (`465-466,494`) re-enter `write_cr4()` from interrupt context using the stale `info->cr4`, producing a guaranteed `info->cr4.FSGSBASE=1` vs hardware `CR4.FSGSBASE=0` desynchronization and ring-0 `#UD` host panic (`traps.c:1232`).
- `trigger under Qubes defaults: medium` — Reaches `do_tlb_flush()` with zero non-default Xen flags on bare-metal AMD Zen 1 / Zen+ / Zen 2 Qubes OS hosts (`FSGSBASE && !INVPCID && !xpti && PGE`) via a PV64 stub domain kernel (or any PV64 guest), and the serializing `mov %cr4` instruction creates a wide (~hundreds of cycles) interrupt landing window right before line 295; rated `medium` rather than `high` because newer Intel Haswell+ / AMD Zen 3+ hosts have `use_invpcid=true` by default (leaving only the rare dom0 MTRR IPI or non-default `invpcid=0`), a compromised QEMU stubdom needs stubdom kernel execution (`guest_kernel_mode`) and relies on external pCPU TLB flush IPIs (`max_vcpus=1`), and the impact is host DoS rather than privilege escalation or information disclosure.

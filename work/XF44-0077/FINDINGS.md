# Findings: X44-0077 (`xen/arch/x86/x86_emulate/x86_emulate.c:1-1235`)

## LEAD X44-0077-01 | xen/arch/x86/x86_emulate/x86_emulate.c:493 | Unchecked NULL ops->put_fpu dereference in put_fpu() on failed get_fpu(X86EMUL_FPU_fpu)

### Path from attacker to the line

**Primary path (untrusted PV64 stub domain -> Ring-0 NULL function pointer call / host crash):**
1. Entry point: A PV64 domain (in Qubes OS defaults, every HVM qube's PV64 Linux stub domain `<vm>-dm`, running `CONFIG_XEN_PV=y` with `VMASST_TYPE_writable_pagetables` already enabled at boot by Linux `xen_pvmmu_arch_setup()` in `arch/x86/xen/setup.c:1032`, or enabled by any PV64 guest kernel via `HYPERVISOR_vm_assist(VMASST_CMD_enable, VMASST_TYPE_writable_pagetables)` -> `do_vm_assist()` at `xen/common/domain.c:2378-2390`) executes an x87 FPU memory-store instruction (`0xd9 /2,/3,/6,/7`, `0xdb /1,/2,/3,/7`, `0xdd /1,/2,/3,/6,/7`, or `0xdf /1,/2,/3,/6,/7`, e.g., `fstp m64fp` = `0xdd /3`) in PV guest kernel mode targeting a read-only mapping of one of its own L1 page-table pages (`PGT_l1_page_table`).
2. `handle_PF()` -> `fixup_page_fault()` (`xen/arch/x86/traps.c:1756`, `1683-1724`): `guest_kernel_mode(v, regs)` is true, `PFEC_write_access | PFEC_page_present` is set, `VM_ASSIST(d, writable_pagetables)` is true, so line `1722` calls `pv_ro_page_fault(addr, regs)`.
3. `pv_ro_page_fault()` (`xen/arch/x86/pv/ro-page-fault.c:415-445`): reads the present, read-only L1 PTE (`433-436`), sees `!mmio_ro`, and calls `ptwr_do_page_fault(&ctxt, addr, pte)` at line `445`.
4. `ptwr_do_page_fault()` (`xen/arch/x86/pv/ro-page-fault.c:268-296`): obtains the guest-owned `PGT_l1_page_table` page, acquires `page_lock(page)` (`282`), and calls `x86_emulate(ctxt, &ptwr_emulate_ops)` at line `287`. `ptwr_emulate_ops` (`ro-page-fault.c:259-265`) sets `.validate = pv_emul_is_mem_write` and leaves `.get_fpu = NULL` and `.put_fpu = NULL`. (The hardware-domain paths `mmcfg_intercept_ops` and `mmio_ro_emulate_ops` at `ro-page-fault.c:374-386,408,412` have the same `.validate` and NULL `.get_fpu`/`.put_fpu`.)
5. `x86_emulate()` (`xen/arch/x86/x86_emulate/x86_emulate.c:1256`):
   - Initializes `fpu_type = X86EMUL_FPU_none` (`1274`), `insn_bytes = 0` (`1266`).
   - Calls `x86emul_decode(&state, ctxt, ops)` (`1288`), which zeroes `state` (`decode.c:1015`, so `state.fpu_ctrl == false`) and decodes `0xdd /3` (`onebyte_table[0xdd] = ImplicitOps|ModRM|Mov` at `decode.c:169`) with `ea.type = OP_MEM`, `ea.mem.seg = x86_seg_ds`.
   - Calls `ops->validate(&state, ctxt)` (`1300`) -> `pv_emul_is_mem_write()` (`ro-page-fault.c:18-23`) -> `x86_insn_is_mem_write()` (`xen/arch/x86/x86_emulate/util.c:117-241`), which returns `true` for the 18 x87 memory-store encodings (`util.c:201-241`), so `validate` returns `X86EMUL_OKAY`.
   - Dispatches `case 0xd8 ... 0xdf:` (`x86_emulate.c:2072`, compiled because `CONFIG_HVM=y` leaves `X86EMUL_NO_FPU` undefined in `private.h:27-31`) and calls `x86emul_fpu(state, &_regs, &dst, &src, ctxt, ops, &insn_bytes, &fpu_type, mmvalp)` (`2074`).
6. `x86emul_fpu()` (`xen/arch/x86/x86_emulate/fpu.c:132,254,338,425`): checks `host_and_vcpu_must_have(fpu)` (true on x86_64) and invokes `get_fpu(X86EMUL_FPU_fpu)` *before* any `fail_if(!ops->blk)` or `s->fpu_ctrl = true`.
7. `get_fpu(X86EMUL_FPU_fpu)` (`xen/arch/x86/x86_emulate/private.h:766-770`) assigns `fpu_type = X86EMUL_FPU_fpu` *before* calling `x86emul_get_fpu()`.
8. `x86emul_get_fpu()` (`xen/arch/x86/x86_emulate/x86_emulate.c:345-353`): fails immediately at `fail_if(!ops->get_fpu)` (`353`), returning `X86EMUL_UNHANDLEABLE`.
9. `x86emul_fpu()` returns `X86EMUL_UNHANDLEABLE` (`private.h:769`) to `x86_emulate()`, which jumps via `dispatch_from_helper` (`x86_emulate.c:2076,8104-8125`) to `done:` (`8371-8372`), calling `put_fpu(fpu_type, insn_bytes > 0 && dst.type == OP_MEM, state, ctxt, ops)` with `type = X86EMUL_FPU_fpu`, `failed_late = false`, `state->fpu_ctrl = false`, and `ops->put_fpu = NULL`.
10. `put_fpu()` (`xen/arch/x86/x86_emulate/x86_emulate.c:428-497`) takes `else if ( unlikely(type == X86EMUL_FPU_fpu) && !state->fpu_ctrl )` (`437`), populates `aux` (reading `read_sreg(ds)` via `is_pv_vcpu(current)` at lines `468-476`), and unconditionally calls `ops->put_fpu(ctxt, X86EMUL_FPU_none, &aux)` at line `493` with `ops->put_fpu == NULL`.

**Secondary path (HVM/PVH guest -> guest FPU FIP/FDP/FOP clobber on `#NM` or pre-stub fault):**
1. Any HVM/PVH guest triggers emulation of an x87 FPU instruction (`_hvm_emulate_one()` at `xen/arch/x86/hvm/emulate.c:2759` -> `x86_emulate()` -> `x86emul_fpu()` or `x86emul_0fae()` `fxsave`/`fxrstor`) while `CR0.TS=1` or `CR0.EM=1` (causing `x86emul_get_fpu()` to inject `#NM` at `x86_emulate.c:415,420`), or while an x87 memory-source operand faults in `ops->read()` (`fpu.c:122,206,289,328`) before the FPU stub executes (`insn_bytes == 0`).
2. `fpu_type` is already `X86EMUL_FPU_fpu`, `failed_late` is `false`, and `state->fpu_ctrl` is `false` (including for control instructions such as `fnstcw`, `fnstsw`, `fnstenv`, `fnsave`, `fldcw`, `fxsave`, `fxrstor`, which set `s->fpu_ctrl = true` only after `get_fpu()` returns).
3. `done:` (`8372`) calls `put_fpu()`, which enters line `437` and calls `hvmemul_put_fpu(ctxt, X86EMUL_FPU_none, &aux)` at line `493`, overwriting the guest's `FIP`/`FDP`/`FOP` with the faulting instruction's state even though the instruction raised `#NM`/`#PF` and never executed.

### Attacker control, missing check, and consequences

The attacker controls the guest instruction bytes fetched at `%rip` (selecting any of the 18 x87 memory-store instructions accepted by `x86_insn_is_mem_write()`) and the faulting L1 page-table write address (for PV64) or guest `CR0.TS`/`CR0.EM` and memory operand (for HVM/PVH).

The defect is a pair of mismatched invariants between `get_fpu()` and `put_fpu()`:

`xen/arch/x86/x86_emulate/private.h:766-770`:
```c
#define get_fpu(type)                                           \
do {                                                            \
    rc = x86emul_get_fpu(fpu_type = (type), ctxt, ops);         \
    if ( rc ) goto done;                                        \
} while (0)
```

`xen/arch/x86/x86_emulate/x86_emulate.c:353,390`:
```c
    fail_if(!ops->get_fpu);
...
        fail_if(type == X86EMUL_FPU_fpu && !ops->put_fpu);
```

`xen/arch/x86/x86_emulate/x86_emulate.c:428-497`:
```c
static void put_fpu(
    enum x86_emulate_fpu_type type,
    bool failed_late,
    const struct x86_emulate_state *state,
    struct x86_emulate_ctxt *ctxt,
    const struct x86_emulate_ops *ops)
{
    if ( unlikely(failed_late) && type == X86EMUL_FPU_fpu )
        ops->put_fpu(ctxt, X86EMUL_FPU_fpu, NULL);
    else if ( unlikely(type == X86EMUL_FPU_fpu) && !state->fpu_ctrl )
    {
        struct x86_emul_fpu_aux aux = {
            .ip = ctxt->regs->r(ip),
            .cs = ctxt->regs->cs,
            .op = ((ctxt->opcode & 7) << 8) | state->modrm,
        };
        ...
        ops->put_fpu(ctxt, X86EMUL_FPU_none, &aux);
    }
    else if ( type != X86EMUL_FPU_none && ops->put_fpu )
        ops->put_fpu(ctxt, X86EMUL_FPU_none, NULL);
}
```

`xen/arch/x86/x86_emulate/x86_emulate.c:8371-8374`:
```c
 done:
    put_fpu(fpu_type, insn_bytes > 0 && dst.type == OP_MEM, state, ctxt, ops);
    put_stub(stub);
    return rc;
```

Because `get_fpu()` writes `fpu_type = X86EMUL_FPU_fpu` unconditionally before `x86emul_get_fpu()` runs, a failure at `fail_if(!ops->get_fpu)` (line `353`) or `fail_if(type == X86EMUL_FPU_fpu && !ops->put_fpu)` (line `390`) still reaches `put_fpu()` with `type == X86EMUL_FPU_fpu`. Unlike the third branch (`else if ( type != X86EMUL_FPU_none && ops->put_fpu )`, line `495`), neither line `436` nor line `493` checks `ops->put_fpu != NULL`.

Consequences:
1. **Ring-0 NULL function pointer call / immediate Xen host panic (`shown`):** On PV64 `ptwr_do_page_fault` (and dom0 `mmio_ro_do_page_fault`), `ops->put_fpu` is `NULL`; line `493` performs an indirect call to address `0x0` in Xen Ring 0 (while holding `page_lock(page)` in `ptwr_do_page_fault`), causing an unrecoverable fatal page fault in Xen and crashing the entire host.
2. **Spurious guest `FIP`/`FDP`/`FOP` overwrite on fault (`shown`):** On HVM/PVH (`hvm_emulate_ops`), when `x86emul_get_fpu(X86EMUL_FPU_fpu)` fails with `#NM` (`CR0.TS=1` or `CR0.EM=1`) or `x86emul_fpu()` fails prior to executing the FPU stub (`insn_bytes == 0`, e.g., `#PF` on `ops->read`), `put_fpu()` still enters lines `437-493` and invokes `hvmemul_put_fpu(ctxt, X86EMUL_FPU_none, &aux)`, clobbering the guest's x87 exception pointers (`FIP`, `FDP`, `FOP`) with those of a faulting instruction that never executed.

### Preconditions under Qubes defaults and unknowns

- **Domain type:** A PV64 domain. Under Qubes OS defaults, AppVMs are PVH (which do not hit `ptwr_do_page_fault`), but every HVM qube (`sys-net`, `sys-usb`, and user HVM qubes) runs a PV64 Linux stub domain (`*-dm`).
- **Config:** Qubes `r44` `xen/.config` has `CONFIG_PV=y`, `CONFIG_HVM=y` (so `X86EMUL_NO_FPU` is NOT defined and `x86emul_fpu` is compiled in), `CONFIG_XSM` off, `CONFIG_SHADOW_PAGING` off, `CONFIG_DEBUG` off.
- **Guest privilege inside the stub domain:** `fixup_page_fault()` (`xen/arch/x86/traps.c:1707`) requires `guest_kernel_mode(v, regs)` (PV64 guest kernel context, not stubdom Ring-3 userspace). In Qubes's default `linux-stubdom`, QEMU runs as UID 0 in userspace with `-sandbox on,obsolete=deny,elevateprivileges=deny,spawn=deny,resourcecontrol=deny` (`qubes-vmm-xen-stubdom-linux/rootfs/init:179`) and `CONFIG_SECCOMP=y`, `CONFIG_STRICT_DEVMEM=y` (`linux/config/20-qemu`, `40-mem`). Therefore, an attacker who compromises only QEMU userspace in `linux-stubdom` must also escalate to the stubdom Linux kernel (whereas a compromised PV64 stubdom kernel, or a Mini-OS `stubdom-legacy` stubdom which executes entirely in PV64 guest kernel mode, hits it directly).
- **What could not be established by source review alone:** Whether an attacker with compromised QEMU inside `linux-stubdom` has any direct non-bug path into `guest_kernel_mode` (appears no due to seccomp and `CONFIG_STRICT_DEVMEM=y`, so kernel escalation inside the stubdom is needed unless `linux-stubdom=False` / Mini-OS or another PV64 guest kernel is used), and whether Xen's CET-IBT indirect-branch thunk (`CONFIG_XEN_IBT=y`, `CONFIG_INDIRECT_THUNK=y`) traps as `#PF` at `RIP=0x0` or `#CP` before `#PF` (either causes a fatal Ring-0 Xen panic).

### Decisive observation for a lab test

In a throwaway PV64 guest (or PV64 Linux stub domain kernel) on Xen 4.19.6 / 4.22.0 with `VMASST_TYPE_writable_pagetables` enabled (already enabled at boot by Linux PV64), execute a single x87 memory-store instruction (such as `fstp qword ptr [rax]`, bytes `dd 18`) from PV64 guest kernel context with `rax` pointing to a read-only virtual address backed by a guest L1 page table (`PGT_l1_page_table`) and `CR0.TS=0`. Look on the Xen hypervisor serial console for an immediate fatal Ring-0 page fault (`FATAL PAGE FAULT` with `RIP` at `0000000000000000` / `cr2=0000000000000000` and call trace through `put_fpu` / `x86_emulate` <- `ptwr_do_page_fault` <- `pv_ro_page_fault` <- `handle_PF`), followed by a host panic/reboot. After fixing `get_fpu()`/`put_fpu()` (not setting `fpu_type` until `x86emul_get_fpu()` succeeds and/or guarding `ops->put_fpu` in `put_fpu()`), the same instruction should cleanly return `X86EMUL_UNHANDLEABLE` from `ptwr_do_page_fault` and inject the guest `#PF` back into the PV64 guest without crashing Xen.

### Duplicate search

- **Newest upstream Xen (`ssh aws`, `/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`, Xen 4.23-unstable):**
  - `git log --oneline -n 15 -L 428,497:xen/arch/x86/x86_emulate/x86_emulate.c` shows the most recent touch to `put_fpu()` was commit `645b8d48c7` ("x86emul: correct put_fpu()'s segment selector handling", 2025-01-08) on top of `0711b59b85` (2017-03-21).
  - Inspected `xen/arch/x86/x86_emulate/x86_emulate.c:478-547` in HEAD `119f9b8f47`: lines `486` and `543` still call `ops->put_fpu(...)` unconditionally without checking `ops->put_fpu != NULL`, and `private.h` still sets `fpu_type = (type)` before `x86emul_get_fpu()` runs. **Unfixed upstream.**
- **`xsa-history.tsv`:** Lists 18 XSAs for `xen/arch/x86/x86_emulate/x86_emulate.c` (`XSA-66`..`XSA-551`). None covers the `put_fpu()` NULL function pointer dereference. (`XSA-542` covered `VCVTPS2PH` omitting `get_fpu()` altogether and running `stmxcsr` directly; it did not cover `put_fpu()` dereferencing NULL `ops->put_fpu` when `get_fpu(X86EMUL_FPU_fpu)` fails.)
- **Tracker (`/srv/qubes-lab/tracker` on `aws`):** Grepped for `put_fpu`, `x86emul_get_fpu`, `ptwr_emulate_ops`, `X86EMUL_FPU_fpu`. No advisory or finding covers this defect. Notably, earlier review `EXP-U4/covered-clean.md:27-28` explicitly claimed to have checked all `ops->hook(...)` calls across `ptwr_emulate_ops` and `mmio_ro_emulate_ops` and missed this path, and `EXP-U56`'s libFuzzer harness (`tools/tests/x86_emulator/x86-emulate.c`) always provides a non-NULL `.put_fpu = emul_test_put_fpu`, so fuzzing could not hit it.

### Other tree (`r43`) comparison

Checked `/srv/lanes/xenwave/trees/r43/xen/arch/x86/x86_emulate/x86_emulate.c` (Xen 4.19.6-9): `x86emul_get_fpu` (`r43` lines 343-424) and `put_fpu` (`r43` lines 426-495) are byte-for-byte identical to `r44` (`diff -u` showed zero changes inside either function). **`r43` (Qubes OS 4.3.2) has the exact same defect.**

### Variants

Ran `xenidx.py similar r44:xen/arch/x86/x86_emulate/x86_emulate.c:put_fpu -k 15` and `xenidx.py query --tree r44 "emulator callback ops function pointer called without checking for NULL on error cleanup path" -k 15`, and audited all `ops->` dereferences in `x86_emulate.c:1-1235`, `fpu.c`, `0fae.c`, `0f01.c`, `0fc7.c`, and `blk.c`:
- `put_fpu` line `436` (`if ( unlikely(failed_late) && type == X86EMUL_FPU_fpu ) ops->put_fpu(...)`): also lacks an `ops->put_fpu != NULL` check, though `failed_late` (`insn_bytes > 0 && dst.type == OP_MEM`) currently requires execution past `x86emul_get_fpu()` line `390` (`fail_if(type == X86EMUL_FPU_fpu && !ops->put_fpu)`), so it is not reached with NULL `ops->put_fpu`.
- `x86emul_0fae` (`xen/arch/x86/x86_emulate/0fae.c:34-75`, `fxsave`/`fxrstor`): calls `get_fpu(X86EMUL_FPU_fpu)` at line `70` *before* `s->fpu_ctrl = true` at line `71`. On PV64 `ptwr_emulate_ops`, `fail_if(!ops->blk)` at line `42` rejects it before line `70`, so it does not trigger Consequence 1; on HVM/PVH (`hvm_emulate_ops`, where `.blk != NULL`), `#NM` inside `x86emul_get_fpu` still triggers Consequence 2 (clobbering guest `FIP`/`FDP`/`FOP` on `fxsave`/`fxrstor`).
- `x86emul_fpu` (`xen/arch/x86/x86_emulate/fpu.c:106,132,233,254,312,338,403,425`): all 8 x87 opcode groups (`0xd8..0xdf`) call `get_fpu(X86EMUL_FPU_fpu)` before `ops->blk` checks and before `s->fpu_ctrl = true`; all 18 memory-store forms in `0xd9`, `0xdb`, `0xdd`, `0xdf` pass `x86_insn_is_mem_write()` (`util.c:201-241`) and hit Consequence 1.
- `x86_emulate.c:1391,1417` (`X86EMUL_FPU_opmask` pre-fetch): calls `put_fpu(X86EMUL_FPU_opmask, ...)`, which falls into the third branch at line `495` (`else if ( type != X86EMUL_FPU_none && ops->put_fpu )`) and is safely guarded.
- `hvm_shadow_emulator_ops` (`xen/arch/x86/mm/shadow/hvm.c:302`): also lacks `.get_fpu`/`.put_fpu` (and has no `.validate`), so on non-Qubes builds with `CONFIG_SHADOW_PAGING=y` an HVM guest updating a shadowed page table with an x87 instruction hits the exact same NULL dereference in `put_fpu()`. (`CONFIG_SHADOW_PAGING` is disabled in Qubes `r44`.)
- Checked all other `ops->` dereferences in `x86_emulate.c:1-1235`, `fpu.c`, `0fae.c`, `0f01.c`, `0fc7.c`, and `blk.c`, plus `hvmemul_put_fpu`, `hvmemul_get_fpu`, `pv_emulate_privileged_op`, `_hvm_emulate_one`, and `x86_emulate_wrapper`: all other `ops->` calls are either guarded by `if (!ops->...)` / `fail_if(!ops->...)` or use mandatory hooks (`read`, `insn_fetch`). No other unchecked NULL `ops->` dereference was found in these functions.

### Qubes defaults for required features, modes, and parameters

| Feature / mode / parameter | Qubes default | Source | Guest can change? |
|---|---|---|---|
| `CONFIG_PV=y` and `CONFIG_HVM=y` (`X86EMUL_NO_FPU` unset) | Enabled | `r44/xen/.config` (`CONFIG_PV=y`, `CONFIG_HVM=y`), `xen/arch/x86/x86_emulate/private.h:27-31` | No (hypervisor build config) |
| Stub domains run as PV64 (`LIBXL_DOMAIN_TYPE_PV`) | Enabled for every HVM qube (`sys-net`, `sys-usb`, HVM VMs) | `qubes-core-admin/templates/libvirt/xen.xml:187-199` (`linux-stubdom` default `True`), `tools/libs/light/libxl_dm.c:2070` (`dm_config->c_info.type = LIBXL_DOMAIN_TYPE_PV`), `qubes-vmm-xen-stubdom-linux/linux/config/10-xen:5` (`CONFIG_XEN_PV=y`) | No (toolstack/dom0 controlled) |
| `VMASST_TYPE_writable_pagetables` | Enabled at boot in Linux PV64 guests | `linux/arch/x86/xen/setup.c:1032` (`xen_pvmmu_arch_setup`), allowed for all PV64 domains in `xen/arch/x86/include/asm/domain.h:782,788` (`PV64_VM_ASSIST_MASK`) | Yes — any PV64 guest kernel can enable/disable it via `HYPERVISOR_vm_assist()` (`xen/common/domain.c:2378-2390`) |
| PV64 guest kernel mode (`guest_kernel_mode(v, regs)`) | Stubdom Linux kernel runs in guest kernel mode; QEMU runs in userspace under seccomp (`-sandbox on,...`) and `CONFIG_STRICT_DEVMEM=y` | `qubes-vmm-xen-stubdom-linux/rootfs/init:179`, `linux/config/20-qemu:5`, `linux/config/40-mem:2` | Compromised QEMU requires stubdom kernel code execution; Mini-OS (`linux-stubdom=False`) or any PV64 guest kernel already runs in guest kernel mode |
| `CONFIG_SHADOW_PAGING` | Disabled | `r44/xen/.config` (`# CONFIG_SHADOW_PAGING is not set`) | No (hypervisor build config; shadow-paging HVM trigger is off in Qubes) |
| `CONFIG_XSM` | Disabled (dummy policy) | `r44/xen/.config` (`# CONFIG_XSM is not set`) | No |

### Ratings

- `defect: high` — Unconditional NULL function pointer call (`ops->put_fpu`) in Ring-0 hypervisor code (`x86_emulate.c:493`) reachable whenever `get_fpu(X86EMUL_FPU_fpu)` fails on any `x86_emulate_ops` table lacking `.put_fpu` (including `ptwr_emulate_ops`, `mmio_ro_emulate_ops`, `mmcfg_intercept_ops`, and `hvm_shadow_emulator_ops`), causing an immediate Xen hypervisor panic while holding `page_lock(page)`, plus guest `FIP`/`FDP`/`FOP` corruption on `#NM`/fault in HVM/PVH. Present in `r43`, `r44`, and upstream Xen 4.23-unstable.
- `trigger under Qubes defaults: medium` — Every Qubes HVM qube (`sys-net`, `sys-usb`, etc.) uses a PV64 Linux stub domain with `CONFIG_PV=y`, `CONFIG_HVM=y`, and `VMASST_TYPE_writable_pagetables` enabled by default at boot, so any compromised PV64 stubdom kernel (or legacy Mini-OS stubdom) triggers an immediate host crash with a single x87 store to a read-only L1 page table; rated `medium` rather than `high` because reaching `ptwr_do_page_fault` requires PV64 guest kernel mode (`guest_kernel_mode(v, regs)`), meaning a compromised QEMU userspace inside `linux-stubdom` needs a separate stubdom kernel escalation (whereas HVM/PVH AppVMs themselves cannot reach `ptwr_do_page_fault`).

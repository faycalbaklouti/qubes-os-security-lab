# Findings: X44-0275 (`xen/arch/x86/debug.c:1-121`, r44)

## LEAD X44-0275-01 | xen/arch/x86/debug.c:99 | Stale physical %dr6 left by activate_debugregs(), set_debugreg(), and vmx_save_dr() leaks and injects %dr6 status bits across domains into PV64 #DB handlers

### Summary
Under IDT event delivery (the default on all Intel hosts and all current AMD hosts), Xen's `#DB` handler `handle_DB_IDT()` reads physical CPU `%dr6` expecting it to start from `X86_DR6_DEFAULT` (`0xffff0ff0`) so that `read_debugreg(6) ^ X86_DR6_DEFAULT` yields only the new `#DB`'s pending debug bits, which `x86_merge_dr6()` then merges into `v->arch.dr6`. However, `activate_debugregs()` (`xen/arch/x86/debug.c:99`) writes `curr->arch.dr6` into physical `%dr6` on PV64 schedule-in, `set_debugreg()` (`xen/arch/x86/pv/misc-hypercalls.c:95`) writes guest `%dr6` into physical `%dr6` even when `DR7` is inactive, and on Intel VMX `vmx_save_dr()` (`xen/arch/x86/hvm/vmx/vmx.c:937`) saves physical `%dr6` without resetting it. Neither `paravirt_ctxt_switch_from()` (`xen/arch/x86/domain.c:1999-2011`) nor `vmx_save_dr()` clears physical `%dr6` back to `X86_DR6_DEFAULT`, and `paravirt_ctxt_switch_to()` (`xen/arch/x86/domain.c:2022-2023`) skips `activate_debugregs()` whenever the incoming PV64 vCPU has `!(v->arch.dr7 & DR7_ACTIVE_MASK)`. Because x86 hardware never clears sticky `%dr6` status bits (`BD`, `BS`, `BT`, inverted `BLD`/`RTM`, and on AMD `ICEBP` also `B0..B3`) on `#DB`, a PV64 domain (dom0 or a PV64 stub domain) with inactive `DR7` that takes a `#DB` receives the previous domain's stale physical `%dr6` bits merged into its own `v->arch.dr6`.

### Path from attacker to defect
Two cross-domain directions reach this defect under Qubes OS defaults:

1. **Sender path (polluting physical `%dr6` on a pCPU):**
   - **PV64 domain (dom0 or PV64 stub domain, Intel and AMD):**
     - `activate_debugregs()` via `paravirt_ctxt_switch_to()` (`xen/arch/x86/domain.c:2022-2023` <- `__context_switch()` at `domain.c:2137` <- `context_switch()` at `domain.c:2205`) or via `set_debugreg()` (`xen/arch/x86/pv/misc-hypercalls.c:140-141`): executes `write_debugreg(6, curr->arch.dr6)` (`xen/arch/x86/debug.c:99`).
     - Or directly via `__HYPERVISOR_set_debugreg(6, val)` -> `do_set_debugreg()` (`xen/arch/x86/pv/misc-hypercalls.c:18`) -> `set_debugreg()` (`pv/misc-hypercalls.c:91,95`) (or trapped `MOV %reg, %dr6` -> `x86emul_write_dr()` at `util-xen.c:214` -> `set_debugreg()`), which executes `write_debugreg(6, value)` unconditionally when `v == curr`.
     - Context-switch-out runs `paravirt_ctxt_switch_from()` (`xen/arch/x86/domain.c:1999-2011`), which only clears `DR7` (line 2010) and leaves physical `%dr6` dirty.
   - **HVM or PVH qube (Intel VMX):**
     - Guest executes `MOV %reg, %dr6` -> `EXIT_REASON_DR_ACCESS` -> `vmx_dr_access()` (`xen/arch/x86/hvm/vmx/vmx.c:3232-3245`) -> `__restore_debug_registers()` (`vmx.c:942-955`, sets `flag_dr_dirty = 1` and writes `v->arch.dr6` to physical `%dr6`) and clears `CPU_BASED_MOV_DR_EXITING`, allowing the guest to write physical `%dr6` natively (or guest `#DB` hits `vmx_vmexit_handler()` at `vmx.c:4383-4391`, calling `__restore_debug_registers()` and `write_debugreg(6, ...)`).
     - Context-switch-out runs `vmx_ctxt_switch_from()` (`vmx.c:1155`) -> `vmx_save_dr()` (`vmx.c:923-940`), which saves `v->arch.dr6 = read_debugreg(6)` (line 937) and leaves physical `%dr6` dirty.
     - Note: VMCS has no `GUEST_DR6`/`HOST_DR6` field, and intervening `idle_vcpu` or HVM/PV64 vCPUs that do not touch DRs do not overwrite physical `%dr6`.

2. **Receiver path (reading stale physical `%dr6` into another PV64 domain's `v->arch.dr6`):**
   - Scheduler switches that pCPU to a PV64 vCPU (dom0 or another PV64 stub domain) with `!(v->arch.dr7 & DR7_ACTIVE_MASK)` -> `paravirt_ctxt_switch_to()` (`xen/arch/x86/domain.c:2022-2023`) does not call `activate_debugregs()`.
   - The PV64 vCPU triggers a `#DB` without active `DR7` (e.g., `EFLAGS.TF` single-step or `ICEBP`/`0xf1`, both executable at CPL 3).
   - `entry_DB` (`xen/arch/x86/x86_64/entry.S:1034`) -> `handle_ist_exception` (`entry.S:1221`) -> `handle_DB_IDT()` (`xen/arch/x86/traps.c:2198-2201`) reads `read_debugreg(6) ^ X86_DR6_DEFAULT` before `handle_DB()` (`traps.c:2094`) resets physical `%dr6` to `X86_DR6_DEFAULT`.
   - `handle_DB()` (`traps.c:2182-2183,2191`) and `pv_inject_event()` (`xen/arch/x86/pv/traps.c:72-75`) merge `dbg` into `v->arch.dr6` via `x86_merge_dr6()` (`xen/arch/x86/debug.c:35-52`).
   - Receiver reads `v->arch.dr6` via `__HYPERVISOR_get_debugreg(6)` or trapped `MOV %dr6, %reg` (`x86emul_read_dr()` at `util-xen.c:183`).

### Quoted code
`xen/arch/x86/debug.c:91-107`:
```c
void activate_debugregs(const struct vcpu *curr)
{
    ASSERT(curr == current);

    write_debugreg(0, curr->arch.dr[0]);
    write_debugreg(1, curr->arch.dr[1]);
    write_debugreg(2, curr->arch.dr[2]);
    write_debugreg(3, curr->arch.dr[3]);
    write_debugreg(6, curr->arch.dr6);

    if ( curr->arch.dr7 & DR7_ACTIVE_MASK )
        write_debugreg(7, curr->arch.dr7);
```
`xen/arch/x86/domain.c:1999-2024`:
```c
void cf_check paravirt_ctxt_switch_from(struct vcpu *v)
{
    save_segments(v);
    if ( unlikely(v->arch.dr7 & DR7_ACTIVE_MASK) )
        write_debugreg(7, 0);
}

void cf_check paravirt_ctxt_switch_to(struct vcpu *v)
{
    ...
    if ( unlikely(v->arch.dr7 & DR7_ACTIVE_MASK) )
        activate_debugregs(v);
```
`xen/arch/x86/traps.c:2198-2201`:
```c
void asmlinkage handle_DB_IDT(struct cpu_user_regs *regs)
{
    handle_DB(regs, read_debugreg(6) ^ X86_DR6_DEFAULT);
}
```
`xen/arch/x86/hvm/vmx/vmx.c:933-939`:
```c
    v->arch.dr[0] = read_debugreg(0);
    v->arch.dr[1] = read_debugreg(1);
    v->arch.dr[2] = read_debugreg(2);
    v->arch.dr[3] = read_debugreg(3);
    v->arch.dr6   = read_debugreg(6);
    v->arch.dr7   = vmread(GUEST_DR7);
```

### What the attacker controls and what goes wrong
- **Architectural cross-domain information leak / covert channel:**
  - On Intel VMX: any HVM/PVH qube (or PV64 stub domain) can write `BD` (bit 13), `BS` (bit 14), `BT` (bit 15) — plus inverted `BLD` (bit 11) and `RTM` (bit 16) when exposed by policy — into physical `%dr6`, and a PV64 stub domain (with `DR7` inactive) scheduled later on the same pCPU reads those 3-5 bits out of its own `v->arch.dr6` after raising `#DB`. Conversely, an untrusted PV64 stub domain can observe sticky `%dr6` bits left behind by dom0 (from `activate_debugregs()` or `set_debugreg()`) or by a victim HVM/PVH AppVM that accessed DRs or hit `#DB`.
  - On AMD SVM: HVM/PVH guests virtualize `%dr6` in the VMCB (`vmcb->_dr6`), so the leak is between PV64 domains (dom0 and PV64 stub domains); because AMD hardware does not clear `B0..B3` on `ICEBP` (`0xf1`), up to 7 architectural bits (`B0..B3`, `BD`, `BS`, `BT`) survive into the receiving PV64 domain.
- **Cross-domain `%dr6` state injection into dom0:** An untrusted HVM/PVH qube (Intel) or PV64 stub domain (Intel/AMD) can leave attacker-chosen sticky `%dr6` flags (`BD`, `BS`, `BT`, `BLD`, `RTM`; plus `B0..B3` on AMD `ICEBP`) in physical `%dr6` that Xen merges into dom0's `v->arch.dr6` on dom0's next `#DB` when dom0 has `DR7` inactive (e.g., during single-stepping, `ptrace`, or `kprobes`).
- **Root architectural invariant mismatch:** PV guests never read physical `%dr6` directly (`x86emul_read_dr()` always reads `curr->arch.dr6` in software), and `handle_DB()` (`traps.c:2094`) resets physical `%dr6` to `X86_DR6_DEFAULT` after `#DB` specifically so `read_debugreg(6) ^ X86_DR6_DEFAULT` reflects only the current exception. Loading `curr->arch.dr6` into hardware in `activate_debugregs()` (`debug.c:99`) and `set_debugreg()` (`pv/misc-hypercalls.c:95`) and failing to reset physical `%dr6` to `X86_DR6_DEFAULT` in `vmx_save_dr()` (`vmx.c:937`) breaks that invariant.

### Preconditions under Qubes defaults
- **Qubes defaults:**
  - `CONFIG_PV=y`, `CONFIG_HVM=y`, `CONFIG_XSM` disabled (dummy policy).
  - AppVMs are PVH (HVM containers using VMX/SVM); HVM qubes (`sys-net`, `sys-usb`, etc.) run PV64 Linux stub domains; dom0 is PV64.
  - Event delivery: `opt_fred` defaults to `0` on all Intel CPUs (`traps-setup.c:394-395`: `(boot_cpu_data.x86_vendor == X86_VENDOR_AMD) && !pv_shim`) and on all current AMD CPUs lacking FRED, so `handle_DB_IDT()` is active by default.
  - `do_set_debugreg` / `do_get_debugreg` require no special privilege for PV64 domains; `MOV %reg, %dr6` requires ring 0 inside an HVM/PVH guest kernel; `EFLAGS.TF` and `ICEBP` (`0xf1`) require no privilege even at CPL 3 in PV64 domains.
- **Dynamic preconditions:**
  - Sender vCPU and receiver PV64 vCPU must run on the same pCPU without an intervening `#DB`, `DR7`-active PV64 vCPU, or `flag_dr_dirty` VMX vCPU overwriting physical `%dr6`.
  - Receiver PV64 vCPU must have `!(v->arch.dr7 & DR7_ACTIVE_MASK)` (the default when hardware breakpoints are inactive) and execute a `#DB`-raising event (`EFLAGS.TF` or `ICEBP`).
- **What could not be established by source review alone:** Exact hardware clearing behavior of `B0..B3` on `ICEBP` across specific Intel vs AMD steppings (already documented as AMD-preserving in `xen/arch/x86/debug.c:23-24`; sticky preservation of `BD`, `BS`, `BT` across `#DB` is guaranteed architecturally by Intel SDM Vol 3B and AMD APM Vol 2).

### Decisive observation for lab verification
Pin a sender domain (HVM/PVH qube on Intel, or PV64 stubdom on Intel/AMD) and a receiver PV64 domain (with `DR7` inactive and `v->arch.dr6` reset to `X86_DR6_DEFAULT`) to the same pCPU. Have the sender write a distinctive sticky pattern to `%dr6` (e.g., setting `BD` bit 13 and `BT` bit 15, `0xffffaff0`), yield so the receiver runs, and have the receiver trigger a single-step `#DB` (`EFLAGS.TF`) or `ICEBP` and immediately read `%dr6` via `do_get_debugreg(6)`. Before a fix, the receiver observes the sender's `BD` and `BT` bits (`0x0000a000`) set in its own `%dr6`; after resetting physical `%dr6` to `X86_DR6_DEFAULT` on VMX exit-save and keeping PV hardware `%dr6` at `X86_DR6_DEFAULT` (not writing guest `dr6` to hardware in `activate_debugregs()` / `set_debugreg()`), the receiver observes only its own `#DB` bit (`BS` or `0`) and never the sender's `BD`/`BT` bits.

### Duplicate search
- **Newest upstream tree (`ssh aws` `/srv/qubes-lab/repos/xen`, `dev-qubes` HEAD `119f9b8f47`):** Still unfixed. `activate_debugregs()` (`debug.c:99`), `set_debugreg()` (`pv/misc-hypercalls.c:96`), `paravirt_ctxt_switch_from/to()` (`domain.c:2003-2031`), `vmx_save_dr()` (`vmx.c:923-940`), and `handle_DB_IDT()` (`traps.c:2172-2175`) are identical to `r44`.
- **`r43` (Xen 4.19.6 / Qubes OS 4.3.2):** Same defect is present. `activate_debugregs()` lives at `xen/arch/x86/traps.c:2233-2263` (`write_debugreg(6, curr->arch.dr6)` at line 2241), `do_debug()` reads `read_debugreg(6)` at `traps.c:1924`, `paravirt_ctxt_switch_from/to()` at `domain.c:1935-1963`, `set_debugreg()` at `pv/misc-hypercalls.c:94`, and `vmx_save_dr()` at `hvm/vmx/vmx.c:905-922`.
- **`xsa-history.tsv`:** `xen/arch/x86/debug.c` has `-`. Related historical XSAs are XSA-260 (`f7d457524c`, resetting `%dr6` on `#DB` in `do_debug`) and XSA-444 (`5d54282f984b`, stale AMD `DR_MASK` MSRs across context switches); neither covered stale physical `%dr6` across PV/VMX context switches.
- **Tracker (`/srv/qubes-lab/tracker/` and `XF*/FINDINGS.md`):** No existing lead reports stale physical `%dr6` leakage across context switches. Earlier lanes `XF43-0030` (`traps.c`), `XF44-0091` (`traps.c`), and `XF44-0088` (`pv/misc-hypercalls.c`) audited adjacent code (`LEAD X44-0088-01` is the separate foreign-`cpu_policy` bug in `set_debugreg()`).

### Variants checked (`xenidx.py`)
- `xenidx.py similar r44:xen/arch/x86/debug.c:activate_debugregs -k 15` and `xenidx.py query --tree r44 "debug register DR6 not cleared on context switch leaving stale guest state" -k 15`:
  - `xen/arch/x86/pv/misc-hypercalls.c:set_debugreg` (line 95): **same bug family** — directly writes `write_debugreg(6, value)` into physical `%dr6` even when `DR7` is inactive, polluting physical `%dr6` for the next PV64 domain without even needing `activate_debugregs()`.
  - `xen/arch/x86/hvm/vmx/vmx.c:vmx_save_dr` (line 937): **same bug family** — reads `read_debugreg(6)` on context-switch-out without resetting physical `%dr6` to `X86_DR6_DEFAULT`, allowing Intel VMX HVM/PVH guests to pollute physical `%dr6` for subsequent PV64 domains. (VMX -> VMX is mitigated because `vmx_dr_access()`, `vmx_vmexit_handler()` `#DB`, and `vmx_inject_event()` `#DB` all call `__restore_debug_registers()` before guest DR access or `#DB` delivery.)
  - `xen/arch/x86/hvm/svm/svm.c:svm_save_dr` / `__restore_debug_registers`: **not affected for `%dr6`** because AMD SVM virtualizes `%dr6` in `vmcb->_dr6` (`vmcb_get_dr6` / `vmcb_set_dr6`), never writing guest `%dr6` to physical host `%dr6`; `DR_MASK0..3` are already synced unconditionally per XSA-444.
  - `DR0..DR3`: **not affected** — PV guests never read physical `DR0..3` directly (`x86emul_read_dr()` reads `curr->arch.dr[]`), `DR7` is cleared on PV switch-out (`domain.c:2010`) and VMX/SVM VMEXIT, and `activate_debugregs()` / `__restore_debug_registers()` overwrite `DR0..3` before activating `DR7` or dropping `MOV_DR` intercepts.

### Ratings and confidence
- `defect: low` — Real architectural cross-domain state isolation violation (same class as XSA-444: stale hardware debug state across context switches, enabling a 3-5 bit Intel / up to 7-bit AMD cross-domain `%dr6` covert channel and info leak, plus cross-domain `%dr6` status-bit injection into dom0 `#DB` handlers). Rated `low` because the leaked/injected state is bounded to 3-7 debug status flags (`%dr6`), with no memory corruption, arbitrary memory disclosure, privilege escalation, or host DoS.
- `trigger under Qubes defaults: high` — Requires no non-default Xen or Qubes options: IDT delivery (`opt_fred == 0`) is default on all Intel hosts and current AMD hosts, AppVMs are PVH (Intel VMX), HVM qubes run PV64 stub domains, dom0 is PV64, and `MOV %dr6` / `do_set_debugreg` / `EFLAGS.TF` / `ICEBP` are all unprivileged within the attacker domains. (Passive leakage from dom0 specifically requires dom0 to use debug registers or trigger `#DB`; active covert-channel and untrusted->dom0 injection require only pCPU co-scheduling.)
- **Confidence:** `high` — Verified every `write_debugreg`/`read_debugreg` site and the full `__context_switch` / `vmx_save_dr` / `paravirt_ctxt_switch_{from,to}` / `handle_DB_IDT` / `x86_merge_dr6` call graph across `r44`, `r43`, and upstream `dev-qubes` (`119f9b8f47`).

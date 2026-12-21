# Findings — X44-0060 (`xen/arch/x86/hvm/vmx/vmx.c:2952-4174`, tree r44)

## LEAD X44-0060-01 | xen/arch/x86/hvm/vmx/vmx.c:3209 | Release-build host `BUG_ON(len < 1)` in `get_instruction_length()` reachable via stubdom `XEN_DMOP_inject_event` with `insn_len=0` and IDT task gate

### Path from attacker to line
1. **Entry point (compromised PV64 Linux stub domain for an HVM qube):** hypercall `__HYPERVISOR_dm_op` -> `do_dm_op()` -> `dm_op()` (`xen/arch/x86/hvm/dm.c:325`).
2. `dm_op()` locks the target HVM domain (`dm.c:355-361`) and checks `xsm_dm_op(XSM_DM_PRIV, d)` (`dm.c:363` -> `xen/include/xsm/dummy.h:93-95`), which returns `0` when `current->domain->target == d`.
3. `dm_op()` dispatches `case XEN_DMOP_inject_event:` (`dm.c:523-534`), checks only `data->pad0 || data->pad1` (`dm.c:529`), and calls `inject_event(d, data)` (`dm.c:302-323`).
4. `inject_event()` (`dm.c:315-320`) stores `data->type`, `data->insn_len`, `data->error_code`, `data->cr2`, and `data->vector` into `v->arch.hvm.inject_event` without validating `data->insn_len` (or `type`/`vector`/`error_code`).
5. On the target HVM vCPU's next resume, `hvm_do_resume()` (`xen/arch/x86/hvm/hvm.c:540-548`) sees `v->arch.hvm.inject_event.vector >= 0` and `!hvm_event_pending(v)`, and calls `hvm_inject_event(&v->arch.hvm.inject_event)` (`hvm.c:545` -> `hvm.c:1767-1805`).
6. `hvm_inject_event()` calls `vmx_inject_event()` (`xen/arch/x86/hvm/vmx/vmx.c:2071-2148`). For `type == X86_ET_SW_INT` (4), `X86_ET_PRIV_SW_EXC` (5), or `X86_ET_SW_EXC` (6), line `2127-2128` writes `_event.insn_len` (`0`) directly into `VM_ENTRY_INSTRUCTION_LEN`, and line `2141` calls `__vmx_inject_exception()` (`vmx.c:1994-2023`) to write `VM_ENTRY_INTR_INFO`.
7. On an Intel VMX CPU supporting zero-length VM-entry event injection (`IA32_VMX_MISC[30] == 1`), VM-entry succeeds with `VM_ENTRY_INSTRUCTION_LEN == 0` and attempts to deliver the injected software interrupt/exception through the guest's 32-bit protected-mode IDT. Encountering an IDT task gate triggers an unconditional VM exit with `EXIT_REASON_TASK_SWITCH`, `EXIT_QUALIFICATION[31:30] == 3`, `IDT_VECTORING_INFO` valid with interruption type `> 3`, and `VM_EXIT_INSTRUCTION_LEN == 0` (copied from `VM_ENTRY_INSTRUCTION_LEN`).
8. `vmx_vmexit_handler()` skips `vmx_idtv_reinject()` (`vmx.c:4354-4355`), enters `case EXIT_REASON_TASK_SWITCH:` (`vmx.c:4544-4571`), evaluates `(source != 3) || (MASK_EXTR(idtv_info, INTR_INFO_INTR_TYPE_MASK) > 3)` as true (`vmx.c:4559-4562`), and calls `get_instruction_length()` (`vmx.c:3204-3211`).
9. `get_instruction_length()` reads `len == 0` from `VM_EXIT_INSTRUCTION_LEN` (`vmx.c:3208`) and hits `BUG_ON((len < 1) || (len > MAX_INST_LEN));` (`vmx.c:3209`), crashing the Xen host even on release builds (`# CONFIG_DEBUG is not set`, since `BUG_ON` expands to `BUG()` in `xen/include/xen/bug.h:131`).

### Attacker-controlled values, missing check, and consequences
The stub domain controls every field of `struct xen_dm_op_inject_event`, including `type = XEN_DMOP_EVENT_sw_int` (4) (or `XEN_DMOP_EVENT_pri_sw_exc` (5) / `XEN_DMOP_EVENT_sw_exc` (6)), `vector = V`, `error_code = X86_EVENT_NO_EC` (`0xffffffff`), and `insn_len = 0`:

```c
/* xen/arch/x86/hvm/dm.c:302-323 */
static int inject_event(struct domain *d,
                        const struct xen_dm_op_inject_event *data)
{
    struct vcpu *v;

    if ( data->vcpuid >= d->max_vcpus || !(v = d->vcpu[data->vcpuid]) )
        return -EINVAL;
...
    v->arch.hvm.inject_event.type = data->type;
    v->arch.hvm.inject_event.insn_len = data->insn_len;
    v->arch.hvm.inject_event.error_code = data->error_code;
    v->arch.hvm.inject_event.cr2 = data->cr2;
    smp_wmb();
    v->arch.hvm.inject_event.vector = data->vector;

    return 0;
}
```

```c
/* xen/arch/x86/hvm/vmx/vmx.c:2127-2128 */
    if ( _event.type >= X86_ET_SW_INT )
        __vmwrite(VM_ENTRY_INSTRUCTION_LEN, _event.insn_len);
```

```c
/* xen/arch/x86/hvm/vmx/vmx.c:4559-4562 */
        inst_len = ((source != 3) ||        /* CALL, IRET, or JMP? */
                    (MASK_EXTR(idtv_info, INTR_INFO_INTR_TYPE_MASK)
                     > 3)) /* IntrType > 3? */
            ? get_instruction_length() /* Safe: SDM 3B 23.2.4 */ : 0;
```

```c
/* xen/arch/x86/hvm/vmx/vmx.c:3204-3211 */
static int get_instruction_length(void)
{
    unsigned long len;

    __vmread(VM_EXIT_INSTRUCTION_LEN, &len); /* Safe: callers audited */
    BUG_ON((len < 1) || (len > MAX_INST_LEN));
    return len;
}
```

Consequences:
- **Unvalidated zero instruction length written to `VM_ENTRY_INSTRUCTION_LEN` (`shown`):** `dm.c:316` copies arbitrary `data->insn_len` and `vmx.c:2127-2128` writes `0` directly into `VM_ENTRY_INSTRUCTION_LEN` for `X86_ET_SW_INT`, `X86_ET_PRIV_SW_EXC`, and `X86_ET_SW_EXC` without checking `insn_len >= 1 && insn_len <= MAX_INST_LEN`.
- **Host crash via `BUG_ON(len < 1)` on release builds (`inferred` — hardware behavior per Intel SDM Vol. 3C §§<public-ip> and 28.2.4; code path `shown`):** When the host Intel CPU has `IA32_VMX_MISC[30] == 1` (Haswell and later) and the target HVM guest is in 32-bit (or 16-bit) protected mode with a present IDT task gate at vector `V`, VM entry succeeds with `VM_ENTRY_INSTRUCTION_LEN = 0`, event delivery exits with `EXIT_REASON_TASK_SWITCH`, `EXIT_QUALIFICATION[31:30] = 3`, `IDT_VECTORING_INFO` type `> 3`, and `VM_EXIT_INSTRUCTION_LEN = 0` (also noted in Xen's own comment at `xen/arch/x86/hvm/vmx/vvmx.c:2412-2413`). `vmx_vmexit_handler()` calls `get_instruction_length()` (`vmx.c:4562`), triggering `BUG_ON(len < 1)` at `vmx.c:3209` and panicking the entire Xen host.
- **Note on prior tracker findings (`shown`):** Even if `EXP-U19-05`'s proposed validation patch (`dm.c` checking `type`, `vector`, and `error_code`) were applied, it does not validate `data->insn_len`, so `(type = XEN_DMOP_EVENT_sw_int, vector = V, error_code = X86_EVENT_NO_EC, insn_len = 0)` still passes all checks in both debug and release builds and reaches `vmx.c:3209`.

### Preconditions under Qubes defaults and unknowns
- **Domain type:** An HVM qube with a PV64 Linux stub domain (standard in Qubes OS for every HVM qube, including `sys-net` and `sys-usb` because PCI passthrough defaults `virt_mode` to `hvm`).
- **Attacker capability:** Code execution in the stub domain (`XSM_DM_PRIV` for its target HVM domain) plus the target HVM vCPU being in 32-bit/16-bit protected mode with an IDT task gate at vector `V` (either a compromised HVM guest cooperating with its stubdom, or the stubdom using its foreign memory/boot control over its target HVM guest).
- **Host hardware:** Intel VMX CPU with `IA32_VMX_MISC[30] == 1` (zero-length VM-entry event injection, supported on Intel Haswell / 4th-gen Core and newer).
- **Xen config & XSM:** Matches shipped Qubes OS defaults (`CONFIG_HVM=y`, `CONFIG_INTEL_VMX=y`, `# CONFIG_XSM is not set`, `# CONFIG_DEBUG is not set`).
- **Could not establish by source review alone:** Whether bare-metal Intel CPUs on Qubes hosts (`IA32_VMX_MISC[30] == 1`) always propagate `VM_EXIT_INSTRUCTION_LEN = 0` on an IDT-task-gate `EXIT_REASON_TASK_SWITCH` triggered by VM-entry injection, or if any microcode/hardware edge case differs from Intel SDM Vol. 3C §28.2.4; and whether Qubes' `stubdom-linux` QEMU confinement (`dm_restrict` / seccomp inside stubdom) restricts `XEN_DMOP_inject_event` for a compromised QEMU process before kernel compromise inside the stubdom (`unknown` without inspecting `qubes-vmm-xen-stubdom-linux` init/QEMU build).

### Decisive observation for a lab test
On a release-build (`# CONFIG_DEBUG is not set`) Xen host running on an Intel CPU with `IA32_VMX_MISC[30] == 1`, with an HVM guest vCPU running in 32-bit protected mode with a present IDT task gate at a chosen vector `V` (DPL 3):
- Have its PV64 stub domain issue `XEN_DMOP_inject_event` for that vCPU with `type = XEN_DMOP_EVENT_sw_int` (4), `vector = V`, `error_code = 0xffffffff`, `insn_len = 0`, `pad0 = 0`, `pad1 = 0`.
- Observe on Xen serial console whether `dm_op` returns `0` and Xen immediately panics with `Xen BUG at arch/x86/hvm/vmx/vmx.c:3209` (`get_instruction_length`) inside `vmx_vmexit_handler` (`EXIT_REASON_TASK_SWITCH`).

### Duplicate search
- **Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`):** Both `get_instruction_length()` (`vmx.c:3204-3211`) and `inject_event()` (`dm.c:302-323`) are **unfixed**. `git log -L :get_instruction_length:xen/arch/x86/hvm/vmx/vmx.c` shows the last change was `a7d6ba754d` ("x86/hvm: move MAX_INST_LEN into x86_emulate.h"); `git log -L :inject_event:xen/arch/x86/hvm/dm.c` shows only struct renames (`e1060c760d`, `f99b99ed63`).
- **`xsa-history.tsv`:** No XSA covers `get_instruction_length()` `BUG_ON(len < 1)` or `XEN_DMOP_inject_event` validation (`dm.c` has only `XSA-506`).
- **Tracker (`/srv/qubes-lab/tracker` and `JUDGE-QUEUE`):**
  - Related earlier tracker items `EXP-U19-05` (`work/EXP-U19-ver/SUMMARY.md`) and `LEAD X44-0035-01` (`work/XF44-0035/FINDINGS.md`) reported missing validation of `type`/`vector`/`error_code` in `XEN_DMOP_inject_event` -> `hvm_do_resume()`, **but both explicitly concluded it only triggers `ASSERT()` on `CONFIG_DEBUG=y` builds and only `domain_crash()` on release builds**, so `EXP-U19-05` was downgraded to `[bug:low]` tracker-only and its patch (`work/EXP-U19-ver/patches/05-xen-dmop-inject-event-validate.patch`) omitted `data->insn_len` validation completely.
  - Neither `get_instruction_length()` nor the release-build `BUG_ON(len < 1)` host panic via `insn_len = 0` + `EXIT_REASON_TASK_SWITCH` appears anywhere in `/srv/qubes-lab/tracker` or `JUDGE-QUEUE`.

### Comparison with r43
`r43` has the **exact same vulnerable code**:
- `trees/r43/xen/arch/x86/hvm/vmx/vmx.c:3082-3089` (`get_instruction_length`: `BUG_ON((len < 1) || (len > MAX_INST_LEN));`)
- `trees/r43/xen/arch/x86/hvm/vmx/vmx.c:4454-4457` (`EXIT_REASON_TASK_SWITCH` calling `get_instruction_length()` when `IntrType > 3`)
- `trees/r43/xen/arch/x86/hvm/dm.c:301-322` (`inject_event` copying `data->insn_len` unvalidated).

### Variants checked (`xenidx.py`)
Ran `xenidx.py similar r44:xen/arch/x86/hvm/vmx/vmx.c:get_instruction_length -k 15` and `xenidx.py query --tree r44 "read VM_EXIT_INSTRUCTION_LEN check instruction length BUG_ON task switch" -k 15`:
- `xen/arch/x86/hvm/svm/emulate.c:svm_get_task_switch_insn_len` (113-161) and `xen/arch/x86/hvm/svm/svm.c:svm_vmexit_handler` (2795-2828, `VMEXIT_TASK_SWITCH`): **not affected** — SVM decodes the guest instruction under `%rip`, returns `0` if invalid, and routes to `goto crash_or_fault` (`#GP` or guest `domain_crash`), never `BUG_ON`.
- `xen/arch/x86/hvm/svm/emulate.c:svm_get_insn_len` (55-107) and `svm_nextrip_insn_length` (19-45): **not affected** — logs warning or injects `#GP`, no release-build `BUG_ON` on `0`.
- `xen/arch/x86/hvm/vmx/vmx.c:update_guest_eip` (3213-3230) and all its callers (`vmx.c:4036, 4475, 4584-4806`): checked every caller; all are hardware instruction VM exits (or `X86_EXC_BP` under dom0-only `debugger_attached`) where hardware sets `VM_EXIT_INSTRUCTION_LEN` in `1..15`.
- `xen/arch/x86/hvm/vmx/vvmx.c:nvmx_n2_vmexit_handler` (2411-2419): in nested VMX (off by default in Qubes), explicitly notes `VM_EXIT_INSTRUCTION_LEN` receives `VM_ENTRY_INSTRUCTION_LEN` on failed injected event delivery and forwards it to vmcs12 rather than calling `get_instruction_length()`.

### Optional features, modes, and Qubes defaults
- **HVM mode with PV64 Linux stub domain (`virt_mode == 'hvm'`, `type="stubdom-linux"`):** Default in Qubes OS for all PCI-assigned qubes (`sys-net`, `sys-usb`) and HVM qubes. Comes from `qubes-core-admin/qubes/vm/qubesvm.py:261-263` (`_default_virt_mode` returns `"hvm"` when PCI devices are assigned) and `qubes-core-admin/templates/libvirt/xen.xml:196-197` (`linux-stubdom` defaults to `True`). Guest cannot change its own `virt_mode` or stubdom assignment; stubdom always has `XSM_DM_PRIV` for its target HVM qube.
- **XSM (`CONFIG_XSM`):** Off by default (`qubes-vmm-xen/config`, `# CONFIG_XSM is not set`), activating `xen/include/xsm/dummy.h:93-95` (`XSM_DM_PRIV` allows `src->target == target`). Guest cannot change.
- **Intel VMX `IA32_VMX_MISC[30]` (zero-length VM-entry event injection):** Hardware capability present on Intel Haswell (4th-gen Core, 2013) and newer Intel processors; always enabled when hardware supports it (no Xen option disables it). Guest cannot change.
- **Target HVM guest 32-bit protected mode with IDT task gate:** Controlled by the guest OS (or by the stubdom via boot firmware / foreign RAM mapping); guest kernel can switch a vCPU into 32-bit protected mode and install a task gate at any time.
- **Stubdom-internal QEMU confinement (`dm_restrict` / seccomp inside `stubdom-linux`):** `unknown` whether a compromised QEMU process without stubdom-kernel privilege can issue raw `XEN_DMOP_inject_event` via `/dev/xen/privcmd` (code inside the stubdom kernel can always issue `HYPERVISOR_dm_op`).

### Ratings
- `defect: high` — `dm.c:inject_event()` passes unvalidated `data->insn_len = 0` into `vmx_inject_event()` -> `VM_ENTRY_INSTRUCTION_LEN`, violating `get_instruction_length()`'s release-build `BUG_ON(len < 1)` invariant on `EXIT_REASON_TASK_SWITCH` and crashing the entire Xen host.
- `trigger under Qubes defaults: high` — Default Qubes OS installations run Intel VMX (Haswell+) with `# CONFIG_XSM is not set` and PV64 Linux stub domains for `sys-net`, `sys-usb`, and any HVM qube; a compromised stub domain (in the threat model) paired with 32-bit protected-mode IDT task gate state in its HVM target directly reaches the release-build `BUG_ON`.

---

## LEAD X44-0060-02 | xen/arch/x86/hvm/vmx/vmx.c:3255 | `vmx_invlpg()` invokes `INVVPID` without checking `v->arch.hvm.n1asid.asid != 0`, triggering host `BUG()` when `asid=0` or before first VM-entry in `vmx_realmode`

### Path from attacker to line
1. **Entry point (HVM or PVH guest):**
   - **Path A (any HVM/PVH guest when Xen boots with `asid=0`):** Guest executes `INVPCID` (type `0` = `X86_INVPCID_INDIV_ADDR`, PCID `0`) with its 16-byte memory descriptor located in an MMIO page, triggering `EXIT_REASON_EPT_VIOLATION` -> `ept_handle_violation()` -> `hvm_hap_nested_page_fault()` -> `handle_mmio()` -> `x86_emulate()` -> `hvmemul_tlb_op()` (`xen/arch/x86/hvm/emulate.c:2655-2666`).
   - **Path B (HVM guest on hardware/config with `unrestricted_guest=0` before first VM-entry):** `entry.S:198` -> `vmx_realmode()` (`realmode.c:152`) -> `vmx_realmode_emulate_one()` -> `x86_emulate()` -> `hvmemul_tlb_op()` (`emulate.c:2652`) on a guest `INVLPG` instruction before `vmx_vmenter_helper()` has ever assigned a non-zero VPID.
2. `hvmemul_tlb_op()` calls `paging_invlpg(current, addr)` (`xen/arch/x86/mm.c:6580-6593`).
3. `paging_invlpg()` verifies `is_canonical_address(linear)` (`mm.c:6582`), calls `hap_invlpg()` (returns `1`), and calls `hvm_invlpg(v, linear)` (`mm.c:6592`) -> `vmx_invlpg(v, linear)` (`xen/arch/x86/hvm/vmx/vmx.c:3253-3257`).
4. `vmx_invlpg()` checks only `if ( cpu_has_vmx_vpid )` (`vmx.c:3255`) and calls `vpid_sync_vcpu_gva(v, linear)` (`xen/arch/x86/include/asm/hvm/vmx/vmx.h:455-477`).
5. `vpid_sync_vcpu_gva()` selects `type = INVVPID_INDIVIDUAL_ADDR` (0) (or `INVVPID_SINGLE_CONTEXT` (1)) and calls `__invvpid(type, v->arch.hvm.n1asid.asid, (u64)gva)` (`vmx.h:476`).
6. When `v->arch.hvm.n1asid.asid == 0`, hardware fails `INVVPID` (`VMfailValid`, `ZF = 1`, per Intel SDM Vol. 3C Ch. 31 `INVVPID` — VPID operand must be non-zero for types 0, 1, and 3), branching `jbe vmfail` to `BUG()` at `vmx.h:445` and crashing the Xen host.

### Attacker-controlled values, missing check, and consequences
The guest triggers `hvmemul_tlb_op()` (`INVLPG` or `INVPCID` individual-address with `pcid = 0` and canonical `addr`). `vmx_invlpg()` checks global CPU capability `cpu_has_vmx_vpid`, not whether the vCPU actually has a non-zero VPID (`v->arch.hvm.n1asid.asid != 0`):

```c
/* xen/arch/x86/hvm/vmx/vmx.c:3253-3257 */
static void cf_check vmx_invlpg(struct vcpu *v, unsigned long linear)
{
    if ( cpu_has_vmx_vpid )
        vpid_sync_vcpu_gva(v, linear);
}
```

```c
/* xen/arch/x86/include/asm/hvm/vmx/vmx.h:425-477 */
static always_inline void __invvpid(unsigned long type, u16 vpid, u64 gva)
{
    struct __packed {
        u64 vpid:16;
        u64 rsvd:48;
        u64 gva;
    }  operand = {vpid, 0, gva};

    /* Fix up #UD exceptions which occur when TLBs are flushed before VMXON. */
    asm_inline goto (
        "1: invvpid %[operand], %[type]\n\t"
        "   jbe %l[vmfail]\n\t"
        "2:" _ASM_EXTABLE(1b, 2b)
        :
        : [operand] "m" (operand), [type] "r" (type)
        : "memory"
        : vmfail );
    return;

 vmfail:
    BUG();
}
...
static inline void vpid_sync_vcpu_gva(struct vcpu *v, unsigned long gva)
{
    int type = INVVPID_INDIVIDUAL_ADDR;
    if ( likely(cpu_has_vmx_vpid_invvpid_individual_addr) )
        goto execute_invvpid;
...
execute_invvpid:
    __invvpid(type, v->arch.hvm.n1asid.asid, (u64)gva);
}
```

Meanwhile, `hvm_asid_handle_vmenter()` (`xen/arch/x86/hvm/asid.c:105-140`) leaves `asid->asid = 0` whenever `opt_asid_enabled == false` (`asid=0`), while `cpu_has_vmx_vpid` remains `true` (`vmcs.c:781` passes `1u << VMCS_VPID_WIDTH` to `hvm_asid_init()`, which sets `data->disabled = !opt_asid_enabled` without clearing `vmx_caps.secondary_exec_control & SECONDARY_EXEC_ENABLE_VPID`). Compare `vmx_vmenter_helper()` (`vmx.c:4958-4975`), which explicitly accounts for `asid == 0` by clearing `SECONDARY_EXEC_ENABLE_VPID`.

Consequences:
- **`INVVPID` executed with `vpid == 0` when `asid=0` or before first VM-entry in `vmx_realmode` (`shown`):** `vmx_invlpg()` calls `vpid_sync_vcpu_gva()` -> `__invvpid(INVVPID_INDIVIDUAL_ADDR, 0, gva)` whenever `cpu_has_vmx_vpid` is true and `n1asid.asid == 0`.
- **Host panic via `BUG()` at `vmx.h:445` (`shown`):** On Intel CPUs supporting individual-address or single-context `INVVPID`, executing `invvpid` with `vpid == 0` sets `ZF = 1`, taking `jbe vmfail` -> `BUG()` in release builds.

### Preconditions under Qubes defaults and unknowns
- **Domain type:** Any HVM or PVH qube on an Intel VMX host with VPID (`cpu_has_vmx_vpid` and `cpu_has_vmx_vpid_invvpid_individual_addr` or `_single_context`).
- **Required non-default condition:** Either:
  1. Xen booted with `asid=0` (sets `opt_asid_enabled = false` in `asid.c:17-18`), OR
  2. Xen booted with `unrestricted_guest=0` (or running on a pre-Westmere Intel CPU lacking hardware unrestricted guest) so `vmx_realmode` emulates an `INVLPG` instruction before the vCPU's first `vmx_vmenter_helper()` call.
- **Under Qubes OS defaults (`asid=1`, `unrestricted_guest=1` on Westmere+ Intel CPUs):** Not established as reachable, because `vmx_vmenter_helper()` assigns `n1asid.asid >= 1` before the first VM-entry and nothing resets `n1asid.asid` back to `0` (short of 64-bit generation overflow after ~2^80 cycles).

### Decisive observation for a lab test
On an Intel VMX host booted with Xen command-line parameter `asid=0` (release build, `vpid` default on), run an HVM/PVH guest that executes `INVPCID` (type `0`, PCID `0`, canonical target address) with the 16-byte descriptor placed on an MMIO page (forcing instruction emulation via `hvmemul_tlb_op`). Observe Xen panic immediately with `Xen BUG at arch/x86/include/asm/hvm/vmx/vmx.h:445` (`__invvpid` <- `vmx_invlpg` <- `paging_invlpg` <- `hvmemul_tlb_op`).

### Duplicate search
- **Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`):** **Unfixed** — `vmx_invlpg()` (`vmx.c:3253-3257`) and `vpid_sync_vcpu_gva()` (`vmx.h:457-479`) are identical to `r44`.
- **`xsa-history.tsv`:** No XSA covers `vmx_invlpg` or `vpid_sync_vcpu_gva` with `asid == 0`.
- **Tracker (`/srv/qubes-lab/tracker` and `JUDGE-QUEUE`):** No finding or queued item for `vmx_invlpg` / `vpid_sync_vcpu_gva` (only `xen-devel` archive index lines mentioning unrelated refactoring patches `[PATCH v2 1/5] vmx: Refactor vpid_sync_vcpu_gva()` in `work/EXP-U67-ver/logs/xen-devel-idx/`).

### Comparison with r43
`r43` has the **exact same code**:
- `trees/r43/xen/arch/x86/hvm/vmx/vmx.c:3145-3149` (`vmx_invlpg`)
- `trees/r43/xen/arch/x86/include/asm/hvm/vmx/vmx.h:526-548` (`vpid_sync_vcpu_gva`).

### Variants checked (`xenidx.py`)
Ran `xenidx.py similar r44:xen/arch/x86/hvm/vmx/vmx.c:vmx_invlpg -k 15` and `xenidx.py query --tree r44 "invvpid invalidate guest virtual address vpid asid zero" -k 15`:
- `xen/arch/x86/hvm/svm/svm.c:svm_invlpg` (2312-2316): calls `hvm_asid_flush_vcpu(v)` (zeros generation only) -> **not affected**.
- `xen/arch/x86/hvm/svm/svm.c:svm_invlpga_intercept` (2287-2294): calls `svm_invlpga` (nested SVM only); AMD `INVLPGA` with ASID 0 does not fault/BUG -> **not affected**.
- `xen/arch/x86/hvm/vmx/vvmx.c:nvmx_handle_invvpid` (2040-2064): calls `hvm_asid_flush_vcpu_asid()` only, never executes hardware `INVVPID` -> **not affected**.
- `xen/arch/x86/include/asm/hvm/vmx/vmx.h:vpid_sync_all` (479-482): passes `INVVPID_ALL_CONTEXT` (type 2), where VPID 0 is valid -> **not affected**.

### Optional features, modes, and Qubes defaults
- **`asid` Xen command-line option (`opt_asid_enabled`):** Default `true` (`xen/arch/x86/hvm/asid.c:17-18`). Not overridden by `qubes-vmm-xen/config` (`CONFIG_CMDLINE="ept=exec-sp spec-ctrl=unpriv-mmio"`), `qubes-vmm-xen/xen.spec.in`, or `qubes-grub2`. Guest cannot change.
- **`vpid` Xen command-line option (`opt_vpid_enabled`):** Default `true` (`xen/arch/x86/hvm/vmx/vmcs.c:37-38`). Not overridden by Qubes. Guest cannot change.
- **`unrestricted_guest` Xen command-line option (`opt_unrestricted_guest_enabled`):** Default `true` (`xen/arch/x86/hvm/vmx/vmcs.c:40-41`), supported in hardware on all Intel Westmere+ (2010+) VT-x/EPT CPUs. Not overridden by Qubes. Guest cannot change.
- **Note:** Under Qubes defaults (`asid=1`, `vpid=1`, `unrestricted_guest=1` on Westmere+ Intel CPUs), `n1asid.asid` is always non-zero once the vCPU enters guest mode.

### Ratings
- `defect: high` — Missing `v->arch.hvm.n1asid.asid != 0` guard in `vmx_invlpg()` / `vpid_sync_vcpu_gva()` causes an immediate Xen host `BUG()` on `INVVPID` whenever VPID hardware capability exists but ASIDs are disabled (`asid=0`) or unallocated (pre-first-vmentry `vmx_realmode`).
- `trigger under Qubes defaults: low` — Requires non-default Xen boot option `asid=0` (or `unrestricted_guest=0` / pre-Westmere Intel CPU without unrestricted guest); under Qubes OS defaults (`asid=1` and hardware unrestricted guest), `n1asid.asid` is non-zero before any emulated `INVLPG`/`INVPCID` executes.

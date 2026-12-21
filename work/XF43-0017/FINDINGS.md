# Findings — X43-0017 (`r43`, `xen/arch/x86/hvm/hvm.c:1-1470`)

## LEAD X43-0017-01 | xen/arch/x86/hvm/hvm.c:534 | Unvalidated stubdom XEN_DMOP_inject_event fields passed to hvm_inject_event() in hvm_do_resume()

### Attacker-to-line call path

1. A compromised PV64 Linux stub domain invokes `HYPERVISOR_dm_op` targeting its paired HVM qube (`domid`), entering `dm_op()` (`xen/arch/x86/hvm/dm.c:324`).
2. `dm_op()` locks the target domain (`dm.c:354`), confirms `is_hvm_domain(d)` (`dm.c:359`), passes `xsm_dm_op(XSM_DM_PRIV, d)` (`dm.c:362`, allowed because `stubdom->target == d`), and dispatches `case XEN_DMOP_inject_event:` (`dm.c:522-533`).
3. `dm_op()` checks only `data->pad0 || data->pad1` (`dm.c:528`) and calls `inject_event(d, data)` (`dm.c:531`).
4. `inject_event()` (`dm.c:301-322`) checks only `data->vcpuid >= d->max_vcpus || !(v = d->vcpu[data->vcpuid])` (`dm.c:306`) and `cmpxchg(&v->arch.hvm.inject_event.vector, HVM_EVENT_VECTOR_UNSET, HVM_EVENT_VECTOR_UPDATING)` (`dm.c:309-312`), then copies `data->type`, `data->insn_len`, `data->error_code`, `data->cr2`, and `data->vector` verbatim into `v->arch.hvm.inject_event` (`dm.c:314-319`).
5. When target vCPU `v` is next resumed, `vmx_do_resume()` (`xen/arch/x86/hvm/vmx/vmcs.c:1919`) or `svm_do_resume()` (`xen/arch/x86/hvm/svm/svm.c:1006`) calls `hvm_do_resume(v)` (`xen/arch/x86/hvm/hvm.c:510`).
6. `hvm_do_resume()` (`xen/arch/x86/hvm/hvm.c:529-537`) checks only `v->arch.hvm.inject_event.vector >= 0` and `!hvm_event_pending(v)`, and passes `&v->arch.hvm.inject_event` directly to `hvm_inject_event()` (`hvm.c:534`).
7. `hvm_inject_event()` (`xen/arch/x86/hvm/hvm.c:1744-1782`) dispatches to `vmx_inject_event()` (`xen/arch/x86/hvm/vmx/vmx.c:2041`) or `svm_inject_event()` (`xen/arch/x86/hvm/svm/svm.c:1270`).
8. On Intel VMX, for `_event.type >= X86_EVENTTYPE_SW_INTERRUPT` (`4`, `5`, `6`), `vmx_inject_event()` writes `_event.insn_len` directly to `VM_ENTRY_INSTRUCTION_LEN` (`vmx.c:2098-2099`) and programs `VM_ENTRY_INTR_INFO` via `__vmx_inject_exception()` (`vmx.c:2112`). If VM entry succeeds with `insn_len == 0` and delivering that software interrupt/exception hits a task gate in the target vCPU's 32-bit protected-mode IDT, the CPU exits with `EXIT_REASON_TASK_SWITCH` (`vmx.c:4439`), `source == 3`, `MASK_EXTR(idtv_info, INTR_INFO_INTR_TYPE_MASK) > 3`, and `VM_EXIT_INSTRUCTION_LEN == 0`, calling `get_instruction_length()` (`vmx.c:4457`), which executes `BUG_ON((len < 1) || (len > MAX_INST_LEN))` (`vmx.c:3087`).

### Attacker-controlled values, missing checks, and consequences

The stub domain fully controls `data->vector` (`uint8_t`), `data->type` (`uint8_t`), `data->insn_len` (`uint8_t`), `data->error_code` (`uint32_t`), and `data->cr2` (`uint64_t`) in `struct xen_dm_op_inject_event` (`xen/include/public/hvm/dm_op.h:298-320`). Neither `dm.c:inject_event()` nor `hvm_do_resume()` validates `type`, `vector`, `error_code`, or `insn_len`:

```c
/* xen/arch/x86/hvm/dm.c:301-322 */
static int inject_event(struct domain *d,
                        const struct xen_dm_op_inject_event *data)
{
    struct vcpu *v;

    if ( data->vcpuid >= d->max_vcpus || !(v = d->vcpu[data->vcpuid]) )
        return -EINVAL;

    if ( cmpxchg(&v->arch.hvm.inject_event.vector,
                 HVM_EVENT_VECTOR_UNSET, HVM_EVENT_VECTOR_UPDATING) !=
         HVM_EVENT_VECTOR_UNSET )
        return -EBUSY;

    v->arch.hvm.inject_event.type = data->type;
    v->arch.hvm.inject_event.insn_len = data->insn_len;
    v->arch.hvm.inject_event.error_code = data->error_code;
    v->arch.hvm.inject_event.cr2 = data->cr2;
    smp_wmb();
    v->arch.hvm.inject_event.vector = data->vector;

    return 0;
}

/* xen/arch/x86/hvm/hvm.c:528-537 */
    /* Inject pending hw/sw event */
    if ( v->arch.hvm.inject_event.vector >= 0 )
    {
        smp_rmb();

        if ( !hvm_event_pending(v) )
            hvm_inject_event(&v->arch.hvm.inject_event);

        v->arch.hvm.inject_event.vector = HVM_EVENT_VECTOR_UNSET;
    }

/* xen/arch/x86/hvm/vmx/vmx.c:2098-2099 */
    if ( _event.type >= X86_EVENTTYPE_SW_INTERRUPT )
        __vmwrite(VM_ENTRY_INSTRUCTION_LEN, _event.insn_len);

/* xen/arch/x86/hvm/vmx/vmx.c:3082-3089 */
static int get_instruction_length(void)
{
    unsigned long len;

    __vmread(VM_EXIT_INSTRUCTION_LEN, &len); /* Safe: callers audited */
    BUG_ON((len < 1) || (len > MAX_INST_LEN));
    return len;
}

/* xen/arch/x86/hvm/vmx/vmx.c:4454-4457 */
        inst_len = ((source != 3) ||        /* CALL, IRET, or JMP? */
                    (MASK_EXTR(idtv_info, INTR_INFO_INTR_TYPE_MASK)
                     > 3)) /* IntrType > 3? */
            ? get_instruction_length() /* Safe: SDM 3B 23.2.4 */ : 0;
```

Consequences:
- **Release-build host panic (`BUG_ON`) on Intel VMX (`shown`):** When `type` is `XEN_DMOP_EVENT_sw_int` (`4`), `XEN_DMOP_EVENT_pri_sw_exc` (`5`), or `XEN_DMOP_EVENT_sw_exc` (`6`) with `insn_len == 0` and the target HVM vCPU is in 32-bit protected mode with a task gate at the injected IDT vector on an Intel CPU whose `MSR_IA32_VMX_MISC` bit 30 permits zero-length VM-entry instruction length, VM entry succeeds, task-switch delivery exits with `EXIT_REASON_TASK_SWITCH`, `source == 3`, `IntrType > 3`, and `VM_EXIT_INSTRUCTION_LEN == 0`, and `get_instruction_length()` panics the host at `BUG_ON((len < 1) || (len > MAX_INST_LEN))` (`vmx.c:3087`).
- **Debug-build host panic (`ASSERT`) on Intel VMX and AMD SVM (`shown`):** Passing mismatched `type`/`vector`/`error_code` (such as `type = XEN_DMOP_EVENT_hw_exc` with `vector = X86_EXC_GP` and `error_code = ~0u`, `type = XEN_DMOP_EVENT_ext_int` with `vector = X86_EXC_PF`, or `error_code > 0xffff`) trips `ASSERT()` in `hvm_inject_event()` (`hvm.c:1752-1755`), `vmx_inject_event()` (`vmx.c:2078`), `__vmx_inject_exception()` (`vmx.c:1980`), or `svm_inject_event()` (`svm.c:1309, 1389`).
- **Release-build target guest crash + VMCS dump on VMX/SVM (`shown`):** Invalid `type`, `vector`, `error_code`, or `insn_len` rejected by hardware VM-entry checks triggers `vmx_vmentry_failure()` (`vmcs.c:1836-1850`, logging full VMCS via `vmcs_dump_vcpu()`) or `VMEXIT_INVALID` (`svm.c:2646-2652`) and calls `domain_crash()` on the target HVM domain (note the stub domain can already shut down its target domain via `XEN_DMOP_remote_shutdown`).

### Preconditions under Qubes defaults

- Attacker runs inside a PV64 Linux stub domain paired with an HVM qube (`sys-net`, `sys-usb`, any PCI-passthrough qube, or any HVM AppVM).
- XSM is off (`# CONFIG_XSM is not set` in `trees/r43/xen/.config`), so dummy policy `xsm_dm_op(XSM_DM_PRIV, d)` permits any stub domain whose `d->target` equals the target HVM domain.
- For the release-build `BUG_ON` host panic:
  - Host CPU is Intel VT-x with `MSR_IA32_VMX_MISC[30] == 1` (zero-length VM-entry software event injection supported).
  - Target HVM vCPU is in 32-bit protected mode with a task gate at the injected IDT vector (for example during early 32-bit boot/firmware or if the target guest or stubdom-modified guest state sets up a 32-bit protected-mode IDT task gate; could not establish from source review alone whether stock Linux HVM guests ever leave a task gate in 32-bit mode after boot without stubdom memory/boot control).
- For the debug-build `ASSERT` panic: requires `CONFIG_DEBUG=y`, which is NOT set in Qubes OS (`# CONFIG_DEBUG is not set` in `trees/r43/xen/.config`).

### Decisive observation for a lab test

On a release Qubes OS 4.3.2 Intel VT-x host with `MSR_IA32_VMX_MISC` bit 30 set, run a throwaway HVM test guest whose vCPU is in 32-bit protected mode with an IDT task gate at vector `N`, and have its device model issue `XEN_DMOP_inject_event` with `type = XEN_DMOP_EVENT_sw_int` (`4`), `vector = N`, `insn_len = 0`, `error_code = ~0u`. Observe whether Xen panics with `Xen BUG at arch/x86/hvm/vmx/vmx.c:3087` (versus on a CPU without `IA32_VMX_MISC[30]`, failing VM entry with `vmx_vmentry_failure` and crashing only the test guest). Control: injecting the same event with `insn_len = 2` completes the task switch without triggering the `BUG_ON`.

### Duplicate search

- **Newest upstream Xen (`/srv/qubes-lab/repos/xen`, `dev-qubes` at `119f9b8f47`):** `git log -L :hvm_do_resume:xen/arch/x86/hvm/hvm.c` and `git log -L :inject_event:xen/arch/x86/hvm/dm.c` show neither `dm.c:inject_event()` nor `hvm_do_resume()` has added validation on `type`, `vector`, `error_code`, or `insn_len` (last touch was `e1060c760d` renaming `cr2` to `data`). Still unfixed upstream.
- **`xsa-history.tsv`:** No XSA covers missing validation of `XEN_DMOP_inject_event` in `dm.c` or `hvm_do_resume()`.
- **Public tracker (`/srv/qubes-lab/tracker` on `aws`):** Already recorded in our tracker!
  - Missing `XEN_DMOP_inject_event` validation was originally filed internally as `EXP-U19-05` (`ops/memory/notes/facts/2026-12.md:228`, proof `xenproject__xen__hvm-s3-vioapic-dmop-hardening`, tracker-only; its held patch did not check `insn_len`).
  - Also recorded on `r44` as `LEAD X44-0035-01` (`work/XF44-0035/FINDINGS.md:3`) and verified with the Intel `vmx.c` `get_instruction_length()` release-build `BUG_ON` chain in `work/XV-004/VERIFY.md:151-154` and `work/XV-004/SUMMARY.md:17` (and from the `vmx.c` side as `X44-0060-01`).

### Comparison with `r44`

`trees/r44/xen/arch/x86/hvm/hvm.c:539-548` and `trees/r44/xen/arch/x86/hvm/dm.c:302-323` have the exact same code (only `v->arch.vm_event` changed to `vm_event_is_enabled(v)` and `X86_EVENTTYPE_*` renamed to `X86_ET_*`). `r44` `vmx.c:get_instruction_length()` has the exact same `BUG_ON`.

### Variants (`xenidx.py`)

- `xenidx.py similar r43:xen/arch/x86/hvm/hvm.c:hvm_do_resume -k 15`:
  - `hvm_vm_event_do_resume()` (`xen/arch/x86/hvm/vm_event.c:63-131`): checked; only runs when `v->arch.vm_event` is set by dom0 (`XSM_PRIV`), and routes CR0/CR3/CR4/MSR writes through `hvm_set_cr0/3/4` and `hvm_msr_write_intercept` which validate inputs.
  - `vm_event_resume()`, `vm_event_register_write_resume()`: dom0-only `vm_event` path.
  - `svm_do_resume()`, `vmx_do_resume()`, `hvm_s3_resume()`, `pt_resume()`: no external event-injection parameters.
- `xenidx.py query --tree r43 "inject event from device model or guest without validating event type vector error code or instruction length" -k 15`:
  - `inject_event()` (`xen/arch/x86/hvm/dm.c:301-322`): root producer of this same lead (missing validation of `type`, `vector`, `error_code`, `insn_len`).
  - `hvm_inject_event()` (`xen/arch/x86/hvm/hvm.c:1744-1782`), `vmx_inject_event()` (`vmx.c:2041-2120`), `__vmx_inject_exception()` (`vmx.c:1962-1991`), `svm_inject_event()` (`svm.c:1270-1398`): downstream consumers of this same lead; contain only debug `ASSERT`s and trust callers to supply valid `x86_event` tuples.
  - `vmx_propagate_intr()` (`vmx.c:3950-3975`): reads hardware `VM_EXIT_INTR_INFO` / `VM_EXIT_INSTRUCTION_LEN` rather than stubdom-supplied inputs.
  - `pv_inject_event()` (`xen/arch/x86/pv/traps.c:21-95`): called only from Xen-internal PV trap/emulation paths, not from `dm_op`.
  - `svm_emul_swint_injection()` (`svm.c:1163-1268`): checks segment/IDT limits safely and converts failures to `#GP`/`#NP`/`#PF` without `BUG_ON`.

### Optional features, modes, and parameters

- **HVM mode with PV64 Linux stub domain:** Qubes default is **enabled** for every qube with an assigned PCI device (`sys-net`, `sys-usb`) and any HVM qube (`qubes-core-admin/qubes/vm/qubesvm.py:261-263` sets default `virt_mode` to `"hvm"` when PCI devices are assigned; `qubes-core-admin/templates/libvirt/xen.xml:196-202` defaults `linux-stubdom` to `True` for HVM qubes). A guest cannot change its own `virt_mode` or stubdom attachment.
- **`CONFIG_DEBUG`:** Qubes default is **off** (`# CONFIG_DEBUG is not set` in `trees/r43/xen/.config`). Cannot be changed by guest or stubdom.
- **`CONFIG_XSM`:** Qubes default is **off** (`# CONFIG_XSM is not set` in `trees/r43/xen/.config`), using dummy policy `XSM_DM_PRIV`. Cannot be changed by guest or stubdom.
- **Intel VT-x `MSR_IA32_VMX_MISC[30]`:** Hardware capability bit on the host CPU (present on modern Intel VT-x CPUs; not applicable on AMD SVM hosts such as Zen 5). Exact presence depends on the user's CPU model (`unknown` across arbitrary hosts, `true` on modern Intel Qubes hosts). Cannot be changed by guest or stubdom.
- **Target HVM vCPU in 32-bit protected mode with IDT task gate:** Depends on target guest execution state (normal 64-bit Linux HVM qubes run in long mode after boot, though an HVM guest can switch to 32-bit protected mode and the stubdom controls virtual firmware/boot and has foreign-memory write access to its target HVM qube's RAM).

### Ratings

- `defect: high` — Unvalidated stub-domain hypercall fields (`type`, `vector`, `error_code`, `insn_len`) pass straight from `dm.c:inject_event()` through `hvm_do_resume()` into hardware event injection, reaching an active release-build `BUG_ON()` host panic in `vmx.c:get_instruction_length()` as well as debug-build `ASSERT()` panics on both VMX and SVM.
- `trigger under Qubes defaults: medium` — Every Qubes PCI driver qube (`sys-net`, `sys-usb`) and HVM qube runs with a PV64 Linux stub domain that has `XSM_DM_PRIV` for `XEN_DMOP_inject_event`, and modern Intel hosts support `IA32_VMX_MISC[30] == 1`; however, hitting the release-build `BUG_ON` requires an Intel host with bit 30 set and getting the target HVM vCPU into 32-bit protected mode with an IDT task gate (while debug `ASSERT`s are compiled out in Qubes release builds, and AMD SVM hosts are not affected by `vmx.c:3087`).

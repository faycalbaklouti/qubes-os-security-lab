# Findings: X44-0035 (`xen/arch/x86/hvm/hvm.c:1-1486`, tree `r44`)

## LEAD X44-0035-01 | xen/arch/x86/hvm/hvm.c:545 | Unvalidated XEN_DMOP_inject_event fields passed to hvm_inject_event() in hvm_do_resume()

### Attacker-to-line path
1. Compromised PV64 Linux stub domain issues hypercall `__HYPERVISOR_dm_op` targeting its paired HVM domain `d`:
   - `do_dm_op()` (`xen/common/dm.c:22-48`) copies `dmop_args` from the stub domain and calls `dm_op(&args)` (`xen/common/dm.c:41`).
2. `dm_op()` (`xen/arch/x86/hvm/dm.c:325-634`):
   - Locks target domain `d` (`dm.c:355`), verifies `is_hvm_domain(d)` (`dm.c:360`), and checks `xsm_dm_op(XSM_DM_PRIV, d)` (`dm.c:363`, `xen/include/xsm/dummy.h:712-716`), which succeeds for `d`'s stub domain (`current->domain->target == d`).
   - Dispatches `case XEN_DMOP_inject_event:` (`dm.c:523-534`), verifying only `data->pad0 == 0 && data->pad1 == 0` (`dm.c:529`), then calls `inject_event(d, data)` (`dm.c:532`).
3. `inject_event()` (`xen/arch/x86/hvm/dm.c:302-323`) checks only `data->vcpuid < d->max_vcpus` and `d->vcpu[data->vcpuid] != NULL` (`dm.c:307`), then stores `data->type`, `data->insn_len`, `data->error_code`, `data->cr2`, and `data->vector` verbatim into `v->arch.hvm.inject_event` (`dm.c:315-320`).
4. On the target HVM vCPU's next resume:
   - `vmx_do_resume()` (`xen/arch/x86/hvm/vmx/vmcs.c:1919`) or `svm_do_resume()` (`xen/arch/x86/hvm/svm/svm.c:970`) calls `hvm_do_resume(v)` (`xen/arch/x86/hvm/hvm.c:521-562`).
   - `hvm_do_resume()` (`xen/arch/x86/hvm/hvm.c:540-548`) sees `v->arch.hvm.inject_event.vector >= 0`, checks `!hvm_event_pending(v)` (`hvm.c:544`), and calls `hvm_inject_event(&v->arch.hvm.inject_event)` (`hvm.c:545`) without validating `type`, `vector`, `error_code`, or `insn_len`.
5. `hvm_inject_event()` (`xen/arch/x86/hvm/hvm.c:1767-1805`) asserts error-code invariants (`hvm.c:1775-1778`) and calls `vmx_inject_event()` (`xen/arch/x86/hvm/vmx/vmx.c:2071-2148` -> `__vmx_inject_exception()` at `vmx.c:1994-2023`) or `svm_inject_event()` (`xen/arch/x86/hvm/svm/svm.c:1233-1360`).

### Attacker-controlled values, missing checks, and consequences
The stub domain directly controls `uint8_t vector` (0..255), `uint8_t type` (0..255), `uint8_t insn_len` (0..255), `uint32_t error_code`, and `uint64_t cr2` in `struct xen_dm_op_inject_event` (`xen/include/public/hvm/dm_op.h:298-320`). Neither `dm.c:inject_event()` nor `hvm_do_resume()` validates that `type` is a valid `X86_ET_*` value, that `vector < 32` for hardware exceptions, that `error_code` matches whether the event carries an architectural error code (and fits in 16 bits when present), or that `type == X86_ET_HW_EXC` when `vector == X86_EXC_PF` (or that `vmx_inject_event`/`svm_inject_event` exclude `X86_ET_EXT_INTR` from the exception switch).

Quoted code (`xen/arch/x86/hvm/hvm.c:539-548`):
```c
    /* Inject pending hw/sw event */
    if ( v->arch.hvm.inject_event.vector >= 0 )
    {
        smp_rmb();

        if ( !hvm_event_pending(v) )
            hvm_inject_event(&v->arch.hvm.inject_event);

        v->arch.hvm.inject_event.vector = HVM_EVENT_VECTOR_UNSET;
    }
```

Producer (`xen/arch/x86/hvm/dm.c:302-323`):
```c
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
```

Callee assertions (`xen/arch/x86/hvm/hvm.c:1767-1779`, `vmx.c:2010-2013,2107-2110`, `svm.c:1271-1275,1352`):
```c
    const uint8_t vector = event->vector;
    const bool has_ec = ((event->type == X86_ET_HW_EXC) &&
                         (vector < 32) && ((X86_EXC_HAVE_EC & (1u << vector))));

    ASSERT(vector == event->vector); /* Confirm no truncation. */
    if ( has_ec )
        ASSERT(event->error_code != X86_EVENT_NO_EC);
    else
        ASSERT(event->error_code == X86_EVENT_NO_EC);
```
```c
    /* vmx.c:2107-2108 and svm.c:1271-1272 */
    case X86_EXC_PF:
        ASSERT(_event.type == X86_ET_HW_EXC);
```
```c
    /* vmx.c:2010-2012 */
    if ( error_code != X86_EVENT_NO_EC )
    {
        ASSERT(error_code == (uint16_t)error_code);
```
```c
    /* svm.c:1352 */
    ASSERT(!eventinj.ev || eventinj.ec == (uint16_t)eventinj.ec);
```

Consequences:
1. `[shown]` **Hypervisor panic on `CONFIG_DEBUG=y` builds:** Supplying inconsistent `(type, vector, error_code)` — for example `(type = X86_ET_HW_EXC, vector = 14, error_code = ~0u)`, `(type = X86_ET_EXT_INTR, vector = 0, error_code = 0)`, `(type = X86_ET_EXT_INTR, vector = 14, error_code = ~0u)`, or `(type = X86_ET_HW_EXC, vector = 14, error_code = 0x10000)` — trips one of the `ASSERT()` checks in `hvm_inject_event()`, `vmx_inject_event()`, `__vmx_inject_exception()`, or `svm_inject_event()`, crashing the entire Xen host.
2. `[shown]` **Target-guest VM-entry failure on release builds (`# CONFIG_DEBUG is not set`):** On non-debug builds, all four `ASSERT()` checks compile out. Unvalidated `type` (masked to 3 bits in `MASK_INSR` / `eventinj.type`), `vector`, `error_code`, and `insn_len` are written into `VM_ENTRY_INTR_INFO` / `VM_ENTRY_EXCEPTION_ERROR_CODE` / `VM_ENTRY_INSTRUCTION_LEN` (VMX) or `vmcb->event_inj` (SVM). Invalid hardware combinations fail VM entry and trigger `domain_crash()` on the target HVM domain only, with no Xen host panic, memory corruption, or cross-domain impact (the stub domain already controls its target HVM domain).

### Preconditions under Qubes defaults and unknowns
- **Domain type:** Attacker runs inside a PV64 Linux stub domain paired with an HVM qube (default for HVM qubes in Qubes OS, including `sys-net` and `sys-usb`). Standard PVH AppVMs have no stub domain.
- **XSM:** Default `# CONFIG_XSM is not set` (`r44/xen/.config:83`) uses the dummy policy in `xen/include/xsm/dummy.h:712-716`, which allows a stub domain (`XSM_DM_PRIV`) to issue `XEN_DMOP_inject_event` against its target HVM domain.
- **Xen build config:** Host panic requires `CONFIG_DEBUG=y`. Shipped Qubes OS Xen builds set `# CONFIG_DEBUG is not set` (`r44/xen/.config:140`, `qubes-vmm-xen/config:140`).
- **Unknowns:** None for code reachability or release vs debug impact; whether any downstream user runs a custom `CONFIG_DEBUG=y` Qubes Xen build is not a default configuration.

### Decisive lab observation
On a nested Xen host built with `CONFIG_DEBUG=y`, a PV64 stub domain issuing `XEN_DMOP_inject_event` to its target HVM vCPU 0 with an invalid tuple such as `(type = X86_ET_HW_EXC, vector = X86_EXC_PF (14), error_code = 0xffffffff)` or `(type = X86_ET_EXT_INTR (0), vector = 14, error_code = 0xffffffff)` should immediately trigger an `Assertion '...' failed` panic in `hvm_inject_event()` or `vmx_inject_event()`/`svm_inject_event()` when `hvm_do_resume()` executes on the target vCPU. On a release build (`# CONFIG_DEBUG is not set`), the same call should return `0` from `dm_op` and cause VM-entry failure / `domain_crash()` on the target HVM domain while Xen and other domains remain unaffected.

### Duplicate search
- **Newest upstream Xen (`ssh aws` `/srv/qubes-lab/repos/xen`, `dev-qubes` / 4.23-unstable):** `git log -n 5 -L :hvm_do_resume:xen/arch/x86/hvm/hvm.c`, `git log -n 5 -L :inject_event:xen/arch/x86/hvm/dm.c`, and `git log -n 5 -L :hvm_inject_event:xen/arch/x86/hvm/hvm.c` show the defect is **still present unpatched** upstream (latest commit `e1060c760d` only renamed `cr2` to `data` in `x86_event`; `inject_event` has had no validation since its introduction in `58cbc034dc`).
- **`xsa-history.tsv`:** No XSA in `xsa-history.tsv` covers `XEN_DMOP_inject_event` or `hvm_do_resume` event validation.
- **Tracker (`/srv/qubes-lab/tracker` on `aws`):** **Already tracked as `EXP-U19-05`** (`work/EXP-U19/finding-05/report.md`, `work/EXP-U19-ver/SUMMARY.md:15,41`, `work/EXP-U19-ver/proof/xenproject__xen__hvm-s3-vioapic-dmop-hardening/README.md`). Verified there as `[bug:low]` (`CONFIG_DEBUG=y` only, release builds crash only the target guest) and kept **tracker-only** (not submitted upstream). Do not open a duplicate submission.

### Comparison with `r43`
Tree `r43` (`xen-4.19.6` + `release4.3` rel 9) has the **exact same code**:
- `r43/xen/arch/x86/hvm/hvm.c:510-550` (`hvm_do_resume`, lines 529-537) passes `&v->arch.hvm.inject_event` directly to `hvm_inject_event()`.
- `r43/xen/arch/x86/hvm/dm.c:301-322` (`inject_event`) performs no validation on `type`, `vector`, `error_code`, or `insn_len`.
- `r43/xen/arch/x86/hvm/hvm.c:1744-1756` (`hvm_inject_event`) has the identical `ASSERT()` checks (using legacy symbol `X86_EVENTTYPE_HW_EXCEPTION`).

### Variants checked (`xenidx.py`)
1. `xenidx.py similar r44:xen/arch/x86/hvm/hvm.c:hvm_do_resume -k 15`:
   - `hvm_vm_event_do_resume()` (`xen/arch/x86/hvm/vm_event.c:63-131`): inspected in full; writes CR0/CR3/CR4/MSR via validated `hvm_set_cr*` / `hvm_msr_write_intercept`, injects only hardcoded `X86_EXC_GP` / `X86_EXC_UD`, and is dom0-only (`vm_event` disabled under Qubes defaults). No variant defect.
   - `vmx_do_resume()` (`vmcs.c:1866-1927`) and `svm_do_resume()` (`svm.c:926-973`): callers of `hvm_do_resume()`, no independent unvalidated event injection.
2. `xenidx.py query --tree r44 "inject event or exception from device model dm_op without validating vector type or error code before ASSERT" -k 15`:
   - `dm.c:inject_event` (`xen/arch/x86/hvm/dm.c:302-323`): the producer half of this exact defect.
   - `vmx_inject_event()` (`vmx.c:2071-2148`) and `svm_inject_event()` (`svm.c:1233-1360`): both share the downstream `case X86_EXC_PF: ASSERT(_event.type == X86_ET_HW_EXC)` and 16-bit error-code `ASSERT()` checks (note that even if `dm.c:inject_event` allows valid `X86_ET_EXT_INTR` with `vector == 14`, both `vmx_inject_event` and `svm_inject_event` still enter `case X86_EXC_PF:` because their switch only masks `X86_ET_SW_INT`).
   - `dm.c:dm_op` (`XEN_DMOP_inject_msi` at `dm.c:536-547`, `XEN_DMOP_remote_shutdown` at `dm.c:549-557`): `hvm_inject_msi` routes through `vmsi_deliver` with bounded fields; `domain_shutdown` affects only the target domain `d`.

### Qubes defaults for optional features / parameters
- **HVM mode & PV64 Linux stub domain (`virt_mode == 'hvm'`, `linux-stubdom` feature):** Default `True` for HVM qubes in `qubes-core-admin/templates/libvirt/xen.xml:187-200` (`vm.features.check_with_template('linux-stubdom', True)` -> `<emulator type="stubdom-linux">`); used by default for `sys-net`, `sys-usb`, and user HVM qubes. A guest cannot change its own `virt_mode` or stubdom configuration.
- **`CONFIG_HVM`:** `y` in `qubes-vmm-xen/config:25` (`r44/xen/.config:25`). Host build option; guest cannot change.
- **`CONFIG_XSM`:** not set (`# CONFIG_XSM is not set` in `qubes-vmm-xen/config:83`, `r44/xen/.config:83`), so dummy XSM permits stubdom `XSM_DM_PRIV`. Host build option; guest cannot change.
- **`CONFIG_DEBUG`:** not set (`# CONFIG_DEBUG is not set` in `qubes-vmm-xen/config:140`, `r44/xen/.config:140`). Host build option; guest cannot change. Because this is off, the host-panic `ASSERT()`s are compiled out in shipped Qubes OS builds.

### Ratings
- `defect: medium` — Missing trust-boundary validation between `XEN_DMOP_inject_event` (callable by a PV64 stub domain) and `hvm_do_resume()` -> `hvm_inject_event()` allows an untrusted device model to violate internal `struct x86_event` invariants, panicking any `CONFIG_DEBUG=y` hypervisor via multiple `ASSERT()` failures and writing invalid event fields into VMCS/VMCB on release builds.
- `trigger under Qubes defaults: low` — Although a compromised HVM stub domain can reach `hvm_do_resume()` line 545 with arbitrary `type`/`vector`/`error_code` under Qubes defaults (`CONFIG_HVM=y`, `# CONFIG_XSM is not set`, `linux-stubdom=True`), Qubes OS ships release Xen builds with `# CONFIG_DEBUG is not set`, so no host panic or cross-domain break occurs (only the target HVM domain crashes on VM entry). Already tracked as `EXP-U19-05` (`[bug:low]`, tracker-only).

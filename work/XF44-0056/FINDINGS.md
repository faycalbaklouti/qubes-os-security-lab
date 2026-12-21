# Findings — X44-0056 (`xen/arch/x86/hvm/vmx/vmcs.c:1-1459`)

## LEAD X44-0056-01 | xen/arch/x86/hvm/vmx/vmcs.c:138 | parse_ept_param_runtime fails to skip PV domains, dereferencing NULL p2m->change_entry_type_global

### Path from caller to line
- Hypercall entry: `do_hypfs_op()` (`xen/common/hypfs.c:679`) -> `xsm_hypfs_op(XSM_PRIV)` (`xen/common/hypfs.c:687`, trusted dom0 control domain only; returns `-EPERM` for any unprivileged qube, stub domain, or driver domain).
- `do_hypfs_op()` (`xen/common/hypfs.c:726`) -> `hypfs_write()` (`xen/common/hypfs.c:668`) -> `hypfs_write_custom()` (`xen/common/hypfs.c:626`) on `/params/ept` registered via `custom_runtime_only_param("ept", parse_ept_param_runtime, init_ept_param)` (`xen/arch/x86/hvm/vmx/vmcs.c:110`).
- `parse_ept_param_runtime()` (`xen/arch/x86/hvm/vmx/vmcs.c:112-162`) iterates `for_each_domain ( d )` (`vmcs.c:135`), checks `if ( paging_mode_shadow(d) )` (`vmcs.c:138`), accesses `d->arch.hvm.vmx.exec_sp` (`vmcs.c:150,153`), and calls `p2m_change_entry_type_global(d, p2m_ram_rw, p2m_ram_rw)` (`vmcs.c:154`).
- `p2m_change_entry_type_global()` (`xen/arch/x86/mm/p2m.c:93-102`) -> `change_entry_type_global(hostp2m, ot, nt)` (`xen/arch/x86/mm/p2m.c:80-83`) -> `p2m->change_entry_type_global(p2m, ot, nt)` (`p2m.c:83`).

### What is controlled and what goes wrong
Only trusted dom0 controls the string `s` written to hypfs `/params/ept` (e.g., `exec-sp=1`). This is noted as a clear dom0-triggerable hypervisor crash bug, not a guest-triggerable security vulnerability.

In `xen/arch/x86/hvm/vmx/vmcs.c:134-156`:
```c
    rcu_read_lock(&domlist_read_lock);
    for_each_domain ( d )
    {
        /* PV, or HVM Shadow domain?  Not applicable. */
        if ( paging_mode_shadow(d) )
            continue;

        /* Hardware domain? Not applicable. */
        if ( is_hardware_domain(d) )
            continue;

        /* Nested Virt?  Broken and exec_sp forced on to avoid livelocks. */
        if ( nestedhvm_enabled(d) )
            continue;

        /* Setting already matches?  No need to rebuild the p2m. */
        if ( d->arch.hvm.vmx.exec_sp == val )
            continue;

        d->arch.hvm.vmx.exec_sp = val;
        p2m_change_entry_type_global(d, p2m_ram_rw, p2m_ram_rw);
    }
    rcu_read_unlock(&domlist_read_lock);
```

In `xen/arch/x86/include/asm/paging.h:69`:
```c
#define paging_mode_shadow(_d)    (!!((_d)->arch.paging.mode & PG_SH_enable))
```

In `xen/arch/x86/mm/p2m-basic.c:23-49`:
```c
static int p2m_initialise(struct domain *d, struct p2m_domain *p2m)
{
    ...
    if ( !is_hvm_domain(d) )
        return 0;
```

In `xen/arch/x86/mm/p2m.c:80-87`:
```c
static void change_entry_type_global(struct p2m_domain *p2m,
                                     p2m_type_t ot, p2m_type_t nt)
{
    p2m->change_entry_type_global(p2m, ot, nt);
```

Consequences when dom0 updates runtime parameter `/params/ept` to `exec-sp=1` while any non-hardware PV domain (such as a Qubes PV64 stub domain `sys-net-dm` or `sys-usb-dm`) exists:
- **Union type confusion on PV domains (`shown`):** A PV domain has `d->arch.paging.mode == 0`, so `paging_mode_shadow(d)` (`vmcs.c:138`) evaluates to `false` instead of skipping the PV domain as the comment on line 137 intends (`!paging_mode_hap(d)` was mistakenly replaced with `paging_mode_shadow(d)` by commit `dcca45531f`). `is_hardware_domain(d)` is `false` for PV domUs / stub domains and `nestedhvm_enabled(d)` is `false`. Lines 150 and 153 read and write `d->arch.hvm.vmx.exec_sp`, accessing the `struct hvm_domain hvm` union member of `struct arch_domain` (`xen/arch/x86/include/asm/domain.h:343-346`) on a PV domain (`struct pv_domain` is smaller than the offset of `hvm.vmx.exec_sp`, so the byte starts zeroed).
- **NULL function pointer dereference / host hypervisor crash (`shown`):** Because `d->arch.hvm.vmx.exec_sp` starts at `0` (`false`), writing `val = 1` (`exec-sp=1`) bypasses line 150, sets `exec_sp = 1`, and calls `p2m_change_entry_type_global(d, p2m_ram_rw, p2m_ram_rw)` (`vmcs.c:154`). For a PV domain, `p2m_init_hostp2m()` allocated a zeroed `d->arch.p2m` via `xzalloc(struct p2m_domain)`, and `p2m_initialise()` returned early at `p2m-basic.c:37-38` without calling `ept_p2m_init()` or `p2m_pt_init()`, leaving `d->arch.p2m->change_entry_type_global == NULL`. `change_entry_type_global()` (`p2m.c:83`) calls this NULL pointer directly in ring 0, crashing the host hypervisor.

### Preconditions under Qubes defaults
- Requires trusted dom0 (`is_control_domain`, enforced by `xsm_hypfs_op(XSM_PRIV)` at `xen/common/hypfs.c:687` with `CONFIG_XSM` disabled) to write `exec-sp=1` to hypfs `/params/ept` (e.g. via `xenhypfs write /params/ept exec-sp=1`).
- Requires an Intel VMX host with EPT and 2 MB or 1 GB HAP superpages (`vmcs.c:117-119`), `CONFIG_HYPFS=y`, and at least one running non-hardware PV domain (present by default in Qubes OS whenever any HVM qube such as `sys-net` or `sys-usb` runs with a PV64 Linux stub domain).
- Cannot be triggered directly by an untrusted HVM/PVH qube, stub domain, or driver domain because `do_hypfs_op()` rejects non-control domains with `-EPERM` before parsing any input.

### Decisive observation for a lab test
On a Qubes 4.4 / Xen 4.22 Intel host with at least one running PV stub domain (e.g., an HVM qube with `linux-stubdom`), observe a dom0 hypfs runtime write of `exec-sp=1` to `/params/ept`: before a fix (`if ( !paging_mode_hap(d) )`), Xen faults with a NULL instruction pointer (`RIP: 0000000000000000`) inside `change_entry_type_global()` called from `parse_ept_param_runtime()` and panics the host; after restoring `!paging_mode_hap(d)`, the write succeeds and skips PV domains without crashing.

### Duplicate search
- Newest upstream `/srv/qubes-lab/repos/xen` (`HEAD = 119f9b8f47`): **unfixed**. `xen/arch/x86/hvm/vmx/vmcs.c:138` still has `if ( paging_mode_shadow(d) )`. Introduced by commit `dcca45531f708cec1207fa4a309ab10802edec83` ("x86/paging: replace !paging_mode_hap() with paging_mode_shadow()", 2025-11-20), which incorrectly assumed `!paging_mode_hap(d)` always meant `paging_mode_shadow(d)` despite the comment `/* PV, or HVM Shadow domain? Not applicable. */` directly above line 138.
- `xsa-history.tsv`: XSA-304 (`59e89cdabc71`) introduced `opt_ept_exec_sp`, not this regression; no XSA covers this crash.
- Tracker `/srv/qubes-lab/tracker`: grep for `parse_ept_param_runtime` found only `XEN-WAVE-SETUP-20261219` function lists and `EXP-U56` diff listings (`changed-functions.tsv` / `vmx.diff`); no advisory or existing finding covers this defect.

### Comparison with r43
`r43` (`/srv/lanes/xenwave/trees/r43/xen/arch/x86/hvm/vmx/vmcs.c:136`) does **not** have this bug: it retains the original `if ( !paging_mode_hap(d) ) continue;`. This is a regression in Xen 4.22 (`r44`) and upstream `HEAD`.

### Variants
- `xenidx.py similar r44:xen/arch/x86/hvm/vmx/vmcs.c:parse_ept_param_runtime -k 10`: checked `update_ept_param` (`vmcs.c:96`), `parse_ept_param` (`vmcs.c:67`), `init_ept_param` (`vmcs.c:103`), `vmx_vcpu_update_eptp` (`vmx.c:2447`), `nvmx_ept_enabled` (`vvmx.c:214`), `ept_p2m_init` (`p2m-ept.c:1444`), `vmx_domain_update_eptp` (`vmcs.c:1788`), `parse_smep_param` (`setup.c:191`), `vmx_init_vmcs_config` (`vmcs.c:261`) — none iterate `for_each_domain` with `paging_mode_shadow(d)`.
- `xenidx.py query --tree r44 "for_each_domain skipping paging_mode_shadow and accessing hvm p2m" -k 10`: checked `pvh_init_p2m`, `pvh_populate_p2m`, `p2m_final_teardown`, `p2m_initialise`, `p2m_get_nestedp2m`, `p2m_get_p2m`, `paging_domctl`, `do_paging_domctl_cont` — none exhibit the same bug.
- Also inspected all other 7 files changed by commit `dcca45531f` (`vmce.c:528`, `hvm/domain.c:287`, `hvm.c:2317,2368,2422,3966,4240`, `svm.c`, `nestedsvm.c`, `vmx.c`, `p2m-ept.c:1270`): `vmce.c:528` explicitly checks `!is_hvm_domain(d)` first, and the HVM/EPT/SVM/VMX paths only run on HVM/PVH domains; only `parse_ept_param_runtime` (`vmcs.c:138`) iterates all domains including PV domains.

### Optional features, modes, and parameters
- `CONFIG_HYPFS`: enabled (`CONFIG_HYPFS=y`, `CONFIG_HYPFS_CONFIG=y`) in `/srv/qubes-lab/repos/qubes-vmm-xen/config:77-78` and `/srv/lanes/xenwave/trees/r44/xen/.config`; guest cannot change it.
- `CONFIG_SHADOW_PAGING`: disabled (`# CONFIG_SHADOW_PAGING is not set`) in `/srv/qubes-lab/repos/qubes-vmm-xen/config:28`; guest cannot change it.
- Boot `ept=exec-sp`: enabled in `/srv/qubes-lab/repos/qubes-vmm-xen/config:105` (`CONFIG_CMDLINE="ept=exec-sp spec-ctrl=unpriv-mmio"`); runtime changes require dom0 `XSM_PRIV`; guest cannot change it.
- PV64 Linux stub domain (`linux-stubdom`): enabled by default for HVM qubes in `/srv/qubes-lab/repos/qubes-core-admin/templates/libvirt/xen.xml:195-202` (`vm.features.check_with_template('linux-stubdom', True)`); guest cannot change it.

### Ratings
- `defect: high` — Unambiguous regression in `r44` and upstream `HEAD` causing union confusion and an immediate NULL function pointer call / host panic whenever dom0 writes `exec-sp=1` to `/params/ept` with a non-hardware PV domain present.
- `trigger under Qubes defaults: low` — Not a security issue under the threat model because `do_hypfs_op()` enforces `xsm_hypfs_op(XSM_PRIV)` (dom0-only); no untrusted qube, stub domain, or driver domain can invoke `parse_ept_param_runtime()`.

---

## LEAD X44-0056-02 | xen/arch/x86/hvm/vmx/vmcs.c:997 | vmx_msr_is_intercepted lacks array_index_nospec before test_bit on guest MSR index

### Path from attacker to line
- L2 nested VMX guest executes `RDMSR` or `WRMSR` with arbitrary 32-bit `ECX` (`regs->ecx`).
- `vmx_vmexit_handler()` (`xen/arch/x86/hvm/vmx/vmx.c`) -> `nvmx_n2_vmexit_handler()` (`xen/arch/x86/hvm/vmx/vvmx.c:2503-2517`), when `nestedhvm_enabled(d)` is true and L1 enables `CPU_BASED_ACTIVATE_MSR_BITMAP` with a mapped `nvmx->msrbitmap`.
- `vvmx.c:2515`: calls `vmx_msr_is_intercepted(nvmx->msrbitmap, regs->ecx, exit_reason == EXIT_REASON_MSR_WRITE)`.
- `vmx_msr_is_intercepted()` (`xen/arch/x86/hvm/vmx/vmcs.c:993-1005`) executes `test_bit(msr, ...)` at line 997 without `array_index_nospec()`.

### What the attacker controls and what goes wrong
If nested virtualization is enabled, the L2 guest directly controls the 32-bit `msr` argument (`regs->ecx`) and the boolean `is_write` (`RDMSR` vs `WRMSR`).

In `xen/arch/x86/hvm/vmx/vmcs.c:993-1005`:
```c
bool vmx_msr_is_intercepted(struct vmx_msr_bitmap *msr_bitmap,
                            unsigned int msr, bool is_write)
{
    if ( msr <= 0x1fff )
        return test_bit(msr, is_write ? msr_bitmap->write_low
                                      : msr_bitmap->read_low);
    else if ( (msr >= 0xc0000000U) && (msr <= 0xc0001fffU) )
        return test_bit(msr & 0x1fff, is_write ? msr_bitmap->write_high
                                               : msr_bitmap->read_high);
    else
        /* MSRs outside the bitmap ranges are always intercepted. */
        return true;
}
```

In `xen/arch/x86/include/asm/bitops.h:281-291`:
```c
static inline int variable_test_bit(int nr, const volatile void *addr)
{
    int oldbit;

    asm volatile ( "btl %[nr], %[addr]\n\t"
                   ASM_FLAG_OUT(, "sbbl %[old], %[old]\n\t")
                   : [old] ASM_FLAG_OUT("=@ccc", "=r") (oldbit)
                   : [addr] "m" (CONST_ADDR), [nr] "Ir" (nr) : "memory" );

    return oldbit;
}
```

Consequences:
- **Unmasked speculative out-of-bounds bit load (`shown`):** In the `else if` branch (`vmcs.c:1000`), `msr & 0x1fff` branchlessly constrains the bit index to `[0, 0x1fff]`. In the first branch (`vmcs.c:996-998`), `msr` is checked only with a conditional branch `if ( msr <= 0x1fff )` and passed directly to `test_bit(msr, ...)` (`btl %[nr], %[addr]`) without `array_index_nospec(msr, 0x2000)` (or `msr & 0x1fff`). Under branch misprediction, `btl` with a guest-controlled 32-bit signed `nr` speculatively loads a bit at an arbitrary signed offset of up to +/-256 MiB from `msr_bitmap->{read,write}_low` in Xen's global domain-page map (`nvmx->msrbitmap`), whereas Xen's own `vlapic.c:684` explicitly guards `test_bit(reg, ...)` with `array_index_nospec()`, and AMD SVM's equivalent `nsvm_vmcb_guest_intercepts_msr()` (`nestedsvm.c:788`) unconditionally masks `msr &= 0x1fff` before `test_bit()`.
- **Potential Spectre v1 hypervisor memory disclosure under nested VMX (`inferred`):** Because `nvmx_n2_vmexit_handler()` stores the returned bit into `nvcpu->nv_vmexit_pending` (`vvmx.c:2514`), subsequent branches on `nv_vmexit_pending` depend on the speculatively read bit. Architecturally, no out-of-bounds access occurs because `msr <= 0x1fff` holds on the non-speculative path.

### Preconditions under Qubes defaults
- Requires nested virtualization (`XEN_DOMCTL_CDF_nested_virt`) enabled for the attacking domain, Intel VMX hardware, and an L1 guest running an L2 guest with `CPU_BASED_ACTIVATE_MSR_BITMAP` enabled.
- Under Qubes OS defaults, nested virtualization is explicitly disabled for all qubes and cannot be enabled by any guest, stub domain, or driver domain.

### Decisive observation for a lab test
Inspect the compiled disassembly of `vmx_msr_is_intercepted` in `xen-syms`: confirm that the `msr <= 0x1fff` branch executes `bt` with the raw `esi` (`msr`) register without a `cmov`/`sbb` `array_index_nospec` mask or `and $0x1fff, %esi`, whereas the `0xc0000000..0xc0001fff` branch masks `msr` with `0x1fff` before `bt`. (Not triggerable under Qubes defaults because nested VMX is disabled.)

### Duplicate search
- Newest upstream `/srv/qubes-lab/repos/xen` (`HEAD = 119f9b8f47`): **unfixed**. Lines 993–1005 are unchanged since `ee7bab79123` (2023-10-19, MISRA `U` suffix) and `4da2fe19232` (2017-07-18).
- `xsa-history.tsv`: no XSA touched `vmx_msr_is_intercepted`.
- Tracker `/srv/qubes-lab/tracker`: grep for `vmx_msr_is_intercepted` found only `XEN-WAVE-SETUP-20261219` function lists; no prior finding exists.

### Comparison with r43
`r43` (`/srv/lanes/xenwave/trees/r43/xen/arch/x86/hvm/vmx/vmcs.c:991-1003`) has the **exact same code** (missing `array_index_nospec` / `& 0x1fff` on the `msr <= 0x1fff` branch).

### Variants
- `xenidx.py similar r44:xen/arch/x86/hvm/vmx/vmcs.c:vmx_msr_is_intercepted -k 10`:
  - `vmx_set_msr_intercept` (`vmcs.c:965`) and `vmx_clear_msr_intercept` (`vmcs.c:933`): same range check structure, but callers pass only Xen-fixed MSR constants / static LBR tables, not raw guest `regs->ecx`.
  - `nsvm_vmcb_guest_intercepts_msr` (`xen/arch/x86/hvm/svm/nestedsvm.c:776-801`): **not vulnerable** — line 788 masks `msr &= 0x1fff;` unconditionally before `test_bit()`.
  - `svm_intercept_msr` (`svm.c:234`), `vmx_enable_msr_interception` (`vmx.c:2436`), `svm_enable_msr_interception` (`svm.c:255`): dom0/Xen-internal MSR values only.
- `xenidx.py query --tree r44 "test_bit on guest MSR index in MSR bitmap without array_index_nospec" -k 10`:
  - `monitor_bitmap_for_msr` (`xen/arch/x86/monitor.c:45-69`) + `monitored_msr` (`xen/arch/x86/monitor.c:113-126`): **same variant pattern** — `case 0 ... 0x1fffU:` returns `d->arch.monitor.msr_bitmap->low` without `*msr &= 0x1fff` or `array_index_nospec`, and `monitored_msr()` calls `test_bit(msr, bitmap)` on guest `regs->ecx` from `hvm_msr_write_intercept()` (`hvm.c:3652`), though `d->arch.monitor.msr_bitmap` is NULL unless vm_event MSR monitoring is enabled (off by default in Qubes).
  - `svm_msrbit` (`svm.c:217`): returns base pointer only; caller `nsvm_vmcb_guest_intercepts_msr` masks `msr &= 0x1fff`.

### Optional features, modes, and parameters
- Nested virtualization (`nestedhvm` / `XEN_DOMCTL_CDF_nested_virt`): disabled by default in Qubes OS — `/srv/qubes-lab/repos/qubes-core-admin/templates/libvirt/xen.xml:25-27` explicitly sets `<feature name='vmx' policy='disable'/>` and `<feature name='svm' policy='disable'/>` (`<!-- disable nested HVM -->`). Also not security-supported by Xen upstream. Guests cannot enable it.

### Ratings
- `defect: medium` — Clear missing Spectre v1 mitigation (`array_index_nospec` or `& 0x1fff`) on a guest-controlled bit index passed to `btl`, inconsistent with both the adjacent `else if` branch, `vlapic.c:684`, and AMD SVM's `nsvm_vmcb_guest_intercepts_msr()`.
- `trigger under Qubes defaults: low` — Unreachable under Qubes OS defaults because nested virtualization is disabled for all qubes and cannot be enabled by an untrusted domain.

---

## LEAD X44-0056-03 | xen/arch/x86/hvm/vmx/vmcs.c:1455 | vmx_find_msr checks ent < start + total instead of start + subend, crossing into VMX_MSR_GUEST_LOADONLY

### Path from attacker to line
- HVM or PVH qube executes `RDMSR` or `WRMSR` with arbitrary 32-bit `ECX` (`msr`).
- `vmx_vmexit_handler()` (`xen/arch/x86/hvm/vmx/vmx.c:4632,4647`) -> `hvm_msr_read_intercept()` (`xen/arch/x86/hvm/hvm.c:3529,3628`) or `hvm_msr_write_intercept()` (`xen/arch/x86/hvm/hvm.c:3642,3757`).
- For MSRs not handled by `guest_rdmsr()`/`guest_wrmsr()` or `hvm.c`, dispatches to `vmx_msr_read_intercept()` (`vmx.c:3519` -> `vmx_read_guest_msr(curr, msr, msr_content)`) or `vmx_msr_write_intercept()` (`vmx.c:3830` -> `vmx_write_guest_msr(v, msr, msr_content)`).
- `vmx_read_guest_msr()` / `vmx_write_guest_msr()` (`xen/arch/x86/include/asm/hvm/vmx/vmcs.h:676,709`) -> `vmx_find_msr(v, msr, VMX_MSR_GUEST)` (`xen/arch/x86/hvm/vmx/vmcs.c:1419-1459`).

### What the attacker controls and what goes wrong
Any HVM or PVH qube directly controls the 32-bit `msr` value (and 64-bit write value `msr_content`) for any MSR not intercepted earlier in `guest_rdmsr()`/`guest_wrmsr()`/`hvm.c`.

In `xen/arch/x86/hvm/vmx/vmcs.c:1419-1459`:
```c
struct vmx_msr_entry *vmx_find_msr(const struct vcpu *v, uint32_t msr,
                                   enum vmx_msr_list_type type)
{
    const struct vmx_vcpu *vmx = &v->arch.hvm.vmx;
    struct vmx_msr_entry *start = NULL, *ent, *end;
    unsigned int substart = 0, subend = vmx->msr_save_count;
    unsigned int total = vmx->msr_load_count;

    ASSERT(v == current || !vcpu_runnable(v));

    switch ( type )
    {
    case VMX_MSR_HOST:
        start    = vmx->host_msr_area;
        subend   = vmx->host_msr_count;
        total    = subend;
        break;

    case VMX_MSR_GUEST:
        start    = vmx->msr_area;
        break;

    case VMX_MSR_GUEST_LOADONLY:
        start    = vmx->msr_area;
        substart = subend;
        subend   = total;
        break;

    default:
        ASSERT_UNREACHABLE();
        break;
    }

    if ( !start )
        return NULL;

    end = start + total;
    ent = locate_msr_entry(start + substart, start + subend, msr);

    return ((ent < end) && (ent->index == msr)) ? ent : NULL;
}
```

`vmx->msr_area` holds two contiguous sorted sublists in a single page:
1. `[0, vmx->msr_save_count)`: `VMX_MSR_GUEST` entries (saved on VM exit, loaded on VM entry).
2. `[vmx->msr_save_count, vmx->msr_load_count)`: `VMX_MSR_GUEST_LOADONLY` entries (loaded on VM entry only, e.g., `MSR_FLUSH_CMD` `0x10b` added by `construct_vmcs()` at `vmcs.c:1380-1382` when `opt_l1d_flush && paging_mode_hap(d)`).

Consequences:
- **Out-of-sublist dereference (`shown`):** For `type == VMX_MSR_GUEST`, `locate_msr_entry()` searches `[start, start + subend)`. When `msr` is not in `[0, subend)` and is greater than all entries in `[0, subend)` (or `msr_save_count == 0`), `locate_msr_entry()` returns `ent = start + subend`. Line 1455 sets `end = start + total` (`msr_load_count`) instead of `start + subend` (`msr_save_count`). Whenever any `VMX_MSR_GUEST_LOADONLY` entry exists (`subend < total`), `ent < end` is `true`, so line 1458 reads `start[subend].index` (the first entry of `VMX_MSR_GUEST_LOADONLY`), violating sublist bounds (the read stays within the allocated 4 KB `msr_area` page, so it does not fault).
- **Wrong cross-sublist match (`shown`):** If `msr == start[subend].index`, `vmx_find_msr(v, msr, VMX_MSR_GUEST)` returns the `VMX_MSR_GUEST_LOADONLY` entry as if it were a `VMX_MSR_GUEST` entry. Via `vmx_write_guest_msr()`, a caller passing that MSR would overwrite the load-only entry's `.data` field (for example, corrupting a Xen-managed VM-entry MSR value).
- **Current Qubes/r44 mitigation (`shown`):** In r44, only two MSRs are ever inserted with `VMX_MSR_GUEST_LOADONLY`: `MSR_FLUSH_CMD` (`0x10b`, `vmcs.c:1381`) and `MSR_EFER` (`0xc0000080`, `vmx.c:1951` when `!cpu_has_vmx_efer`). Both are intercepted before reaching `vmx_msr_read_intercept()`/`vmx_msr_write_intercept()` (`MSR_FLUSH_CMD` in `guest_rdmsr`/`guest_wrmsr` at `xen/arch/x86/msr.c:131,508`; `MSR_EFER` in `hvm_msr_read_intercept`/`hvm_msr_write_intercept` at `xen/arch/x86/hvm/hvm.c:3548,3682`). Thus, while an HVM/PVH guest on an L1TF-mitigated Intel host triggers the out-of-sublist read of `start[subend].index` on any unhandled `RDMSR`/`WRMSR` with `msr > max(VMX_MSR_GUEST)`, no guest can currently make `ent->index == msr` match.
- **Same bug in adjacent functions `vmx_add_msr` and `vmx_del_msr` (`shown`):** Outside this chunk, `vmx_add_msr()` (`vmcs.c:1529-1533`) and `vmx_del_msr()` (`vmcs.c:1608-1612`) use the exact same flawed check against `end = start + total` instead of `start + subend`. In `vmx_del_msr(v, msr, VMX_MSR_GUEST)`, matching `start[subend]` when `msr_save_count == 0` would decrement `vmx->msr_save_count` from `0` to `UINT_MAX` (`0xffffffff`) and write `0xffffffff` to `VM_EXIT_MSR_STORE_COUNT`.

### Preconditions under Qubes defaults
- Reaching the out-of-sublist read of `start[subend].index` requires any HVM or PVH qube on an Intel host where `opt_l1d_flush` is enabled (`cpu_has_bug_l1tf && !cpu_has_skip_l1dfl && boot_cpu_has(X86_FEATURE_L1D_FLUSH)` in `xen/arch/x86/spec_ctrl.c:2181-2184`), so `construct_vmcs()` installs `MSR_FLUSH_CMD` in `VMX_MSR_GUEST_LOADONLY` (`msr_load_count > msr_save_count`).
- Reaching an erroneous match (`ent->index == msr`) is **not currently possible** by an untrusted guest in r44 because both current `VMX_MSR_GUEST_LOADONLY` MSRs (`MSR_FLUSH_CMD`, `MSR_EFER`) are caught before `vmx_msr_read_intercept()`/`vmx_msr_write_intercept()`. Any future `VMX_MSR_GUEST_LOADONLY` MSR not caught earlier in `msr.c`/`hvm.c` would immediately become guest-readable and guest-writable via `vmx_msr_{read,write}_intercept()`.

### Decisive observation for a lab test
In a unit or instrumented hypervisor test with `vmx->msr_save_count == 0`, `vmx->msr_load_count == 1`, and `vmx->msr_area[0] = { .index = MSR_FLUSH_CMD, .data = FLUSH_CMD_L1D }`: calling `vmx_find_msr(v, MSR_FLUSH_CMD, VMX_MSR_GUEST)` returns `&vmx->msr_area[0]` (non-NULL) instead of `NULL`, and `vmx_write_guest_msr(v, MSR_FLUSH_CMD, 0)` returns `0` and overwrites `msr_area[0].data` to `0`. Fixing line 1455 to `end = start + subend;` causes `vmx_find_msr(v, MSR_FLUSH_CMD, VMX_MSR_GUEST)` to return `NULL` and `vmx_write_guest_msr()` to return `-ESRCH`.

### Duplicate search
- Newest upstream `/srv/qubes-lab/repos/xen` (`HEAD = 119f9b8f47`): **unfixed**. `vmcs.c:1455-1458` is unchanged since commit `4d94828cf11` (2018-05-07, Andrew Cooper, introducing `VMX_MSR_GUEST_LOADONLY`).
- `xsa-history.tsv`: XSA-273 (`3bd36952dab6`) added the `MSR_FLUSH_CMD` `VMX_MSR_GUEST_LOADONLY` entry; no XSA fixes this `subend`/`total` boundary bug.
- Tracker `/srv/qubes-lab/tracker`: grep for `vmx_find_msr`, `vmx_add_msr`, and `vmx_del_msr` found only `XEN-WAVE-SETUP-20261219` lists, `EXP-U56` diff summaries, and `XF44-0028` vPMU notes; no prior finding covers this bug.

### Comparison with r43
`r43` (`/srv/lanes/xenwave/trees/r43/xen/arch/x86/hvm/vmx/vmcs.c:1456-1459`) has the **exact same bug** (`end = start + total;` compared against `locate_msr_entry(start + substart, start + subend, msr)`).

### Variants
- `xenidx.py similar r44:xen/arch/x86/hvm/vmx/vmcs.c:vmx_find_msr -k 10`:
  - `vmx_add_msr` (`xen/arch/x86/hvm/vmx/vmcs.c:1529-1533`, chunk X44-0057): **exact same bug** — sets `end = start + total; ent = locate_msr_entry(start + substart, start + subend, msr);` and checks `if ( (ent < end) && (ent->index == msr) ) goto found;`, which would wrongly match and overwrite `start[subend]` in `VMX_MSR_GUEST_LOADONLY` instead of inserting into `VMX_MSR_GUEST`.
  - `vmx_del_msr` (`xen/arch/x86/hvm/vmx/vmcs.c:1608-1612`, chunk X44-0057): **exact same bug (worse impact)** — checks `if ( (ent == end) || (ent->index != msr) ) return -ESRCH;` with `end = start + total`, which would delete `start[subend]` from `VMX_MSR_GUEST_LOADONLY` while decrementing `vmx->msr_save_count` (underflowing to `UINT_MAX` if `msr_save_count == 0`).
  - `locate_msr_entry` (`vmcs.c:1401-1417`): clean (caller-supplied bounds).
  - `vmx_read_guest_msr`, `vmx_write_guest_msr`, `vmx_read_guest_loadonly_msr`, `vmx_add_guest_msr` (`vmcs.h`): thin wrappers around `vmx_find_msr`/`vmx_add_msr`.
- `xenidx.py query --tree r44 "binary search VMX MSR list entry comparing against total instead of sublist end" -k 10`:
  - Confirmed `vmx_find_msr`, `vmx_add_msr`, and `vmx_del_msr` are the only three functions implementing this split-list search; `msixtbl_find_entry` (`vmsi.c:187`) is a linked-list traversal with no sublist split.

### Optional features, modes, and parameters
- `opt_l1d_flush` (`spec-ctrl=l1d-flush`): defaults to `-1` in `xen/arch/x86/spec_ctrl.c:64` and resolves to `cpu_has_bug_l1tf && !cpu_has_skip_l1dfl` when `boot_cpu_has(X86_FEATURE_L1D_FLUSH)` (`spec_ctrl.c:2181-2184`). Qubes OS does not override `l1d-flush` in `/srv/qubes-lab/repos/qubes-vmm-xen/config:105` (`CONFIG_CMDLINE="ept=exec-sp spec-ctrl=unpriv-mmio"`), so it is ON by default on L1TF-affected Intel CPUs and OFF on newer L1TF-immune Intel CPUs. Guests cannot change it.
- HVM / PVH domains with HAP (EPT): default for all Qubes AppVMs (PVH) and HVM qubes (`qubes-core-admin/templates/libvirt/xen.xml:38-55`).

### Ratings
- `defect: high` — Clear sublist-boundary logic bug in `vmx_find_msr` (and identically in `vmx_add_msr` and `vmx_del_msr`) violating separation between `VMX_MSR_GUEST` and `VMX_MSR_GUEST_LOADONLY` in `vmx->msr_area`.
- `trigger under Qubes defaults: low` — While an HVM/PVH guest on an L1TF-mitigated Intel CPU reaches the out-of-sublist index read on unhandled RDMSR/WRMSR, the read stays in-bounds of the allocated `msr_area` page and no guest can currently match `ent->index == msr` because both existing `VMX_MSR_GUEST_LOADONLY` MSRs (`MSR_FLUSH_CMD`, `MSR_EFER`) are handled before reaching `vmx_msr_{read,write}_intercept()`.

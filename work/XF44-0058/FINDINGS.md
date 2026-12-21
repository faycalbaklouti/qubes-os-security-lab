# Findings — X44-0058 (`xen/arch/x86/hvm/vmx/vmx.c:1-1475`)

## LEAD X44-0058-01 | xen/arch/x86/hvm/vmx/vmx.c:121 | Double insertion into per-CPU `vmx_pi_blocking` list via multicall `SCHEDOP_poll` corrupts host list (crash / UAF)

### Entry point and call chain
1. HVM or PVH guest kernel (CPL 0) with a passed-through PCI device invokes `HYPERVISOR_multicall(call_list, nr_calls >= 2)` (64-bit or 32-bit compat; `xen/include/hypercall-defs.c:245`).
2. `hvm_hypercall()` (`xen/arch/x86/hvm/hypercall.c:163` / `:175`) -> `do_multicall()` (`xen/common/multicall.c:36`, or `compat_multicall` in `xen/common/compat/multicall.c`).
3. Loop iteration `i = 0` (`xen/common/multicall.c:54-67`): `arch_do_multicall_call()` -> `hvm_do_multicall_call()` (`xen/arch/x86/hvm/hypercall.c:198-218`) -> `call_handlers_hvm64/32(__HYPERVISOR_sched_op, SCHEDOP_poll, &sp)`.
4. `do_sched_op()` (`xen/common/sched/core.c:1961-1971`) -> `do_poll()` (`xen/common/sched/core.c:1449-1521`).
5. `do_poll()` calls `arch_vcpu_block(v)` (`xen/common/sched/core.c:1468`) -> `d->arch.hvm.pi_ops.vcpu_block(v)` (`xen/arch/x86/include/asm/hvm/hvm.h:815-819`) -> `vmx_vcpu_block(v)` (`xen/arch/x86/hvm/vmx/vmx.c:101-133`), installed by `vmx_pi_hooks_assign()` (`vmx.c:348`) when `iommu_intpost` is enabled and a PCI device is assigned (`xen/drivers/passthrough/vtd/iommu.c:2766`).
6. `do_poll()` takes an early `goto out;` at `xen/common/sched/core.c:1494` (`__copy_from_guest_offset` `-EFAULT`) or `:1501` (`evtchn_port_poll` returns `-EINVAL` on an unbound/invalid port, or `> 0` with guest events masked), clearing `_VPF_blocked` without raising `SCHEDULE_SOFTIRQ` and without removing `v` from `per_cpu(vmx_pi_blocking, v->processor).list`.
7. `hvm_do_multicall_call()` returns `mc_continue` (`xen/arch/x86/hvm/hypercall.c:217`). On iteration `i = 1`, `hypercall_preempt_check()` (`xen/common/multicall.c:56`, `xen/include/xen/sched.h:954`) is false when no softirq or deliverable guest event is pending.
8. Iteration `i = 1` invokes a second `SCHEDOP_poll` (or `SCHEDOP_block`) -> `arch_vcpu_block(v)` -> `vmx_vcpu_block(v)` (`vmx.c:101`) without any intervening VM entry (`vmx_vmenter_helper` -> `vmx_pi_do_resume` at `vmx.c:4944-4945`).

### What the attacker controls and what goes wrong
The guest controls the multicall entry list (`call_list`) and the `struct sched_poll` parameters (`nr_ports = 1` with an invalid/unbound port number or unmapped `ports` guest address).

In `xen/common/sched/core.c:1464-1521`:
```c
    set_bit(_VPF_blocked, &v->pause_flags);
    v->poll_evtchn = -1;
    set_bit(v->vcpu_id, d->poll_mask);

    arch_vcpu_block(v);
...
    for ( i = 0; i < sched_poll->nr_ports; i++ )
    {
        rc = -EFAULT;
        if ( __copy_from_guest_offset(&port, sched_poll->ports, i, 1) )
            goto out;

        rc = evtchn_port_poll(d, port);
        if ( rc )
        {
            if ( rc > 0 )
                rc = 0;
            goto out;
        }
    }
...
 out:
    v->poll_evtchn = 0;
    clear_bit(v->vcpu_id, d->poll_mask);
    clear_bit(_VPF_blocked, &v->pause_flags);
    return rc;
```

In `xen/arch/x86/hvm/vmx/vmx.c:101-124`:
```c
static void cf_check vmx_vcpu_block(struct vcpu *v)
{
    unsigned long flags;
    unsigned int dest;
    spinlock_t *old_lock;
    spinlock_t *pi_blocking_list_lock =
		&per_cpu(vmx_pi_blocking, v->processor).lock;
    struct pi_desc *pi_desc = &v->arch.hvm.vmx.pi_desc;

    spin_lock_irqsave(pi_blocking_list_lock, flags);
    old_lock = cmpxchg(&v->arch.hvm.vmx.pi_blocking.lock, NULL,
                       pi_blocking_list_lock);

    /*
     * 'v->arch.hvm.vmx.pi_blocking.lock' should be NULL before
     * being assigned to a new value, since the vCPU is currently
     * running and it cannot be on any blocking list.
     */
    ASSERT(old_lock == NULL);

    list_add_tail(&v->arch.hvm.vmx.pi_blocking.list,
                  &per_cpu(vmx_pi_blocking, v->processor).list);
    spin_unlock_irqrestore(pi_blocking_list_lock, flags);
```

On the second `vmx_vcpu_block(v)` call within the same multicall, `v->arch.hvm.vmx.pi_blocking.lock` is already non-NULL (`pi_blocking_list_lock`) and `v->arch.hvm.vmx.pi_blocking.list` is already at the tail of `per_cpu(vmx_pi_blocking, v->processor).list`. `cmpxchg` returns `old_lock == pi_blocking_list_lock`, `vmx_vcpu_block` does not check `old_lock` in release builds, and `list_add_tail(new, head)` (`xen/include/xen/list.h:65-99`) runs `__list_add(new, new, head)`, setting `new->prev = new` and `new->next = new` while leaving `head->prev = new` and the predecessor's `next = new`.

Consequences:
- **Debug build host assertion crash (`shown`)**: `ASSERT(old_lock == NULL)` at `vmx.c:119` triggers a host `BUG()` immediately.
- **Release build self-loop and dangling poisoned list entry (`shown`)**: Qubes builds with `# CONFIG_DEBUG is not set`, so `ASSERT(old_lock == NULL)` is compiled out. `list_add_tail` creates a self-loop (`new->next = new`, `new->prev = new`) while `head->prev` and the predecessor still point to `new`. When `vmx_vmenter_helper` -> `vmx_pi_do_resume` -> `vmx_pi_unblock_vcpu` subsequently runs `list_del(&v->arch.hvm.vmx.pi_blocking.list)` (`vmx.c:187`), `__list_del(new, new)` fails to unlink `new` from `head`, writes `LIST_POISON1` (`0x00100100`) and `LIST_POISON2` (`0x00200200`) into `new->next`/`new->prev`, and clears `pi_blocking.lock = NULL`.
- **Host crash or hard lockup in hard IRQ context (`shown`)**: The next `pi_wakeup_interrupt()` (`vmx.c:2939`, running in hard IRQ context with `vmx_pi_blocking.lock` held) or `vmx_pi_desc_fixup()` (`vmx.c:220`) traverses `per_cpu(vmx_pi_blocking, cpu).list` via `list_for_each_entry_safe`, either dereferencing `LIST_POISON1` (`0x00100100`) and causing an unhandled hypervisor page fault (if `vmx_pi_unblock_vcpu` already ran) or spinning forever on `new->next == new` with interrupts disabled (if the interrupt arrives before `vmx_pi_unblock_vcpu`).
- **Use-after-free read/write on xenheap `struct vcpu` (`shown` for dangling pointer retention / write on subsequent `list_add_tail`; `inferred` for broader memory corruption)**: If the guest domain exits or is destroyed before `pi_wakeup_interrupt()` faults, `vmx_pi_hooks_deassign` -> `vmx_pi_unblock_vcpu` sees `pi_blocking.lock == NULL` (`vmx.c:175`) and returns without touching the list, leaving `&v->arch.hvm.vmx.pi_blocking.list` linked as `head->prev` after `struct vcpu` is freed. Any subsequent `vmx_vcpu_block` of another domain's vCPU on that pCPU executes `__list_add(other, head->prev, head)`, writing `other` to `freed_vcpu->arch.hvm.vmx.pi_blocking.list.next`.

### Preconditions under Qubes defaults
- Domain type: HVM or PVH domain with at least one PCI device passed through (such as `sys-net` or `sys-usb` on Intel VT-d hardware), executing in guest kernel (CPL 0).
- Config / command line: Requires Intel VT-d posted interrupts enabled (`iommu=intpost` on Xen command line) and hardware supporting VT-d posted interrupts + VMX posted interrupts. Under Qubes OS defaults, `iommu_intpost` is **off** (see optional features below).
- XSM: None (`HYPERVISOR_multicall` and `SCHEDOP_poll` are unprivileged guest hypercalls under dummy XSM).
- Could not establish: Whether any Qubes deployment documentation or user tuning guides commonly advise adding `iommu=intpost`.

### Decisive observation for a lab test
Boot an Intel VT-d host with `iommu=intpost` (debug or release hypervisor) and assign a PCI device to an HVM guest. From the guest kernel, issue a single `HYPERVISOR_multicall` containing two `SCHEDOP_poll` subcalls that each fail early (e.g. `nr_ports = 1` with an invalid port number, interrupts masked so no guest event is deliverable). In a debug build, observe an immediate host `Assertion 'old_lock == NULL' failed at arch/x86/hvm/vmx/vmx.c:119`. In a release build, observe an unhandled hypervisor page fault at `LIST_POISON1` (`0x00100100`) or hard lockup inside `pi_wakeup_interrupt()` on that pCPU when a posted interrupt fires, or a dangling `vmx_pi_blocking` list entry surviving vCPU resume and domain destruction.

### Duplicate search
- Newest upstream tree (`/srv/qubes-lab/repos/xen`, `dev-qubes` HEAD `119f9b8f47`, Xen 4.23-unstable): `git log -L :vmx_vcpu_block:xen/arch/x86/hvm/vmx/vmx.c` shows the last touch was `b158e72abe` (`x86/hvm: CFI hardening for hvm_funcs`). Lines `101-133` at `119f9b8f47` are identical to `r44` and unfixed.
- `xsa-history.tsv`: None of the 18 XSAs touching `vmx.c` address `vmx_vcpu_block` or `vmx_pi_blocking`.
- Tracker grep (`/srv/qubes-lab/tracker`): Not reported. Notably, `/srv/qubes-lab/tracker/work/XF44-0022/CHECKLIST.md:46` reviewed `do_poll`'s `goto out:` path and assumed `vmx_vmenter_helper` would always run `vmx_pi_do_resume` before any subsequent `arch_vcpu_block`, overlooking `HYPERVISOR_multicall`.

### Comparison with r43
Present and byte-for-byte identical in `r43` (Xen 4.19.6-9): `xen/arch/x86/hvm/vmx/vmx.c:97-129` (`vmx_vcpu_block`) and `xen/common/sched/core.c:1451-1505` (`do_poll`).

### Variants
Ran:
- `xenidx.py similar r44:xen/arch/x86/hvm/vmx/vmx.c:vmx_vcpu_block -k 15`
- `xenidx.py query --tree r44 'add vcpu to per-cpu blocking list without checking if already linked' -k 15`
- `grep -rn 'arch_vcpu_block' r44/xen/`

Hits checked:
- `xen/common/sched/core.c:1421` (`vcpu_block`) and `1449` (`do_poll`): the only two callers of `arch_vcpu_block(v)`. `vcpu_block` only skips blocking when `local_events_need_delivery()` is true (which causes `hypercall_preempt_check()` in `do_multicall` to preempt before the next subcall), whereas `do_poll` takes `goto out:` on `-EFAULT`/`-EINVAL` even when `local_events_need_delivery()` is false; a `SCHEDOP_poll` (early fail) followed by `SCHEDOP_block` in the same multicall also triggers the second `vmx_vcpu_block`.
- `xen/arch/x86/include/asm/hvm/hvm.h:815`, `xen/arch/{arm,ppc,riscv}/include/asm/domain.h`: VMX posted interrupts is the only `arch_vcpu_block` implementation across all architectures (SVM has no `pi_ops.vcpu_block` implementation).
- `xen/common/vm_event.c:126` (`vm_event_wake_blocked`), `xen/common/wait.c:40` (`init_waitqueue_vcpu`), `xen/common/ioreq.c:361` (`ioreq_server_add_vcpu`): none maintain a guest-reenterable per-CPU blocking list via `arch_vcpu_block`.
- `xen/arch/x86/hvm/vmx/vmx.c:156` (`vmx_pi_unblock_vcpu`): has a separate locking defect documented in `X44-0058-02`.

### Optional features and Qubes defaults
- `iommu=intpost` (VT-d posted interrupts): Defaults to `false` in Xen (`xen/drivers/passthrough/x86/iommu.c:58`, `bool __read_mostly iommu_intpost;`). Neither Qubes's hypervisor `.config` (`CONFIG_CMDLINE="ept=exec-sp spec-ctrl=unpriv-mmio"`) nor Qubes's default GRUB Xen command line (`qubes-anaconda/qubesos.conf:56`, `GRUB_CMDLINE_XEN_DEFAULT="console=none dom0_mem=min:1024M dom0_mem=max:4096M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096"`) enables `iommu=intpost`. A guest cannot change it; only dom0 / bootloader can enable it.
- PCI passthrough to an HVM/PVH domain: Enabled by default in Qubes OS for driver domains (`sys-net`, `sys-usb`). Guests cannot assign devices themselves.

### Ratings
- `defect: high` — Deterministic, guest-triggerable doubly-linked-list corruption in `per_cpu(vmx_pi_blocking)` causing host crash/deadlock in hard IRQ context or xenheap `struct vcpu` UAF write in release builds.
- `trigger under Qubes defaults: low` — Unreachable under stock Qubes OS defaults because `iommu=intpost` is off by default and not set in Qubes's Xen command line; triggers deterministically whenever an administrator enables `iommu=intpost` on an Intel host with a driver domain (`sys-net`/`sys-usb`).

---

## LEAD X44-0058-02 | xen/arch/x86/hvm/vmx/vmx.c:184 | `vmx_pi_unblock_vcpu` deletes from a migrated blocking list without holding the new per-CPU lock

### Entry point and call chain
1. Concurrent path A (resuming vCPU or PCI deassign):
   - HVM/PVH vCPU `v` with a passed-through PCI device (when `iommu_intpost` is enabled) was added to pCPU `A`'s `vmx_pi_blocking` list via `vmx_vcpu_block()` (`vmx.c:101`), then woken via a non-PI event (e.g. event channel) and scheduled onto online pCPU `B`.
   - On VM entry on pCPU `B`: `vmx_vmenter_helper()` (`vmx.c:4945`) -> `vmx_pi_do_resume(v)` (`vmx.c:198`) -> `vmx_pi_unblock_vcpu(v)` (`vmx.c:156`).
   - (Alternatively, dom0 PCI device deassignment calls `reassign_device_ownership()` -> `vmx_pi_hooks_deassign()` (`vmx.c:388`) -> `vmx_pi_unblock_vcpu(v)` without holding CPU hotplug exclusion.)
2. Concurrent path B (host CPU offline):
   - dom0 takes pCPU `A` offline via `XEN_SYSCTL_cpu_hotplug` -> `cpu_down(A)` (`xen/common/cpu.c:131-138`).
   - After `stop_machine_run(take_cpu_down, ...)` finishes and other CPUs resume running guests, `cpu_notifier_call_chain(A, CPU_DEAD, ...)` (`xen/common/cpu.c:138`) invokes `cpu_callback()` (`xen/arch/x86/hvm/hvm.c:127`) -> `vmx_cpu_dead(A)` (`xen/arch/x86/hvm/vmx/vmcs.c:715`) -> `vmx_pi_desc_fixup(A)` (`vmx.c:201`).

### What the attacker controls and what goes wrong
An HVM/PVH driver domain (when `iommu_intpost` is enabled) controls blocking/wakeup activity on its vCPUs, while dom0 initiates a live CPU offline (`CPU_DEAD`) on the pCPU where `v` last blocked.

In `xen/arch/x86/hvm/vmx/vmx.c:169-192`:
```c
    pi_blocking_list_lock = v->arch.hvm.vmx.pi_blocking.lock;

    /* Prevent the compiler from eliminating the local variable.*/
    smp_rmb();

    /* The vCPU is not on any blocking list. */
    if ( pi_blocking_list_lock == NULL )
        return;

    spin_lock_irqsave(pi_blocking_list_lock, flags);

    /*
     * v->arch.hvm.vmx.pi_blocking.lock == NULL here means the vCPU
     * was removed from the blocking list while we are acquiring the lock.
     */
    if ( v->arch.hvm.vmx.pi_blocking.lock != NULL )
    {
        ASSERT(v->arch.hvm.vmx.pi_blocking.lock == pi_blocking_list_lock);
        list_del(&v->arch.hvm.vmx.pi_blocking.list);
        v->arch.hvm.vmx.pi_blocking.lock = NULL;
    }

    spin_unlock_irqrestore(pi_blocking_list_lock, flags);
```

And concurrently in `vmx_pi_desc_fixup(unsigned int cpu)` (`xen/arch/x86/hvm/vmx/vmx.c:247-262`):
```c
            new_cpu = cpumask_any(&cpu_online_map);
            new_lock = &per_cpu(vmx_pi_blocking, new_cpu).lock;

            spin_lock(new_lock);

            ASSERT(vmx->pi_blocking.lock == old_lock);

            dest = cpu_physical_id(new_cpu);
            write_atomic(&vmx->pi_desc.ndst,
                         x2apic_enabled ? dest : MASK_INSR(dest, PI_xAPIC_NDST_MASK));

            list_move(&vmx->pi_blocking.list,
                      &per_cpu(vmx_pi_blocking, new_cpu).list);
            vmx->pi_blocking.lock = new_lock;

            spin_unlock(new_lock);
```

`vmx_pi_unblock_vcpu()` assumes `v->arch.hvm.vmx.pi_blocking.lock` can only transition from `pi_blocking_list_lock` to `NULL` while waiting to acquire `pi_blocking_list_lock`. However, `vmx_pi_desc_fixup()` transitions `v->arch.hvm.vmx.pi_blocking.lock` from `old_lock` to a different non-NULL lock (`new_lock`) and moves `v->arch.hvm.vmx.pi_blocking.list` onto `per_cpu(vmx_pi_blocking, new_cpu).list`. After `vmx_pi_desc_fixup()` releases `new_lock` and `old_lock`, `vmx_pi_unblock_vcpu()` acquires `old_lock`, checks only `v->arch.hvm.vmx.pi_blocking.lock != NULL` (which evaluates to true for `new_lock`), and proceeds to `list_del` and `pi_blocking.lock = NULL` without holding `new_lock` (and without retrying with the new lock pointer).

Consequences:
- **Debug build host assertion crash (`shown`)**: `ASSERT(v->arch.hvm.vmx.pi_blocking.lock == pi_blocking_list_lock)` at `vmx.c:186` fails and panics the host.
- **Release build unlocked mutation of `new_cpu`'s `vmx_pi_blocking` list (`shown`)**: In release builds (`# CONFIG_DEBUG is not set`), `ASSERT` is compiled out and `list_del(&v->arch.hvm.vmx.pi_blocking.list)` at `vmx.c:187` plus `pi_blocking.lock = NULL` at `vmx.c:188` execute while holding `old_lock` instead of `new_lock`.
- **Concurrent list corruption / host crash (`inferred`)**: Concurrent `vmx_vcpu_block`, `pi_wakeup_interrupt`, or `vmx_pi_desc_fixup` on `new_cpu` (which synchronize only on `new_lock`) races with the unlocked `list_del`, corrupting `per_cpu(vmx_pi_blocking, new_cpu).list` pointers or leaving inconsistent `pi_blocking.lock` state.

### Preconditions under Qubes defaults
- Domain type: HVM/PVH domain with a passed-through PCI device (e.g. `sys-net`, `sys-usb`).
- Config / command line: Requires `iommu=intpost` (off by default in Xen and Qubes) AND a dom0-initiated live CPU offline (`XEN_SYSCTL_cpu_hotplug` -> `CPU_DEAD`) or canceled CPU bring-up (`CPU_UP_CANCELED`). Note: during host S3 suspend (`xen/arch/x86/acpi/power.c:191-196`), `freeze_domains()` and `scheduler_disable()` run before `disable_nonboot_cpus()`, preventing a race with `vmx_pi_do_resume` during S3.
- XSM: Live CPU hotplug requires `XSM_PRIV` (dom0 only); an untrusted guest cannot trigger `CPU_DEAD` by itself.
- Could not establish: Whether any Qubes management daemon or power-management hook triggers live CPU hot-unplug while domains remain unpaused.

### Decisive observation for a lab test
On an Intel VT-d host booted with `iommu=intpost` and an HVM domain with a passed-through PCI device, repeatedly block and wake vCPUs (via event channels) while dom0 runs live `xen-hptool cpu-offline` / `cpu-online` cycles on the pCPUs. On a debug hypervisor, observe `Assertion 'v->arch.hvm.vmx.pi_blocking.lock == pi_blocking_list_lock' failed at arch/x86/hvm/vmx/vmx.c:186` when `vmx_pi_unblock_vcpu` acquires `old_lock` after `vmx_pi_desc_fixup` migrated the vCPU to `new_lock`.

### Duplicate search
- Newest upstream tree (`/srv/qubes-lab/repos/xen`, `dev-qubes` HEAD `119f9b8f47`, Xen 4.23-unstable): `git log -L :vmx_pi_unblock_vcpu:xen/arch/x86/hvm/vmx/vmx.c` shows the last touch was `342dcb6430` (`x86/hvm: Drop hvm_{vmx,svm} shorthands`). Lines `156-192` at `119f9b8f47` are identical to `r44` and unfixed.
- `xsa-history.tsv`: None of the 18 XSAs touching `vmx.c` address `vmx_pi_unblock_vcpu` or `vmx_pi_desc_fixup`.
- Tracker grep (`/srv/qubes-lab/tracker`): Not reported.

### Comparison with r43
Present and byte-for-byte identical in `r43` (Xen 4.19.6-9): `xen/arch/x86/hvm/vmx/vmx.c:152-188` (`vmx_pi_unblock_vcpu`) and `vmx.c:197-265` (`vmx_pi_desc_fixup`).

### Variants
Ran:
- `xenidx.py similar r44:xen/arch/x86/hvm/vmx/vmx.c:vmx_pi_unblock_vcpu -k 15`
- `xenidx.py query --tree r44 'read per-cpu spinlock pointer locklessly then acquire lock and delete list entry without rechecking lock pointer equality' -k 15`

Hits checked:
- `xen/arch/x86/hvm/vmx/vmx.c:2922` (`pi_wakeup_interrupt`): locks `this_cpu`'s `vmx_pi_blocking.lock` directly and iterates that CPU's own list; cannot hold the wrong lock.
- `xen/arch/x86/hvm/vmx/vmx.c:201` (`vmx_pi_desc_fixup`): holds `old_lock` before reading the list and acquires `new_lock` before moving; serialized by `cpu_hotplug_begin()`.
- `xen/arch/x86/hvm/vpt.c:157-185` (`pt_vcpu_unlock`/`pt_lock`): protects `pt->vcpu` migration with an outer `pt_migrate` rwlock (`_read_lock`), so it does not have this pattern.
- `xen/common/core_parking.c:218` (`core_parking_remove`), `xen/arch/x86/hvm/vmsi.c:610` (`del_msixtbl_entry`): use a single static lock / RCU, not a migrating per-CPU lock pointer.

### Optional features and Qubes defaults
- `iommu=intpost` (VT-d posted interrupts): Defaults to `false` in Xen (`xen/drivers/passthrough/x86/iommu.c:58`) and is not set in Qubes's `xen/.config` or `qubes-anaconda/qubesos.conf:56`. Guests cannot enable it.
- Live host CPU offline (`XEN_SYSCTL_cpu_hotplug`): Off/unused during normal operation; requires dom0 `XSM_PRIV` (guests cannot trigger it). S3 suspend freezes domains before CPU offline (`xen/arch/x86/acpi/power.c:191-196`).

### Ratings
- `defect: medium` — Clear lock-mismatch TOCTOU bug in `vmx_pi_unblock_vcpu` (missing retry loop when `pi_blocking.lock != pi_blocking_list_lock`), guarded only by a debug-only `ASSERT`, allowing unlocked mutation of `new_cpu`'s `vmx_pi_blocking` list.
- `trigger under Qubes defaults: low` — Requires both `iommu=intpost` (off by default in Qubes) and dom0-initiated live CPU offline racing with vCPU resume or PCI deassignment.

# Findings: Chunk X44-0021 (`xen/common/sched/core.c:1-1447`)

## LEAD X44-0021-01 | xen/common/sched/core.c:1429 | vcpu_block() does not undo arch_vcpu_block() on abort, allowing double insertion into per-CPU vmx_pi_blocking list via multicall

### Entry point and call chain
1. Guest in an Intel VMX HVM/PVH driver domain (which has a passed-through PCI device and VT-d posted interrupts active) executes `VMCALL` (`__HYPERVISOR_multicall`, or `compat_multicall` for 32-bit HVM):
   - `xen/arch/x86/hvm/vmx/vmx.c:4613` (`vmx_vmexit_handler` -> `hvm_hypercall`)
   - `xen/arch/x86/hvm/hypercall.c:163` (`call_handlers_hvm64` -> `do_multicall`) or `:175` (`compat_multicall`)
   - `xen/common/multicall.c:54-111` (`do_multicall` loop) -> `xen/arch/x86/hvm/hypercall.c:198-218` (`hvm_do_multicall_call`)
2. Subcall 0 inside `do_multicall` calls `__HYPERVISOR_sched_op` (`SCHEDOP_poll` with a failing port, e.g., an invalid `port` or faulting `ports` pointer; `xen/common/sched/core.c:1969` -> `do_poll` at `core.c:1449-1521`):
   - `core.c:1468` calls `arch_vcpu_block(v)` -> `xen/arch/x86/include/asm/hvm/hvm.h:819` -> `vmx_vcpu_block(v)` (`xen/arch/x86/hvm/vmx/vmx.c:101-133`), which inserts `v->arch.hvm.vmx.pi_blocking.list` onto `per_cpu(vmx_pi_blocking, v->processor).list`, sets `v->arch.hvm.vmx.pi_blocking.lock = pi_blocking_list_lock`, and writes `pi_desc->nv = pi_wakeup_vector`.
   - `core.c:1493` or `:1496` fails (`-EFAULT` / `-EINVAL`) and jumps to `out:` (`core.c:1516-1520`), which clears `v->poll_evtchn`, `d->poll_mask`, and `_VPF_blocked`, and returns without raising `SCHEDULE_SOFTIRQ` and without removing `v` from `vmx_pi_blocking`.
3. Because `do_poll()` did not raise `SCHEDULE_SOFTIRQ` and no event needs delivery (`hypercall_preempt_check()` at `xen/common/multicall.c:56` is false), `do_multicall` does not preempt and immediately dispatches subcall 1 (`__HYPERVISOR_sched_op`, `SCHEDOP_block`):
   - `xen/common/sched/core.c:1921` (`do_sched_op`) -> `vcpu_block_enable_events()` (`core.c:1443-1447`) -> `vcpu_block()` (`core.c:1421-1441`)
   - `core.c:1429` calls `arch_vcpu_block(v)` -> `vmx_vcpu_block(v)` (`xen/arch/x86/hvm/vmx/vmx.c:101-133`) a **second time** before `vmx_vmenter_helper()` (`vmx.c:4944-4945` -> `vmx_pi_do_resume()` -> `vmx_pi_unblock_vcpu()`) has ever run to unlink `v` from `vmx_pi_blocking`.
4. (Secondary path within `vcpu_block()` alone: if `vcpu_block()` is called as subcall 0 when `local_events_need_delivery()` is true, `core.c:1429` inserts `v` into `vmx_pi_blocking` and `core.c:1434` clears `_VPF_blocked` without removing `v` from `vmx_pi_blocking`; in `do_multicall`, `hypercall_preempt_check()` at line 56 normally preempts before subcall 1 when `local_events_need_delivery()` remains true, unless the pending event clears between line 1432 and line 56, e.g., another vCPU clears `evtchn_upcall_pending` or a shared-memory flag, or `vcpu_block()` is invoked after `do_poll()` aborted on error with no pending event as in steps 2-3.)

### What the attacker controls and what goes wrong
The attacker (running in kernel mode inside an HVM or PVH driver domain) controls the `do_multicall` subcall list and `SCHEDOP_poll` / `SCHEDOP_block` arguments.

In `xen/common/sched/core.c:1421-1441`:
```c
void vcpu_block(void)
{
    struct vcpu *v = current;

    set_bit(_VPF_blocked, &v->pause_flags);

    smp_mb__after_atomic();

    arch_vcpu_block(v);

    /* Check for events /after/ blocking: avoids wakeup waiting race. */
    if ( local_events_need_delivery() )
    {
        clear_bit(_VPF_blocked, &v->pause_flags);
    }
    else
    {
        TRACE_TIME(TRC_SCHED_BLOCK, v->domain->domain_id, v->vcpu_id);
        raise_softirq(SCHEDULE_SOFTIRQ);
    }
}
```
And in `xen/arch/x86/hvm/vmx/vmx.c:101-133`:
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

Because neither `vcpu_block()` (on the `local_events_need_delivery()` abort path) nor `do_poll()` (on its `out:` abort path) undoes `arch_vcpu_block(v)`, and `vmx_vcpu_block()` relies solely on `ASSERT(old_lock == NULL)` (compiled out in release builds where `CONFIG_DEBUG` is unset) and does not check whether `v` is already on `vmx_pi_blocking`:

- **Consequence 1 (shown):** On a debug build (`CONFIG_DEBUG=y`), the second `vmx_vcpu_block(v)` call fails `ASSERT(old_lock == NULL)` at `vmx.c:119`, crashing the host immediately.
- **Consequence 2 (shown):** On a release build (Qubes default: `# CONFIG_DEBUG is not set`), `cmpxchg(&v->arch.hvm.vmx.pi_blocking.lock, NULL, ...)` returns the non-NULL existing lock without modifying it, and `list_add_tail(&entry, &head)` executes `__list_add(entry, head->prev, head)` (`xen/include/xen/list.h:65-73,96-99`). When `entry` is already the tail of `head` (i.e., `head->prev == entry`, which holds whenever `entry` was just appended by subcall 0), `__list_add(entry, entry, head)` sets `entry->prev = entry` and `entry->next = entry`, creating a self-loop (`entry->next == entry`) while detaching any prior list entries from `head` if others were present or leaving `head->next = entry` -> `entry->next = entry`.
- **Consequence 3 (shown):** Once `entry->next == entry`, `list_for_each_entry_safe(vmx, tmp, blocked_vcpus, pi_blocking.list)` in `pi_wakeup_interrupt()` (`vmx.c:2939`, running in hard-IRQ context with `per_cpu(vmx_pi_blocking, cpu).lock` held) or `vmx_pi_desc_fixup()` (`vmx.c:220`) loops infinitely on `entry` if `pi_test_on(&vmx->pi_desc)` is false (or if `pi_test_on` is true, `list_del(&entry)` writes `LIST_POISON1`/`LIST_POISON2` to `entry` while `tmp` was preloaded as `entry`, so the next iteration dereferences `LIST_POISON1` (`0x0010010000000000` / non-canonical) in IRQ context and panics the host). Either way, the host hangs under IRQ-disabled spinlock or crashes with a hypervisor page fault / GP fault.
- **Consequence 4 (shown):** Even if `vmx_pi_unblock_vcpu(v)` runs at vmentry before `pi_wakeup_interrupt`, `list_del(&entry)` (`xen/include/xen/list.h:181-188`) executes `__list_del(entry->prev, entry->next)` where both `entry->prev` and `entry->next` equal `entry`, leaving `head->next` and `head->prev` dangling on `entry` (which now has `entry->next = LIST_POISON1` and `entry->prev = LIST_POISON2`). The next `pi_wakeup_interrupt` or `vmx_vcpu_block` on that pCPU then dereferences `LIST_POISON1`/`LIST_POISON2`, crashing the host (or, if `v` is later destroyed and freed, causing a host use-after-free in `vmx_pi_blocking` traversal).

### Preconditions under Qubes defaults
- **Domain type:** HVM or PVH driver domain (such as `sys-net` or `sys-usb`) with at least one PCI device passed through on an Intel VT-x + VT-d host with APICv (`PIN_BASED_POSTED_INTERRUPT`) and VT-d posted interrupts (`cap_intr_post`).
- **Config / boot option (`iommu=intpost`):** `vmx_pi_hooks_assign()` (`xen/arch/x86/hvm/vmx/vmx.c:319`) is gated on `iommu_intpost`, which defaults to `false` in Xen (`xen/drivers/passthrough/x86/iommu.c:58`, `docs/misc/xen-command-line.pandoc:1618-1627`) and is **not** enabled by Qubes OS's default Xen command line (`qubes-anaconda/qubesos.conf:56`, `qubes-vmm-xen/xen.spec.in:769-783`). A guest cannot change `iommu_intpost`. Thus the trigger requires the host administrator to have opted into `iommu=intpost` on the Xen command line.
- **XSM:** Not required; `do_multicall` and `do_sched_op` (`SCHEDOP_block`, `SCHEDOP_poll`) are unprivileged hypercalls available to any HVM/PVH domain (`xen/include/hypercall-defs.c:245,267`).
- **Could not establish:** Whether any Qubes HCL/user guide or specific OEM config enables `iommu=intpost` in practice; in standard Qubes OS repos (`qubes-anaconda`, `qubes-vmm-xen`, `qubes-core-admin`), `iommu=intpost` is not set.

### Decisive observation for a lab test
On an Intel VT-d host booted with `iommu=intpost` (with a PCI device assigned to an HVM/PVH driver domain so `d->arch.hvm.pi_ops.vcpu_block == vmx_vcpu_block`), having a guest kernel issue a single `HYPERVISOR_multicall` containing `[SCHEDOP_poll(invalid_port), SCHEDOP_block]` (or `[SCHEDOP_poll(invalid_port), SCHEDOP_poll(invalid_port)]`) with no pending events should:
- on a debug Xen build: immediately hit `Assertion 'old_lock == NULL' failed at arch/x86/hvm/vmx/vmx.c:119`;
- on a release Xen build: corrupt `per_cpu(vmx_pi_blocking, cpu).list` into a self-loop / poisoned head pointer, causing a hypervisor crash (dereferencing `LIST_POISON1`/`LIST_POISON2`) or hard lockup on the next `pi_wakeup_interrupt` / `vmx_vcpu_block` / `vmx_pi_unblock_vcpu` on that pCPU.

### Duplicate search
- **Newest upstream tree (`/srv/qubes-lab/repos/xen`):** `git log -L :vcpu_block:xen/common/sched/core.c` and `git log -L :vmx_vcpu_block:xen/arch/x86/hvm/vmx/vmx.c` show `vcpu_block` (`core.c:1460-1480` in HEAD) and `vmx_vcpu_block` (`vmx.c:101-133` in HEAD) are identical and unpatched in `dev-qubes` / 4.23-unstable.
- **`xsa-history.tsv`:** None of XSA-9, XSA-221, XSA-342, XSA-343, XSA-453, XSA-492, XSA-499 address `arch_vcpu_block` / `vmx_pi_blocking` re-entry.
- **Tracker (`/srv/qubes-lab/tracker`):** Grepped for `vcpu_block`, `vmx_vcpu_block`, `pi_blocking`; no prior advisory, issue, or proof covers this defect.

### Comparison with r43
`r43` (`xen/common/sched/core.c:1404-1424`) has the exact same `vcpu_block()` code (and identical `do_poll()` and `vmx_vcpu_block()` at `r43/xen/arch/x86/hvm/vmx/vmx.c:97-129`).

### Variants checked
- Ran `xenidx.py similar r44:xen/common/sched/core.c:vcpu_block -k 15` and `xenidx.py query --tree r44 'vcpu block calls arch_vcpu_block then clears blocked flag without undoing hook' -k 15`, plus `grep -rn arch_vcpu_block`:
  - `do_poll()` (`xen/common/sched/core.c:1449-1521`, chunk X44-0022): **same bug / direct accomplice** — calls `arch_vcpu_block(v)` at `core.c:1468`, then on `local_events_need_delivery()`, `__copy_from_guest_offset()` fault, or `evtchn_port_poll()` non-zero return jumps to `out:` (`core.c:1516-1520`) clearing `_VPF_blocked` without undoing `arch_vcpu_block(v)`. Two `SCHEDOP_poll` calls in one `do_multicall` trigger the identical double `vmx_vcpu_block()` without even calling `vcpu_block()`.
  - `vmx_vcpu_block()` (`xen/arch/x86/hvm/vmx/vmx.c:101-133`, chunk X44-0058): lacks a runtime guard when `old_lock != NULL` (uses `ASSERT(old_lock == NULL)` only) and unconditionally executes `list_add_tail()`.
  - `vmx_pi_unblock_vcpu()` / `vmx_pi_do_resume()` (`xen/arch/x86/hvm/vmx/vmx.c:156-199`): only called at `vmx_vmenter_helper()` (`vmx.c:4944-4945`) and `vmx_pi_hooks_deassign()` (`vmx.c:388`), never from `vcpu_block()`/`do_poll()` abort paths or `do_multicall()`.
  - `vcpu_unblock()` (`core.c:1016-1035`), `vcpu_pause()` / `vcpu_unpause()` (`domain.c:1564-1581`), `vm_event_wake_blocked()` (`vm_event.c:126-154`): checked — none call `arch_vcpu_block()`.
  - `vmx_realmode()` (`xen/arch/x86/hvm/vmx/realmode.c:177-203`): loops calling `vmx_realmode_emulate_one()` -> `hvm_hlt()` -> `vcpu_block_enable_events()` -> `vcpu_block()`, bounded by `!softirq_pending()` (`realmode.c:178`) and `!hvm_local_events_need_delivery()` (`emulate.c:2821`); if a pending interrupt appears between `emulate.c:2821` and `core.c:1432`, `vcpu_block()` clears `_VPF_blocked` without raising `SCHEDULE_SOFTIRQ`, and `realmode.c:185` only checks `hvm_local_events_need_delivery()` every 16th emulated instruction — so two consecutive `HLT` instructions in real-mode emulation can also re-enter `vcpu_block()` without hitting `vmx_vmenter_helper()`.

### Optional features / Qubes defaults
- `iommu=intpost` (Xen boot parameter, `xen/drivers/passthrough/x86/iommu.c:58`, `xen/drivers/passthrough/iommu.c:116-117`): **default `false`** in Xen and in Qubes OS (`qubes-anaconda/qubesos.conf:56`, `qubes-vmm-xen/xen.spec.in:769-783`); guest cannot change it.
- Intel VT-d PCI passthrough to HVM/PVH driver domain: **default `true`** for `sys-net` and `sys-usb` in Qubes OS (`qubes-core-admin` assigns PCI devices to HVM driver domains).
- `CONFIG_HVM=y`: enabled in Qubes `xen/.config`.
- `CONFIG_DEBUG`: unset in Qubes `xen/.config` (so `ASSERT(old_lock == NULL)` is compiled out and execution proceeds directly to `list_add_tail()` list corruption).

### Ratings
- `defect: high` — Unconditional `list_add_tail()` of an already-linked node in `vmx_vcpu_block()` reachable from an unprivileged hypercall sequence (`do_multicall` -> `SCHEDOP_poll`/`SCHEDOP_block`) deterministically corrupts a host per-CPU linked list (`vmx_pi_blocking`), leading to host hypervisor crash (`LIST_POISON` dereference) or hard IRQ-context hang (self-loop under spinlock), or `ASSERT` crash in debug builds.
- `trigger under Qubes defaults: low` — Requires `iommu=intpost` on the Xen boot command line, which is disabled by default in both upstream Xen and Qubes OS defaults (`qubes-anaconda/qubesos.conf`), though it is a real, user-configurable Xen option on Intel VT-d systems with PCI passthrough driver domains (`sys-net`/`sys-usb`).

---

## LEAD X44-0021-02 | xen/common/sched/core.c:1054 | sched_unit_move_locked() transfers per-CPU sched_urgent_count using wrong source/destination pCPUs (credit2 cross-runqueue migration and sched-gran > 1)

### Entry point and call chain
Path A (default Qubes scheduler `credit2`, `sched-gran=cpu`, multi-runqueue host, i.e., >16 online pCPUs or multi-socket):
1. Any untrusted HVM/PVH/PV guest vCPU calls `__HYPERVISOR_sched_op(SCHEDOP_poll, ...)` (`xen/common/sched/core.c:1969` -> `do_poll` at `core.c:1464-1512`), setting `VPF_blocked` and `d->poll_mask[v->vcpu_id]` and blocking.
2. When scheduled out, `schedule()` -> `do_schedule()` -> `sched_switch_units()` (`core.c:2243`) -> `vcpu_runstate_change()` (`core.c:272`) -> `vcpu_urgent_count_update()` (`core.c:253-258`) sets `v->is_urgent = 1` and increments `per_cpu(sched_urgent_count, v->processor)` (call this pCPU `P_old`, in runqueue `rqd1`).
3. Alternatively, while the unit is running and polling/about to block, or when `credit2` `balance_load()` (`xen/common/sched/credit2.c:2701-2877`) selects `svc` to move to another runqueue `trqd`:
   - If `svc->flags & CSFLAG_scheduled`: `migrate()` (`credit2.c:2639-2647`) sets `svc->migrate_rqd = trqd`, `_VPF_migrating`, and `__CSFLAG_runq_migrate_request`.
   - When the unit schedules out on `P_old`: `sched_switch_units()` (`core.c:2243`) marks `v->is_urgent = 1` and increments `per_cpu(sched_urgent_count, P_old)`.
   - `sched_context_switched()` (`core.c:2375,2386`) -> `unit_context_saved()` (`core.c:2343`) -> `sched_unit_migrate_finish()` (`core.c:1110-1204`).
4. Inside `sched_unit_migrate_finish()`:
   - `core.c:1156`: `new_cpu = sched_pick_resource(unit_scheduler(unit), unit)->master_cpu` (`csched2_res_pick()` at `credit2.c:2419-2422`) picks `new_cpu` from `trqd->active` and advances `trqd->pick_bias = new_cpu`.
   - `core.c:1194`: calls `sched_unit_move_locked(unit, new_cpu)` (`core.c:1041-1070`).
   - `core.c:1058-1059`: increments `per_cpu(sched_urgent_count, new_cpu)` and decrements `per_cpu(sched_urgent_count, old_cpu)`.
   - `core.c:1067`: calls `sched_migrate(unit_scheduler(unit), unit, new_cpu)` -> `csched2_unit_migrate()` (`credit2.c:2885-2909`).
   - Because `trqd != svc->rqd`, `csched2_unit_migrate()` calls `migrate(ops, svc, trqd, now)` (`credit2.c:2906`), which at `credit2.c:2664-2667` ignores `new_cpu` and calls `sched_set_res(unit, get_sched_res(cpumask_cycle(trqd->pick_bias, ...)))`! Because `trqd->pick_bias` was just set to `new_cpu` at `credit2.c:2422`, `cpumask_cycle(new_cpu, ...)` picks the **next** CPU `P_actual != new_cpu` in `trqd->active` (whenever `trqd` has >= 2 CPUs in the unit's hard affinity) and sets `v->processor = P_actual`.
5. When `v` later wakes up on `P_actual` (or is destroyed), `vcpu_urgent_count_update()` (`core.c:248`) or `sched_destroy_vcpu()` (`core.c:858`) decrements `per_cpu(sched_urgent_count, v->processor)` = `per_cpu(sched_urgent_count, P_actual)` instead of `new_cpu`.

Path B (non-default `sched-gran=core` or `sched-gran=socket` with any scheduler):
1. A guest with >= 2 vCPUs sharing a `sched_unit` (so `v0->processor = C0 = unit->res->master_cpu` and `v1->processor = C1 != C0`) puts `v1` to sleep via `SCHEDOP_poll`, setting `v1->is_urgent = 1` and incrementing `per_cpu(sched_urgent_count, C1)`.
2. Any migration of `unit` through `sched_unit_move_locked(unit, new_cpu)` (via `sched_unit_migrate_finish`, `vcpu_temporary_affinity`, `vcpu_set_affinity`, or `cpu_disable_scheduler`) loops over every vCPU in `unit` (`core.c:1054-1061`), but uses `old_cpu = unit->res->master_cpu` (`C0`) and `new_cpu` (`N0`) for every vCPU instead of `v->processor` (`C1`) and the corresponding sibling CPU (`N1`) of `get_sched_res(new_cpu)->cpus`.
3. `per_cpu(sched_urgent_count, C0)` is wrongly decremented (underflowing to `-1`), `per_cpu(sched_urgent_count, N0)` is wrongly incremented, `per_cpu(sched_urgent_count, C1)` stays leaked at `+1`, and when `v1` wakes on `N1`, `per_cpu(sched_urgent_count, N1)` is decremented to `-1`.

### What the attacker controls and what goes wrong
An unprivileged guest controls `v->is_urgent` via `SCHEDOP_poll` (`core.c:1466` -> `vcpu_urgent_count_update` at `core.c:253-258`) and generates load/poll patterns that trigger `credit2` cross-runqueue migrations (or runs on a host with `sched-gran > 1`).

In `xen/common/sched/core.c:1041-1070`:
```c
static void sched_unit_move_locked(struct sched_unit *unit,
                                   unsigned int new_cpu)
{
    unsigned int old_cpu = unit->res->master_cpu;
    const struct vcpu *v;

    rcu_read_lock(&sched_res_rculock);

    /*
     * Transfer urgency status to new CPU before switching CPUs, as
     * once the switch occurs, v->is_urgent is no longer protected by
     * the per-CPU scheduler lock we are holding.
     */
    for_each_sched_unit_vcpu ( unit, v )
    {
        if ( unlikely(v->is_urgent) && (old_cpu != new_cpu) )
        {
            atomic_inc(&per_cpu(sched_urgent_count, new_cpu));
            atomic_dec(&per_cpu(sched_urgent_count, old_cpu));
        }
    }

    /*
     * Actual CPU switch to new CPU.  This is safe because the lock
     * pointer can't change while the current lock is held.
     */
    sched_migrate(unit_scheduler(unit), unit, new_cpu);

    rcu_read_unlock(&sched_res_rculock);
}
```

- **Consequence 1 (shown):** Under Path A (default `credit2` with >= 2 runqueues, `sched-gran=cpu`), `sched_urgent_count` on `new_cpu` is permanently incremented (`+1`) while `P_actual` (`v->processor` chosen by `credit2.c:2664-2666`) is permanently decremented (`-1`, underflowing below zero) once `v` unblocks or is destroyed.
- **Consequence 2 (shown):** Under Path B (`sched-gran > 1`), migrating a unit whose non-master vCPU has `v->is_urgent == 1` permanently corrupts up to four pCPUs' `sched_urgent_count` counters (`C0` underflows, `C1` leaks `+1`, `N0` leaks `+1`, `N1` underflows on wakeup).
- **Consequence 3 (shown):** Because `sched_has_urgent_vcpu()` (`xen/include/xen/sched.h:1110-1113`) returns `bool` (`atomic_read(&this_cpu(sched_urgent_count)) != 0`), any non-zero value — **including negative underflowed values `-1`, `-2`, ...** — permanently evaluates to `true`. On every affected pCPU (`new_cpu` and `P_actual`, or `C0`/`C1`/`N0`/`N1`), `mwait-idle.c:1053` and `acpi/cpu_idle.c:704` clamp `max_state = ACPI_STATE_C1` permanently for the remainder of host uptime (even after the guest shuts down and is destroyed), preventing deep C-states and increasing host power/thermal draw. No memory corruption or crash occurs (`atomic_t` has no `ASSERT`/`BUG_ON` on negative values).

### Preconditions under Qubes defaults
- **Path A (`credit2` cross-runqueue migration):**
  - Default Qubes scheduler is `credit2` (`CONFIG_SCHED_CREDIT2_DEFAULT=y`, `CONFIG_SCHED_DEFAULT="credit2"` in `xen/.config`).
  - Requires at least 2 `credit2` runqueues (`opt_runqueue` defaults to `OPT_RUNQUEUE_SOCKET` with `MAX_CPUS_RUNQ = 16` at `credit2.c:464,495-496`), which happens automatically on any Qubes host with >16 online pCPUs (e.g., modern 16+ core Intel/AMD CPUs even with `smt=off`) or >=2 sockets, OR with `credit2_runqueue=core`.
  - Any unprivileged HVM, PVH, or PV guest can invoke `SCHEDOP_poll`.
- **Path B (`sched-gran > 1`):**
  - Requires non-default Xen boot option `sched-gran=core` or `sched-gran=socket` (Qubes default is `smt=off` and `sched-gran=cpu`).
- **Could not establish:** Exact ease of synchronizing a `credit2` `balance_load()` cross-runqueue migration request with `SCHEDOP_poll` so `v->is_urgent` becomes `1` during the exact context switch out that triggers `unit_context_saved()` -> `sched_unit_migrate_finish()` (note: in the non-running branch of `balance_load()` -> `migrate()` at `credit2.c:2648-2680`, `migrate()` does not even call `sched_unit_move_locked()` at all — see Variants below, which is an even easier trigger!).

### Decisive observation for a lab test
On a Qubes/Xen host running default `credit2` with at least 2 runqueues (e.g. >16 pCPUs or `credit2_runqueue=core`), have an unprivileged guest repeatedly invoke `SCHEDOP_poll` while generating cross-runqueue load balancing (or run with `sched-gran=core` and pin/migrate a 2-vCPU guest whose vCPU 1 is in `SCHEDOP_poll`), then destroy the guest and inspect per-CPU `sched_urgent_count` (or host C-state residency via `xenpm get-cpuidle-states`): affected pCPUs will show non-zero (positive or negative) `sched_urgent_count` and stop entering C-states deeper than C1 permanently.

### Duplicate search
- **Newest upstream tree (`/srv/qubes-lab/repos/xen`):** `git log -L :sched_unit_move_locked:xen/common/sched/core.c` shows the function (`core.c:1080-1109` in HEAD) has not changed since commit `c081788f80` (`const struct vcpu *v`); the bug is still present in 4.23-unstable.
- **`xsa-history.tsv`:** None of the 7 XSAs for `xen/common/sched/core.c` relate to `sched_urgent_count` or `sched_unit_move_locked`.
- **Tracker (`/srv/qubes-lab/tracker`):** Grepped for `sched_unit_move_locked` and `sched_urgent_count`; no prior finding or advisory exists.

### Comparison with r43
`r43` (`xen/common/sched/core.c:1019-1048`) has the identical `sched_unit_move_locked()` implementation.

### Variants checked
- Ran `xenidx.py similar r44:xen/common/sched/core.c:sched_unit_move_locked -k 15` and `xenidx.py query --tree r44 'update per-cpu sched_urgent_count across scheduling unit vcpus during migration' -k 15`, plus `grep -rn sched_set_res xen/common/sched/`:
  - `credit2.c:2648-2680` (`migrate()`, non-running unit branch called from `balance_load()` at `credit2.c:2875,2877`): **worse variant outside this chunk** — directly calls `sched_set_res(unit, ...)` on a sleeping/blocked unit (which can have `v->is_urgent == 1` while sitting on `rqd->svc`) without transferring `sched_urgent_count` at all! That path affects default `credit2` even with `sched-gran=cpu` whenever `balance_load()` moves a `SCHEDOP_poll`-blocked unit between runqueues.
  - `credit2.c:3737-3743` (`csched2_schedule()`), `credit.c:1683` (`csched_load_balance`), `rt.c:1158` (`rt_schedule`): checked — these migrate a runnable unit being scheduled next (`v->is_urgent` is cleared on wakeup or during `vcpu_runstate_change`, except under `sched-gran > 1` where a sibling vCPU in the same runnable unit is still blocked in `SCHEDOP_poll` with `v->is_urgent == 1` — in which case `sched_set_res()` moves that urgent sibling's `v->processor` without transferring `sched_urgent_count`!).
  - `core.c:783,825` (`sched_move_domain()`, dom0-only): calls `sched_set_res()` while moving a paused domain between cpupools without transferring `sched_urgent_count` if any vCPU was paused while `v->is_urgent == 1`.

### Optional features / Qubes defaults
- `sched=credit2`: **default** (`CONFIG_SCHED_CREDIT2_DEFAULT=y`, `CONFIG_SCHED_DEFAULT="credit2"` in `xen/.config`).
- `credit2_runqueue`: **default `socket`** (`credit2.c:464`) with `sched_credit2_max_cpus_runqueue = 16` (`credit2.c:495-496`), creating >= 2 runqueues automatically on hosts with >16 online pCPUs or >= 2 sockets; guest cannot change it.
- `sched-gran`: **default `cpu`** (`xen/common/sched/cpupool.c:42`, Qubes default `smt=off`); guest cannot change it.

### Ratings
- `defect: high` — Clear accounting bug directly proven in `sched_unit_move_locked()` (`core.c:1044,1054-1067`) against `csched2_unit_migrate()` (`credit2.c:2664-2666,2906`) and `sched_set_res()` (`private.h:148-162`): per-CPU `sched_urgent_count` is permanently leaked and underflowed to negative values. (Impact is low-severity host power/C-state degradation rather than memory corruption or host crash.)
- `trigger under Qubes defaults: medium` — Path A triggers under Qubes' default `credit2` scheduler with `sched-gran=cpu` on any host having >= 2 `credit2` runqueues (>16 pCPUs or multi-socket), though the security impact is limited to permanently locking affected pCPUs out of C-states deeper than C1 (power/thermal DoS, no crash or breakout). Path B requires non-default `sched-gran > 1`.

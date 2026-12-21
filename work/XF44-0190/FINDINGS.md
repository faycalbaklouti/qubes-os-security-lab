# Findings — Chunk X44-0190

## LEAD X44-0190-01 | xen/common/rangeset.c:242 | rangeset_remove_range() wraps e + 1 to 0 when e == ~0UL in x != y branch, corrupting the rangeset instead of removing the trailing range

### Path from attacker to the line
- No untrusted guest, stub domain, or driver domain path was found that reaches `rangeset_remove_range()` with `e == ~0UL` AND `x != y` (`find_range(r, s) != find_range(r, ~0UL)`):
  - Stub-domain caller `XEN_DMOP_unmap_io_range_from_ioreq_server` -> `ioreq_server_unmap_io_range()` (`xen/common/ioreq.c:894-944`) allows arbitrary `uint64_t start, end` (including `end = ~0ULL`), but `ioreq.c:935` checks `if ( !rangeset_contains_range(r, start, end) ) goto out;` under `rspin_lock(&d->ioreq_server.lock)` before calling `rangeset_remove_range(r, start, end)` (`ioreq.c:938`). Because `rangeset_contains_range()` only succeeds when `[start, end]` lies inside a single coalesced range `x`, `find_range(r, start) == find_range(r, end)`, forcing the `x == y` branch (`rangeset.c:196`) rather than line 242.
  - Other guest/stubdom callers pass bounded values: `p2m.c:869-873,917` clips `end <= host_max_pfn < ~0UL`; `msi.c:1095,1112` and `vpci/header.c` pass `PFN_DOWN(...)` (`<= ~0UL >> 12`); `rangeset_remove_singleton()` (`rangeset.c:418-422`) passes `s == e`, forcing `x == y`.
- Dom0 / boot callers that DO pass `e == ~0UL` directly to `rangeset_remove_range()`:
  1. `arch_iommu_hwdom_init()` (`xen/drivers/passthrough/x86/iommu.c:417`) -> `rangeset_report_ranges(d->iomem_caps, 0, ~0UL, map_subtract_iomemcap, &iomem)` (`iommu.c:491`) -> `if ( !rc && iomem.last < ~0UL ) rc = rangeset_remove_range(map, iomem.last, ~0UL);` (`iommu.c:493-494`) -> `rangeset_remove_range()` (`xen/common/rangeset.c:242`).
  2. `pv_shim_shutdown()` (`xen/arch/x86/pv/shim.c:342`) -> `iomem_deny_access(d, 0, ~0UL)` (`xen/include/xen/iocap.h:38`) -> `rangeset_remove_range()` (not built in Qubes because `CONFIG_XEN_GUEST` is unset).
  3. `do_domctl(XEN_DOMCTL_iomem_permission)` (`xen/common/domctl.c:406-421`, dom0 only): `(mfn + nr_mfns - 1) < mfn` allows `mfn + nr_mfns - 1 == ~0UL` if dom0's own `iomem_caps` permitted it.

### What goes wrong
In `xen/common/rangeset.c:223-245` (`rangeset_remove_range`), when `x != y` (`find_range(r, s) != find_range(r, e)`):

```c
    else
    {
        if ( x == NULL )
            x = first_range(r);

        if ( x->s < s )
        {
            if ( x->e >= s )
                x->e = s - 1;
            x = next_range(r, x);
        }

        while ( x != y )
        {
            t = x;
            x = next_range(r, x);
            destroy_range(r, t);
        }

        x->s = e + 1;
        if ( x->s > x->e )
            destroy_range(r, x);
    }
```

When `e == ~0UL` (`ULONG_MAX`) and `x != y` (which holds whenever `r` contains at least one range whose start is strictly greater than `s`, including `rangeset_remove_range(r, 0, ~0UL)` on any rangeset whose lowest range starts above `0`, or `rangeset_remove_range(r, s, ~0UL)` when a range starts above `s`):
- Line 242 computes `x->s = e + 1`, which wraps unsigned `~0UL + 1` to `0UL` (`shown`).
- Line 243 tests `if ( x->s > x->e )`, which evaluates `0UL > x->e` — always false for unsigned `x->e` (`shown`).
- Consequences:
  - Instead of destroying the trailing range `x`, `rangeset_remove_range()` retains `x` and expands its lower bound to `0`, turning `[x->s, x->e]` into `[0, x->e]` (`shown`).
  - If an earlier range `[x0->s, s - 1]` survived lines 228-233 before `x`, `r->range_list` now contains `[x0->s, s - 1]` followed by `[0, x->e]`, violating the sorted and disjoint list invariants of `struct rangeset` (`shown`).
  - In `arch_iommu_hwdom_init()` (`xen/drivers/passthrough/x86/iommu.c:486-496`), if `map` contains an E820 range starting above `iomem.last` (the end of dom0's `iomem_caps`), removing `[iomem.last, ~0UL]` instead expands that range to `[0, x->e]`, re-adding previously stripped regions (including Xen's own RAM removed by `remove_xen_ranges(map)` at line 486) to dom0's IOMMU identity mappings (`inferred`, and confirmed by upstream commit `4e3c0eeac5` commit message for PVH hwdom with an E820 entry above 48-bit `iomem_caps`).

### Preconditions under Qubes defaults
- This is a clear defect in `xen/common/rangeset.c` present in both Qubes r44 (`4.22.0-1`) and r43 (`4.19.6-9`), already fixed upstream after 4.22.0 (`4e3c0eeac5`), and noted here per the rule to record clear dom0/boot bugs even when not triggerable by untrusted domains.
- Under Qubes defaults (PV dom0, dummy XSM, `CONFIG_XEN_GUEST` unset), no untrusted HVM/PVH guest, PV stub domain, or driver domain path was found that can pass `e == ~0UL` with `x != y` into `rangeset_remove_range()`.
- On PV dom0, `arch_iommu_hwdom_init()` runs at boot (`iommu_hwdom_passthrough` is off by default in Qubes); whether any host firmware E820 map places a reserved/RAM range above PV dom0's `iomem_caps` ceiling (`(1UL << (paddr_bits - PAGE_SHIFT)) - 1`) is hardware-dependent (`unknown`).

### Decisive observation for a lab test
- In a unit harness or Xen boot test, create a `rangeset` containing `{[10, 20], [30, 40]}` (or `{[30, 40]}`) and call `rangeset_remove_range(r, 15, ~0UL)` (or `rangeset_remove_range(r, 0, ~0UL)`).
- Pre-fix: `rangeset_contains_range(r, 0, 40)` returns `true` (or `rangeset_printk` prints `{ 10-14, 0-40 }` / `{ 0-40 }` — unsorted/expanded instead of `{ 10-14 }` / `{ }`).
- Post-fix (`4e3c0eeac5`): `rangeset_remove_range` destroys `[30, 40]`, leaving `{ 10-14 }` (or `{ }`).

### Duplicate search
- Newest upstream Xen (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): **FIXED upstream** in commit `4e3c0eeac5` ("xen/rangeset: Fix rangeset_remove_range() with e == ~0UL", 2026-10-20), replacing lines 242-244 with `if ( x->e <= e ) destroy_range(r, x); else x->s = e + 1;`. Backported to `stable-4.22` as `183547d69b` (2026-10-29), which is after Qubes r44's `RELEASE-4.22.0` base.
- `xsa-history.tsv`: `-` (no XSA).
- Tracker (`/srv/qubes-lab/tracker`): listed in `proofs/QubesOS__qubes-vmm-xen__rdevel-4.22.0-xsa-gap/stable-4.22-comparison-2026-12-15/stable-4.22-after-4.22.0.tsv:56` (`183547d69b`) as a post-4.22.0 stable commit missing from Qubes 4.22.0; `work/XF44-0140/CHECKLIST.md:22` checked `ioreq_server_unmap_io_range` and confirmed `rangeset_contains_range` prevents hitting it via `ioreq.c`.

### Other tree (r43)
- `r43` (`xen/common/rangeset.c:242-244`) has the exact same unpatched code (`x->s = e + 1; if ( x->s > x->e ) destroy_range(r, x);`).

### Variants
- `xenidx.py similar r44:xen/common/rangeset.c:rangeset_remove_range -k 10`:
  - `xen/common/rangeset.c:360-386` (`rangeset_consume_ranges`): **same `~0UL` wraparound pattern** at line 376 (`x->s += consumed; if ( x->s > x->e ) destroy_range(r, x);`) — if a range ends at `~0UL` and `cb` consumes to the end, `x->s` wraps to `0`, `0 > ~0UL` is false, `x` is not destroyed, and `while (!rangeset_is_empty(r))` spins forever under `write_lock(&r->lock)` (also `ASSERT(consumed <= x->e - x->s + 1)` at line 375 wraps to `0` for `[0, ~0UL]`). Unreachable on x86 by untrusted domains (only PVH dom0 `vpci` calls it, with `PFN_DOWN` values `<= ~0UL >> 12`).
  - `xen/common/rangeset.c:115-181` (`rangeset_add_range`): checked lines 130, 154, 172 (`x->e + 1`); all guarded by `x->e < s` or `y != NULL` (`x->e < y->s`), no wraparound.
  - `xen/common/rangeset.c:418-422` (`rangeset_remove_singleton`): passes `s == e`, forcing `x == y`, safe.
  - `xen/common/rangeset.c:252-288,400-405,464-491` (`rangeset_contains_range`, `rangeset_overlaps_range`, `subtract`, `rangeset_purge`, `rangeset_destroy`): no `+ 1` wraparound (`subtract` delegates to `rangeset_remove_range`).
  - Also checked `xen/common/rangeset.c:308-358` (`rangeset_claim_range`, unreachable because `CONFIG_XEN_GUEST` is unset): line 329 `(~0UL - start) + 1 >= size` wraps to `0UL` when `start == 0` (empty rangeset), returning `-ENOSPC` for any `size > 0`, and `insert` omits adjacent coalescing.
- `xenidx.py query --tree r44 "unsigned integer wraparound when adding 1 to range end ~0UL before comparing start greater than end" -k 10`:
  - Checked `xen/arch/x86/e820.c:537-583` (`e820_add_range`, uses half-open `[s, e)` with `re = rs + size` at boot), `xen/common/efi/boot.c:1830-1833` (`rt_range_valid`, returns `true`), `xen/common/numa.c:64-78` (`valid_numa_range`, plain `<=`/`>=` comparisons). None had the same `e + 1` wraparound.

### Optional features / Qubes defaults
- `CONFIG_XEN_GUEST`: unset (`# CONFIG_XEN_GUEST is not set` in `xen/.config`); guest cannot change it. Disables `pv_shim_shutdown()`.
- `iommu_hwdom_passthrough`: false by default in Xen/Qubes (`xen/drivers/passthrough/x86/iommu.c:444`, `CONFIG_CMDLINE="ept=exec-sp spec-ctrl=unpriv-mmio"` in `xen/.config`); guest cannot change it.
- PVH dom0 (`dom0=pvh`): not used by Qubes defaults (Qubes boots PV dom0); guest cannot change it.

### Ratings
- `defect: high` — unambiguous unsigned integer wraparound in core `rangeset_remove_range()` that corrupts rangeset invariants and silently expands removed ranges to `[0, x->e]`, confirmed and fixed upstream in `4e3c0eeac5`.
- `trigger under Qubes defaults: low` — no untrusted guest, stub domain, or driver domain path reaches the `x != y` branch with `e == ~0UL`; only `arch_iommu_hwdom_init()` at dom0 boot passes `~0UL` directly (and only triggers if firmware E820 has a range above dom0's `iomem_caps`).

---

## LEAD X44-0190-02 | xen/common/rcupdate.c:702 | rcu_idle_enter() and rcu_idle_exit() exclude a CPU from RCU grace periods while timers, softirqs, and waking hard IRQs still execute RCU read-side critical sections

### Path from attacker to the line
Two concurrent paths on two physical CPUs (victim idle pCPU `C` and attacker pCPU `B`):

1. **Victim pCPU `C` — RCU read while marked idle in `rcu_ctrlblk.idle_cpumask`:**
   - **Window A (waking hard IRQ — every C-state wakeup on x86):**
     - `idle_loop()` (`xen/arch/x86/domain.c:175`) -> `pm_idle()` = `mwait_idle()` (`xen/arch/x86/cpu/mwait-idle.c:1083`) or `acpi_processor_idle()` (`xen/arch/x86/acpi/cpu_idle.c:743`) -> `rcu_idle_enter(cpu)` (`xen/common/rcupdate.c:699-714`) -> sets bit `cpu` in `rcu_ctrlblk.idle_cpumask` (`rcupdate.c:702`).
     - CPU `C` sleeps in `mwait_idle_with_hints()` (`mwait-idle.c:1117`) or `acpi_idle_do_entry()` (`cpu_idle.c:784,846`) with IRQs disabled (`MWAIT_ECX_INTERRUPT_BREAK` / `local_irq_disable()`).
     - A hardware IRQ from a PCI device passed through to `sys-net` or `sys-usb` wakes CPU `C`.
     - Idle driver executes `local_irq_enable()` (`mwait-idle.c:1127`, or `cpu_idle.c:794,871,880`) **before** calling `rcu_idle_exit(cpu)` (`mwait-idle.c:1135`, or `cpu_idle.c:881,889`).
     - The pending IRQ immediately vectors to `do_IRQ()` (`xen/arch/x86/irq.c:1979`) -> `irq_enter()` (`xen/arch/x86/include/asm/hardirq.h:30`, only increments `local_irq_count(cpu)`, no RCU exit from idle) -> `__do_IRQ_guest()` (`xen/arch/x86/irq.c:1963`):
       - `domain_irq_to_pirq(d, desc->irq)` -> `radix_tree_lookup(&d->arch.irq_pirq, desc->irq)` (`xen/arch/x86/include/asm/irq.h:212`, `xen/common/radix-tree.c:193-228`, lockless RCU traversal — only `desc->lock` is held, not `d->event_lock`).
       - `pirq_info(d, pirq)` -> `radix_tree_lookup(&d->pirq_tree, pirq)` (`xen/include/xen/irq.h:175`, lockless RCU traversal).
       - `send_guest_pirq()` (`irq.c:1969`) -> `vcpu_wake()` -> `rcu_read_lock(&sched_res_rculock)`, and `stop_timer()`/`migrate_timer()`/`set_timer()` (`irq.c:1945,1974-1975`) -> `timer_lock_unsafe()` -> `rcu_read_lock(&timer_cpu_read_lock)` (`xen/common/timer.c:247,367`).
   - **Window B (softirqs & IRQs on idle entry):**
     - Immediately after `rcu_idle_enter(cpu)` sets `idle_cpumask[cpu]`, `mwait-idle.c:1085` and `cpu_idle.c:745` call `process_pending_softirqs()` with IRQs enabled (ignoring only `SCHEDULE_SOFTIRQ` and `SCHED_SLAVE_SOFTIRQ`).
     - This runs `TIMER_SOFTIRQ` (`timer_softirq_action()`) — including `irq_guest_eoi_timer_fn()` (`xen/arch/x86/irq.c:1237`: same lockless `radix_tree_lookup` on `d->arch.irq_pirq` and `d->pirq_tree` without `d->event_lock`), plus guest/scheduler timers invoking `vcpu_wake()` (`rcu_read_lock(&sched_res_rculock)`) and `set_timer()` (`rcu_read_lock(&timer_cpu_read_lock)`) — as well as `HVM_DPCI_SOFTIRQ`, `TASKLET_SOFTIRQ`, `RCU_SOFTIRQ`, and any arriving hard IRQs before `local_irq_disable()` (`mwait-idle.c:1088` / `cpu_idle.c:751`).
     - Also on the abort path (`!cpu_is_haltable(cpu)`), `mwait-idle.c:1091` and `cpu_idle.c:755` call `local_irq_enable()` before `rcu_idle_exit(cpu)` (`1092` / `756`).
   - **Window C (inside `rcu_idle_enter` / `rcu_idle_exit` themselves):**
     - `rcu_idle_enter()` (`rcupdate.c:702,713`) sets `idle_cpumask[cpu]` **before** calling `rcu_idle_timer_start()` -> `set_timer()` -> `timer_lock_unsafe()` -> `rcu_read_lock(&timer_cpu_read_lock)` (`timer.c:247`).
     - `rcu_idle_exit()` (`rcupdate.c:718,720`) calls `rcu_idle_timer_stop()` -> `stop_timer()` -> `timer_lock_unsafe()` -> `rcu_read_lock(&timer_cpu_read_lock)` **before** clearing `idle_cpumask[cpu]`.

2. **Attacker pCPU `B` — triggering `call_rcu()` free of traversed `struct radix_tree_node`s and starting a grace period that excludes CPU `C`:**
   - Attacker: compromised PV64 Linux stub domain of `sys-net` or `sys-usb` (an HVM driver domain with at least one passed-through PCI device whose active IRQ `irq1`/`pirq1` lands on idle CPU `C`), running on another pCPU `B`.
   - Hypercall: `HYPERVISOR_physdev_op(PHYSDEVOP_map_pirq)` (`xen/arch/x86/physdev.c:317`) with `domid = d` (target HVM `sys-net`/`sys-usb`), `type = MAP_PIRQ_TYPE_MSI`, `index = -1`, `pirq = P` (e.g., `P >= 64` when `d->nr_pirqs > 64`), and an unassigned `sbdf`.
   - `physdev_map_pirq()` (`physdev.c:112`): `xsm_map_domain_pirq(XSM_DM_PRIV, d)` succeeds because `IS_PRIV_FOR(stubdom, d)` is true under dummy XSM (`xen/include/xsm/dummy.h:449-454`).
   - `allocate_and_map_msi_pirq()` (`xen/arch/x86/irq.c:3036`): `create_irq(NUMA_NO_NODE, true)` allocates a dynamic MSI `irq2` (`>= nr_irqs_gsi`) and automatically calls `irq_permit_access(current->domain, irq2)` (`irq.c:305`).
   - `map_domain_pirq()` (`irq.c:2196,2239`): `irq_access_permitted(current->domain, irq2)` succeeds; `prepare_domain_irq_pirq(d, irq2, pirq2, &info)` (`irq.c:1314-1333`) calls `radix_tree_insert(&d->arch.irq_pirq, irq2, 0)` and `pirq_get_info(d, pirq2)` -> `radix_tree_insert(&d->pirq_tree, pirq2, info)` (growing tree height from 1 to 2 when `irq2 >= 64` or `pirq2 >= 64`).
   - `map_domain_pirq()` (`irq.c:2260-2262`): `pci_get_pdev(d, msi->sbdf)` returns `NULL` -> `ret = -ENODEV; goto done;` -> line 2391 calls `cleanup_domain_irq_pirq(d, irq2, info)` (`irq.c:1351-1357`) -> `pirq_cleanup_check(info, d)` -> `radix_tree_delete(&d->pirq_tree, pirq2)` (`irq.c:1432`) and `radix_tree_delete(&d->arch.irq_pirq, irq2)` (`irq.c:1356`).
   - `radix_tree_delete()` (`xen/common/radix-tree.c:644-645`) calls `radix_tree_shrink()` (`radix-tree.c:576`), which replaces `root->rnode` and passes the old height-2 root node `to_free` to `radix_tree_node_free()` -> `call_rcu(&rcu_node->rcu_head, _rcu_node_free)` (`radix-tree.c:74`).
   - When the next RCU batch starts on pCPU `B`, `rcu_start_batch()` (`xen/common/rcupdate.c:368`) computes `cpumask_andnot(&rcp->cpumask, &cpu_online_map, &rcp->idle_cpumask)` — **omitting CPU `C`** because bit `C` is set in `rcu_ctrlblk.idle_cpumask`.
   - Alternatively, if an HVM domain has `X86_EMU_USE_PIRQ` enabled (non-default in `libxl`), the HVM guest itself reaches `radix_tree_delete(&d->pirq_tree, pirq2)` via `PHYSDEVOP_map_pirq(MAP_PIRQ_TYPE_GSI)` + `PHYSDEVOP_unmap_pirq` (`physdev.c:100-110,144-157`).

### What the attacker controls and what goes wrong
In `xen/common/rcupdate.c:367-368` and `699-721`:

```c
/* rcupdate.c:367-368 (rcu_start_batch) */
        smp_mb();
        cpumask_andnot(&rcp->cpumask, &cpu_online_map, &rcp->idle_cpumask);

/* rcupdate.c:699-721 */
void rcu_idle_enter(unsigned int cpu)
{
    ASSERT(!cpumask_test_cpu(cpu, &rcu_ctrlblk.idle_cpumask));
    cpumask_set_cpu(cpu, &rcu_ctrlblk.idle_cpumask);
    smp_mb();

    rcu_idle_timer_start();
}

void rcu_idle_exit(unsigned int cpu)
{
    rcu_idle_timer_stop();
    ASSERT(cpumask_test_cpu(cpu, &rcu_ctrlblk.idle_cpumask));
    cpumask_clear_cpu(cpu, &rcu_ctrlblk.idle_cpumask);
}
```

And in `xen/arch/x86/cpu/mwait-idle.c:1083-1095,1127-1135` (and identically in `xen/arch/x86/acpi/cpu_idle.c:743-759,794,871-889`):

```c
    rcu_idle_enter(cpu);
    /* rcu_idle_enter() can raise TIMER_SOFTIRQ. Process it now. */
    process_pending_softirqs();

    /* Interrupts must be disabled for C2 and higher transitions. */
    local_irq_disable();

    if (!cpu_is_haltable(cpu)) {
        local_irq_enable();
        rcu_idle_exit(cpu);
        ...
        return;
    }
    ...
    mwait_idle_with_hints(...);
    ...
    local_irq_enable();
    ...
    rcu_idle_exit(cpu);
```

- The attacker (stubdom of `sys-net`/`sys-usb`) controls the timing, frequency, and key values (`pirq` and dynamically allocated `irq`) of `radix_tree_insert` / `radix_tree_delete` / `radix_tree_shrink` operations on `d->arch.irq_pirq` and `d->pirq_tree`, and can also force `call_rcu()` grace periods rapidly (e.g., via repeated `PHYSDEVOP_map_pirq` or `XEN_DMOP_pin_memory_cacheattr`).
- Consequences:
  - RCU grace periods exclude CPU `C` while CPU `C` is actively executing `rcu_read_lock()` critical sections (`timer_lock_unsafe`, `vcpu_wake`) and lockless RCU `radix_tree_lookup()` traversals (`__do_IRQ_guest`, `irq_guest_eoi_timer_fn`) (`shown`).
  - `_rcu_node_free()` (`xen/common/radix-tree.c:60`) can call `xfree(rcu_node)` on a height-2 root `struct radix_tree_node` of `d->arch.irq_pirq` or `d->pirq_tree` while CPU `C` holds a live pointer to that node in `radix_tree_lookup_element()` (`xen/common/radix-tree.c:210-225`) (`shown` that CPU `C` is excluded from `rcp->cpumask` with no lock shared with `radix_tree_delete`; winning the timing window between `node = rcu_dereference(root->rnode)` and reading `node->slots[...]` is `inferred`).
  - Dereferencing a freed and reallocated `struct rcu_node` (`536` bytes) in `radix_tree_lookup_element()` causes hypervisor heap use-after-free, crash, or dereference of an arbitrary/reused pointer as `struct pirq *pirq` in `__do_IRQ_guest()` (`irq.c:1966`, `test_and_set_bool(pirq->masked)`) or `irq_guest_eoi_timer_fn()` (`irq.c:1239`) (`inferred`).
  - During dom0 CPU hotplug / cpupool transitions (dom0-triggered, not guest-triggered), the same `idle_cpumask` exclusion also allows `_free_percpu_area()` (`xen/common/percpu.c:69`) and `sched_res_free()` (`xen/common/sched/core.c:2807,3196`) to run while an idle-entering/exiting CPU holds `rcu_read_lock(&timer_cpu_read_lock)` or `rcu_read_lock(&sched_res_rculock)` (`shown` that the read-side critical sections execute while `idle_cpumask[cpu]` is set).

### Preconditions under Qubes defaults
- Multi-core x86 host with C-states enabled (default: `max_usable_cstate = UINT_MAX`, `mwait_idle` / `acpi_processor_idle` active; Qubes `CONFIG_CMDLINE` does not disable cpuidle).
- An HVM driver domain with a passed-through PCI device and a PV64 Linux stub domain (`sys-net` and `sys-usb` in every default Qubes OS installation).
- To shrink a height-2 radix tree root while an active IRQ key remains in `slots[0]`, the active key must be `< 64` (`RADIX_TREE_MAP_SIZE = 64`) and the inserted/deleted key must be `>= 64` (for `d->arch.irq_pirq`: active GSI/low-MSI `irq1 < 64` and dynamic `create_irq()` `irq2 >= 64`; for `d->pirq_tree`: active `pirq1 < 64` and `pirq2 >= 64`, which requires `d->nr_pirqs = nr_static_irqs + 32 > 64`, i.e., `nr_irqs_gsi >= 33`). Whether a specific host's active NIC/USB IRQ number is `< 64` and `nr_irqs_gsi >= 33` depends on platform IO-APIC/MSI layout (`unknown` in general, though standard on Intel PCH systems with 120-pin IO-APICs and GSI/low-pirq allocations).
- What could not be established from source alone: how wide the practical race window is in hardware without deliberate delay/contention inside `radix_tree_lookup_element()` (a single lookup is tens of nanoseconds unless delayed by cache miss, bus contention, SMI, or nested virtualization; by contrast, `timer_lock_unsafe()` and `vcpu_wake()` can spin on contended locks for much longer while in `idle_cpumask`, but their RCU frees require dom0 CPU hotplug).

### Decisive observation for a lab test
- On a bare-metal or nested Qubes Xen host with `CONFIG_DEBUG` / instrumentation (e.g., `WARN_ON(cpumask_test_cpu(smp_processor_id(), &rcu_ctrlblk.idle_cpumask))` inside `rcu_read_lock()` and `radix_tree_lookup_element()`):
  - Even during normal idle operation, `rcu_idle_enter()` (`rcupdate.c:713`), `rcu_idle_exit()` (`rcupdate.c:718`), `process_pending_softirqs()` (`mwait-idle.c:1085`/`cpu_idle.c:745`), and waking `do_IRQ()` -> `__do_IRQ_guest()` (`mwait-idle.c:1127` before `1135`) immediately trigger the warning because `idle_cpumask[cpu]` is `1` during active RCU read-side critical sections and `radix_tree_lookup()` calls.
  - With a synthetic delay inserted inside `radix_tree_lookup_element()` on `d->arch.irq_pirq` / `d->pirq_tree` when `idle_cpumask[cpu]` is set (or with KASAN/poisoning on `xfree` in `_rcu_node_free`), a stubdom calling `PHYSDEVOP_map_pirq(MAP_PIRQ_TYPE_MSI, index=-1, ...)` on CPU `B` while a passthrough IRQ wakes idle CPU `C` triggers an immediate RCU grace-period completion and use-after-free read of the poisoned `struct rcu_node` on CPU `C`.

### Duplicate search
- Newest upstream Xen (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): **unpatched** — `xen/common/rcupdate.c:700-722` is identical to `r44` (`git log -L 695,721:xen/common/rcupdate.c` shows last touch `b69761e79a`, after original introduction in `6e7f6155b8`).
- `xsa-history.tsv`: `-` (no XSA on `xen/common/rcupdate.c` or `xen/include/xen/rcupdate.h`).
- Tracker (`/srv/qubes-lab/tracker`): grep for `rcu_idle_enter`, `rcu_idle_exit`, and `idle_cpumask` returned zero prior advisories, findings, or proofs (only `XEN-WAVE-SETUP-20261219` chunk/function tables).

### Other tree (r43)
- `r43` (`xen/common/rcupdate.c:698-720`) has the exact same code (only diff between r43 and r44 `rcupdate.c` is `#include <xen/sections.h>`).

### Variants
- `xenidx.py similar r44:xen/common/rcupdate.c:rcu_idle_enter -k 10`:
  - `xen/common/rcupdate.c:716-721` (`rcu_idle_exit`): part of the same defect (`rcu_idle_timer_stop()` executes `stop_timer()` -> `rcu_read_lock(&timer_cpu_read_lock)` before `cpumask_clear_cpu`).
  - `xen/common/rcupdate.c:535-549` (`rcu_idle_timer_start`): called from `rcu_idle_enter` after setting `idle_cpumask`, triggers `rcu_read_lock(&timer_cpu_read_lock)` via `set_timer`.
  - `xen/common/rcupdate.c:347-370,377-385,392-420,523-528,609-629,671-693`: checked in ledger; `rcu_start_batch:368` is the consumer of `idle_cpumask`.
- `xenidx.py query --tree r44 "CPU marked idle in RCU cpumask before enabling interrupts or processing softirqs" -k 10`:
  - Checked `xen/arch/x86/domain.c:160-190` (`idle_loop`/`startup_cpu_idle_loop`, invokes `pm_idle()` -> `mwait_idle` / `acpi_processor_idle`).
  - Checked `xen/common/sched/credit2.c:698-717,1490-1495` (`smt_idle_mask_set`/`clear`, `tickle_cpu` — scheduler SMT idle tracking, not RCU).
- Direct caller check of all `rcu_idle_enter`/`rcu_idle_exit` callers across the tree:
  - `xen/arch/x86/cpu/mwait-idle.c:1083-1135` (`mwait_idle`): affected (`process_pending_softirqs()` after `rcu_idle_enter`, `local_irq_enable()` before `rcu_idle_exit`).
  - `xen/arch/x86/acpi/cpu_idle.c:743-889` (`acpi_processor_idle`): affected (same pattern across C1/C2/C3 and abort paths).
  - `xen/arch/arm/domain.c:42-59` (`do_idle`, ARM only, not built in Qubes x86): identical pattern (`rcu_idle_enter`, `process_pending_softirqs`, `wfi`, `local_irq_enable`, `rcu_idle_exit`).

### Optional features / Qubes defaults
- **x86 cpuidle (`mwait_idle` / `acpi_processor_idle`):** enabled by default (`max_usable_cstate = UINT_MAX`, `max_allowed_cstate = UINT_MAX` in `xen/arch/x86/acpi/cpu_idle.c:136-138`; Qubes `xen/.config` `CONFIG_CMDLINE="ept=exec-sp spec-ctrl=unpriv-mmio"` does not pass `max_cstate=0` or `cpuidle=0`; `qubes-vmm-xen/0625-x86-mwait-idle-Use-ACPI-for-CPUs-without-hardcoded-C.patch` extends `mwait_idle` to more CPUs). Guest cannot change it.
- **PV64 Linux stub domain for HVM driver domains (`sys-net`, `sys-usb`):** enabled by default (`qubes-core-admin/templates/libvirt/xen.xml:196-202` sets `type="stubdom-linux"` for HVM qubes; `sys-net` and `sys-usb` are HVM with PCI passthrough by default in Qubes). Guest cannot change it.
- **XSM dummy policy (`XSM_DM_PRIV`):** default (`# CONFIG_XSM is not set` in `xen/.config`; `xen/include/xsm/dummy.h:449-468` allows `IS_PRIV_FOR(stubdom, d)` on `PHYSDEVOP_map_pirq` / `PHYSDEVOP_unmap_pirq`). Guest cannot change it.
- **`X86_EMU_USE_PIRQ` (`b_info.u.hvm.pirq`):** default `false` in `libxl` (`tools/libs/light/libxl_create.c:365`, `libxl_x86.c:12-13`, `qubes-vmm-xen/1010-libxl-disable-vkb-by-default.patch:29`); not required for the PV stub domain path (`physdev.c:112,145`), only for the direct HVM-guest `physdev_hvm_map_pirq` alternative. Guest cannot change it.
- **`d->nr_pirqs` (`extra_domU_irqs`):** default `nr_static_irqs + 32` (`DEFAULT_EXTRA_DOMU_IRQS = 32U`, `xen/common/domain.c:597,1025`). Guest cannot change it.

### Ratings
- `defect: high` — fundamental RCU contract violation in `rcu_idle_enter()`/`rcu_idle_exit()` and all x86 idle drivers: CPUs marked idle in `rcu_ctrlblk.idle_cpumask` (and thus excluded from RCU grace periods) routinely execute `rcu_read_lock()` critical sections and lockless RCU `radix_tree_lookup()` traversals in timers, softirqs, and waking hard IRQs, enabling premature RCU frees and hypervisor heap use-after-free.
- `trigger under Qubes defaults: medium` — all architectural components (`mwait_idle`/`acpi_processor_idle`, `sys-net`/`sys-usb` HVM + PV64 stubdom with PCI passthrough, `XSM_DM_PRIV` on `PHYSDEVOP_map_pirq`, and lockless `radix_tree_lookup` in `__do_IRQ_guest`/`irq_guest_eoi_timer_fn`) are enabled by default in Qubes OS, and a stubdom can rapidly grow/shrink the radix tree and queue `call_rcu` frees; rated `medium` rather than `high` because winning the race against an uncontended `radix_tree_lookup_element()` is a tight timing window and requires an active IRQ/pirq `< 64` alongside a dynamic IRQ/pirq `>= 64`.

# Findings — X44-0150 (`xen/common/irq.c:1-68`)

## LEAD X44-0150-01 | xen/common/irq.c:30 | Premature publication of desc->handler in init_one_irq_desc() before lock, cpumask, and arch initialization

### Path from the attacker to the line
1. **Attacker domain**: A compromised PV64 Linux stub domain (`current->domain->target == d`) for any HVM qube (including `sys-net`, `sys-usb`, or an HVM AppVM without PCI passthrough).
2. **Hypercall entry**: `do_physdev_op(PHYSDEVOP_map_pirq, arg)` at `xen/arch/x86/physdev.c:317-361` copies `physdev_map_pirq_t map` from the stub domain (`:322`), resolves `d = rcu_lock_domain_by_any_id(map.domid)` (`:347`), and calls `physdev_map_pirq(d, map.type, &map.index, &map.pirq, &msi)` (`:352`).
3. **Access check and dispatch**: `physdev_map_pirq()` at `xen/arch/x86/physdev.c:95-138` bypasses the self-HVM branch (`d != current->domain`, `:100`), passes `xsm_map_domain_pirq(XSM_DM_PRIV, d)` (`:112`, allowed by `xen/include/xsm/dummy.h:93-95,449-454` when `current->domain->target == d`), and for `MAP_PIRQ_TYPE_MSI`, `MAP_PIRQ_TYPE_MSI_SEG` (rewritten to `MAP_PIRQ_TYPE_MSI` at `:328`), or `MAP_PIRQ_TYPE_MULTI_MSI` calls `allocate_and_map_msi_pirq(d, *index, pirq_p, type, msi)` (`:126`).
4. **Dynamic IRQ allocation**: `allocate_and_map_msi_pirq()` at `xen/arch/x86/irq.c:3020-3036` calls `create_irq(NUMA_NO_NODE, true)` (`:3036`) when `index == -1` (before `map_domain_pirq` checks `pci_get_pdev(d, msi->sbdf)` at `:2260`). For `MAP_PIRQ_TYPE_MULTI_MSI` on a passed-through MSI device, `map_domain_pirq()` also calls `create_irq(NUMA_NO_NODE, true)` in a loop at `xen/arch/x86/irq.c:2313` for each additional vector.
5. **Descriptor initialization**: `create_irq()` at `xen/arch/x86/irq.c:265-280` scans `for (irq = nr_irqs_gsi; irq < nr_irqs; irq++)`, reserves an unused slot via `cmpxchg(&desc->arch.used, IRQ_UNUSED, IRQ_RESERVED) == IRQ_UNUSED` (`:273`), and calls `init_one_irq_desc(desc)` (`:280`) at `xen/common/irq.c:19-43`.

### What the attacker controls and what goes wrong
The stub domain controls the timing and invocation of `create_irq()` on previously unused dynamic IRQ descriptors (`irq >= nr_irqs_gsi`), which were zero-allocated at boot by `irq_desc = xzalloc_array(struct irq_desc, nr_irqs)` (`xen/arch/x86/irq.c:429`) and therefore start with `desc->handler == NULL`, `desc->affinity == NULL`, `desc->arch.cpu_mask == NULL`, `desc->arch.old_cpu_mask == NULL`, `desc->arch.pending_mask == NULL`, `desc->arch.vector == 0`, and `desc->arch.creator_domid == 0`.

Xen defines the lockless initialization predicate in `xen/include/xen/irq.h:116`:
```c
#define irq_desc_initialized(desc) ((desc)->handler != NULL)
```

In `xen/common/irq.c:19-43`, `init_one_irq_desc()` sets `desc->handler = &no_irq_type` **before** initializing `desc->lock`, `desc->affinity`, `desc->rl_link`, and `desc->arch` (and without any write barrier or atomic store), and on error frees `desc->affinity` **before** resetting `desc->handler = NULL`:
```c
int init_one_irq_desc(struct irq_desc *desc)
{
    int err;

    if (irq_desc_initialized(desc))
        return 0;

    if ( !alloc_cpumask_var(&desc->affinity) )
        return -ENOMEM;

    desc->status = IRQ_DISABLED;
    desc->handler = &no_irq_type;
    spin_lock_init(&desc->lock);
    cpumask_setall(desc->affinity);
    INIT_LIST_HEAD(&desc->rl_link);

    err = arch_init_one_irq_desc(desc);
    if ( err )
    {
        free_cpumask_var(desc->affinity);
        desc->handler = NULL;
    }

    return err;
}
```

On x86, `arch_init_one_irq_desc(desc)` (`xen/arch/x86/irq.c:396-419`) performs three heap allocations (`zalloc_cpumask_var(&desc->arch.cpu_mask)`, `alloc_cpumask_var(&desc->arch.old_cpu_mask)`, `alloc_cpumask_var(&desc->arch.pending_mask)`) because Qubes builds with `CONFIG_NR_CPUS=256 > 2 * BITS_PER_LONG`, where `typedef cpumask_t *cpumask_var_t;` (`xen/include/xen/cpumask.h:308-347`). On allocation failure, both `arch_init_one_irq_desc()` (`:403,409-410`) and `init_one_irq_desc()` (`:38`) call `free_cpumask_var()` (which calls `xfree(mask)` without clearing the pointer, unlike `FREE_CPUMASK_VAR()`).

Concurrent lockless readers iterate `for ( irq = 0; irq < nr_irqs; irq++ )` and use `irq_desc_initialized(desc)` as the gate deciding whether `desc` is completely initialized:

1. **NULL pointer dereference in `setup_vector_irq()` causing a host Xen crash (shown):**
   `setup_vector_irq(cpu)` (`xen/arch/x86/irq.c:758-784`) runs on a newly brought-up AP in `start_secondary()` (`xen/arch/x86/smpboot.c:408-411`) holding only `vector_lock` (not `desc->lock`, and without `stop_machine_run`—`cpu_up()` in `xen/common/cpu.c:151-186` boots APs while online CPUs continue executing guest hypercalls):
   ```c
   for ( irq = 0; irq < nr_irqs; ++irq )
   {
       struct irq_desc *desc = irq_to_desc(irq);

       if ( !irq_desc_initialized(desc) )
           continue;
       vector = irq_to_vector(irq);
       if ( cpumask_test_cpu(cpu, desc->arch.cpu_mask) ||
            (vector >= FIRST_HIPRIORITY_VECTOR &&
             vector <= LAST_HIPRIORITY_VECTOR) )
           per_cpu(vector_irq, cpu)[vector] = irq;
   }
   ```
   Between `xen/common/irq.c:30` (`desc->handler = &no_irq_type`) and `xen/arch/x86/irq.c:398` (completion of `zalloc_cpumask_var(&desc->arch.cpu_mask)`—a window that spans `spin_lock_init`, `cpumask_setall`, `INIT_LIST_HEAD`, and a Xen heap allocation), `irq_desc_initialized(desc)` evaluates true while `desc->arch.cpu_mask` is `NULL`. `cpumask_test_cpu(cpu, desc->arch.cpu_mask)` dereferences `NULL` in hypervisor context, triggering a fatal Xen page fault (host crash).

2. **Use-after-free read of `desc->arch.cpu_mask` and vector-table corruption on `-ENOMEM` error path (shown):**
   If `zalloc_cpumask_var(&desc->arch.cpu_mask)` succeeds (`xen/arch/x86/irq.c:398`) but allocating `old_cpu_mask` (`:401`) or `pending_mask` (`:407`) returns `-ENOMEM`, `arch_init_one_irq_desc()` frees `desc->arch.cpu_mask` without zeroing it (`:403,410`), returns `-ENOMEM`, and `init_one_irq_desc()` then frees `desc->affinity` (`:38`) before clearing `desc->handler = NULL` (`:39`). Throughout that teardown window, `irq_desc_initialized(desc)` remains true while `desc->arch.cpu_mask` points to freed heap memory. A concurrent `setup_vector_irq()` reads freed/reallocated memory at `cpumask_test_cpu(cpu, desc->arch.cpu_mask)`; if the reallocated chunk has bit `cpu` set while `desc->arch.vector` is still `0` (not yet set to `IRQ_VECTOR_UNASSIGNED`), `per_cpu(vector_irq, cpu)[0] = irq` corrupts vector 0's entry in `vector_irq` on the bringing-up CPU.

3. **Ticket spinlock corruption and permanent deadlock via `dump_msi()` (shown):**
   `dump_msi()` (`xen/arch/x86/msi.c:1451-1474`, invoked by debug key `'M'`) runs concurrently with guest hypercalls, gates on `if ( !irq_desc_initialized(desc) ) continue;` (`:1464`), and immediately calls `spin_lock_irqsave(&desc->lock, flags);` (`:1467`). Because `desc->handler = &no_irq_type` (`:30`) precedes `spin_lock_init(&desc->lock)` (`:31`), if `dump_msi()` acquires `desc->lock` (which is zero-initialized, i.e., `head=0, tail=0`, so `spin_lock` succeeds and sets `tail=1`) between `:30` and `:31`, line `:31` overwrites `*(&desc->lock) = SPIN_LOCK_UNLOCKED` (`head=0, tail=0`). When `dump_msi()` executes `spin_unlock_irqrestore(&desc->lock, flags)` (`:1472`), `head` increments to `1` while `tail` is `0`, leaving the ticket spinlock permanently locked (`head != tail`) so the next acquirer of `desc->lock` (including `assign_irq_vector` in `create_irq` at `xen/arch/x86/irq.c:291,733`) spins forever (host CPU hang / watchdog panic).

4. **Reordering of `desc->handler` visibility without barrier (inferred):**
   Even if `desc->handler = &no_irq_type` were moved after `arch_init_one_irq_desc()`, omitting a compiler/write barrier (`smp_wmb()` + `write_atomic(&desc->handler, &no_irq_type)`) allows compiler store reordering across non-dependent field writes within `init_one_irq_desc()`, and `irq_desc_initialized()` readers use plain loads without `read_atomic()`.

### Preconditions under Qubes defaults and what could not be established
- **Satisfied under Qubes defaults**:
  - `CONFIG_NR_CPUS=256` (`r44/xen/.config` and `qubes-vmm-xen/config:21`), making `cpumask_var_t` a heap pointer (`NULL` before allocation).
  - `# CONFIG_XSM is not set` (`qubes-vmm-xen/config:83`), so `XSM_DM_PRIV` permits any PV64 Linux stub domain (`sys-net-dm`, `sys-usb-dm`, or any HVM qube stubdom) to invoke `PHYSDEVOP_map_pirq` targeting its HVM qube.
- **Additional runtime precondition for the concurrent reader**:
  - Reaching `setup_vector_irq()` concurrently with an active stub domain requires a runtime `cpu_up()` call (`XENPF_core_parking` via ACPI PAD `xen-acpi-pad` in dom0, `XENPF_cpu_online`, or `XEN_SYSCTL_cpu_hotplug` `ONLINE`/`SMT_ENABLE`). Note that S3 resume calls `enable_nonboot_cpus()` (`xen/arch/x86/acpi/power.c:308`) **before** `thaw_domains()` (`:313`), so stub domains are frozen during S3 resume and cannot race S3 CPU bringup; likewise `cpu_down()` runs `fixup_irqs()` inside `stop_machine_run()` (`xen/common/cpu.c:131`) when `system_state == SYS_STATE_active`, preventing concurrency with active guests.
  - Reaching `dump_msi()` requires dom0 invoking debug key `'M'`.
  - A single uncontested stubdom without PCI devices initializes only one fresh slot (`nr_irqs_gsi`) because `destroy_irq()` leaves `desc->handler = &no_irq_type`; exercising multiple fresh slots requires either a stubdom mapping multiple MSI/MSI-X vectors on a passed-through device (`sys-net`/`sys-usb`) or multiple concurrent `create_irq()` callers across stubdoms/vCPUs.
- **Could not be established from source alone**:
  - Whether typical Qubes OS hardware exposes an ACPI Processor Aggregator Device (`ACPI000C`) that drives dom0 `xen-acpi-pad` -> `XENPF_core_parking` unparking automatically at runtime, and the exact probability of hitting the microsecond window between `xen/common/irq.c:30` and `xen/arch/x86/irq.c:398` without artificial delay.

### Decisive observation for a lab test
On a Qubes/Xen build with `CONFIG_NR_CPUS=256`, instrument or pause `init_one_irq_desc()` on a fresh dynamic IRQ (`irq >= nr_irqs_gsi`) right after line 30 (`desc->handler = &no_irq_type;`) while a PV64 stub domain invokes `PHYSDEVOP_map_pirq(MAP_PIRQ_TYPE_MSI, index=-1)` for its HVM target, and concurrently bring an offline physical CPU online (`xl` / `xen-hptool cpu-online` or `XENPF_core_parking` unpark) or trigger debug key `'M'`:
- With `cpu_up()`: observe a Xen hypervisor page fault (`CR2 = 0x0` or small bit-offset from `NULL`) inside `setup_vector_irq()` at the `cpumask_test_cpu(cpu, desc->arch.cpu_mask)` check (`xen/arch/x86/irq.c:773`) for the IRQ currently inside `init_one_irq_desc()`.
- With debug key `'M'` between lines 30 and 31: observe `desc->lock` tickets left corrupted (`head > tail`) after `dump_msi()` unlocks, followed by a CPU hang in `assign_irq_vector()` (`spin_lock_irqsave(&desc->lock, flags)`).
- After fixing `init_one_irq_desc()` to initialize `desc->status`, `desc->lock`, `desc->affinity`, `desc->rl_link`, and `arch_init_one_irq_desc(desc)` first, clean up with `FREE_CPUMASK_VAR()` on failure without ever setting `desc->handler`, and publish `desc->handler = &no_irq_type` last after `smp_wmb()` (using `write_atomic()`), the same concurrent `cpu_up()` and debug key `'M'` runs complete cleanly with no fault or hang.

### Duplicate search
- **Newest upstream (`QubesOS/xen` dev-qubes, HEAD `119f9b8f47`, Xen 4.23-unstable)**: `git log -L 19,43:xen/common/irq.c` shows only the original commit `792920245b11` ("IRQ: allocate CPU masks dynamically", 2011-11-03). `xen/common/irq.c` at HEAD `119f9b8f47` is byte-identical to `r44`; this defect has **not** been fixed upstream.
- **`xsa-history.tsv`**: `xen/common/irq.c` has no recorded XSAs (`-`).
- **Tracker (`/srv/qubes-lab/tracker`)**: grep for `init_one_irq_desc`, `irq_desc_initialized`, `xen/common/irq.c`, `setup_vector_irq`, and `no_irq_type` returned no prior finding or advisory. Earlier lanes `EXP-U56` (`covered-clean.md:183`) and `EXP-U71` (`covered-clean.md:62`) only audited the `+12/-0` 4.19-to-4.22 delta (`disable_irq`) and did not audit `init_one_irq_desc`.

### Comparison with `r43`
`/srv/lanes/xenwave/trees/r43/xen/common/irq.c:1-56` contains the **exact same** `init_one_irq_desc()` at lines 19-43 (the only diff between `r43` and `r44` is the addition of `disable_irq()` at lines 58-68 in `r44`). `r43` also ships `CONFIG_NR_CPUS=256` and `# CONFIG_XSM is not set` (`xen/.config` is identical in `r43` and `r44`). Thus `r43` (Qubes OS 4.3) has the exact same defect.

### Variants checked (`xenidx.py`)
1. `xenidx.py similar r44:xen/common/irq.c:init_one_irq_desc -k 15`:
   - `xen/arch/x86/irq.c:arch_init_one_irq_desc` (`396-419`): uses `free_cpumask_var()` instead of `FREE_CPUMASK_VAR()` at lines 403, 409, and 410 on `-ENOMEM`, leaving dangling pointers in `desc->arch.cpu_mask` and `desc->arch.old_cpu_mask`; this directly compounds `X44-0150-01` because `desc->handler` is still non-NULL when `arch_init_one_irq_desc` returns `-ENOMEM`.
   - `xen/arch/x86/irq.c:create_irq` (`265-315`): uses `cmpxchg(&desc->arch.used, IRQ_UNUSED, IRQ_RESERVED)` before calling `init_one_irq_desc`, preventing two `create_irq` callers from racing each other, and resets `desc->arch.used = IRQ_UNUSED` on failure (`:298`) after `init_one_irq_desc` returns.
   - `xen/arch/x86/irq.c:setup_irq` (`1103-1128`), `init_irq_data` (`421-478`): boot-time (`__init`); `setup_irq` holds `desc->lock`.
   - `xen/arch/x86/irq.c:assign_irq_vector` (`725-751`), `set_desc_affinity` (`927-956`), `pirq_spin_lock_irq_desc` (`1288-1312`): operate only on already-initialized descriptors under `desc->lock`.
2. `xenidx.py query --tree r44 "initialize descriptor handler pointer before allocating cpumask or arch fields and free before clearing pointer on error" -k 15`:
   - `xen/common/percpu.c:init_percpu_area` (`28-46`): allocates and zeroes the per-CPU area first and publishes `__per_cpu_offset[cpu]` last (`:43`) — no premature publication.
   - `xen/arch/x86/smpboot.c:cpu_smpboot_alloc` (`1058-1137`): runs under `cpu_hotplug_begin()` prior to AP bringup and cleans up via `cpu_smpboot_free(cpu, true)` on error — no concurrent reader of the target CPU.
   - `xen/arch/x86/hvm/vmx/vmx.c:vmx_domain_initialise` (`575-598`): runs during domain construction before publication into `domain_list` or scheduling.
   - `xen/common/domain.c:default_initialise_vcpu` (`1991-2013`): holds `domain_lock(d)` across `v->is_initialised` check and `arch_set_info_guest`.
   - `xen/include/xen/cpumask.h:alloc_cpumask_var`, `zalloc_cpumask_var`, `free_cpumask_var` (`316-347`): confirmed `free_cpumask_var` does not NULL the pointer while `FREE_CPUMASK_VAR` (`:350`) does.

### Optional features, modes, and parameters required for reach
| Feature / Option | Qubes OS default | Source | Guest-changeable? |
|---|---|---|---|
| `CONFIG_NR_CPUS=256` (> `2 * BITS_PER_LONG`, making `cpumask_var_t` a heap pointer) | Enabled (`256`) | `qubes-vmm-xen/config:21` and `r44/xen/.config` / `r43/xen/.config` | No (hypervisor build config) |
| XSM / Flask (`CONFIG_XSM`) | Disabled (uses dummy policy `XSM_DM_PRIV`) | `qubes-vmm-xen/config:83` (`# CONFIG_XSM is not set`) | No (hypervisor build config) |
| HVM qube with PV64 Linux stub domain (`virt_mode=hvm`, `linux-stubdom=True`) | Default for `sys-net`, `sys-usb`, and HVM qubes | `qubes-core-admin/templates/libvirt/xen.xml:187-200` (`type="stubdom-linux"`) | No (toolstack / dom0 config) |
| `CONFIG_CORE_PARKING=y` (`core_parking=power`) | Enabled in Xen build (`POWER_FIRST`) | `r44/xen/.config` and `xen/common/core_parking.c:43` | No (hypervisor/dom0); whether dom0 `xen-acpi-pad` triggers it automatically on typical Qubes hardware is `unknown` |
| `smt=off` Xen boot option | Enabled by default (leaves SMT sibling CPUs offline at boot, meaning an admin/dom0 `cpu-online` or `SMT_ENABLE` could bring them up at runtime) | `qubes-vmm-xen/xen.spec.in:769-779` | No (dom0 bootloader / Xen cmdline) |
| Runtime `cpu_up()` (`XENPF_cpu_online`, `XEN_SYSCTL_cpu_hotplug`, `XENPF_core_parking`) or debug key `'M'` (`dump_msi`) | Not triggered by guests; requires dom0 or ACPI PAD firmware action | `xen/arch/x86/platform_hypercall.c:734,795`, `xen/arch/x86/sysctl.c:116`, `xen/arch/x86/msi.c:1445` | No (dom0-only `XSM_PRIV` / hardware ACPI PAD) |

### Ratings
- **`defect: high`** — `init_one_irq_desc()` unambiguously violates the `irq_desc_initialized(desc)` (`desc->handler != NULL`) publication contract by publishing `desc->handler = &no_irq_type` before initializing `desc->lock`, `desc->affinity`, `desc->rl_link`, and `arch_init_one_irq_desc(desc)` (which heap-allocates `desc->arch.cpu_mask`), and by freeing `desc->affinity` (and `desc->arch.cpu_mask` in `arch_init_one_irq_desc`) without zeroing pointers before clearing `desc->handler = NULL` on `-ENOMEM`. A concurrent `setup_vector_irq()` immediately dereferences a `NULL` (or freed) `desc->arch.cpu_mask` and crashes Xen; a concurrent `dump_msi()` between lines 30 and 31 permanently deadlocks `desc->lock`.
- **`trigger under Qubes defaults: low`** — Although any HVM qube's PV64 stub domain can reach `init_one_irq_desc()` on fresh dynamic IRQ slots under Qubes defaults (`XSM_DM_PRIV` + `CONFIG_NR_CPUS=256`), winning the race requires concurrent execution of a lockless `irq_desc_initialized()` reader (`setup_vector_irq()` via runtime `cpu_up()` or `dump_msi()` via debug key `'M'`), none of which an untrusted domain can trigger on its own (S3 resume freezes domains before `enable_nonboot_cpus()`, and `cpu_down()` runs `fixup_irqs()` under `stop_machine_run()`).

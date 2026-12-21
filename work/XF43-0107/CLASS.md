# Class Changes for Chunk X43-0107

Original chunk class in `scope.tsv` / `chunks.tsv`: `BOOT` (all 9 functions across `xen/arch/x86/genapic/delivery.c` and `xen/arch/x86/genapic/probe.c`).

## Functions moved from BOOT to G (4)

All four runtime APIC destination/vector-allocation callbacks in `xen/arch/x86/genapic/delivery.c` are stored in `struct genapic` (`xen/arch/x86/genapic/probe.c:19`, `xen/arch/x86/include/asm/genapic.h:28-29`) and invoked indirectly at runtime through `alternative_call()` macros (`xen/arch/x86/include/asm/mach-generic/mach_apic.h:14-25`) from guest-reachable IRQ and MSI paths in `xen/arch/x86/irq.c` (G-class) and `xen/arch/x86/msi.c` (G-class).

Under Qubes OS 4.3 defaults (`CONFIG_X2APIC_MIXED=y`, `CONFIG_XSM` disabled -> dummy XSM policy in `xen/include/xsm/dummy.h`):
- The `*_phys` pair is active on x2APIC hosts (`apic_x2apic_mixed` at `xen/arch/x86/genapic/x2apic.c:199-200` and `apic_x2apic_phys` at `x2apic.c:166-167`) and on xAPIC hosts with >8 CPUs or FADT physical/cluster flags (`apic_bigsmp` via `GENAPIC_PHYS`, `genapic.h:65-66`, `bigsmp.c:49`).
- The `*_flat` pair is active on xAPIC hosts with <=8 CPUs when x2APIC is absent or opted out (for example via `ACPI_DMAR_X2APIC_OPT_OUT` at `xen/arch/x86/apic.c:870`) and FADT does not force physical/cluster mode (`apic_default` via `GENAPIC_FLAT`, `genapic.h:52-53`, `default.c:19`).

### 1. `xen/arch/x86/genapic/delivery.c:22-25` - `vector_allocation_cpumask_flat` (`BOOT -> G`)
### 2. `xen/arch/x86/genapic/delivery.c:41-44` - `vector_allocation_cpumask_phys` (`BOOT -> G`)

Both implement `genapic.vector_allocation_cpumask`, invoked via `vector_allocation_cpumask(cpu)` at `xen/arch/x86/irq.c:628` (`_assign_irq_vector`).

Attacker-reachable paths under Qubes defaults:
1. **Stub domain (`XSM_DM_PRIV`) via `PHYSDEVOP_map_pirq` (works even without PCI passthrough):**
   - `do_physdev_op(PHYSDEVOP_map_pirq)` (`xen/arch/x86/physdev.c:291-326`)
   - -> `physdev_map_pirq()` (`physdev.c:91-124`), passes `xsm_map_domain_pirq(XSM_DM_PRIV, d)` (`physdev.c:108`, allowed when `current->domain->target == d` in `xen/include/xsm/dummy.h:93-95`)
   - -> `allocate_and_map_msi_pirq()` (`xen/arch/x86/irq.c:2998-3014`): with stubdom-supplied `map.index == -1`, calls `create_irq(NUMA_NO_NODE, true)` (`irq.c:3014`) -> `assign_irq_vector()` (`irq.c:287`) -> `_assign_irq_vector()` (`irq.c:723`) -> `vector_allocation_cpumask(cpu)` (`irq.c:628`). Also reached inside the multi-MSI loop in `map_domain_pirq()` (`irq.c:2293`).
2. **Driver domain (`sys-net`, `sys-usb`) or guest with bound PIRQ via `EVTCHNOP_bind_vcpu`:**
   - `do_event_channel_op(EVTCHNOP_bind_vcpu)` (`xen/common/event_channel.c:1365-1369`, attacker chooses `port` and `vcpu_id`)
   - -> `evtchn_bind_vcpu()` (`event_channel.c:1113-1159`) -> `pirq_set_affinity(d, chn->u.pirq.irq, cpumask_of(v->processor))` (`event_channel.c:1156`)
   - -> `irq_set_affinity()` (`xen/arch/x86/irq.c:942-962`, stores `cpumask_of(v->processor)` in `desc->arch.pending_mask` and sets `IRQ_MOVE_PENDING`)
   - -> on next passthrough device interrupt: `do_IRQ()` -> `ack_*_msi_irq()` (`xen/arch/x86/msi.c:444`) or `ack_*_ioapic_irq()` (`xen/arch/x86/io_apic.c:1638,1758,1783,1823`) -> `move_native_irq()` / `move_masked_irq()` (`irq.c:769-807`) -> `set_msi_affinity()` (`msi.c:251`) or `set_ioapic_affinity_irq()` (`io_apic.c:626`) -> `set_desc_affinity()` (`irq.c:920`) -> `_assign_irq_vector()` -> `vector_allocation_cpumask(cpu)` (`irq.c:628`).
3. **Stub domain via `XEN_DOMCTL_bind_pt_irq` (and vCPU migration on passthrough guests):**
   - `arch_do_domctl(XEN_DOMCTL_bind_pt_irq)` (`xen/arch/x86/domctl.c:533-557`, passes `xsm_bind_pt_irq(XSM_DM_PRIV, d, bind)` at `domctl.c:542`, `dummy.h:475-479`)
   - -> `pt_irq_create_bind()` (`xen/drivers/passthrough/x86/hvm.c:359-380`, guest/stubdom controls `u.msi.gflags` destination) -> `hvm_migrate_pirq()` (`xen/arch/x86/hvm/hvm.c:462-478`) -> `irq_set_affinity()` -> next IRQ -> `set_msi_affinity()` -> `set_desc_affinity()` -> `_assign_irq_vector()` -> `vector_allocation_cpumask(cpu)`.
   - Also triggered on vCPU physical-CPU migration via `hvm_migrate_pirqs()` (`vmcs.c:1897`, `svm.c:990`) and `evtchn_move_pirqs()` (`common/sched/core.c:637`, `event_channel.c:1652`).

### 3. `xen/arch/x86/genapic/delivery.c:27-30` - `cpu_mask_to_apicid_flat` (`BOOT -> G`)
### 4. `xen/arch/x86/genapic/delivery.c:46-50` - `cpu_mask_to_apicid_phys` (`BOOT -> G`)

Both implement `genapic.cpu_mask_to_apicid`, invoked via `cpu_mask_to_apicid(mask)` from two guest/stubdom-reachable sites (plus non-G HPET and IO-APIC boot/dom0 sites):
1. **Driver domain / stub domain IRQ affinity migration (Paths 2 and 3 above):**
   - `EVTCHNOP_bind_vcpu` (`event_channel.c:1156`) or `XEN_DOMCTL_bind_pt_irq` (`drivers/passthrough/x86/hvm.c:380`) or vCPU migration -> `irq_set_affinity()` -> next IRQ -> `move_native_irq()` / `move_masked_irq()` -> `set_msi_affinity()` (`msi.c:251`) or `set_ioapic_affinity_irq()` (`io_apic.c:626`) -> `set_desc_affinity()` (`xen/arch/x86/irq.c:938`) -> `cpu_mask_to_apicid(&dest_mask)`.
2. **Stub domain MSI/MSI-X PIRQ setup for passthrough devices (`sys-net`, `sys-usb`):**
   - `do_physdev_op(PHYSDEVOP_map_pirq)` (`physdev.c:291-326`) -> `physdev_map_pirq()` (`physdev.c:108-123`, `XSM_DM_PRIV`) -> `allocate_and_map_msi_pirq()` (`irq.c:3042`) -> `map_domain_pirq()` (`irq.c:2269`) -> `setup_msi_irq()` (`msi.c:516`) -> `__setup_msi_irq()` (`msi.c:534`) -> `msi_compose_msg()` (`xen/arch/x86/msi.c:169`) -> `cpu_mask_to_apicid(mask)`.

## Functions remaining BOOT (5)

- `xen/arch/x86/genapic/delivery.c:12-20` (`init_apic_ldr_flat`) and `delivery.c:36-39` (`init_apic_ldr_phys`): invoked only via `init_apic_ldr()` at `xen/arch/x86/apic.c:505` (`setup_local_APIC()`), called from `smp_prepare_cpus()` (`smpboot.c:1237`, `__init`), `APIC_init_uniprocessor()` (`apic.c:1471`, `__init`), and `smp_callin()` (`smpboot.c:189` during boot, dom0 S3 resume, or dom0-only CPU hotplug `XENPF_cpu_online`/`XEN_SYSCTL_cpu_hotplug` gated by `XSM_PRIV`). No untrusted domain reaches them.
- `xen/arch/x86/genapic/probe.c:29-44` (`generic_bigsmp_probe`): `__init`, called only from `acpi_process_madt()` (`xen/arch/x86/acpi/boot.c:671`) during `__start_xen()`.
- `xen/arch/x86/genapic/probe.c:46-57` (`genapic_apic_force`): `static __init`, registered only via `custom_param("apic", genapic_apic_force)` (`probe.c:58`, boot command line only, not `runtime_param`).
- `xen/arch/x86/genapic/probe.c:60-78` (`generic_apic_probe`): `__init`, called only from `__start_xen()` (`xen/arch/x86/setup.c:1822`).

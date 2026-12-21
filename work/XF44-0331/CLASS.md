# Class Check — X44-0331 (`xen/arch/x86/genapic/`)

Initial chunk class in `chunks.tsv` / `scope.tsv`: `BOOT`.

Review of all 17 functions shows that 9 functions run after boot: 4 are runtime-reachable by untrusted domains (`BOOT -> G`) and 5 are runtime-reachable by dom0 via CPU hotplug or S3 suspend/resume (`BOOT -> D0`). The remaining 8 `__init` functions stay `BOOT`.

## Moved `BOOT -> G` (4 functions)

1. `xen/arch/x86/genapic/delivery.c:cpu_mask_to_apicid` (lines 33-37)
   - **Stub domain path (`PHYSDEVOP_map_pirq`):** `do_physdev_op(PHYSDEVOP_map_pirq)` (`xen/arch/x86/physdev.c:317`) -> `physdev_map_pirq()` (`physdev.c:95`, allowed for stub domains via `xsm_map_domain_pirq(XSM_DM_PRIV, d)` at `physdev.c:112`, `xen/include/xsm/dummy.h:449-454`) -> `allocate_and_map_msi_pirq()` (`physdev.c:127`) -> `map_domain_pirq()` (`xen/arch/x86/irq.c:2183`) -> `setup_msi_irq()` (`irq.c:2284`, `xen/arch/x86/msi.c:500`) -> `__setup_msi_irq()` (`msi.c:526`) -> `msi_compose_msg()` (`msi.c:534,157`) -> `cpu_mask_to_apicid(mask)` (`msi.c:172`).
   - **Driver domain path (`EVTCHNOP_bind_vcpu` / `EVTCHNOP_bind_pirq`):** `do_event_channel_op(EVTCHNOP_bind_vcpu)` -> `evtchn_bind_vcpu()` (`xen/common/event_channel.c:1190`) -> `pirq_set_affinity(d, chn->u.pirq.irq, cpumask_of(v->processor))` (`event_channel.c:1233`) -> `irq_set_affinity()` (`irq.c:959`) -> on next device interrupt `move_native_irq()` / `move_masked_irq()` -> `irq_move_masked_irq()` (`irq.c:808`) -> `set_msi_affinity()` (`msi.c:259`) or `set_ioapic_affinity_irq()` (`xen/arch/x86/io_apic.c:622`) -> `set_desc_affinity()` (`irq.c:927`) -> `cpu_mask_to_apicid(&dest_mask)` (`irq.c:955`). Also reached via `EVTCHNOP_bind_pirq` -> `pirq_guest_bind()` (`irq.c:1704`) and vCPU migration (`evtchn_move_pirqs()` at `event_channel.c:1727`). Both `xen/arch/x86/msi.c` and `xen/arch/x86/irq.c` are already classed `G` in `scope.tsv`.

2. `xen/arch/x86/genapic/x2apic.c:send_IPI_self_x2apic` (lines 66-69)
   - Assigned to `apic_x2apic_phys.send_IPI_self` and `apic_x2apic_mixed.send_IPI_self` (`x2apic.c:145,166`), invoked via `send_IPI_self()` (`xen/arch/x86/smp.c:120`, already classed `G` in `scope.tsv`).
   - **Guest NMI exit path:** `nmi_exit_to_guest` (`xen/arch/x86/x86_64/entry.S:166`) calls `send_IPI_self(EVENT_CHECK_VECTOR)` when an NMI interrupts a running guest while a softirq is pending.
   - **Driver domain IRQ move cleanup path:** `EVTCHNOP_bind_vcpu` -> `pirq_set_affinity()` -> IRQ move -> `irq_move_cleanup_interrupt()` (`xen/arch/x86/irq.c:878`) calls `send_IPI_self(IRQ_MOVE_CLEANUP_VECTOR)` when the old vector is still set in IRR.

3. `xen/arch/x86/genapic/x2apic.c:send_IPI_mask_x2apic_phys` (lines 71-103)
   - Assigned to `apic_x2apic_phys.send_IPI_mask` (`x2apic.c:144`), active on x2APIC systems in physical mode (ACPI FADT `ACPI_FADT_APIC_PHYSICAL` or `x2apic-mode=physical`), invoked via `send_IPI_mask()` (`xen/arch/x86/smp.c:82,112`, already classed `G` in `scope.tsv`).
   - **Guest / stubdom / driver domain paths:** `EVTCHNOP_send` -> `vcpu_kick()` -> `smp_send_event_check_mask()` (`smp.c:313`); HVM/PVH vLAPIC IPI -> `vmx_deliver_posted_intr()` (`xen/arch/x86/hvm/vmx/vmx.c:2294`); guest TLB shootdowns (`MMUEXT_TLB_FLUSH_MULTI`, `HVMOP_flush_tlbs`, grant unmap, P2M flush) -> `flush_area_mask()` (`smp.c:289`); cross-CPU calls -> `smp_send_call_function_mask()` (`smp.c:318`); driver-domain IRQ move cleanup -> `send_cleanup_vector()` (`irq.c:905`).

4. `xen/arch/x86/genapic/x2apic.c:send_IPI_mask_x2apic_cluster` (lines 105-139)
   - Assigned to `apic_x2apic_mixed.send_IPI_mask` (`x2apic.c:165`), the default x2APIC IPI handler under Qubes (`CONFIG_X2APIC_MIXED=y`), invoked via `send_IPI_mask()` (`xen/arch/x86/smp.c:82,112`, already classed `G` in `scope.tsv`).
   - Same guest, stub domain, and driver domain paths as `send_IPI_mask_x2apic_phys` above.

## Moved `BOOT -> D0` (5 functions)

These five functions are not marked `__init` and execute at runtime when dom0 performs CPU hotplug (`do_sysctl(XEN_SYSCTL_cpu_hotplug)` -> `xsm_sysctl(XSM_PRIV)` at `xen/common/sysctl.c:44` -> `xen/arch/x86/sysctl.c:116` -> `cpu_up()`/`cpu_down()`) or ACPI S3 suspend/resume (`do_platform_op(XENPF_enter_acpi_sleep)` -> `xsm_platform_op(XSM_PRIV)` at `xen/arch/x86/platform_hypercall.c:251,501` -> `xen/arch/x86/acpi/power.c:196,308` -> `disable_nonboot_cpus()`/`enable_nonboot_cpus()`). No untrusted domain can reach them.

5. `xen/arch/x86/genapic/delivery.c:init_apic_ldr_flat` (lines 14-22) — via `setup_local_APIC()` (`xen/arch/x86/apic.c:465`) <- `smp_callin()` (`xen/arch/x86/smpboot.c:204`) on AP hotplug / S3 resume.
6. `xen/arch/x86/genapic/delivery.c:init_apic_ldr_phys` (lines 28-31) — no-op callback via `setup_local_APIC()` <- `smp_callin()` on AP hotplug / S3 resume.
7. `xen/arch/x86/genapic/x2apic.c:x2apic_cluster` (lines 25-28) — called by `init_apic_ldr_x2apic_cluster()` (`x2apic.c:55`) during AP bringup / dom0 CPU hotplug.
8. `xen/arch/x86/genapic/x2apic.c:init_apic_ldr_x2apic_cluster` (lines 30-64) — via `setup_local_APIC()` <- `smp_callin()` on AP hotplug / S3 resume (as well as boot via `apic_x2apic_probe()`).
9. `xen/arch/x86/genapic/x2apic.c:update_clusterinfo` (lines 169-201) — registered as `x2apic_cpu_nfb` CPU notifier (`x2apic.c:204,254`), invoked by `cpu_up()`/`cpu_down()` during dom0 `XEN_SYSCTL_cpu_hotplug` and S3 suspend/resume.

## Unchanged `BOOT` (8 functions)

All eight remaining functions are marked `__init`, reside in `.init.text` (discarded after boot), and run exclusively during Xen startup:
- `xen/arch/x86/genapic/bigsmp.c:force_bigsmp` (13-18)
- `xen/arch/x86/genapic/bigsmp.c:probe_bigsmp` (33-45)
- `xen/arch/x86/genapic/probe.c:generic_bigsmp_probe` (27-42)
- `xen/arch/x86/genapic/probe.c:genapic_apic_force` (44-55)
- `xen/arch/x86/genapic/probe.c:generic_apic_probe` (58-76)
- `xen/arch/x86/genapic/x2apic.c:parse_x2apic_mode` (214-224)
- `xen/arch/x86/genapic/x2apic.c:apic_x2apic_probe` (227-258)
- `xen/arch/x86/genapic/x2apic.c:check_x2apic_preenabled` (260-272)

(`xen/arch/x86/genapic/default.c` contains only the `__initconst_cf_clobber` struct `apic_default` and 0 functions.)

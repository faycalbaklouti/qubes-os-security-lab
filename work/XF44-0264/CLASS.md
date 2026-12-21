# Class Review: X44-0264 (`xen/arch/x86/apic.c:1-1461`, tree `r44`)

The setup lane classed `xen/arch/x86/apic.c` as `D0`. Function-by-function reachability review moves **6 functions from `D0` to `G`**, while **37 functions remain non-G** (19 `D0` runtime/dom0/hardware-PM only and 18 `__init` boot-only).

## Functions moved to `G` (6 class changes)

1. **`ack_bad_irq` (`xen/arch/x86/apic.c:98-112`) — `D0 -> G` (`clean`)**
   - Path: A PV64 stub domain (`XSM_DM_PRIV` for its target driver-domain HVM qube such as `sys-net` or `sys-usb`) can invoke `PHYSDEVOP_unmap_pirq` (`xen/arch/x86/physdev.c:145`) -> `unmap_domain_pirq()` (`xen/arch/x86/irq.c:2490`), which sets `desc->handler = &no_irq_type` and unlocks `desc->lock` (`irq.c:2494`) before `msi_free_irq()` -> `destroy_irq()` -> `_clear_irq_vector()` (`irq.c:2510, 360`) clears `vector_irq[vector]` (similarly on `PHYSDEVOP_map_pirq` error paths at `irq.c:2355` and `msi.c:538`). An in-flight MSI from the driver domain's passthrough PCI device arriving in that window enters `do_IRQ()` (`irq.c:2041`) -> `no_irq_type.ack` (`irq_ack_none`, `irq.c:482`) -> `ack_bad_irq(desc->irq)`.
   - Review: Audited against items a-l; only logs internal `desc->irq` and executes `if (cpu_has_apic) ack_APIC_irq()`. Clean.

2. **`reprogram_timer` (`xen/arch/x86/apic.c:1211-1239`) — `D0 -> G` (`lead`: `LEAD X44-0264-01`)**
   - Path: Any default PVH, HVM, or PV64 guest controls `s_time_t timeout` (up to `STIME_MAX - 1`) via `VCPUOP_set_singleshot_timer` (`xen/common/domain.c:2275`), `SCHEDOP_poll` (`xen/common/sched/core.c:1509`), or HVM/PVH `MSR_IA32_TSC_DEADLINE` (`xen/arch/x86/hvm/vlapic.c:1236`) -> `set_timer()` -> `timer_softirq_action()` (`xen/common/timer.c:537`) -> `reprogram_timer(this_cpu(timer_deadline))` (also via `hpet_broadcast_exit` at `hpet.c:780` and `pit_broadcast_exit` at `time.c:2733`).
   - Review: Audited against items a-l; unguarded `stime2tsc(timeout)` call in the default `tdt_enabled` branch (`apic.c:1222`) allows far-future guest deadlines to overflow `scale_delta()` shift / `local_tsc + delta` (duplicate of `EXP-U19/finding-02` / `XEN-KITS-PUBLIC/stime2tsc`). Lead recorded.

3. **`apic_timer_interrupt` (`xen/arch/x86/apic.c:1241-1246`) — `D0 -> G` (`clean`)**
   - Path: Registered on `LOCAL_TIMER_VECTOR` (`0xfa`) by `apic_intr_init()` (`apic.c:1337`); directly fired via `do_IRQ()` (`xen/arch/x86/irq.c:1995`) whenever any guest-programmed timer expires on the host LAPIC (including repeatedly during the `reprogram_timer()` TDT overflow).
   - Review: Audited against items a-l; only executes `ack_APIC_irq()`, `perfc_incr(apic_timer)`, and `raise_softirq(TIMER_SOFTIRQ)`. Clean.

4. **`spurious_interrupt` (`xen/arch/x86/apic.c:1260-1285`) — `D0 -> G` (`clean`)**
   - Path: Registered on `SPURIOUS_APIC_VECTOR` (`0xff`) by `apic_intr_init()` (`apic.c:1340`). Under Qubes' release build (`NDEBUG` defined, `# CONFIG_DEBUG is not set`), `opt_nmi` defaults to `"dom0"` (`xen/arch/x86/traps.c:64`), so a PCI SERR NMI caused by a passthrough PCI device in a driver domain executes `pci_serr_error()` (`traps.c:1890`) -> `trigger_nmi_continuation()` (`traps.c:2022`) -> `send_IPI_self(SPURIOUS_APIC_VECTOR)` -> `spurious_interrupt()`. Also reachable by a passthrough PCI device forging an MSI to vector `0xff` when `!iommu_intremap`.
   - Review: Audited against items a-l; checks `apic_isr_read(SPURIOUS_APIC_VECTOR)` before `ack_APIC_irq()`, checks internal booleans `nmi_check_continuation()` and `state_dump_pending`, takes no guest data. Clean.

5. **`error_interrupt` (`xen/arch/x86/apic.c:1291-1320`) — `D0 -> G` (`clean`, conditional on `!iommu_intremap`)**
   - Path: Registered on `ERROR_APIC_VECTOR` (`0xfe`) by `apic_intr_init()` (`apic.c:1341`). On systems without interrupt remapping (`!iommu_intremap`), a passthrough PCI device in a driver domain can issue an MSI with an illegal vector (`< 0x10`) or vector `0xfe`, raising `ERROR_APIC_VECTOR` -> `do_IRQ()` (`irq.c:1995`) -> `error_interrupt()`. (Blocked by IOMMU when `iommu_intremap` is active.)
   - Review: Audited against items a-l; reads/clears `APIC_ESR`, sends LAPIC EOI, formats fixed 8-element `esr_fields[]` / `entries[8]` table, logs at `XENLOG_DEBUG` only. Clean.

6. **`check_for_unexpected_msi` (`xen/arch/x86/apic.c:1458-1461`) — `D0 -> G` (`clean`, conditional on `untrusted_msi`)**
   - Path: Called from `entry_int80` (`xen/arch/x86/x86_64/entry.S:464-467`) on every `int $0x80` executed by any PV64 guest (including Qubes' PV64 Linux stub domains) whenever `untrusted_msi` is `true` (set at `xen/drivers/passthrough/vtd/iommu.c:2774-2776` when a PCI device is assigned to a domU with `!iommu_intremap`), and directly entered if a rogue passthrough PCI device without IR forges an MSI on vector `0x80`. (The second call site `do_entry_int82` in `xen/arch/x86/pv/hypercall.c:186` is under `#ifdef CONFIG_PV32`, which is disabled in Qubes.)
   - Review: Audited against items a-l; `vector` is hardcoded to `0x80` in `entry.S:466` (reserved in `used_vectors` as `LEGACY_SYSCALL_VECTOR`, `irq.c:453`). `BUG_ON(apic_isr_read(0x80))` is an intentional fail-closed security mitigation (commit `10fbbbcab8`, CVE-2011-1898) and cannot be triggered by normal software `int $0x80`. Clean.

## Functions remaining non-G (37 functions, `unreachable`)

- **D0 runtime / dom0 / hardware-PM only (19 functions):**
  `get_maxlvt`, `clear_local_APIC`, `disconnect_bsp_APIC`, `disable_local_APIC`, `apic_pm_activate`, `__enable_x2apic`, `resume_x2apic`, `setup_local_APIC`, `lapic_suspend`, `lapic_resume`, `x2apic_ap_setup`, `__setup_APIC_LVTT`, `setup_APIC_timer`, `setup_secondary_APIC_clock`, `disable_APIC_timer`, `enable_APIC_timer`, `smp_send_state_dump`, `pmu_interrupt`, `current_local_apic_mode`.
  - Notes: `disable_APIC_timer` / `enable_APIC_timer` are host deep C-state power management wired only on pre-ARAT CPUs (`cpu_idle.c:113-121`) with zero guest inputs (`void`). `pmu_interrupt` is unreachable by guests under Qubes defaults because `opt_vpmu_enabled == 0` / `vpmu_mode == XENPMU_MODE_OFF` (`vpmu.c:35-36, 649, 821`). `setup_local_APIC`, `x2apic_ap_setup`, `setup_secondary_APIC_clock`, `clear_local_APIC`, `get_maxlvt`, `__setup_APIC_LVTT`, `setup_APIC_timer`, `apic_pm_activate`, `__enable_x2apic` run only at boot or during dom0-only CPU hotplug (`XENPF_cpu_online`/`offline`, `XEN_SYSCTL_cpu_hotplug`, `core_parking`) or dom0 ACPI S3 (`XENPF_enter_acpi_sleep`). `lapic_suspend`, `lapic_resume`, `resume_x2apic` are dom0 S3 only. `disconnect_bsp_APIC`, `disable_local_APIC`, `current_local_apic_mode` are boot/S3/shutdown/crash only. `smp_send_state_dump` is serial console / dom0 `XEN_SYSCTL_debug_keys` / crash only.

- **Boot-only `__init` functions (18 functions, freed after boot):**
  `connect_bsp_APIC`, `verify_local_APIC`, `init_bsp_APIC`, `lapic_disable`, `apic_set_verbosity`, `detect_init_APIC`, `x2apic_bsp_setup`, `init_apic_mappings`, `get_8254_timer_count`, `wait_8254_wraparound`, `check_deadline_errata`, `apic_tmcct_read`, `calibrate_APIC_clock`, `setup_boot_APIC_clock`, `apic_intr_init`, `APIC_init_uniprocessor`, `apic_mode_to_str`, `record_boot_APIC_mode`.

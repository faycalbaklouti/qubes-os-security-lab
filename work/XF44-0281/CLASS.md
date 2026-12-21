# Class Check for X44-0281 (`xen/arch/x86/io_apic.c:1-1476`)

Chunk: `X44-0281` | tree `r44` (Xen `4.22.0` + `qubes-vmm-xen` `main` `9b0525df4bcc`) | initial class `D0` | 50 functions | `xen/arch/x86/io_apic.c:1-1476`.

Checking every direct and function-pointer caller across `r44` under Qubes OS defaults (`CONFIG_XSM` unset -> dummy XSM policy in `xen/include/xsm/dummy.h`, PVH AppVMs, HVM driver domains such as `sys-net` and `sys-usb` with PCI passthrough and PV64 Linux stub domains, `iommu_intremap` enabled, and `APIC_LVR_DIRECTED_EOI` setting `ioapic_ack_new = false` + `directed_eoi_enabled = true` in `xen/arch/x86/apic.c:350-361`) shows that **17 functions move from `D0` to `G`**. The remaining **33 functions** stay non-G (18 `D0` dom0/debug-key/shutdown-only and 15 `BOOT` boot-only).

## Functions Moved from `D0` to `G` (17)

### Group 1: Pre-XSM Reachable by Any Unprivileged Guest via `XEN_DOMCTL_gsi_permission` (3 functions)

Any unprivileged guest (PVH AppVM, HVM qube, PV64 stub domain, or driver domain) can invoke `__HYPERVISOR_domctl` (`xen/include/hypercall-defs.c:278`, `domctl` enabled for `pv32`, `pv64`, `hvm32`, `hvm64`) with `cmd = XEN_DOMCTL_gsi_permission`, `interface_version = XEN_DOMCTL_INTERFACE_VERSION`, `domain = 0` (dom0 always exists, passing `rcu_lock_domain_by_id()` at `xen/common/domctl.c:370`), `flags = 0`, and an attacker-controlled `unsigned int gsi`. `do_domctl()` dispatches `XEN_DOMCTL_gsi_permission` to `arch_do_domctl()` at `xen/common/domctl.c:538-543` before `xsm_domctl()` (`:550`), and `arch_do_domctl()` calls `gsi_2_irq(gsi)` at `xen/arch/x86/domctl.c:302` **before** `xsm_irq_permission(XSM_PRIV, d, irq, flags)` (`:309`).

1. **`gsi_2_irq`** (`xen/arch/x86/io_apic.c:997-1014`) — `D0` -> `G` (`clean`)
   - Path: `do_domctl()` (`common/domctl.c:538-542`) -> `arch_do_domctl()` (`arch/x86/domctl.c:302`) -> `gsi_2_irq(gsi)`.
   - Note: `gsi_2_irq()` itself validates `gsi > highest_gsi()` (`-ERANGE`) and `ioapic < 0` (`-EINVAL`) safely; the pre-XSM call site (`arch/x86/domctl.c:302`) and un-rate-limited `printk(KERN_ERR)` (`arch/x86/mpparse.c:862`) are outside this chunk and already tracked in `XF44-0005-04` (`XV-001B`) and `XF44-0018-01`.
2. **`find_irq_entry`** (`xen/arch/x86/io_apic.c:647-659`) — `D0` -> `G` (`clean`)
   - Path: `XEN_DOMCTL_gsi_permission` -> `gsi_2_irq(gsi)` (`io_apic.c:1011`) -> `apic_pin_2_gsi_irq(ioapic, pin)` (`io_apic.c:2189`) -> `find_irq_entry(apic, pin, mp_INT)`.
3. **`pin_2_irq`** (`xen/arch/x86/io_apic.c:954-995`) — `D0` -> `G` (`clean`)
   - Path: `XEN_DOMCTL_gsi_permission` -> `gsi_2_irq(gsi)` (`io_apic.c:1011`) -> `apic_pin_2_gsi_irq(ioapic, pin)` (`io_apic.c:2191`, when `idx >= 0`, e.g., legacy/ISA-overridden GSIs in `mp_irqs[]`) -> `pin_2_irq(idx, apic, pin)`.

### Group 2: Reachable by PV64 Stub Domains (`XSM_DM_PRIV`) and Driver Domains via Passthrough IO-APIC / GSI Interrupts (14 functions)

In Qubes OS, driver domains such as `sys-net` and `sys-usb` are HVM qubes with PCI devices passed through and a PV64 Linux stub domain (`src->target == d`, passing `XSM_DM_PRIV`). `libxl` grants `irq_permit_access` for passed-through PCI legacy GSIs to both the stub domain and target HVM domain (`tools/libs/light/libxl_pci.c:1397,1405`). The following paths reach `ioapic_level_type` and `ioapic_edge_type` callbacks (`xen/arch/x86/io_apic.c:1724-1743`) and their chunk-X44-0281 helpers:

- **Stubdom bind/unbind**: `do_domctl(XEN_DOMCTL_bind_pt_irq / unbind_pt_irq)` (`arch/x86/domctl.c:615-680`, gated by `XSM_DM_PRIV` + `irq_access_permitted`) -> `pt_irq_create_bind()` / `pt_irq_destroy_bind()` (`drivers/passthrough/x86/hvm.c:521,689`) -> `pirq_guest_bind()` (`arch/x86/irq.c:1704,1708`, calling `set_affinity` and `startup`) / `pirq_guest_unbind()` (`arch/x86/irq.c:1788,1816,1831,1839`, calling `end`, `disable`, and `shutdown`); also PV stubdom `EVTCHNOP_bind_pirq` / `EVTCHNOP_close` (`common/event_channel.c:670,740`).
- **Driver-domain EOI and affinity move**: HVM vIO-APIC EOI (`arch/x86/hvm/vioapic.c:547`), vIO-APIC level->edge write (`vioapic.c:286`), or vPIC EOI (`arch/x86/hvm/vpic.c:232,280`) -> `hvm_dpci_eoi()` (`drivers/passthrough/x86/hvm.c:982`) -> `pirq_guest_eoi()` -> `desc_guest_eoi()` (`arch/x86/irq.c:1527,1540`); also `PHYSDEVOP_eoi` (`arch/x86/hvm/hypercall.c:78`, `arch/x86/physdev.c:218`), PV `PHYSDEVOP_IRQ_UNMASK_NOTIFY` (`physdev.c:280`), `EVTCHNOP_bind_vcpu` -> `pirq_set_affinity()` -> `irq_set_affinity()` (`common/event_channel.c:1233`, setting `IRQ_MOVE_PENDING`), driver-domain withholding EOI for 1 ms (`irq_guest_eoi_timer_fn()`, `irq.c:1257,1264`), and passed-through PCI device INTx interrupts (`do_IRQ()` `irq.c:2041,2052,2115` and `irq_ratelimit_timer_fn()` `irq.c:1030`).

4. **`pin_list_next`** (`xen/arch/x86/io_apic.c:194-200`) — `D0` -> `G` (`clean`)
   - Called by `modify_IO_APIC_irq` (`:483`), `__eoi_IO_APIC_irq` (`:543`), `set_ioapic_affinity_irq` (`:627`), and `io_apic_level_ack_pending` (`:1579`, G-class in `X44-0282`).
5. **`__ioapic_read_entry`** (`xen/arch/x86/io_apic.c:257-274`) — `D0` -> `G` (`clean`)
   - Called by `modify_IO_APIC_irq` (`:489`), `set_ioapic_affinity_irq` (`:634`), `__io_apic_eoi` (`:352,363`), and `io_apic_read_remap_rte` (`drivers/passthrough/vtd/intremap.c:409`, via `iommu_read_apic_from_ire`).
6. **`__ioapic_write_entry`** (`xen/arch/x86/io_apic.c:288-310`) — `D0` -> `G` (`clean`)
   - Called by `modify_IO_APIC_irq` (`:492`), `set_ioapic_affinity_irq` (`:637`), `__io_apic_eoi` (`:370,376,378,384`), and the VT-d/AMD-Vi `iommu_update_ire_from_apic` callbacks (`vtd/intremap.c:432`, `amd/iommu_intr.c:345,362`).
7. **`__io_apic_eoi`** (`xen/arch/x86/io_apic.c:334-387`) — `D0` -> `G` (`clean`)
   - Called via `eoi_IO_APIC_irq` (`:555`) -> `__eoi_IO_APIC_irq` (`:547`) from `end_level_ioapic_irq_old` (`:1653,1658`, active default on CPUs with `APIC_LVR_DIRECTED_EOI` per `apic.c:350-361`) and `end_level_ioapic_irq_new` (`:1694`, on vector moves).
8. **`modify_IO_APIC_irq`** (`xen/arch/x86/io_apic.c:478-494`) — `D0` -> `G` (`clean`)
   - Called by `__mask_IO_APIC_irq` (`:499`), `__unmask_IO_APIC_irq` (`:505`), `__edge_IO_APIC_irq` (`:511`), and `__level_IO_APIC_irq` (`:517`).
9. **`__mask_IO_APIC_irq`** (`xen/arch/x86/io_apic.c:497-500`) — `D0` -> `G` (`clean`)
   - Called by `mask_IO_APIC_irq` (`:525`) and `end_level_ioapic_irq_new` (`:1707`).
10. **`__unmask_IO_APIC_irq`** (`xen/arch/x86/io_apic.c:503-506`) — `D0` -> `G` (`clean`)
    - Called by `unmask_IO_APIC_irq` (`:534`), `startup_edge_ioapic_irq` (`:1511`, G-class in `X44-0282`), and `end_level_ioapic_irq_new` (`:1711`).
11. **`__edge_IO_APIC_irq`** (`xen/arch/x86/io_apic.c:509-512`) — `D0` -> `G` (`clean`)
    - Called by `mask_and_ack_level_ioapic_irq` (`:1641`, when `!directed_eoi_enabled && !is_level`) and `end_level_ioapic_irq_new` (`:1708`, when `ioapic_ack_new && !apic_tmr_read(desc->arch.vector)`).
12. **`__level_IO_APIC_irq`** (`xen/arch/x86/io_apic.c:515-518`) — `D0` -> `G` (`clean`)
    - Called immediately after `__edge_IO_APIC_irq` by `mask_and_ack_level_ioapic_irq` (`:1642`) and `end_level_ioapic_irq_new` (`:1709`).
13. **`mask_IO_APIC_irq`** (`xen/arch/x86/io_apic.c:520-527`) — `D0` -> `G` (`clean`)
    - Hooked at `ioapic_level_type.shutdown` (`:1737`) and `.disable` (`:1739`), and called by `ack_edge_ioapic_irq` (`:1529`), `mask_and_ack_level_ioapic_irq` (`:1605`), and `end_level_ioapic_irq_old` (`:1657`). Reached via stubdom `XEN_DOMCTL_unbind_pt_irq` -> `pirq_guest_unbind()`, `do_IRQ` ratelimiting, and `move_native_irq()`.
14. **`unmask_IO_APIC_irq`** (`xen/arch/x86/io_apic.c:529-536`) — `D0` -> `G` (`clean`)
    - Hooked at `ioapic_edge_type.enable` (`:1728`) and `ioapic_level_type.enable` (`:1738`), and called by `startup_level_ioapic_irq` (`:1549`) and `end_level_ioapic_irq_old` (`:1665`). Reached via stubdom `XEN_DOMCTL_bind_pt_irq` -> `pirq_guest_bind()`, `move_native_irq()`, and `irq_ratelimit_timer_fn()`.
15. **`__eoi_IO_APIC_irq`** (`xen/arch/x86/io_apic.c:538-549`) — `D0` -> `G` (`clean`)
    - Called by `eoi_IO_APIC_irq` (`:555`).
16. **`eoi_IO_APIC_irq`** (`xen/arch/x86/io_apic.c:551-557`) — `D0` -> `G` (`clean`)
    - Called by `end_level_ioapic_irq_old` (`:1653,1658`, active default with `APIC_LVR_DIRECTED_EOI`) and `end_level_ioapic_irq_new` (`:1694`).
17. **`set_ioapic_affinity_irq`** (`xen/arch/x86/io_apic.c:612-642`) — `D0` -> `G` (`clean`)
    - Hooked at `ioapic_edge_type.set_affinity` (`:1731`) and `ioapic_level_type.set_affinity` (`:1742`). Reached via stubdom `XEN_DOMCTL_bind_pt_irq` -> `pirq_guest_bind()` (`irq.c:1704`) and driver-domain `EVTCHNOP_bind_vcpu` -> `pirq_set_affinity()` -> `move_masked_irq()` (`irq.c:808`).

## Remaining Functions Keeping Non-G Class (33)

| Category | Count | Functions | Reason |
|---|---:|---|---|
| Dom0 / debug-key / shutdown only (`D0`) | 18 | `share_vector_maps`, `add_pin_to_irq`, `remove_pin_from_irq`, `io_apic_get_used_vector_map`, `ioapic_read_entry`, `ioapic_write_entry`, `clear_IO_APIC_pin`, `clear_IO_APIC`, `setup_ioapic_dest`, `EISA_ELCR`, `MPBIOS_trigger`, `irq_trigger`, `IO_APIC_irq_trigger`, `ioapic_register_intr`, `UNEXPECTED_IO_APIC`, `__print_IO_APIC`, `_print_IO_APIC_keyhandler`, `disable_IO_APIC` | Gated by `xsm_apic(XSM_PRIV)` (`PHYSDEVOP_apic_write`), `xsm_resource_setup_gsi(XSM_PRIV)` (`PHYSDEVOP_setup_gsi`) / `is_hardware_domain` (`vioapic_hwdom_map_gsi`), `xsm_platform_op(XSM_PRIV)` (`XENPF_platform_quirk`), `xsm_sysctl(XSM_PRIV)` / serial console (`'z'` and `'i'` debug keys), initial IO-APIC vector allocation before `desc->handler` is set (`io_apic_get_used_vector_map`), or host reboot/shutdown/crash (`smp_send_stop` / `crash.c`). |
| Boot only (`BOOT` within `D0` file) | 15 | `replace_pin_at_irq`, `alloc_ioapic_entries`, `save_IO_APIC_setup`, `mask_IO_APIC_setup`, `restore_IO_APIC_setup`, `free_ioapic_entries`, `find_isa_irq_pin`, `find_isa_irq_apic`, `MPBIOS_polarity`, `irq_polarity`, `setup_IO_APIC_irqs`, `setup_ExtINT_IRQ0_pin`, `print_IO_APIC`, `enable_IO_APIC`, `timer_irq_works` | `__init` boot-time functions or helpers called exclusively from `__init` BSP boot routines (`x2apic_bsp_setup`, `iommu_hardware_setup`, `setup_IO_APIC`, `check_timer`, `APIC_init_uniprocessor`, `smp_prepare_cpus`). |

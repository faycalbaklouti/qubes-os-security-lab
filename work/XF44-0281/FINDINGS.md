# Findings for X44-0281 (`xen/arch/x86/io_apic.c:1-1476`)

No leads.

## Summary of Review

- **Class check (`CLASS.md`):** 17 of the 50 functions in this `D0`-classed chunk are reachable by unprivileged guests, PV64 stub domains, or PCI-passthrough driver domains under Qubes OS defaults and were moved from `D0` to `G`:
  - 3 functions (`gsi_2_irq`, `find_irq_entry`, `pin_2_irq`) are reachable pre-XSM by any unprivileged PVH, HVM, or PV64 guest via `__HYPERVISOR_domctl(XEN_DOMCTL_gsi_permission)` (`xen/common/domctl.c:538-542` -> `xen/arch/x86/domctl.c:302`).
  - 14 functions (`pin_list_next`, `__ioapic_read_entry`, `__ioapic_write_entry`, `__io_apic_eoi`, `modify_IO_APIC_irq`, `__mask_IO_APIC_irq`, `__unmask_IO_APIC_irq`, `__edge_IO_APIC_irq`, `__level_IO_APIC_irq`, `mask_IO_APIC_irq`, `unmask_IO_APIC_irq`, `__eoi_IO_APIC_irq`, `eoi_IO_APIC_irq`, `set_ioapic_affinity_irq`) are reachable by PV64 stub domains (`XEN_DOMCTL_bind_pt_irq` / `unbind_pt_irq`, `XSM_DM_PRIV`) and HVM/PV driver domains (`sys-net`, `sys-usb`) through passthrough legacy GSI interrupts, vIO-APIC/vPIC EOI (`hvm_dpci_eoi`), `PHYSDEVOP_eoi`, `EVTCHNOP_bind_vcpu`, and interrupt ratelimiting/EOI timers.
- **Bug-class pass (`CHECKLIST.md`, items a–l):** None of the 17 G-class functions contains a security defect inside `xen/arch/x86/io_apic.c:1-1476`. All guest-controlled `gsi` values in `gsi_2_irq()` are bounds-checked (`gsi > highest_gsi()`, `mp_find_ioapic(gsi) < 0`) without guest-indexed arrays; all 14 IO-APIC IRQ handlers/helpers operate exclusively on hypervisor-owned `irq_desc` and `irq_2_pin[]` entries under `desc->lock` and `ioapic_lock` with consistent lock ordering and no `BUG_ON`/`panic` paths.
- **Memory-safety sweep of the 33 non-G (`D0`/`BOOT`) functions:** No clear memory-safety defect (`code-note`) was found inside `xen/arch/x86/io_apic.c:1-1476`.
- **Related defects outside this chunk (already tracked elsewhere, not duplicated here):**
  - Pre-XSM call to `gsi_2_irq(gsi)` in `arch/x86/domctl.c:302` and un-rate-limited `printk(KERN_ERR)` in `arch/x86/mpparse.c:862`: tracked and verified in `XF44-0005-04` (`XV-001B`) and `XF44-0018-01`.
  - AMD-Vi `flush_command_buffer()` per-CPU `poll_slot` reentrancy reachable from `set_ioapic_affinity_irq()` -> `__ioapic_write_entry()` -> `amd_iommu_ioapic_update_ire()`: tracked in `XF44-0153-01` (`xen/drivers/passthrough/amd/iommu_cmd.c:60`).
  - `irq_ratelimit_timer_fn()` calling `desc->handler->enable(desc)` (`unmask_IO_APIC_irq`) without checking `IRQ_DISABLED`: tracked in `XV-015` / `X44-0144-04` (`xen/arch/x86/irq.c:1030`).
  - Dom0-only missing `reg`/`pin`/`irq` bounds checks in `ioapic_guest_read()` and `ioapic_guest_write()` (which pass unchecked values into `add_pin_to_irq()`/`__ioapic_write_entry()`): in sibling chunk `X44-0282`, already tracked as `X44-0282-01` and `X44-0282-02` (`code-note`).

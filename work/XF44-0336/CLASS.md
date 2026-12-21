# Class Changes for X44-0336 (`xen/arch/x86/include/asm/io_apic.h:1-219`)

Chunk `X44-0336` was classed `BOOT` by the setup lane (`scope.tsv`). Class verification shows that **3 of the 5 functions** are reachable at runtime by untrusted driver domains with PCI passthrough (e.g., `sys-net`, `sys-usb` under Qubes defaults) and by PV64 stub domains (`XSM_DM_PRIV`), so they move `BOOT -> G`. The other **2 functions** are unused (`built=no`, zero callers in `r44`) and remain `BOOT` (not-built).

## Summary

| Function | Lines | Setup class | Corrected class | Status |
|---|---:|---|---|---|
| `__io_apic_read` | 142-148 | `BOOT` | `G` | Moved `BOOT -> G` (clean) |
| `io_apic_read` | 150-155 | `BOOT` | `G` | Moved `BOOT -> G` (clean on G paths; dom0-only `code-note` `X44-0336-01`) |
| `__io_apic_write` | 157-163 | `BOOT` | `G` | Moved `BOOT -> G` (clean) |
| `io_apic_write` | 165-170 | `BOOT` | `BOOT` | Unchanged (`not-built`, 0 callers) |
| `io_apic_modify` | 176-181 | `BOOT` | `BOOT` | Unchanged (`not-built`, 0 callers) |

## Justifying Paths (`BOOT -> G`)

### 1. `__io_apic_read` (`xen/arch/x86/include/asm/io_apic.h:142-148`) — `BOOT -> G`
- **Path A (PV64 stub domain, `XSM_DM_PRIV`)**:
  1. `do_domctl()` (`xen/common/domctl.c:539-543`) routes `XEN_DOMCTL_bind_pt_irq` and `XEN_DOMCTL_unbind_pt_irq` directly to `arch_do_domctl()` before `xsm_domctl(XSM_PRIV)`.
  2. `arch_do_domctl()` (`xen/arch/x86/domctl.c:615-683`) checks `xsm_bind_pt_irq(XSM_DM_PRIV, d, bind)` / `xsm_unbind_pt_irq(XSM_DM_PRIV, d, bind)` (permitting a stub domain with `currd->target == d` in `xen/include/xsm/dummy.h:93-95`) and `irq_access_permitted(currd, irq)`, then calls `pt_irq_create_bind()` (`:639`) or `pt_irq_destroy_bind()` (`:673`).
  3. `pt_irq_create_bind()` (`xen/drivers/passthrough/x86/hvm.c:521`) calls `pirq_guest_bind()` (`xen/arch/x86/irq.c:1630`), which invokes `desc->handler->set_affinity()` (`:1704`, `set_ioapic_affinity_irq` at `io_apic.c:612`) and `desc->handler->startup()` (`:1708`, `startup_level_ioapic_irq` / `startup_edge_ioapic_irq` -> `unmask_IO_APIC_irq` -> `modify_IO_APIC_irq` at `io_apic.c:478`). `pt_irq_destroy_bind()` (`hvm.c:689`) calls `pirq_guest_unbind()` -> `__pirq_guest_unbind()` (`irq.c:1788,1816,1839`) -> `end_level_ioapic_irq_old()` / `mask_IO_APIC_irq()`.
  4. `set_ioapic_affinity_irq()` (`io_apic.c:634`), `modify_IO_APIC_irq()` (`io_apic.c:489`), and `__io_apic_eoi()` (`io_apic.c:352,363`) call `__ioapic_read_entry()` (`io_apic.c:257`), which calls `__io_apic_read()` directly (`io_apic.c:264-265`) when `raw || !iommu_intremap`, or via `iommu_read_apic_from_ire()` -> Intel VT-d `io_apic_read_remap_rte()` (`vtd/intremap.c:407,409,412`) / AMD-Vi `amd_iommu_read_ioapic_from_ire()` (`amd/iommu_intr.c:370`) when `iommu_intremap` is enabled.
- **Path B (HVM/PV driver domain with passed-through PCI INTx/GSI, e.g., `sys-net` / `sys-usb`)**:
  1. Guest vIOAPIC EOI / trigger-mode write (`xen/arch/x86/hvm/vioapic.c:286,547`) or vPIC EOI (`xen/arch/x86/hvm/vpic.c:232,280`) -> `hvm_dpci_eoi()` (`drivers/passthrough/x86/hvm.c:982`) -> `hvm_pirq_eoi()` (`:912`) -> `pirq_guest_eoi()` (`irq.c:1498`), OR `do_physdev_op(PHYSDEVOP_eoi)` (`physdev.c:218`, permitted for HVM domains with `has_pirq(currd)` at `hvm/hypercall.c:78-83`) / `PHYSDEVOP_IRQ_UNMASK_NOTIFY` (`physdev.c:280`) -> `pirq_guest_eoi()`, OR PV `EVTCHNOP_bind_pirq` (`event_channel.c:670`) / `EVTCHNOP_close` (`event_channel.c:740`).
  2. `desc_guest_eoi()` (`irq.c:1527`, or via `flush_ready_eoi()` at `irq.c:1455`) invokes `desc->handler->end()` (`end_level_ioapic_irq_old` at `io_apic.c:1647` or `end_level_ioapic_irq_new` at `io_apic.c:1668`), reaching `__io_apic_read()` via `eoi_IO_APIC_irq()`, `mask_IO_APIC_irq()`/`unmask_IO_APIC_irq()`, and `io_apic_level_ack_pending()` -> `io_apic_read()`.

### 2. `io_apic_read` (`xen/arch/x86/include/asm/io_apic.h:150-155`) — `BOOT -> G`
- **Path (driver domain or PV64 stub domain with passed-through level-triggered GSI IRQ)**:
  1. `IRQ_MOVE_PENDING` is set on the passthrough GSI `irq_desc` via `EVTCHNOP_bind_vcpu` (`xen/common/event_channel.c:1233`) or vCPU migration (`evtchn_move_pirqs` at `event_channel.c:1727`) -> `pirq_set_affinity()` (`irq.c:972`) -> `irq_set_affinity()` (`irq.c:959,969`).
  2. The driver domain triggers EOI (via vIOAPIC/vPIC EOI -> `hvm_dpci_eoi()`, `PHYSDEVOP_eoi`, or `PHYSDEVOP_IRQ_UNMASK_NOTIFY` -> `pirq_guest_eoi()` -> `desc_guest_eoi()`), or the PV64 stub domain calls `XEN_DOMCTL_unbind_pt_irq` (`__pirq_guest_unbind()` at `irq.c:1788`).
  3. `desc->handler->end()` executes `end_level_ioapic_irq_old()` (`io_apic.c:1659-1660`, when `directed_eoi_enabled`) or `end_level_ioapic_irq_new()` (`io_apic.c:1700-1701`), calling `io_apic_level_ack_pending(desc->irq)` (`io_apic.c:1573`), which calls `io_apic_read(entry->apic, 0x10 + pin*2)` (`io_apic.c:1586`).

### 3. `__io_apic_write` (`xen/arch/x86/include/asm/io_apic.h:157-163`) — `BOOT -> G`
- **Paths**: Same stub-domain (`XEN_DOMCTL_bind_pt_irq` / `XEN_DOMCTL_unbind_pt_irq`) and driver-domain (`hvm_dpci_eoi`, `PHYSDEVOP_eoi`, `PHYSDEVOP_IRQ_UNMASK_NOTIFY`, `EVTCHNOP_bind_pirq`/`close`/`bind_vcpu`) call chains as `__io_apic_read`.
- `set_ioapic_affinity_irq()` (`io_apic.c:637`), `modify_IO_APIC_irq()` (`io_apic.c:492`), and `__io_apic_eoi()` (`io_apic.c:370,376,378,384`) call `__ioapic_write_entry()` (`io_apic.c:288`), which calls `__io_apic_write()` directly (`io_apic.c:294-295`) when `raw || !iommu_intremap`, or via `iommu_update_ire_from_apic()` -> Intel VT-d `io_apic_write_remap_rte()` (`vtd/intremap.c:432`) / AMD-Vi `amd_iommu_ioapic_update_ire()` (`amd/iommu_intr.c:345,362`) -> `__ioapic_write_entry(apic, pin, true, ...)` -> `__io_apic_write()` (`io_apic.c:294-295`) when `iommu_intremap` is enabled.

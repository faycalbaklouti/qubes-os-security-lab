# Class Check for X44-0282 (`xen/arch/x86/io_apic.c:1477-2542`)

The setup lane classed `xen/arch/x86/io_apic.c` (and chunk `X44-0282`) as `D0`. Checking every direct and function-pointer caller across `r44` shows that **8 functions move from `D0` to `G`** because an untrusted guest, a compromised PV64 stub domain, or a driver domain with a passed-through PCI device (`sys-net`, `sys-usb`) can reach them under Qubes OS defaults (`CONFIG_XSM` off, dummy XSM policy in `xen/include/xsm/dummy.h`, AppVMs PVH, HVM driver domains with PV64 Linux stub domains).

## Functions Moved from `D0` to `G` (8)

### 1. `startup_edge_ioapic_irq` (`xen/arch/x86/io_apic.c:1500-1515`) — `D0` -> `G`
- **Hook**: `ioapic_edge_type.startup` (`xen/arch/x86/io_apic.c:1726`).
- **Attacker path**:
  - Stub domain (`XSM_DM_PRIV`) with `irq_caps` granted for its target HVM domain's PCI legacy IRQ (`tools/libs/light/libxl_pci.c:1397,1405` calls `xc_physdev_map_pirq` and `xc_domain_irq_permission` for both the stubdom and the target HVM domain): `do_domctl(XEN_DOMCTL_bind_pt_irq)` (`common/domctl.c:539`) -> `arch_do_domctl()` (`arch/x86/domctl.c:615-640`, `xsm_bind_pt_irq(XSM_DM_PRIV)` + `irq_access_permitted(currd, irq)`) -> `pt_irq_create_bind()` (`drivers/passthrough/x86/hvm.c:310,521`) -> `pirq_guest_bind()` (`arch/x86/irq.c:1708`) -> `desc->handler->startup(desc)`.
  - PV stubdom/driver domain with `irq_caps`: `EVTCHNOP_bind_pirq` (`common/event_channel.c:626-671`, `pirq_access_permitted(d, pirq)`) -> `pirq_guest_bind()` (`arch/x86/irq.c:1708`) -> `desc->handler->startup(desc)`.
- **Audit result**: `clean` (reviewed against items a–l in `CHECKLIST.md`).

### 2. `ack_edge_ioapic_irq` (`xen/arch/x86/io_apic.c:1522-1531`) — `D0` -> `G`
- **Hook**: `ioapic_edge_type.ack` (`xen/arch/x86/io_apic.c:1730`).
- **Attacker path**:
  - Hardware interrupt raised by a passed-through device bound to an edge-triggered IO-APIC GSI in a driver domain: `do_IRQ()` (`arch/x86/irq.c:2041`) -> `desc->handler->ack(desc)`.
- **Audit result**: `clean` (reviewed against items a–l in `CHECKLIST.md`).

### 3. `startup_level_ioapic_irq` (`xen/arch/x86/io_apic.c:1547-1552`) — `D0` -> `G`
- **Hook**: `ioapic_level_type.startup` (`xen/arch/x86/io_apic.c:1736`).
- **Attacker path**:
  - Same `XEN_DOMCTL_bind_pt_irq` (`arch/x86/domctl.c:615-640` -> `pt_irq_create_bind()` `drivers/passthrough/x86/hvm.c:521`) and `EVTCHNOP_bind_pirq` (`common/event_channel.c:670`) paths into `pirq_guest_bind()` (`arch/x86/irq.c:1708`) -> `desc->handler->startup(desc)` for any passed-through PCI device using a level-triggered legacy INTx GSI (e.g. `sys-net`, `sys-usb`).
- **Audit result**: `clean` (reviewed against items a–l in `CHECKLIST.md`).

### 4. `io_apic_level_ack_pending` (`xen/arch/x86/io_apic.c:1573-1596`) — `D0` -> `G`
- **Callers**: `mask_and_ack_level_ioapic_irq()` (`io_apic.c:1635`), `end_level_ioapic_irq_old()` (`io_apic.c:1660`), and `end_level_ioapic_irq_new()` (`io_apic.c:1701`) whenever `desc->status & IRQ_MOVE_PENDING` is set on a level-triggered GSI.
- **Attacker path**:
  - Reached via all guest/driver-domain/stubdom paths that invoke those three `ioapic_level_type` hooks (vIOAPIC/vPIC EOI -> `hvm_dpci_eoi`, `PHYSDEVOP_eoi`, `XEN_DOMCTL_unbind_pt_irq`, `EVTCHNOP_close`, withheld EOI 1 ms timer, and passed-through PCI INTx `do_IRQ`).
- **Audit result**: `clean` (reviewed against items a–l in `CHECKLIST.md`).

### 5. `mask_and_ack_level_ioapic_irq` (`xen/arch/x86/io_apic.c:1598-1645`) — `D0` -> `G`
- **Hook**: `ioapic_level_type.ack` (`xen/arch/x86/io_apic.c:1740`) whenever `!ioapic_ack_new`. Under Qubes defaults on modern x86 CPUs with `APIC_LVR_DIRECTED_EOI`, `verify_local_APIC()` (`arch/x86/apic.c:350-360`) sets `ioapic_ack_new = false` and `directed_eoi_enabled = true`, making this the active default ack handler.
- **Attacker path**:
  - A driver domain (`sys-net`, `sys-usb`) controlling a passed-through PCI device raises its physical legacy INTx GSI -> `do_IRQ()` (`arch/x86/irq.c:2041`) -> `desc->handler->ack(desc)`.
- **Audit result**: `clean` (reviewed against items a–l in `CHECKLIST.md`).

### 6. `end_level_ioapic_irq_old` (`xen/arch/x86/io_apic.c:1647-1666`) — `D0` -> `G`
- **Hook**: `ioapic_level_type.end` (`xen/arch/x86/io_apic.c:1741`) whenever `!ioapic_ack_new` (default on CPUs with `APIC_LVR_DIRECTED_EOI` where `directed_eoi_enabled == true`, or with `ioapic_ack=old`).
- **Attacker paths**:
  - HVM driver domain vIOAPIC EOI (`vioapic_update_EOI()` `arch/x86/hvm/vioapic.c:547`), vIOAPIC level->edge write (`vioapic_write_redirent()` `vioapic.c:286`), or vPIC EOI/ICW1 (`vpic_ioport_write()` `arch/x86/hvm/vpic.c:232,280`) -> `hvm_dpci_eoi()` (`drivers/passthrough/x86/hvm.c:982`) -> `pirq_guest_eoi()` -> `desc_guest_eoi()` (`arch/x86/irq.c:1527`) -> `desc->handler->end(desc, 0)`.
  - HVM (`has_pirq(currd)`) or PV stubdom/driver domain `PHYSDEVOP_eoi` (`arch/x86/hvm/hypercall.c:78` / `arch/x86/physdev.c:199-218`) or PV `PHYSDEVOP_IRQ_UNMASK_NOTIFY` (`physdev.c:280`) -> `pirq_guest_eoi()` -> `desc_guest_eoi()` (`irq.c:1527`).
  - Stubdom `XEN_DOMCTL_unbind_pt_irq` (`arch/x86/domctl.c:653` -> `pt_irq_destroy_bind()`) or PV `EVTCHNOP_close` (`common/event_channel.c:740`) -> `pirq_guest_unbind()` -> `__pirq_guest_unbind()` (`arch/x86/irq.c:1788`) -> `desc->handler->end(desc, 0)`.
  - Driver domain withholding EOI for 1 ms -> `irq_guest_eoi_timer_fn()` (`arch/x86/irq.c:1257`) -> `desc->handler->end(desc, 0)`, or IRQ ratelimiting in `do_IRQ()` (`irq.c:2052,2115`).
- **Audit result**: `clean` (reviewed against items a–l in `CHECKLIST.md`).

### 7. `end_level_ioapic_irq_new` (`xen/arch/x86/io_apic.c:1668-1714`) — `D0` -> `G`
- **Hook**: `ioapic_level_type.end` (`xen/arch/x86/io_apic.c:2022`) when `ioapic_ack_new == true` (CPUs without `APIC_LVR_DIRECTED_EOI` or when booted with `ioapic_ack=new`).
- **Attacker paths**:
  - The same driver-domain and stubdom EOI, unbind, timer, and hardware INTx paths above, entering via `ACKTYPE_EOI` -> `desc_guest_eoi()` / `set_eoi_ready()` -> `flush_ready_eoi()` (`arch/x86/irq.c:1455`), `do_IRQ_guest()` (`irq.c:1936`), and `do_IRQ()` (`irq.c:2115`) -> `desc->handler->end(desc, vector)`.
- **Audit result**: `clean` (reviewed against items a–l in `CHECKLIST.md`).

### 8. `apic_pin_2_gsi_irq` (`xen/arch/x86/io_apic.c:2182-2193`) — `D0` -> `G`
- **Attacker path**:
  - **Any unprivileged guest** (PV64, HVM, or PVH; `domctl` is enabled in all hypercall tables in `xen/include/hypercall-defs.c:278`) calls `do_domctl()` (`common/domctl.c:315`) with `cmd = XEN_DOMCTL_gsi_permission`, `op->domain = DOMID_SELF` (or any existing domid, resolved at `common/domctl.c:370` without an XSM check), `flags = 0`, and an attacker-controlled `u32 gsi`.
  - `common/domctl.c:538-543` dispatches `XEN_DOMCTL_gsi_permission` directly to `arch_do_domctl()` **before** `xsm_domctl(XSM_PRIV, d, op)` (`common/domctl.c:550`).
  - `arch_do_domctl()` (`arch/x86/domctl.c:291-311`) calls `irq = gsi_2_irq(gsi)` (`:302`) **before** `xsm_irq_permission(XSM_PRIV, d, irq, flags)` (`:309`).
  - `gsi_2_irq()` (`xen/arch/x86/io_apic.c:997-1014`) calls `apic_pin_2_gsi_irq(ioapic, pin)` (`:1011`).
- **Note on caller outside chunk**: Because `gsi_2_irq()` runs before `xsm_irq_permission()` at `arch/x86/domctl.c:302` (outside chunk `X44-0282`), an unprivileged guest can distinguish existing vs non-existing domids (`-ERANGE` vs `-EPERM`) and probe `highest_gsi()` / IO-APIC GSI gaps (and trigger unratelimited `printk(KERN_ERR)` at `arch/x86/mpparse.c:862` on GSI gaps). Inside `apic_pin_2_gsi_irq()` itself, `gsi_2_irq()` bounds `ioapic` and `pin` properly before calling it, so `apic_pin_2_gsi_irq()` is `clean` on the G-class path.

## Remaining Functions Keeping Non-G Class (23)

| Category | Count | Functions | Reason |
|---|---:|---|---|
| Dom0 only (`D0`, clean/unreachable) | 6 | `ioapic_suspend`, `ioapic_resume`, `io_apic_set_pci_routing`, `ioapic_physbase_to_id`, `delivery_mode_2_str`, `dump_ioapic_irq_info` | Gated by `xsm_platform_op(XSM_PRIV)`, `xsm_resource_setup_gsi(XSM_PRIV)` / `is_hardware_domain`, `xsm_apic(XSM_PRIV)`, or `xsm_sysctl(XSM_PRIV)` / serial console |
| Dom0 only (`D0`, `code-note` leads) | 2 | `ioapic_guest_read`, `ioapic_guest_write` | Gated by `xsm_apic(XSM_PRIV)` (`physdev.c:387,401`), PV only; clear memory-safety bugs recorded in `FINDINGS.md` |
| Hardware / Xen IRQ0 only (`D0`) | 3 | `enable_lapic_irq`, `disable_lapic_irq`, `ack_lapic_irq` | `lapic_irq_type` is assigned solely to Xen's internal timer `irq_desc[0]` in `__init check_timer()` (`io_apic.c:1956`, `time.c:2667`) |
| Boot only (`BOOT` within `D0` file) | 12 | `setup_ioapic_ack`, `init_IO_APIC_traps`, `unlock_ExtINT_logic`, `check_timer`, `ioapic_pm_state_alloc`, `setup_IO_APIC`, `io_apic_get_version`, `io_apic_get_redir_entries`, `bad_ioapic_register`, `ioapic_init_mappings`, `ioapic_init`, `arch_hwdom_irqs` | `__init` / `__hwdom_init` boot-time setup, cmdline parameter parsing, or firmware table probing only |

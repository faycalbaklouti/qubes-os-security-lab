# Class Verification for X44-0279 (`xen/arch/x86/i8259.c`)

Initial class from `chunks.tsv` / `scope.tsv`: `D0`.
Class changes (`D0 -> G`): **6 functions**.

## Functions moved from D0 to G

Under Qubes OS, driver domains (`sys-net`, `sys-usb`) are HVM domains with PCI passthrough backed by a PV64 stub domain (`sys-net-dm`, `sys-usb-dm`). When `libxl` attaches a PCI device with a legacy INTx line `0 < irq < PCI_IRQ_LINE_LIMIT` (`tools/libs/light/libxl_pci.c:1394-1413`), dom0 calls `xc_physdev_map_pirq` and `xc_domain_irq_permission` for both the target HVM domain and its PV64 stub domain, granting `irq_access_permitted(d, irq)`. If a passed-through device uses a legacy GSI `1..15` (`platform_legacy_irq(irq)`), Xen allows the PV64 stub domain or driver domain to trigger the following six functions directly via hypercalls or HVM virtual EOI:

1. **`_disable_8259A_irq`** (`xen/arch/x86/i8259.c:97-110`): `D0 -> G`
   - **Path 1 (IO-APIC edge legacy IRQ — boot default for non-overridden GSIs 1..15):**
     - PV64 stub domain or PV driver domain: `EVTCHNOP_bind_pirq` (`xen/common/event_channel.c:626` -> `pirq_access_permitted` `:639` -> `pirq_guest_bind` `:670`)
     - Or PV64 stub domain targeting its HVM driver domain: `XEN_DOMCTL_bind_pt_irq` (`xen/arch/x86/domctl.c:615` -> `xsm_bind_pt_irq(XSM_DM_PRIV)` `:624` -> `irq_access_permitted(currd, irq)` `:634` -> `pt_irq_create_bind` `:639` -> `xen/drivers/passthrough/x86/hvm.c:521`)
     - -> `pirq_guest_bind()` (`xen/arch/x86/irq.c:1630` -> `desc->handler->startup(desc)` `:1708`)
     - -> `startup_edge_ioapic_irq(desc)` (`xen/arch/x86/io_apic.c:1500` -> `if (platform_legacy_irq(desc->irq))` `:1506` -> `disable_8259A_irq(desc)` `:1507`)
     - -> `_disable_8259A_irq(desc->irq)` (`xen/arch/x86/i8259.c:114`).
     - *Precondition:* dom0 granted `irq_permit_access` for a legacy GSI `1..15` whose `desc->handler` remains `&ioapic_edge_type` (the boot default from `mp_config_acpi_legacy_irqs` + `setup_IO_APIC_irqs` unless `PHYSDEVOP_setup_gsi` reprogrammed it to `&ioapic_level_type`).
   - **Path 2 (XT-PIC legacy IRQ fallback):**
     - `EVTCHNOP_close` (`xen/common/event_channel.c:740`) or `XEN_DOMCTL_unbind_pt_irq` (`xen/arch/x86/domctl.c:662,668,673` -> `pt_irq_destroy_bind` -> `xen/drivers/passthrough/x86/hvm.c:689`) -> `pirq_guest_unbind()` -> `__pirq_guest_unbind()` (`xen/arch/x86/irq.c:1816,1839`) -> `desc->handler->disable(desc)` / `shutdown(desc)` -> `disable_8259A_irq(desc)` -> `_disable_8259A_irq(desc->irq)`.
     - *Precondition:* permitted legacy IRQ `1..15` has `desc->handler == &i8259A_irq_type` (via `make_8259A_irq` in `init_IO_APIC_traps` or non-IO-APIC system).

2. **`disable_8259A_irq`** (`xen/arch/x86/i8259.c:112-115`): `D0 -> G`
   - Same two paths as `_disable_8259A_irq` above (`pirq_guest_bind` -> `startup_edge_ioapic_irq` -> `disable_8259A_irq`; and `__pirq_guest_unbind` -> `i8259A_irq_type.{disable,shutdown}`).

3. **`i8259A_irq_pending`** (`xen/arch/x86/i8259.c:132-146`): `D0 -> G`
   - **Path:** `EVTCHNOP_bind_pirq` (`xen/common/event_channel.c:670`) or `XEN_DOMCTL_bind_pt_irq` (`xen/arch/x86/domctl.c:624,634,639` -> `xen/drivers/passthrough/x86/hvm.c:521`) -> `pirq_guest_bind()` (`xen/arch/x86/irq.c:1708`) -> `startup_edge_ioapic_irq(desc)` (`xen/arch/x86/io_apic.c:1506,1508`) -> `i8259A_irq_pending(desc->irq)`.
   - *Precondition:* dom0 granted `irq_permit_access` for a legacy GSI `1..15` whose `desc->handler == &ioapic_edge_type`.

4. **`startup_8259A_irq`** (`xen/arch/x86/i8259.c:49-53`): `D0 -> G`
   - **Path:** `EVTCHNOP_bind_pirq` (`xen/common/event_channel.c:670`) or `XEN_DOMCTL_bind_pt_irq` (`xen/arch/x86/domctl.c:624,634,639` -> `xen/drivers/passthrough/x86/hvm.c:521`) -> `pirq_guest_bind()` (`xen/arch/x86/irq.c:1708`) -> `desc->handler->startup(desc)` (`i8259A_irq_type.startup`).
   - *Precondition:* dom0 granted `irq_permit_access` for a legacy IRQ `1..15` whose `desc->handler == &i8259A_irq_type`.

5. **`end_8259A_irq`** (`xen/arch/x86/i8259.c:55-59`): `D0 -> G`
   - **Path:** Because `irq_acktype()` (`xen/arch/x86/irq.c:1601-1602`) returns `ACKTYPE_UNMASK` for `"XT-PIC"`, a guest/stubdom bound to a legacy IRQ `1..15` with `i8259A_irq_type` reaches `end_8259A_irq` via:
     - `PHYSDEVOP_eoi` (`xen/arch/x86/physdev.c:218`) or `PHYSDEVOP_IRQ_UNMASK_NOTIFY` (`xen/arch/x86/physdev.c:280` -> `pirq_guest_unmask`) or HVM virtual PIC/IO-APIC EOI (`xen/drivers/passthrough/x86/hvm.c:353,912,953`) -> `pirq_guest_eoi()` -> `desc_guest_eoi()` (`xen/arch/x86/irq.c:1527`) -> `desc->handler->end(desc, 0)`;
     - `EVTCHNOP_close` / `XEN_DOMCTL_unbind_pt_irq` -> `__pirq_guest_unbind()` (`xen/arch/x86/irq.c:1788`) -> `desc->handler->end(desc, 0)`.
   - *Precondition:* dom0 granted `irq_permit_access` for a legacy IRQ `1..15` whose `desc->handler == &i8259A_irq_type`.

6. **`enable_8259A_irq`** (`xen/arch/x86/i8259.c:117-130`): `D0 -> G`
   - **Path:** Reached from `startup_8259A_irq` (`i8259.c:51`) and `end_8259A_irq` (`i8259.c:58`) on the guest/stubdom bind, EOI, and unbind paths above (and from `irq_ratelimit_timer_fn` at `xen/arch/x86/irq.c:1030` if an XT-PIC guest IRQ is rate-limited).
   - *Precondition:* dom0 granted `irq_permit_access` for a legacy IRQ `1..15` whose `desc->handler == &i8259A_irq_type`.

Note: On all six G-reclassed functions, all checklist items (a)–(l) passed with verdict `clean` (no defects found).

## Functions remaining non-G (14 functions, no escalation)

- **D0 — hardware interrupt handlers with no guest hypercall or guest-controlled data (4 functions):**
  - `bogus_8259A_irq` (`39-42`), `mask_and_ack_8259A_irq` (`44-47`), `i8259A_irq_real` (`174-189`), `_mask_and_ack_8259A_irq` (`198-256`).
  - Reached only from `do_IRQ()` (`xen/arch/x86/irq.c:2016,2041`) on physical IDT external interrupt delivery. In addition, on IO-APIC systems (Qubes default), `check_timer()` calls `init_8259A(1)` (`xen/arch/x86/io_apic.c:1871`), replacing `i8259A_irq_type.ack` with `disable_8259A_irq`, so `mask_and_ack_8259A_irq` is not even installed at runtime.
- **D0 — dom0-only ACPI S3 suspend/resume (5 functions):**
  - `restore_ELCR` (`262-266`), `save_ELCR` (`268-273`), `i8259A_resume` (`275-280`), `i8259A_suspend` (`282-286`), `init_8259A` (`288-329`, also called at boot).
  - Reached at runtime solely via `do_platform_op(XENPF_enter_acpi_sleep)` (`xen/arch/x86/platform_hypercall.c:502`), gated by `xsm_platform_op(XSM_PRIV)` at `platform_hypercall.c:254`.
- **BOOT — `__init` or called exclusively from `__init` during `__start_xen` (5 functions, expected inside a D0 file and not counted as class escalations):**
  - `mask_8259A` (`148-156`), `unmask_8259A` (`158-166`) — called only from `__init` `x2apic_bsp_setup` (`apic.c:821,872`) and `__init` `iommu_hardware_setup` (`drivers/passthrough/x86/iommu.c:128,142`).
  - `make_8259A_irq` (`331-335`), `probe_8259A_alias` (`339-387`), `init_IRQ` (`391-433`) — all `__init` functions freed after boot.

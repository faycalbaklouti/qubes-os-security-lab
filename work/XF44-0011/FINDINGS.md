# Findings: X44-0011 (xen/arch/x86/physdev.c:1-670)

## LEAD X44-0011-01 | xen/arch/x86/physdev.c:63 | Missing array_index_nospec() on guest GSI index in physdev_hvm_map_pirq()

- **Path:** HVM guest (`has_pirq(d)` enabled) -> `hvm_hypercall()` (`xen/arch/x86/hvm/hypercall.c:105`) -> `hvm_physdev_op(PHYSDEVOP_map_pirq)` (`xen/arch/x86/hvm/hypercall.c:74,100,102`) -> `do_physdev_op()` / `compat_physdev_op()` (`xen/arch/x86/physdev.c:317,352`) -> `physdev_map_pirq()` (`xen/arch/x86/physdev.c:100,109`) -> `physdev_hvm_map_pirq()` (`xen/arch/x86/physdev.c:48,63`).
- **Mechanism:** The guest supplies `map.index` (`int`). Line 48 bounds-checks `*index`, and line 63 indexes `hvm_irq_dpci->girq[*index]` without `array_index_nospec()`:
  ```c
  if ( *index < 0 || *index >= NR_HVM_DOMU_IRQS )
  {
      ret = -EINVAL;
      break;
  }
  hvm_irq_dpci = domain_get_irq_dpci(d);
  if ( hvm_irq_dpci )
  {
      ...
      list_for_each_entry ( girq, &hvm_irq_dpci->girq[*index], list )
          machine_gsi = girq->machine_gsi;
  }
  ```
  - `shown`: `*index` is used unsanitized as an array index after a conditional branch with no speculation barrier in `domain_get_irq_dpci()`, loading a pointer from `hvm_irq_dpci->girq[*index].next` and dereferencing `girq->machine_gsi`.
  - `inferred`: Under speculative branch misprediction, an out-of-bounds `*index` induces speculative out-of-bounds heap reads relative to `hvm_irq_dpci` (Spectre v1 side-channel gadget; compare `vioapic.c:126,229` and `event_channel.c:491`).
- **Preconditions:** HVM domain with `X86_EMU_USE_PIRQ` (`has_pirq(d)`), vector-based event-channel callback (`is_hvm_pv_evtchn_domain(d)`), and an allocated `hvm_irq_dpci` (PCI passthrough device bound via `pt_irq_create_bind`). XSM is off (`CONFIG_XSM=n`), no XSM check gates this self-map path.
- **Decisive lab observation:** Confirm via compiled disassembly of `physdev_hvm_map_pirq` in `xen-syms` that no `cmov`/`sbb`/LFENCE bounds clamping occurs between the `NR_HVM_DOMU_IRQS` check and the `hvm_irq_dpci->girq[*index]` load; adding `array_index_nospec(*index, NR_HVM_DOMU_IRQS)` introduces branchless clamping.
- **Duplicate search:** Newest upstream `QubesOS/xen` (`119f9b8f47`) lines 48-66 unchanged since `fa645b3153` (`git log -L 48,66:xen/arch/x86/physdev.c`). `xsa-history.tsv` records `XSA-16` (`76ea16276c15`) for the architectural bounds check only. Tracker grep for `physdev_hvm_map_pirq`: zero hits.
- **r43 comparison:** Identical code in `trees/r43/xen/arch/x86/physdev.c`.
- **Variants:** Checked `xenidx.py similar r44:xen/arch/x86/physdev.c:physdev_hvm_map_pirq` (top hits: `physdev_map_pirq`, `physdev_unmap_pirq`, `map_domain_emuirq_pirq`, `allocate_and_map_gsi_pirq`, `pt_irq_create_bind`) and query `"guest-controlled irq or gsi index used in array lookup without array_index_nospec"` (checked `assert_gsi`, `gsi_vioapic`, `gsi_2_irq`, `vioapic_get_vector`); `vioapic.c:126,229` already uses `array_index_nospec()`, whereas `physdev_hvm_map_pirq:63` does not.
- **Optional features / Qubes defaults:**
  - `XEN_X86_EMU_USE_PIRQ` (`has_pirq`): defaults to **off (`false`)** for newly created HVM domains in `tools/libs/light/libxl_create.c:365` (r44) / `:426` (r43) and `libxl_x86.c:12-13`, confirmed unchanged by `qubes-vmm-xen/1010-libxl-disable-vkb-by-default.patch:29` and absent from `qubes-core-libvirt`. Set to `true` only on domain restore when unspecified (`libxl_create.c:2465`) or explicit domain config. Guest cannot modify `emulation_flags`.
  - PCI passthrough (`hvm_irq_dpci`): enabled by default on `sys-net` and `sys-usb` HVM driver domains (`qubes-core-admin/templates/libvirt/xen.xml:10,38`); guest cannot change it.
- **Ratings:**
  - `defect: medium` — real missing Spectre v1 array-index hardening on a guest-controlled GSI index in a double-dereference list walk.
  - `trigger under Qubes defaults: low` — newly created Qubes HVM domains have `has_pirq(d)` disabled by default (`u.hvm.pirq = false`), blocking reachability to `physdev_hvm_map_pirq()` unless `pirq` is enabled or restored.

---

## LEAD X44-0011-02 | xen/arch/x86/physdev.c:126 | Stub domain PHYSDEVOP_map_pirq MSI mapping permanently leaks global host IRQs when target pirq is already mapped

- **Path:** Compromised PV64 Linux stub domain (`current->domain->target == d`) -> PV hypercall `do_physdev_op(PHYSDEVOP_map_pirq)` (`xen/arch/x86/physdev.c:317,352`) -> `physdev_map_pirq()` (`xen/arch/x86/physdev.c:112,126`) -> `allocate_and_map_msi_pirq()` (`xen/arch/x86/irq.c:3020,3036,3064,3070`) -> `map_domain_pirq()` (`xen/arch/x86/irq.c:2183,2206-2216`).
- **Mechanism:** `physdev_map_pirq()` permits a device-model stub domain via `xsm_map_domain_pirq(XSM_DM_PRIV, d)` (`physdev.c:112`) and calls `allocate_and_map_msi_pirq()` (`physdev.c:126`). For `MAP_PIRQ_TYPE_MSI` (with `index == -1`) or `MAP_PIRQ_TYPE_MULTI_MSI`, `allocate_and_map_msi_pirq()` allocates a fresh global host IRQ and x86 CPU vector via `create_irq(NUMA_NO_NODE, true)` (`irq.c:3036`), then calls `map_domain_pirq()`:
  ```c
  // xen/arch/x86/physdev.c:112-128
  ret = xsm_map_domain_pirq(XSM_DM_PRIV, d);
  ...
  case MAP_PIRQ_TYPE_MSI:
  case MAP_PIRQ_TYPE_MULTI_MSI:
      read_lock(&d->pci_lock);
      ret = allocate_and_map_msi_pirq(d, *index, pirq_p, type, msi);
      read_unlock(&d->pci_lock);
      break;
  ```
  ```c
  // xen/arch/x86/irq.c:2206-2216 (map_domain_pirq)
  old_irq = domain_pirq_to_irq(d, pirq);
  old_pirq = domain_irq_to_pirq(d, irq);
  if ( (old_irq > 0 && (old_irq != irq) ) ||
       (old_pirq && (old_pirq != pirq)) )
  {
      ...
      return 0;
  }
  ```
  ```c
  // xen/arch/x86/irq.c:3064-3080 (allocate_and_map_msi_pirq)
  ret = map_domain_pirq(d, pirq, irq, type, msi);
  ...
  if ( ret )
  {
      switch ( type )
      {
      case MAP_PIRQ_TYPE_MSI:
          if ( index == -1 )
      case MAP_PIRQ_TYPE_MULTI_MSI:
              destroy_irq(irq);
          break;
      }
  }
  ```
  - `shown`: When the stub domain passes a `pirq` already mapped to a physical IRQ (`old_irq > 0`) on its target domain `d`, `allocate_pirq()` accepts it (the newly created `irq` has `domain_irq_to_pirq(d, irq) == 0`), `map_domain_pirq()` hits `old_irq > 0 && old_irq != irq` and returns `0`, and `allocate_and_map_msi_pirq()` skips `destroy_irq(irq)` because `ret == 0`. The newly created host IRQ is never inserted into `d->pirq_tree` or `d->arch.irq_pirq` and retains `desc->arch.used == IRQ_RESERVED` plus its allocated x86 vector and `irq_permit_access(stubdom, irq)`.
  - `shown`: Because the leaked IRQ is not recorded in `d->pirq_tree`, destroying both `d` and the stub domain never invokes `destroy_irq()` on it; the global host IRQ slot remains leaked until host reboot.
  - `inferred`: Repeating the call exhausts the host-wide IRQ pool (`nr_irqs - nr_irqs_gsi`) and x86 interrupt vectors, causing host-wide DoS on all subsequent MSI allocations for dom0 and other qubes.
- **Preconditions:** Compromised PV64 Linux stub domain whose target HVM domain `d` has at least one mapped physical IRQ (`domain_pirq_to_irq(d, pirq) > 0`), such as default Qubes `sys-net` or `sys-usb` stub domains. `CONFIG_XSM=n` (dummy policy grants `XSM_DM_PRIV` to `current->domain->target == d`).
- **Decisive lab observation:** From a driver-domain stub domain, invoke `PHYSDEVOP_map_pirq` targeting an existing mapped pirq of `d` with MSI auto-IRQ allocation and inspect `xl debug-keys i` (`dump_irqs`) before/after and after destroying the qube: newly reserved `irq_desc` entries remain allocated permanently, and repeated calls eventually fail with `-EINVAL` (from `create_irq()` returning `-ENOSPC`) and block dom0/other-qube MSI setup.
- **Duplicate search:** Newest upstream `QubesOS/xen` (`119f9b8f47`) has identical `physdev_map_pirq()`, `allocate_and_map_msi_pirq()` (last touched `24f204748e`), and `map_domain_pirq()` (`return 0` unchanged since `669d4b85c4`). Not covered by `xsa-history.tsv`. Tracker grep for `physdev_map_pirq`, `allocate_and_map_msi_pirq`, `create_irq`, and `"already mapped"`: zero hits.
- **r43 comparison:** Identical code in `trees/r43/xen/arch/x86/physdev.c` and `trees/r43/xen/arch/x86/irq.c:2193-2196,2998-3060`.
- **Variants:** Checked `xenidx.py similar r44:xen/arch/x86/physdev.c:physdev_map_pirq` and query `"create_irq leaked when map_domain_pirq returns zero on already mapped pirq"` (top hits: `map_domain_pirq`, `allocate_pirq`, `map_domain_emuirq_pirq`, `allocate_and_map_gsi_pirq`, `unmap_domain_pirq`). `allocate_and_map_gsi_pirq` does not call `create_irq()`; `map_domain_pirq` also calls `create_irq()` in its multi-MSI loop (`irq.c:2313`) whose rollback (`irq.c:2359-2372`) relies on `msi_free_irq()`, whereas the `old_irq > 0` early `return 0` at `irq.c:2215` bypasses `msi_free_irq()` and `destroy_irq()` completely.
- **Optional features / Qubes defaults:**
  - PV64 Linux stub domain: default for all HVM qubes in Qubes (`qubes-core-admin/templates/libvirt/xen.xml:196`, `linux-stubdom` defaults `True`). Guest cannot change it.
  - PCI passthrough on target HVM domain (`sys-net`, `sys-usb`): enabled by default (`qubes-core-admin/templates/libvirt/xen.xml:10,38`), creating mapped physical IRQs (`old_irq > 0`). Guest cannot change it.
- **Ratings:**
  - `defect: high` — clear permanent hypervisor resource leak (global host IRQs and x86 interrupt vectors) that survives domain destruction.
  - `trigger under Qubes defaults: high` — directly reachable from default `sys-net`/`sys-usb` PV64 Linux stub domains via `XSM_DM_PRIV`.

---

## LEAD X44-0011-03 | xen/arch/x86/physdev.c:161 | Unsynchronized MSI-X descriptor removal in physdev_unmap_pirq()/physdev_map_pirq() races lockless vmsi.c RCU readers (duplicate of tracker advisory 85)

- **Path:** Compromised PV64 stub domain (or 2-vCPU HVM driver domain toggling MSI-X enable in emulated PCI config space to drive QEMU `xen_pt_msix_disable()`) -> `do_physdev_op(PHYSDEVOP_unmap_pirq)` (`xen/arch/x86/physdev.c:363,375`) -> `physdev_unmap_pirq()` (`xen/arch/x86/physdev.c:145,159-163`) -> `unmap_domain_pirq()` (`xen/arch/x86/irq.c:2402,2510`) -> `msi_free_irq()` (`xen/arch/x86/msi.c:564-565`); symmetrically `physdev_map_pirq()` (`physdev.c:125-127`) adds/frees `msi_desc` on `pdev->msi_list`. Concurrently, a target HVM vCPU accesses MSI-X table MMIO -> `msixtbl_read`/`msixtbl_write`/`msixtbl_range` (`xen/arch/x86/hvm/vmsi.c:341,414,519`) -> `msixtbl_addr_to_desc()` (`vmsi.c:216`).
- **Mechanism:**
  ```c
  // xen/arch/x86/physdev.c:159-163
  pcidevs_lock();
  write_lock(&d->event_lock);
  ret = unmap_domain_pirq(d, pirq);
  write_unlock(&d->event_lock);
  pcidevs_unlock();
  ```
  `unmap_domain_pirq()` calls `msi_free_irq()` (`msi.c:564-565`: `list_del(&entry->list); xfree(entry);`) with no RCU grace period, while `msixtbl_addr_to_desc()` (`vmsi.c:216`) walks `entry->pdev->msi_list` holding only `rcu_read_lock(&msixtbl_rcu_lock)` (neither `pcidevs_lock`, `d->pci_lock`, nor `d->event_lock`).
  - `shown`: Concurrent list unlink/poisoning (`LIST_POISON1`) and immediate `xfree(entry)` race with lockless `list_for_each_entry` traversal and subsequent dereferences of `msi_desc` in `vmsi.c:387,467,470`, causing a hypervisor page fault / GPF or UAF.
- **Preconditions:** HVM domain with >= 2 vCPUs and a passed-through MSI-X device (`sys-net`/`sys-usb` under Qubes defaults), or its PV64 stub domain calling `PHYSDEVOP_unmap_pirq` concurrently with target MSI-X MMIO access.
- **Decisive lab observation:** Concurrent MSI-X table MMIO accesses in the HVM guest and `PHYSDEVOP_unmap_pirq` calls from the device model fault Xen inside `msixtbl_addr_to_desc()` on `LIST_POISON1` or freed slab memory.
- **Duplicate search:** **DUPLICATE** of existing tracker finding `advisories/02-outside-threat-model-worth-fixing/85-MEDIUM-xen-msix-descriptor-race-crashes-host.md` (proof `proofs/xenproject__xen__msix-desc-free-race/`, `EXP-U55-01` / `H3/p1-0013`), already live-confirmed on `sys-net` and `sys-usb`. Still unfixed in newest upstream `QubesOS/xen` (`119f9b8f47`).
- **r43 comparison:** Identical code in `trees/r43/xen/arch/x86/physdev.c` and `trees/r43/xen/arch/x86/hvm/vmsi.c:201-222`.
- **Variants:** Checked `xenidx.py similar r44:xen/arch/x86/physdev.c:physdev_unmap_pirq` and query `"list_for_each_entry under rcu_read_lock racing with list_del and xfree without RCU"`; `physdev_map_pirq` (`:125-127`) also mutates `pdev->msi_list` (`msi.c:901` `list_add_tail`, error-path `msi_free_irq`) under `read_lock(&d->pci_lock)` + `write_lock(&d->event_lock)` without RCU synchronization against `vmsi.c`.
- **Optional features / Qubes defaults:**
  - HVM driver domain with MSI-X passthrough and PV64 Linux stub domain: default for `sys-net` and `sys-usb` (`qubes-core-admin/templates/libvirt/xen.xml:10,38,196`). Guest cannot change it.
- **Ratings:**
  - `defect: high` — confirmed hypervisor UAF / host crash race (duplicate of existing tracker advisory 85).
  - `trigger under Qubes defaults: high` — already live-confirmed on default Qubes `sys-net` and `sys-usb`.

---

## LEAD X44-0011-04 | xen/arch/x86/physdev.c:570 | PHYSDEVOP_restore_msi[_ext] acquires pcidevs_lock() and probes pci_get_pdev() before XSM_PRIV check

- **Path:** Any compromised PV64 Linux stub domain -> PV hypercall `do_physdev_op(PHYSDEVOP_restore_msi | PHYSDEVOP_restore_msi_ext)` (`xen/arch/x86/physdev.c:561-590`) -> `pcidevs_lock()` + `pci_get_pdev(NULL, ...)` (`:569-571`, `:585-586`) -> `pci_restore_msi_state()` (`xen/arch/x86/msi.c:1328,1344`).
- **Mechanism:**
  ```c
  // xen/arch/x86/physdev.c:569-574 (and identical pattern at :585-589)
  pcidevs_lock();
  pdev = pci_get_pdev(NULL,
                      PCI_SBDF(0, restore_msi.bus, restore_msi.devfn));
  ret = pdev ? pci_restore_msi_state(pdev) : -ENODEV;
  pcidevs_unlock();
  ```
  `xsm_resource_setup_pci(XSM_PRIV, ...)` is only evaluated inside `pci_restore_msi_state()` (`msi.c:1344`), after `pcidevs_lock()` is acquired and `pci_get_pdev(NULL, sbdf)` has already returned `-ENODEV` for absent devices. By contrast, `PHYSDEVOP_prepare_msix`/`release_msix` (`physdev.c:519`) and `PHYSDEVOP_pci_device_reset` (`drivers/pci/physdev.c:92`) run `xsm_resource_setup_pci(XSM_PRIV, sbdf)` before acquiring `pcidevs_lock()` or looking up `pdev`. (Similarly, `PHYSDEVOP_setup_gsi` at `:600-605` returns `-EINVAL` for `gsi >= nr_irqs_gsi` before `xsm_resource_setup_gsi(XSM_PRIV)` returns `-EPERM`, exposing host `nr_irqs_gsi`.)
  - `shown`: Any unprivileged PV domain receives `-ENODEV` when a host `(seg, bus, devfn)` has no registered PCI device and `-EPERM` (or `-EOPNOTSUPP` if `!use_msi`) when a physical PCI device exists, disclosing the complete host PCI bus topology across dom0 and all other driver domains.
  - `shown`: Any unprivileged PV domain can repeatedly acquire and contend the host-global `pcidevs_lock()` before any privilege check rejects the hypercall.
- **Preconditions:** Compromised PV64 Linux stub domain (any HVM qube in Qubes OS; no PCI passthrough required). `CONFIG_XSM=n`. (HVM and PVH guests are blocked by `hvm_physdev_op` returning `-ENOSYS`.)
- **Decisive lab observation:** From an unprivileged PV64 stub domain with no PCI devices assigned, invoke `PHYSDEVOP_restore_msi_ext` across `(seg, bus, devfn)` tuples and observe `-EPERM` solely on BDFs matching `lspci` in dom0 and `-ENODEV` on all others.
- **Duplicate search:** Newest upstream `QubesOS/xen` (`119f9b8f47`) lines 563-592 are unchanged since `a37f9ea7a6` (`git log -L 561,590:xen/arch/x86/physdev.c`). `xsa-history.tsv` has `XSA-87` (`9c7e789a1b60`) for `PHYSDEVOP_{prepare,release}_msix` only. Tracker grep for `PHYSDEVOP_restore_msi` and `restore_msi`: zero hits.
- **r43 comparison:** Identical code in `trees/r43/xen/arch/x86/physdev.c:535-564`.
- **Variants:** Checked `xenidx.py similar r44:xen/arch/x86/physdev.c:do_physdev_op` and query `"pci_get_pdev lookup before xsm permission check returning ENODEV"` (checked `pci_physdev_op`, `pci_add_device`, `pci_remove_device`, `PHYSDEVOP_prepare_msix`/`release_msix`): all other PCI physdev operations (`drivers/pci/physdev.c:92`, `pci.c:683,840`, `physdev.c:519`) check `xsm_resource_*` before `pcidevs_lock()` and `pci_get_pdev()`.
- **Optional features / Qubes defaults:**
  - PV64 Linux stub domain: enabled by default for every HVM qube (`qubes-core-admin/templates/libvirt/xen.xml:196`, `linux-stubdom` defaults `True`). Guest cannot change it.
  - `CONFIG_HAS_PCI=y`, `CONFIG_HAS_PCI_MSI=y`, `CONFIG_XSM=n`: default in Qubes `xen/.config`.
- **Ratings:**
  - `defect: medium` — missing pre-lock XSM check leaks full host PCI BDF topology and exposes global `pcidevs_lock()` to unprivileged PV domains.
  - `trigger under Qubes defaults: high` — reachable from any default Qubes HVM qube's PV64 Linux stub domain with zero special hardware or passthrough preconditions.

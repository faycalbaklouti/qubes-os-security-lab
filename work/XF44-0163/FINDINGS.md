# Findings: X44-0163 (`xen/drivers/passthrough/vtd/intremap.c:1-839`, tree `r44`)

## LEAD X44-0163-01 | xen/drivers/passthrough/vtd/intremap.c:267 | alloc_remap_entry() returns last index of free run instead of start index for multi-MSI

- **Path from attacker to the line:**
  1. PV64 device-model stub domain (`sys-net-dm` or `sys-usb-dm`, `XSM_DM_PRIV` over target HVM domain `d`) invokes `PHYSDEVOP_map_pirq` with `type = MAP_PIRQ_TYPE_MULTI_MSI` and `entry_nr = nr` (`2 <= nr <= pdev->msi_maxvec <= 32`): `xen/arch/x86/physdev.c:317-352` (`do_physdev_op`).
  2. `xen/arch/x86/physdev.c:95-128` (`physdev_map_pirq`): `xsm_map_domain_pirq(XSM_DM_PRIV, d)` passes (`xen/include/xsm/dummy.h:94,453`); calls `allocate_and_map_msi_pirq()`.
  3. `xen/arch/x86/irq.c:3020-3064` (`allocate_and_map_msi_pirq`): calls `create_irq(NUMA_NO_NODE, true)` (granting `currd` IRQ permission at `irq.c:305`), `allocate_pirq()`, and `map_domain_pirq()`.
  4. `xen/arch/x86/irq.c:2247-2289` (`map_domain_pirq`): resolves `pdev = pci_get_pdev(d, msi->sbdf)`, calls `pci_enable_msi()` -> `msi_capability_init()` (`xen/arch/x86/msi.c:600-635`, setting `msi_desc[0].msi.nvec = nr` and `msi_desc[0..nr-1].remap_index = -1`), then calls `setup_msi_irq(desc, msi_desc + 0)`.
  5. `xen/arch/x86/msi.c:500-535` (`setup_msi_irq` -> `__setup_msi_irq`) -> `xen/arch/x86/msi.c:206` (`write_msi_msg`) -> `xen/include/xen/iommu.h:518` (`iommu_update_ire_from_msi`) -> `xen/drivers/passthrough/vtd/intremap.c:613-622` (`msi_msg_write_remap_rte`) -> `xen/drivers/passthrough/vtd/intremap.c:499-543` (`msi_msg_to_remap_entry`) -> `xen/drivers/passthrough/vtd/intremap.c:233-268` (`alloc_remap_entry`).

- **What the attacker controls and what goes wrong:**
  The stub domain controls `nr = map.entry_nr` (`2..32`, bounded by `pdev->msi_maxvec`). `alloc_remap_entry()` scans until it finds `nr` consecutive zero IRTEs `[K, K + nr - 1]` and exits the loop with `i == K + nr - 1` (the **last** slot of the free run), then returns `i` without subtracting `nr - 1`:
  ```c
  // xen/drivers/passthrough/vtd/intremap.c:255-268
        if ( p->val ) /* not a free entry */
            found = 0;
        else if ( ++found == nr )
            break;
    }

    if ( iremap_entries )
        unmap_vtd_domain_page(iremap_entries);

    if ( i < IREMAP_ENTRY_NR )
        iommu->intremap.num += nr;

    return i;
  ```
  `msi_msg_to_remap_entry()` treats `index` as the **first** slot of the `nr`-slot block and only bounds-checks `index > IREMAP_ENTRY_NR - 1` (not `index > IREMAP_ENTRY_NR - nr`):
  ```c
  // xen/drivers/passthrough/vtd/intremap.c:537-557
    if ( msi_desc->remap_index < 0 )
    {
        index = alloc_remap_entry(iommu, nr);
        for ( i = 0; i < nr; ++i )
            msi_desc[i].remap_index = index + i;
        alloc = true;
    }
    else
        index = msi_desc->remap_index;

    if ( index > IREMAP_ENTRY_NR - 1 )
    {
        ...
        for ( i = 0; i < nr; ++i )
            msi_desc[i].remap_index = -1;
  ```
  Consequences:
  - `shown`: `msi_desc[0..nr-1].remap_index` receives `[K + nr - 1, K + 2*nr - 2]`. Slots `K + nr .. K + 2*nr - 2` were never verified to be zero/free. Subsequent `setup_msi_irq()` iterations in `map_domain_pirq()` (`irq.c:2289-2342`) call `update_irte()` (`intremap.c:601`) on those slots, overwriting any live IRTEs belonging to dom0 (IO-APIC, HPET, or host PCI devices) or other qubes sharing the DRHD; unmapping (`msi_free_irq()` -> `intremap.c:530`) zeroes those slots.
  - `shown`: If the free run reaches the end of the 65,536-entry table (`i > IREMAP_ENTRY_NR - nr`, e.g., `i == 65535`), `index > IREMAP_ENTRY_NR - 1` (`547`) passes for `msi_desc[0]`, assigning out-of-bounds indices `>= IREMAP_ENTRY_NR` to `msi_desc[1..nr-1]`. When `msi_desc[1]` (`nr == 0`) fails at `547`, lines `552-553` run 0 iterations, and teardown skips `index >= IREMAP_ENTRY_NR` in `free_remap_entry()` (`213`), permanently inflating `iommu->intremap.num` by `nr - 1`.
  - `inferred`: Interrupt denial of service against dom0 or another qube whose IRTEs sit immediately after an `nr`-slot free gap on the same Intel VT-d unit (victim device interrupts fail VT-d source-ID verification or hit cleared non-present entries).

- **Preconditions under Qubes defaults:**
  - Intel VT-d host with interrupt remapping active (`iommu_intremap = iommu_intremap_full` by default in `xen/drivers/passthrough/x86/iommu.c:38`).
  - Compromised PV64 stub domain (`sys-net-dm` or `sys-usb-dm`, `XSM_DM_PRIV` under `CONFIG_XSM=n` dummy policy) servicing an HVM driver domain that has a passed-through PCI device supporting Multi-MSI (`pdev->msi_maxvec >= 2`, common on Intel xHCI and NICs). Stock QEMU in the stubdom does not call `MAP_PIRQ_TYPE_MULTI_MSI`, so compromise of the stubdom is required.
  - At least `nr` contiguous free IRTEs immediately preceding one or more live victim IRTEs on the same VT-d DRHD.
  - Could not establish: which specific PCI devices on every user machine expose `msi_maxvec >= 2` or share a DRHD with dom0 boot storage/IO-APIC (hardware-dependent, though single-DRHD or shared-PCH DRHD is standard on consumer Intel laptops/desktops).

- **Decisive observation for a lab test:**
  On an Intel VT-d Xen host with a free `nr`-entry IRTE gap (`[K, K + nr - 1]`) immediately below an occupied IRTE at `K + nr` (e.g., dom0 device or another qube), invoking `PHYSDEVOP_map_pirq(MAP_PIRQ_TYPE_MULTI_MSI, entry_nr = nr)` from a stubdom on a Multi-MSI device assigns `remap_index = K + nr - 1 .. K + 2*nr - 2` instead of `K .. K + nr - 1`, visible in the Xen `xl debug-keys M` VT-d IRTE dump as slot `K + nr`'s SID/vector changing from the victim's BDF to the stubdom target's device BDF while slots `K .. K + nr - 2` remain empty.

- **Duplicate search:**
  - Newest upstream `xen.git` (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): NOT fixed. `git log -L :alloc_remap_entry:xen/drivers/passthrough/vtd/intremap.c` shows last change `1cc8d6fbf4` ("x86/vtd: Drop struct ir_ctrl"); `msi_msg_to_remap_entry` last change `3ba01239bf`.
  - `xsa-history.tsv`: not addressed by XSA-33, XSA-49, XSA-321, or XSA-467.
  - `/srv/qubes-lab/tracker`: **DUPLICATE** of earlier finding `EXP-U39-01` (`work/EXP-U39/finding-01/report.md`, `work/EXP-U39-XEN-FABLE/CLASSIFY.md`, test patch `work/EXP-U39-XEN-FABLE/test-changes/0003-VT-d-return-the-start-of-the-free-block-from-alloc_r.patch`). It was verified live in `EXP-U39` and retained in the tracker (not sent upstream because `EXP-U39-XEN-FABLE` noted Xen's `AGENTS.md` step 1 treats compromised-stubdom-only triggers as ordinary bugs).

- **`r43` parity:**
  Same code and identical defect in `r43` at `xen/drivers/passthrough/vtd/intremap.c:257-292` (`alloc_remap_entry`, returning `i` at line `291`) and `xen/drivers/passthrough/vtd/intremap.c:574-593` (`msi_msg_to_remap_entry`).

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:xen/drivers/passthrough/vtd/intremap.c:alloc_remap_entry -k 15`: top cross-file hit `r44:xen/drivers/passthrough/amd/iommu_intr.c:alloc_intremap_entry` (`132-164`) checked - uses `intremap_inuse` bitmap, aligns `slot`, checks `slot + nr <= end`, sets all `nr` bits, and returns start index `slot` (no defect).
  - `xenidx.py query --tree r44 "allocate contiguous interrupt remapping table entries and free them on error" -k 15`: checked `amd/iommu_intr.c:alloc_intremap_entry` (`132-164`), `free_intremap_entry` (`183-207`), `update_intremap_entry_from_msi_msg` (`410-496`), `amd_iommu_msi_msg_update_ire` (`514-564`) - all clean on AMD-Vi.

- **Optional features/modes/parameters and Qubes defaults:**
  - Intel VT-d interrupt remapping (`iommu_intremap`): default `iommu_intremap_full` (`xen/drivers/passthrough/x86/iommu.c:38`), not disabled by Qubes `GRUB_CMDLINE_XEN_DEFAULT` (`qubes-vmm-xen/xen.spec.in:779-783`); guest cannot change it.
  - XSM/FLASK (`CONFIG_XSM`): disabled (`# CONFIG_XSM is not set` in `r44/xen/.config`), so dummy policy (`XSM_DM_PRIV`) applies; guest cannot change it.
  - PV64 Linux stub domain for HVM passthrough qubes (`sys-net`, `sys-usb`): default in `qubes-core-admin/templates/libvirt/xen.xml:196-224` (`linux-stubdom` default `True`) and `qubes-mgmt-salt-dom0-virtual-machines/qvm/sys-net.sls`, `sys-usb.sls`; guest cannot change it.
  - PCI device Multi-MSI capability (`msi_maxvec >= 2`): hardware-dependent on the passed-through device (`unknown` per host, common on Intel xHCI/NICs); guest cannot add capability bits to hardware config space.

- **Ratings:**
  - `defect: high` - unambiguous off-by-`(nr - 1)` allocator bug that silently overwrites up to `nr - 1` adjacent IRTEs belonging to other devices/domains and lacks an end-of-table `index + nr` guard.
  - `trigger under Qubes defaults: medium` - reachable by a compromised PV stub domain with `XSM_DM_PRIV` and a Multi-MSI-capable passed-through device on Intel VT-d whenever an `nr`-slot free gap precedes a victim IRTE (already reproduced live in `EXP-U39`), but not triggered by stock QEMU without stubdom compromise.

---

## LEAD X44-0163-02 | xen/drivers/passthrough/vtd/intremap.c:530 | msi_msg_to_remap_entry(msg=NULL) frees live IRTEs 0..nr-2 when multi-MSI remap_index is -1

- **Path from attacker to the line:**
  1. PV64 stub domain (`XSM_DM_PRIV` over target HVM domain `d`) calls `PHYSDEVOP_map_pirq` with `type = MAP_PIRQ_TYPE_MULTI_MSI` and `entry_nr = nr` (`2 <= nr <= pdev->msi_maxvec <= 32`): `xen/arch/x86/physdev.c:317-352` -> `physdev.c:112-128` -> `xen/arch/x86/irq.c:3020-3064` (`allocate_and_map_msi_pirq`) -> `xen/arch/x86/irq.c:2247-2289` (`map_domain_pirq`).
  2. `pci_enable_msi()` -> `msi_capability_init()` (`xen/arch/x86/msi.c:616-635`) allocates `msi_desc[0..nr-1]` via `alloc_msi_entry(nr)` (`msi.c:492`), initializing every `msi_desc[k].remap_index = -1` and `msi_desc[0].msi.nvec = nr`.
  3. On any failure path in `map_domain_pirq()` where `msi_desc[0].remap_index` is still `-1` - either `desc->handler != &no_irq_type` at `xen/arch/x86/irq.c:2277-2284`, or `setup_msi_irq()` failing at `xen/drivers/passthrough/vtd/intremap.c:547-556` (when `alloc_remap_entry()` returns `IREMAP_ENTRY_NR` and lines `552-553` reset `msi_desc[i].remap_index = -1`) -> `xen/arch/x86/irq.c:2344-2372` - `map_domain_pirq()` calls `msi_free_irq(msi_desc)`.
  4. `xen/arch/x86/msi.c:545-558` (`msi_free_irq`) loops `nr` down to `0`, invoking `iommu_update_ire_from_msi(entry + 0, NULL)` -> `xen/drivers/passthrough/vtd/intremap.c:613-622` (`msi_msg_write_remap_rte`) -> `xen/drivers/passthrough/vtd/intremap.c:499-535` (`msi_msg_to_remap_entry`).

- **What the attacker controls and what goes wrong:**
  The stub domain controls `nr = msi_desc->msi.nvec` (`2..32`). When `msg == NULL`, `msi_msg_to_remap_entry()` does not check whether `msi_desc->remap_index < 0` before adding `i` in the teardown loop:
  ```c
  // xen/drivers/passthrough/vtd/intremap.c:525-535
    if ( msg == NULL )
    {
        /* Free specified unused IRTEs */
        for ( i = 0; i < nr; ++i )
        {
            free_remap_entry(iommu, msi_desc->remap_index + i);
            msi_desc[i].irte_initialized = false;
        }
        spin_unlock_irqrestore(&iommu->intremap.lock, flags);
        return 0;
    }
  ```
  And `free_remap_entry()` accepts any `index` in `[0, IREMAP_ENTRY_NR - 1]` and unconditionally zeroes the IRTE and decrements `iommu->intremap.num`:
  ```c
  // xen/drivers/passthrough/vtd/intremap.c:209-227
  static void free_remap_entry(struct vtd_iommu *iommu, int index)
  {
      struct iremap_entry *iremap_entry = NULL, *iremap_entries, new_ire = { };

      if ( index < 0 || index > IREMAP_ENTRY_NR - 1 )
          return;
      ...
      update_irte(iommu, iremap_entry, &new_ire, false);
      iommu_sync_cache(iremap_entry, sizeof(*iremap_entry));
      iommu_flush_iec_index(iommu, 0, index);

      unmap_vtd_domain_page(iremap_entries);
      iommu->intremap.num--;
  }
  ```
  Consequences:
  - `shown`: When `msi_desc->remap_index == -1` and `nr > 1`, iteration `i = 0` calls `free_remap_entry(iommu, -1)` (no-op), but iterations `i = 1 .. nr - 1` compute `-1 + i = 0 .. nr - 2` and pass those valid non-negative indices to `free_remap_entry()`. Up to 31 live IRTEs starting at index `0` (`0 .. nr - 2`) are zeroed, flushed from the IEC, and `iommu->intremap.num` is decremented by `nr - 1` without ever having been incremented.
  - `shown`: If `iommu->intremap.num` reaches `0` (or wraps/underflows), `io_apic_read_remap_rte()` (`intremap.c:405`) skips IRTE decoding and returns raw hardware RTE bits.
  - `inferred`: IRTEs `0 .. nr - 2` are the earliest boot-allocated entries on the DRHD (host IO-APIC pins, HPET broadcast timer, and dom0 boot devices); zeroing them breaks host/dom0 interrupts and allows subsequent `alloc_remap_entry()` calls to reallocate those still-referenced IO-APIC/dom0 slots to other devices.

- **Preconditions under Qubes defaults:**
  - Intel VT-d host with interrupt remapping enabled (`iommu_intremap_full`).
  - Compromised PV stubdom (`XSM_DM_PRIV`) with a Multi-MSI-capable device (`msi_maxvec >= 2`), PLUS a condition causing `map_domain_pirq()` to call `msi_free_irq(msi_desc)` while `msi_desc->remap_index == -1` and `set_msi_source_id()` succeeds:
    1. IRTE table full/fragmented so `alloc_remap_entry(iommu, nr)` returns `IREMAP_ENTRY_NR` (`intremap.c:547-556`). Reaching this requires no `nr`-entry free run in 65,536 entries (hard on typical Qubes hosts where host `nr_irqs << 65536`).
    2. Hitting `irq.c:2277` (`desc->handler != &no_irq_type`) during `MAP_PIRQ_TYPE_MULTI_MSI`, which requires a second concurrent caller racing between `create_irq(NUMA_NO_NODE, true)` (`irq.c:3036`, which grants `irq_permit_access(currd, irq)`) and `write_lock(&d->event_lock)` (`irq.c:3056`) to map that `irq` on another device with the same `pirq`. Under Qubes defaults, `libxl_dm.c:2085` creates stub domains with `max_vcpus = 1`, preventing two concurrent threads inside a single stubdom.
  - Note: a `set_msi_source_id()` failure (`intremap.c:512-515`) does not trigger this because teardown (`msg == NULL`) also calls `set_msi_source_id()` at `512` and returns early at `515` before reaching `528`.
  - Could not establish: whether any non-default multi-vCPU stubdom or very large `nr_irqs` system configuration is deployed in practice.

- **Decisive observation for a lab test:**
  If `msi_msg_to_remap_entry(iommu, pdev, msi_desc, NULL)` is invoked on a multi-MSI descriptor (`msi_desc->msi.nvec = nr > 1`) whose `msi_desc->remap_index == -1` (for example after `alloc_remap_entry()` returns `IREMAP_ENTRY_NR` or via `irq.c:2277`), the Xen `xl debug-keys M` VT-d IRTE dump shows entries `0 .. nr - 2` cleared to zero and `iommu->intremap.num` reduced by `nr - 1` (producing a count mismatch warning in `dump_iommu_info()` at `xen/drivers/passthrough/vtd/utils.c:236-238`).

- **Duplicate search:**
  - Newest upstream `xen.git` (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): NOT fixed (`intremap.c:525-535` identical).
  - `xsa-history.tsv`: not covered by XSA-33, XSA-49, XSA-321, or XSA-467.
  - `/srv/qubes-lab/tracker`: NOT found. `EXP-U39/covered-clean.md:106` marked `free_remap_entry` and `msi_msg_to_remap_entry` clean, and `EXP-U39-XEN-FABLE/test-changes/0003-VT-d-return-the-start-of-the-free-block-from-alloc_r.patch` did not touch `msi_msg_to_remap_entry()`.

- **`r43` parity:**
  Same code and identical defect in `r43` at `xen/drivers/passthrough/vtd/intremap.c:562-572`.

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:xen/drivers/passthrough/vtd/intremap.c:msi_msg_to_remap_entry -k 15`: checked top AMD-Vi counterparts `r44:xen/drivers/passthrough/amd/iommu_intr.c:amd_iommu_msi_msg_update_ire` (`514-564`) and `update_intremap_entry_from_msi_msg` (`410-496`). AMD-Vi explicitly guards `if ( msi_desc->remap_index >= 0 && !msg )` (`amd/iommu_intr.c:533`) and resets `msi_desc[i].remap_index = -1` (`539-540`), so AMD-Vi does not have this defect.
  - `xenidx.py query --tree r44 "free interrupt remapping entries in loop when remap_index is negative" -k 10`: checked `vtd/intremap.c:free_remap_entry` (`209-227`) and `amd/iommu_intr.c:free_intremap_entry` (`183-207`) and all `remap_index` occurrences across `r44`; no other site computes `remap_index + i` without guarding `remap_index >= 0`.

- **Optional features/modes/parameters and Qubes defaults:**
  - Intel VT-d interrupt remapping (`iommu_intremap`): default `iommu_intremap_full` (`xen/drivers/passthrough/x86/iommu.c:38`); guest cannot change it.
  - Stub domain vCPU count: default `dm_config->b_info.max_vcpus = 1` (`tools/libs/light/libxl_dm.c:2085`); guest cannot change it.
  - `CONFIG_XSM`: disabled (`r44/xen/.config`); guest cannot change it.

- **Ratings:**
  - `defect: high` - clear missing `msi_desc->remap_index >= 0` guard in multi-MSI teardown (contrasting directly with AMD-Vi `amd/iommu_intr.c:533`), causing unconditional clearing of live IRTEs `0 .. nr - 2` and `intremap.num` corruption whenever entered with `remap_index == -1`.
  - `trigger under Qubes defaults: low` - reaching `msi_free_irq()` with `remap_index == -1` and `nr > 1` requires either IRTE table exhaustion (65,536 entries) or a multi-vCPU race into `irq.c:2277`, neither of which is readily reachable from a default single-vCPU Qubes stubdom.

---

## LEAD X44-0163-03 | xen/drivers/passthrough/vtd/intremap.c:539 | Multi-MSI IRTE slots 1..nr-1 stay zero across intremap.lock unlock allowing concurrent aliasing

- **Path from attacker to the line:**
  1. PV64 stub domain (`sys-net-dm` or `sys-usb-dm`, `XSM_DM_PRIV` over target HVM domain `d`) calls `PHYSDEVOP_map_pirq` with `type = MAP_PIRQ_TYPE_MULTI_MSI` and `entry_nr = nr` (`2 <= nr <= pdev->msi_maxvec <= 32`): `xen/arch/x86/physdev.c:317-352` -> `physdev.c:112-128` (`read_lock(&d->pci_lock)` only - no global lock).
  2. `xen/arch/x86/irq.c:3020-3064` (`allocate_and_map_msi_pirq`): acquires per-domain `write_lock(&d->event_lock)` and calls `map_domain_pirq()`.
  3. `xen/arch/x86/irq.c:2289-2342` (`map_domain_pirq`): runs `setup_msi_irq(desc, msi_desc + 0)` -> `write_msi_msg()` (`msi.c:206`) -> `msi_msg_write_remap_rte()` (`intremap.c:613-622`) -> `msi_msg_to_remap_entry()` (`intremap.c:499-611`), which calls `alloc_remap_entry(iommu, nr)` (`intremap.c:539`), writes only IRTE slot 0, and releases `iommu->intremap.lock` (`intremap.c:608`).
  4. `map_domain_pirq()` then releases `desc->lock` (`irq.c:2309`), allocates the next host IRQ (`create_irq`, `prepare_domain_irq_pirq`, `irq_permit_access`, `irq.c:2313-2333`), and loops to `setup_msi_irq(desc, msi_desc + k)` for `k = 1 .. nr - 1`.
  5. Concurrently on another PCPU, dom0 or a second stubdom (e.g., `sys-usb-dm` alongside `sys-net-dm`, holding a different domain's `pci_lock`/`event_lock`, or IO-APIC setup holding `ioapic_lock`) calls `alloc_remap_entry()` (`intremap.c:233-268`) on the same VT-d `struct vtd_iommu`.

- **What the attacker controls and what goes wrong:**
  `alloc_remap_entry()` has no separate in-use bitmap and treats any zero IRTE (`p->val == 0`) as free, relying on the caller to populate all allocated slots before unlocking `iommu->intremap.lock` (as its own comment at line `231` states):
  ```c
  // xen/drivers/passthrough/vtd/intremap.c:230-268
  /*
   * Look for a free intr remap entry (or a contiguous set thereof).
   * Need hold iremap_lock, and setup returned entry before releasing lock.
   */
  static unsigned int alloc_remap_entry(struct vtd_iommu *iommu, unsigned int nr)
  {
      ...
          if ( p->val ) /* not a free entry */
              found = 0;
          else if ( ++found == nr )
              break;
      }
      ...
      if ( i < IREMAP_ENTRY_NR )
          iommu->intremap.num += nr;

      return i;
  }
  ```
  However, for `nr > 1`, `msi_msg_to_remap_entry()` records `msi_desc[0..nr-1].remap_index` (`540-541`), populates only `msi_desc[0]`'s IRTE at `index` (`559-601`), and unlocks `iommu->intremap.lock` (`608`) while slots `1 .. nr - 1` still have `val == 0`:
  ```c
  // xen/drivers/passthrough/vtd/intremap.c:537-545, 601-608
    if ( msi_desc->remap_index < 0 )
    {
        index = alloc_remap_entry(iommu, nr);
        for ( i = 0; i < nr; ++i )
            msi_desc[i].remap_index = index + i;
        alloc = true;
    }
    else
        index = msi_desc->remap_index;
    ...
    update_irte(iommu, iremap_entry, &new_ire, msi_desc->irte_initialized);
    msi_desc->irte_initialized = true;
    ...
    unmap_vtd_domain_page(iremap_entries);
    spin_unlock_irqrestore(&iommu->intremap.lock, flags);
  ```
  Consequences:
  - `shown`: Between `msi_msg_to_remap_entry(&msi_desc[0])` unlocking `iommu->intremap.lock` (`608`) and `msi_msg_to_remap_entry(&msi_desc[k])` (`k >= 1`) populating slot `k`, slots `1 .. nr - 1` have `val == 0` in the IRTE table. Any concurrent `alloc_remap_entry()` on another PCPU for the same VT-d engine allocates those same indices to another device/domain.
  - `shown`: When `map_domain_pirq()` reaches `setup_msi_irq(desc, msi_desc + k)`, `msi_desc[k].remap_index` is already `>= 0`, so `msi_msg_to_remap_entry()` does not check whether the slot is still empty and overwrites the concurrent caller's newly programmed IRTE via `update_irte()` (`601`).
  - `shown`: Both callers incremented `iommu->intremap.num` for the aliased index; tearing down either device invokes `free_remap_entry()` on the shared index, zeroing the other device's live IRTE and double-decrementing `iommu->intremap.num`.
  - `shown`: This defect is independent of LEAD X44-0163-01 and persists even if `alloc_remap_entry()` is patched to return `i - nr + 1`.

- **Preconditions under Qubes defaults:**
  - Multi-core Intel VT-d host with interrupt remapping enabled (`iommu_intremap_full`, default).
  - Compromised PV64 stub domain (`XSM_DM_PRIV`) with a Multi-MSI-capable device (`msi_maxvec >= 2`) racing against concurrent IRTE allocation on the same VT-d unit (e.g., dom0 or another passthrough stubdom such as `sys-usb-dm` mapping MSI/MSI-X or IO-APIC pins).
  - Because the multi-MSI stubdom can repeat map/unmap in a loop (or hold two Multi-MSI devices if two stubdoms collude), it only needs another IRTE allocation on the same DRHD to overlap the `irq.c:2309-2333` window.
  - Could not establish: exact race window width in microseconds on bare-metal Qubes hosts without running a lab test.

- **Decisive observation for a lab test:**
  Even with LEAD X44-0163-01 fixed (`i -= nr - 1`), running a stubdom calling `PHYSDEVOP_map_pirq(MAP_PIRQ_TYPE_MULTI_MSI, entry_nr = nr)` concurrently with another domain/dom0 mapping MSI/MSI-X on the same Intel VT-d unit results in both devices receiving an identical `remap_index` (observed via `xl debug-keys M` showing the concurrent device's IRTE overwritten with the multi-MSI device's SID, and a subsequent `iommu->intremap.num` mismatch warning in `utils.c:236-238`).

- **Duplicate search:**
  - Newest upstream `xen.git` (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): NOT fixed (`intremap.c:233-268, 537-608` identical).
  - `xsa-history.tsv`: not covered by XSA-33, XSA-49, XSA-321, or XSA-467.
  - `/srv/qubes-lab/tracker`: NOT found. `EXP-U39` and `EXP-U39-XEN-FABLE`'s test patch `0003` only adjusted the returned index (`i -= nr - 1;`) and did not add a reservation bitmap or mark slots `1 .. nr - 1` in-use before releasing `iommu->intremap.lock`.

- **`r43` parity:**
  Same code and identical defect in `r43` at `xen/drivers/passthrough/vtd/intremap.c:257-292` and `574-648`.

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:xen/drivers/passthrough/vtd/intremap.c:alloc_remap_entry -k 15`: checked `r44:xen/drivers/passthrough/amd/iommu_intr.c:alloc_intremap_entry` (`132-164`) - sets all `nr` bits in `intremap_inuse` bitmap (`while ( nr-- ) __set_bit(slot + nr, inuse);`, `153-154`) under lock before returning, so AMD-Vi is immune.
  - `xenidx.py query --tree r44 "allocate contiguous entries under spinlock without marking them in use before unlocking" -k 10`: checked `amd/iommu_intr.c:alloc_intremap_entry` (`132-164`, clean) and `xen/arch/x86/msi.c:msix_fixmap_alloc` (`50-66`, sets `msix_fixmap_pages` bit under `msix_fixmap_lock` before unlocking, clean).
  - Checked `intel_setup_hpet_msi()` (`intremap.c:625-647`): also calls `alloc_remap_entry(iommu, 1)` and releases `intremap.lock` before `hpet_msi_write()` populates the entry, but it is `__init` single-threaded boot code only (not a runtime race).

- **Optional features/modes/parameters and Qubes defaults:**
  - Intel VT-d interrupt remapping (`iommu_intremap`): default `iommu_intremap_full` (`xen/drivers/passthrough/x86/iommu.c:38`); guest cannot change it.
  - SMP host (multiple PCPUs): standard on Qubes OS hardware (`CONFIG_SMP` always enabled); guest cannot change it.
  - PV64 Linux stub domain with `XSM_DM_PRIV` (`CONFIG_XSM=n` in `r44/xen/.config`): default for `sys-net` and `sys-usb` (`qubes-core-admin/templates/libvirt/xen.xml:196-224`); guest cannot change it.
  - PCI device Multi-MSI capability (`msi_maxvec >= 2`): hardware-dependent on the assigned device (`unknown` per host); guest cannot add hardware capability bits.

- **Ratings:**
  - `defect: high` - clear concurrency bug violating `alloc_remap_entry()`'s own documented lock-and-populate invariant (`intremap.c:231`) for every `nr > 1`, leading to cross-domain IRTE aliasing, overwrite, and double-free even after LEAD X44-0163-01 is fixed.
  - `trigger under Qubes defaults: medium` - requires a compromised PV stubdom with a Multi-MSI-capable device racing against another domain's or dom0's IRTE allocation on the same Intel VT-d unit (wider window across `create_irq()`/`prepare_domain_irq_pirq()` in `irq.c:2309-2333`, repeatable in a loop by the stubdom).

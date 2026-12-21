# Findings — X44-0156 (`xen/drivers/passthrough/amd/iommu_intr.c:1-790`)

## LEAD X44-0156-01 | xen/drivers/passthrough/amd/iommu_intr.c:457 | update_intremap_entry_from_msi_msg() passes raw bdf instead of req_id to alloc_intremap_entry(), crashing Xen on IVRS-aliased MSI/MSI-X devices

- **Path from attacker to the line:**
  1. PV64 stub domain (`sys-net-dm`, `sys-usb-dm`, or any HVM stubdom with `current->domain->target == d`) invokes hypercall `HYPERVISOR_physdev_op(PHYSDEVOP_map_pirq)` (`xen/arch/x86/physdev.c:317`) with `map.type` set to `MAP_PIRQ_TYPE_MSI`, `MAP_PIRQ_TYPE_MSI_SEG`, or `MAP_PIRQ_TYPE_MULTI_MSI` for a PCI device `pdev` assigned to `d` (or HVM driver domain `d` drives its stubdom QEMU to issue the same hypercall via PCI config/MSI-X writes).
  2. `physdev_map_pirq()` (`xen/arch/x86/physdev.c:95,112,126`) passes `xsm_map_domain_pirq(XSM_DM_PRIV, d)` under Qubes default dummy XSM.
  3. `allocate_and_map_msi_pirq()` (`xen/arch/x86/irq.c:3020,3036,3064`) creates a fresh IRQ (granting `current->domain` access at `irq.c:305`) and calls `map_domain_pirq()`.
  4. `map_domain_pirq()` (`xen/arch/x86/irq.c:2183,2260,2264,2289`) resolves `pdev = pci_get_pdev(d, msi->sbdf)`, enables MSI/MSI-X via `pci_enable_msi()`, and calls `setup_msi_irq()`.
  5. `setup_msi_irq()` -> `__setup_msi_irq()` -> `write_msi_msg()` (`xen/arch/x86/msi.c:500,535,206`) calls `iommu_update_ire_from_msi()` -> `amd_iommu_msi_msg_update_ire()` (`xen/drivers/passthrough/amd/iommu_intr.c:514,546`).
  6. `update_intremap_entry_from_msi_msg()` (`xen/drivers/passthrough/amd/iommu_intr.c:410,457`) calls `alloc_intremap_entry(iommu, bdf, nr)` with raw `bdf` instead of `req_id`.

- **What the attacker controls and what goes wrong:**
  The stub domain (or driver domain through QEMU) initiates MSI or MSI-X setup on an assigned PCI device `bdf`. Every other operation in `update_intremap_entry_from_msi_msg()` uses `req_id = get_dma_requestor_id(iommu->sbdf.seg, bdf)` (`:422,425,431,467,474`), but `:457` passes raw `bdf`:
  ```c
  /* xen/drivers/passthrough/amd/iommu_intr.c:422-468 */
  req_id = get_dma_requestor_id(iommu->sbdf.seg, bdf);
  alias_id = get_intremap_requestor_id(iommu->sbdf.seg, bdf);
  lock = get_intremap_lock(iommu->sbdf.seg, req_id);
  spin_lock_irqsave(lock, flags);
  ...
  offset = *remap_index;
  if ( offset >= INTREMAP_MAX_ENTRIES )
  {
      ASSERT(nr);
      offset = alloc_intremap_entry(iommu, bdf, nr);
      ...
      *remap_index = offset;
      fresh = true;
  }
  entry = get_intremap_entry(iommu, req_id, offset);
  ```
  ```c
  /* xen/drivers/passthrough/amd/iommu_intr.c:132-139 */
  static unsigned int alloc_intremap_entry(const struct amd_iommu *iommu,
                                           unsigned int bdf, unsigned int nr)
  {
      const struct ivrs_mappings *ivrs_mappings = get_ivrs_mappings(iommu->sbdf.seg);
      unsigned long *inuse = ivrs_mappings[bdf].intremap_inuse;
      unsigned int nr_ents =
          intremap_table_entries(ivrs_mappings[bdf].intremap_table, iommu);
      unsigned int slot = find_first_zero_bit(inuse, nr_ents);
  ```
  Consequences:
  - `shown`: When `bdf` appears only in an IVHD alias entry (`ACPI_IVHD_DEV_ALIAS_SELECT` or `ALIAS_RANGE`, `alias_id != bdf`), `add_ivrs_mapping_entry()` (`xen/drivers/passthrough/amd/iommu_acpi.c:57-107`) sets `ivrs_mappings[bdf].dte_requestor_id = alias_id`, allocates `intremap_table` and `intremap_inuse` only on `ivrs_mappings[alias_id]`, marks `ivrs_mappings[alias_id].valid = true`, and leaves `ivrs_mappings[bdf].valid == false`, `ivrs_mappings[bdf].intremap_table == NULL`, and `ivrs_mappings[bdf].intremap_inuse == NULL`. Both `amd_iommu_setup_device_table()` (`iommu_init.c:1276`) and `amd_iommu_add_device()` (`pci_amd_iommu.c:605`) require `ivrs_mappings[bdf].dte_requestor_id == bdf` before allocating an IRT, so `ivrs_mappings[bdf]` stays NULL. At `:422`, `get_dma_requestor_id()` returns `req_id = alias_id`, but `:457` calls `alloc_intremap_entry(iommu, bdf, nr)`, passing `NULL` into `intremap_table_entries()` (`PFN_ORDER(virt_to_page(NULL))`) and `find_first_zero_bit(NULL, nr_ents)`, immediately crashing Xen with a page fault (host DoS).
  - `shown`: When IVRS contains both a select/range entry (`alloc_irt = false` under default `amd_iommu_perdev_intremap = true`) and a subsequent alias entry for `bdf` (`alias_id != bdf`, `alloc_irt = true`), `ivrs_mappings[bdf].valid` and `ivrs_mappings[alias_id].valid` are both `true`, so `get_dma_requestor_id()` (`pci_amd_iommu.c:80-82`) returns `req_id = bdf`, while `ivrs_mappings[bdf].dte_requestor_id == alias_id != bdf` still prevents IRT allocation in `iommu_init.c:1276` and `pci_amd_iommu.c:605`. In this configuration both `ivrs_mappings[bdf].intremap_table` and `ivrs_mappings[req_id].intremap_table` remain `NULL`, crashing at `:457` (and `:467` even if `:457` is changed to `req_id`). If `ivrs_mappings[req_id].intremap_table` were non-NULL and distinct from `ivrs_mappings[alias_id].intremap_table`, `:491-492` hits `BUG_ON(ivrs_mappings[req_id].intremap_table != ivrs_mappings[alias_id].intremap_table)` and panics Xen.

- **Preconditions under Qubes defaults:**
  AMD CPU with AMD-Vi (`iommu_enable = 1`, `iommu_intremap = iommu_intremap_full`, `amd_iommu_perdev_intremap = true`), `CONFIG_XSM` unset (dummy policy), an HVM driver domain (`sys-net`/`sys-usb`) with its PV64 Linux stub domain, and a passed-through MSI/MSI-X-capable PCI device whose firmware ACPI IVRS table defines an `ALIAS_SELECT` or `ALIAS_RANGE` entry (`alias_id != bdf`, e.g. a device behind a PCIe-to-PCI bridge or aliased chipset function). Could not establish how frequently shipping AMD Qubes systems expose IVRS-aliased passthrough devices (`unknown` fleet prevalence).

- **Decisive observation for a lab test:**
  On an AMD-Vi host (or nested/emulated AMD-Vi environment with an IVRS `ALIAS_SELECT` entry mapping `bdf -> alias_id` for a PCI device assigned to an HVM qube), observe Xen serial console when the stubdom or driver domain enables MSI or MSI-X on that device: before fix, Xen crashes with a fatal page fault inside `alloc_intremap_entry()` (dereferencing `ivrs_mappings[bdf].intremap_table` / `intremap_inuse` == NULL), or panics at `BUG_ON` at `iommu_intr.c:491` for a select+alias entry; after fixing `:457` to pass `req_id` (and ensuring shared IRT pointer setup for select+alias), MSI/MSI-X mapping succeeds and interrupts deliver cleanly.

- **Duplicate search:**
  - Newest upstream `dev-qubes` (`HEAD` `119f9b8f47`, `/srv/qubes-lab/repos/xen`): `git log -L 450,470:xen/drivers/passthrough/amd/iommu_intr.c` shows `:457` is unchanged and unfixed (introduced by `2ca9fbd739b8`, "AMD IOMMU: allocate IRTE entries instead of using a static mapping", 2013-07-16; touched only cosmetically by `bb038f3116` and `b953a99da9`).
  - `xsa-history.tsv`: `XSA-36` (`94d4a1119d93`) pre-dated `2ca9fbd739b8` and does not cover this bug.
  - `/srv/qubes-lab/tracker`: previously identified internally as `S1B-02` (`patches/verified/saturation/s1-xen-boot/0001-amd-vi-use-requestor-ID-when-allocating-MSI-HPET-IRT.patch`, held in `work/H2-public-fixes/verdicts.json:46` pending AMD hardware test / `security@` triage); zero entries in `docs/submissions.md` (not yet submitted upstream). Case 2 (select+alias under default `amd_iommu_perdev_intremap = true` still leaving `req_id`'s table NULL even after changing `:457` to `req_id`, plus `:491` `BUG_ON`) was not noted in `S1B-02`.

- **Comparison with `r43`:**
  Identical bug in `r43` (`xen/drivers/passthrough/amd/iommu_intr.c:457` passes `bdf`, and `:491-492` has the same `BUG_ON`; only `iommu->seg` vs `iommu->sbdf.seg` differs).

- **Variants checked:**
  - `xenidx.py similar r44:xen/drivers/passthrough/amd/iommu_intr.c:update_intremap_entry_from_msi_msg`: checked `update_intremap_entry_from_ioapic` (`iommu_intr.c:297`, correctly passes `req_id`), `amd_iommu_msi_msg_update_ire` (`:514`, wrapper), VT-d `msi_msg_to_remap_entry` (`vtd/intremap.c:499`, uses single per-IOMMU IRT rather than per-BDF `ivrs_mappings[]`), and `amd_setup_hpet_msi` (`iommu_intr.c:706`, uses `hpet_sbdf.sbdf.bdf`, which `parse_ivhd_device_special()` maps to itself at `iommu_acpi.c:767`).
  - `xenidx.py query --tree r44 "using raw PCI bdf instead of DMA requestor alias id to index IVRS or IOMMU table"`: checked `get_dma_requestor_id` (`pci_amd_iommu.c:74`), `find_iommu_for_device` (`pci_amd_iommu.c:35`, note unrelated bug at `:48-54` copying `bd0`'s `intremap_table` into unlisted fn > 0), `amd_iommu_group_id` (`pci_amd_iommu.c:699`), `add_ivrs_mapping_entry` (`iommu_acpi.c:57`, confirms IRT is allocated only on `alias_id`).

- **Optional features/modes/parameters:**
  - `iommu_enable`: default `1` (`xen/drivers/passthrough/iommu.c:32`); required for HVM PCI passthrough (`qubes-vmm-xen/1014-libxl-conditionally-allow-PCI-passthrough-on-PV-with.patch:32`); guest cannot change.
  - `iommu_intremap`: default `iommu_intremap_full` (`xen/drivers/passthrough/x86/iommu.c:38`); guest cannot change.
  - `amd_iommu_perdev_intremap`: default `true` (`xen/drivers/passthrough/amd/iommu_init.c:38`); guest cannot change. (Note: Case 1 also crashes when `amd_iommu_perdev_intremap = false` because `add_ivrs_mapping_entry()` sets `shared_intremap_table` only on `ivrs_mappings[alias_id]`, not `ivrs_mappings[bdf]`.)
  - HVM + Linux PV64 stubdom for PCI passthrough: default (`qubes-core-admin/qubes/vm/qubesvm.py:261-263`, `templates/libvirt/xen.xml:187-205`); guest cannot change.
  - Hardware/firmware IVRS `ALIAS_SELECT` / `ALIAS_RANGE` entry for a passed-through device: hardware-dependent (`unknown` fraction of AMD systems); guest cannot change.

- **Ratings:**
  - `defect: high` — unambiguous wrong-index bug (`bdf` vs `req_id`) causing immediate NULL pointer / invalid `virt_to_page(NULL)` dereference and Xen crash on IVRS-aliased MSI/MSI-X devices.
  - `trigger under Qubes defaults: medium` — directly reachable from a stubdom (`XSM_DM_PRIV`) or driver domain on AMD-Vi Qubes hosts whenever an assigned MSI/MSI-X device has an IVRS alias entry, but hardware/IVRS-dependent.

---

## LEAD X44-0156-02 | xen/drivers/passthrough/amd/iommu_intr.c:150 | alloc_intremap_entry() assumes power-of-two nr without validation, returning unaligned IRTE slots for non-power-of-two Multi-MSI

- **Path from attacker to the line:**
  1. PV64 stub domain (`sys-net-dm`, `sys-usb-dm`, `XSM_DM_PRIV` on target `d`) invokes `PHYSDEVOP_map_pirq` (`xen/arch/x86/physdev.c:317,332`) with `map.type = MAP_PIRQ_TYPE_MULTI_MSI`, `map.table_base = 0`, an explicit free `map.pirq >= 0`, and a non-power-of-two `map.entry_nr` (e.g. `3` on a device with `dev->msi_maxvec >= 4`, or `5..7` with `>= 8`).
  2. `physdev_map_pirq()` (`physdev.c:112,126`) -> `allocate_and_map_msi_pirq()` (`xen/arch/x86/irq.c:3020,3057`) calls `allocate_pirq(d, index, *pirq_p, irq, MAP_PIRQ_TYPE_MULTI_MSI, &msi->entry_nr)`.
  3. Because `pirq >= 0`, `allocate_pirq()` (`irq.c:2931-2974`) skips its entire `if ( pirq < 0 )` branch (which checks `*nr <= 0 || *nr > MAX_MSI_IRQS` and rounds `*nr` up to a power of two at `:2943-2950`) and returns `pirq` with `msi->entry_nr` unrounded.
  4. `map_domain_pirq()` (`irq.c:2264`) -> `pci_enable_msi()` -> `__pci_enable_msi()` -> `msi_capability_init()` (`xen/arch/x86/msi.c:593,608,635`) checks only `nvec > dev->msi_maxvec` (passing for `3 <= 4`), sets `entry[0].msi.nvec = 3`, and (if MSI-X was previously mapped) disables MSI-X in config space via `__pci_disable_msix()` (`msi.c:1024`) without freeing its IRTE slot 0.
  5. `map_domain_pirq()` (`irq.c:2289`) -> `setup_msi_irq()` -> `write_msi_msg()` -> `amd_iommu_msi_msg_update_ire()` (`iommu_intr.c:531,546`) passes `nr = msi_desc->msi.nvec` (`3`) to `update_intremap_entry_from_msi_msg()` (`:456-457`), which calls `alloc_intremap_entry(iommu, bdf, nr)`.

- **What the attacker controls and what goes wrong:**
  The stub domain controls `map.pirq` (`>= 0`) and `map.entry_nr` (`nr`, up to `dev->msi_maxvec`), plus whether IRTE slot 0 is already occupied (e.g. by mapping 1 MSI-X entry first on a device supporting both MSI-X and Multi-MSI). `update_intremap_entry_from_msi_msg()` checks only debug-only `ASSERT(nr)` (`:456`, compiled out when `CONFIG_DEBUG` is unset), and `alloc_intremap_entry()` uses a power-of-two bitmask alignment on unvalidated `nr`:
  ```c
  /* xen/drivers/passthrough/amd/iommu_intr.c:145-161 */
  if ( slot >= nr_ents )
      break;
  end = find_next_bit(inuse, nr_ents, slot + 1);
  if ( end > nr_ents )
      end = nr_ents;
  slot = (slot + nr - 1) & ~(nr - 1);
  if ( slot + nr <= end )
  {
      while ( nr-- )
          __set_bit(slot + nr, inuse);
      break;
  }
  slot = (end + nr) & ~(nr - 1);
  ```
  Consequences:
  - `shown`: When `nr = 3` (`nr - 1 = 2`, `~(nr - 1) = ~2`) and bit 0 of `inuse` is set (e.g. an active MSI-X IRTE left allocated by `__pci_enable_msi()` -> `__pci_disable_msix()`), `slot` starts at `1`, `(1 + 2) & ~2 = 1`, `1 + 3 <= end` succeeds, and `alloc_intremap_entry()` allocates unaligned IRTE slots `[1, 2, 3]` and returns odd `offset = 1`.
  - `shown`: `amd_iommu_msi_msg_update_ire()` assigns `msi_desc[0..2].remap_index = {1, 2, 3}` and `msg->data` gets `offset = 1`. On vector 1 (`nr = 1`, `msg->data = ... | 2`), `write_msi_msg()` (`xen/arch/x86/msi.c:219`) evaluates `ASSERT((msg->data & (entry[-nr].msi.nvec - 1)) == nr)` -> `(2 & 2) == 1` (false), triggering an immediate assertion crash on debug builds (even if `offset = 0`, vector 1 gives `(1 & 2) == 1`, also false).
  - `inferred`: In Qubes release builds (`CONFIG_DEBUG` off), `multi_msi_enable(control, 3)` sets PCI `QSIZE = fls(3) - 1 = 1` (2 vectors; or `QSIZE = 2` for `nr = 5..7`). Per PCI Local Bus Spec 3.0 §<public-ip>, hardware replaces the low `QSIZE` bits of `msg->data` (`0x...1`) with the vector number `0..2^QSIZE-1`, causing vector 0 to emit `offset = 0` and target IRTE slot 0 (belonging to the separate MSI-X descriptor rather than this MSI block) instead of slot 1.
  - `shown`: Additionally, if `nr == 0` ever reaches `alloc_intremap_entry()` (since `ASSERT(nr)` at `:456` is absent in release builds), `(slot + 0 - 1) & ~(0 - 1)` evaluates to `0`, `0 + 0 <= end` succeeds, `while (nr--)` sets zero bits, and it returns `0` without marking slot 0 in use (currently blocked earlier by `alloc_msi_entry(0)` -> `ZERO_BLOCK_PTR` crash in `msi.c:487`).

- **Preconditions under Qubes defaults:**
  AMD-Vi host with `iommu_intremap` enabled (default), HVM driver domain with PV64 stubdom (`XSM_DM_PRIV`), and a passed-through PCI device supporting Multi-MSI (`dev->msi_maxvec >= 4`, plus MSI-X capability to pre-occupy IRTE slot 0 in release builds without shared IRT). Note that the primary upstream entry-point bug is `allocate_pirq()` (`irq.c:2931`), which skips Multi-MSI validation for `pirq >= 0`; `alloc_intremap_entry()` lacks defensive validation of `nr` (`nr && !(nr & (nr - 1))`).

- **Decisive observation for a lab test:**
  On an AMD-Vi host with a Multi-MSI + MSI-X passthrough PCI device (`msi_maxvec >= 4`), have a stubdom map one MSI-X vector (occupying IRTE slot 0) and then issue `PHYSDEVOP_map_pirq(MAP_PIRQ_TYPE_MULTI_MSI)` with an explicit free `pirq >= 0` and `entry_nr = 3`: observe `alloc_intremap_entry()` returning unaligned `offset = 1` (and debug Xen panicking on `ASSERT` at `msi.c:219`, or release Xen programming odd MSI data `0x...1` into the device's MSI capability so vector 0 aliases onto IRTE 0).

- **Duplicate search:**
  - Newest upstream `dev-qubes` (`HEAD` `119f9b8f47`): both `iommu_intr.c:150,456` and `irq.c:2931-2960` (`allocate_pirq`) are unchanged and unfixed.
  - `xsa-history.tsv`: no XSA covers this defect.
  - `/srv/qubes-lab/tracker`: the caller bug in `irq.c:allocate_pirq()` (`pirq >= 0` skipping `MAP_PIRQ_TYPE_MULTI_MSI` checks) was previously found by `EXP-U39-03` (`work/EXP-U39/finding-03/report.md`, `C-0001-01`), focusing on `entry_nr = 0 -> alloc_msi_entry(0)` crash and pirq overlap, while `work/EXP-U39/covered-clean.md:116` marked `amd/iommu_intr.c:alloc_intremap_entry` clean and did not note the missing power-of-two check / unaligned slot bug at `:150` or debug-only `ASSERT(nr)` at `:456`. Zero submissions in `docs/submissions.md`.

- **Comparison with `r43`:**
  Identical code in `r43` (`xen/drivers/passthrough/amd/iommu_intr.c:132-164,456` and `xen/arch/x86/irq.c:2924-2975`).

- **Variants checked:**
  - `xenidx.py similar r44:xen/drivers/passthrough/amd/iommu_intr.c:alloc_intremap_entry`: checked VT-d `alloc_remap_entry()` (`xen/drivers/passthrough/vtd/intremap.c:233-268`), which does not align at all (known separate VT-d bug `EXP-U39-01` returning `i` instead of `i - nr + 1`), and `amd_iommu_alloc_intremap_table` (`iommu_intr.c:609`, safe).
  - `xenidx.py query --tree r44 "allocate contiguous interrupt remapping entries assuming power of two alignment count"`: top hits were `alloc_intremap_entry` and `vtd/intremap.c:alloc_remap_entry`; no other AMD IRTE allocator exists.

- **Optional features/modes/parameters:**
  - `iommu_enable = 1` (`iommu.c:32`), `iommu_intremap = iommu_intremap_full` (`x86/iommu.c:38`), `use_msi = 1` (`msi.c`), `CONFIG_DEBUG` unset (`xen/.config`), HVM + PV64 stubdom (`qubesvm.py:261-263`, `xen.xml:187-205`): all Qubes defaults; guest cannot change.
  - Passthrough PCI device with `msi_maxvec >= 4` (and MSI-X for release-build slot-0 occupancy): hardware-dependent (common on modern NICs/USB controllers); guest cannot change.

- **Ratings:**
  - `defect: medium` — `alloc_intremap_entry()` silently relies on `nr` being a non-zero power of two without checking, and `update_intremap_entry_from_msi_msg()` guards `nr` only with debug-only `ASSERT(nr)` (amplified by the unfixed `irq.c:allocate_pirq()` `pirq >= 0` bypass).
  - `trigger under Qubes defaults: medium` — directly reachable by a stubdom on AMD-Vi hosts with a Multi-MSI-capable passthrough device (`msi_maxvec >= 4`), though in release builds impact is limited to misaligned IRTE routing within the device's own IRT (unless IRT is shared), whereas the paired `irq.c:allocate_pirq()` bug crashes Xen immediately via `entry_nr = 0`.

---

## LEAD X44-0156-03 | xen/drivers/passthrough/amd/iommu_intr.c:381 | amd_iommu_read_ioapic_from_ire() indexes pin_2_idx[pin] without checking pin < nr_ioapic_entries[apic] (dom0-only OOB read)

- **Path from attacker to the line:**
  1. Dom0 (`XSM_PRIV`) invokes `HYPERVISOR_physdev_op(PHYSDEVOP_apic_read)` (`xen/arch/x86/physdev.c:382-390`) with an arbitrary `apic.reg >= 0x10 + 2 * nr_ioapic_entries[apic]` (up to `0xffffffff`).
  2. `xsm_apic(XSM_PRIV, currd, cmd)` (`physdev.c:387`) allows dom0 and rejects all non-dom0 domains under Qubes default dummy XSM.
  3. `ioapic_guest_read()` (`xen/arch/x86/io_apic.c:2195-2204`) validates `physbase` via `ioapic_physbase_to_id()` but does NOT validate `reg`, passing `reg` directly to `io_apic_read(apic, reg)`.
  4. `io_apic_read()` (`xen/arch/x86/include/asm/io_apic.h:140,150-153`) checks `ioapic_reg_remapped(reg)` (`iommu_intremap && reg >= 0x10`) with no upper bound and calls `iommu_read_apic_from_ire(apic, reg)` -> `amd_iommu_read_ioapic_from_ire(apic, reg)` (`xen/drivers/passthrough/amd/iommu_intr.c:365`).

- **What the attacker controls and what goes wrong:**
  The caller of `PHYSDEVOP_apic_read` controls the 32-bit `reg` argument (`0x10..0xffffffff`). `amd_iommu_read_ioapic_from_ire()` converts `reg` to `pin` and indexes `ioapic_sbdf[idx].pin_2_idx[pin]` without checking `pin < nr_ioapic_entries[apic]` (contrast `ioapic_guest_write()`, which bounds `pin` via `apic_pin_2_gsi_irq()` at `io_apic.c:2257`):
  ```c
  /* xen/drivers/passthrough/amd/iommu_intr.c:365-391 */
  unsigned int cf_check amd_iommu_read_ioapic_from_ire(
      unsigned int apic, unsigned int reg)
  {
      unsigned int idx;
      unsigned int offset;
      unsigned int val = __io_apic_read(apic, reg);
      unsigned int pin = (reg - 0x10) / 2;
      ...
      idx = ioapic_id_to_index(IO_APIC_ID(apic));
      if ( idx == MAX_IO_APICS )
          return val;

      offset = ioapic_sbdf[idx].pin_2_idx[pin];
      if ( offset >= INTREMAP_MAX_ENTRIES )
          return val;
  ```
  Consequences:
  - `shown`: `ioapic_sbdf[idx].pin_2_idx` is a Xen heap array of `nr_ioapic_entries[apic]` `u16` elements (`iommu_acpi.c:830,1144`, typically 24 entries = 48 bytes). Any `reg >= 0x10 + 2 * nr_ioapic_entries[apic]` (up to `pin = 0x7ffffff7`, ~4 GiB past `pin_2_idx`) performs an unbounded out-of-bounds Xen heap read; landing on an unmapped address crashes the Xen hypervisor.
  - `shown`: If the out-of-bounds `u16` read from Xen heap happens to be `< INTREMAP_MAX_ENTRIES` (`2048`), execution continues to `get_intremap_entry(iommu, req_id, offset)` (`:390`) and returns IRTE fields mixed into `val` (or hits `ASSERT(offset == (val & (INTREMAP_MAX_ENTRIES - 1)))` at `:394` on debug builds).

- **Preconditions under Qubes defaults:**
  AMD-Vi host with `iommu_intremap` enabled (default). Under Qubes defaults (`CONFIG_XSM` unset), `xsm_apic(XSM_PRIV, currd, cmd)` (`physdev.c:387`) restricts `PHYSDEVOP_apic_read` to **dom0 only** (trusted under the Qubes threat model). All internal Xen callers (`__ioapic_read_entry`, `io_apic.c:269-270,1586,2281`) pass host-bounded `pin < nr_ioapic_entries[apic]`. Therefore this is a clear dom0-only hypervisor bug, not a guest-triggerable security issue under Qubes defaults (it would become guest-reachable only under a non-default XSM policy granting `apic` permission to a non-dom0 domain).

- **Decisive observation for a lab test:**
  From dom0 on an AMD-Vi host with interrupt remapping enabled, invoke `PHYSDEVOP_apic_read` targeting a valid host IO-APIC `physbase` with a large `reg` (e.g. `reg = 0x80000000` so `pin * 2` lands outside mapped Xen heap): before fix, Xen crashes with a hypervisor page fault at `amd_iommu_read_ioapic_from_ire` (`pin_2_idx[pin]`); after adding a `pin >= nr_ioapic_entries[apic]` check (and/or bounding `reg` in `ioapic_guest_read()`), the call returns safely without reading out of bounds.

- **Duplicate search:**
  - Newest upstream `dev-qubes` (`HEAD` `119f9b8f47`): `git log -L 365,390:xen/drivers/passthrough/amd/iommu_intr.c` confirms the missing `pin` upper-bound check is still present and unfixed (touched only by `pci_sbdf_t` refactor `6f323b323f`).
  - `xsa-history.tsv`: no XSA covers this defect.
  - `/srv/qubes-lab/tracker`: zero matches for OOB `amd_iommu_read_ioapic_from_ire` or `io_apic_read_remap_rte` across `/srv/qubes-lab/tracker/` and `docs/submissions.md`.

- **Comparison with `r43`:**
  Identical bug in `r43` (`xen/drivers/passthrough/amd/iommu_intr.c:371,381` and `xen/arch/x86/io_apic.c:2195-2208`).

- **Variants checked:**
  - `xenidx.py similar r44:xen/drivers/passthrough/amd/iommu_intr.c:amd_iommu_read_ioapic_from_ire`: **confirmed identical variant in VT-d** `io_apic_read_remap_rte()` (`xen/drivers/passthrough/vtd/intremap.c:399,406`: `ioapic_pin = (reg - 0x10) / 2; index = apic_pin_2_ir_idx[apic][ioapic_pin];` with no `ioapic_pin < nr_ioapic_entries[apic]` check!). Checked `amd_iommu_ioapic_update_ire()` (`iommu_intr.c:322`, caller `ioapic_guest_write()` bounds `pin` via `apic_pin_2_gsi_irq()` at `io_apic.c:2257`).
  - `xenidx.py query --tree r44 "IO-APIC register index converted to pin number without checking nr_ioapic_entries upper bound"`: checked `apic_pin_2_gsi_irq` (`io_apic.c:2182`, checks `pin >= nr_ioapic_entries[apic]`), `pin_2_irq` (`io_apic.c:954`, host-internal), `gsi_vioapic` (`vioapic.c:64`, bounds-checked).

- **Optional features/modes/parameters:**
  - `iommu_intremap`: default `iommu_intremap_full` (`x86/iommu.c:38`); guest cannot change.
  - `CONFIG_XSM`: unset in Qubes `xen/.config` (dummy policy restricts `xsm_apic` to `XSM_PRIV` = dom0 only); guest cannot change.

- **Ratings:**
  - `defect: high` — clear unbounded out-of-bounds heap read in both AMD-Vi `amd_iommu_read_ioapic_from_ire()` and VT-d `io_apic_read_remap_rte()` (and `ioapic_guest_read()`).
  - `trigger under Qubes defaults: low` — dom0-only (`XSM_PRIV`) under Qubes defaults; no untrusted qube, stubdom, or driver domain can supply `reg`.

---

## LEAD X44-0156-04 | xen/drivers/passthrough/amd/iommu_intr.c:431 | update_intremap_entry_from_msi_msg() clears intremap_inuse and drops lock before IRT flush while allocators skip flush on fresh slots

- **Path from attacker to the line:**
  1. Two concurrent callers operating on devices that share an interrupt remapping table (for example, two PV64 stub domains under `iommu=no-perdev-intremap`, or dom0 + a stubdom sharing an IRT):
     - Thread A calls `PHYSDEVOP_unmap_pirq` -> `unmap_domain_pirq()` (`irq.c:2510`) -> `msi_free_irq()` (`msi.c:557`) -> `amd_iommu_msi_msg_update_ire(msi_desc, NULL)` (`iommu_intr.c:535`) -> `update_intremap_entry_from_msi_msg(..., NULL, NULL)` (`:428-442`).
     - Thread B concurrently calls `PHYSDEVOP_map_pirq` -> `map_domain_pirq()` -> `setup_msi_irq()` -> `write_msi_msg()` -> `amd_iommu_msi_msg_update_ire(msi_desc, msg)` (`iommu_intr.c:546`) -> `update_intremap_entry_from_msi_msg(..., msg, &data)` (`:453-478`) (or `update_intremap_entry_from_ioapic()` at `:295-315`).

- **What the attacker controls and what goes wrong:**
  On teardown (`msg == NULL`), `free_intremap_entry()` clears the IRTE and clears bit `*remap_index + i` in `intremap_inuse` (`:206`), and `update_intremap_entry_from_msi_msg()` immediately releases `intremap_lock` (`:432`) **before** calling `amd_iommu_flush_intremap()` (`:436-438`). Meanwhile, commit `b953a99da9` added a `fresh` optimization (`:464,472`, also in `update_intremap_entry_from_ioapic()` at `:305,314`) that skips `amd_iommu_flush_intremap()` whenever a slot is newly allocated from `intremap_inuse`:
  ```c
  /* xen/drivers/passthrough/amd/iommu_intr.c:428-441 */
  if ( msg == NULL )
  {
      for ( i = 0; i < nr; ++i )
          free_intremap_entry(iommu, req_id, *remap_index + i);
      spin_unlock_irqrestore(lock, flags);

      if ( iommu->enabled )
      {
          amd_iommu_flush_intremap(iommu, req_id);
          if ( alias_id != req_id )
              amd_iommu_flush_intremap(iommu, alias_id);
      }

      return 0;
  }
  ```
  ```c
  /* xen/drivers/passthrough/amd/iommu_intr.c:454-477 */
  if ( offset >= INTREMAP_MAX_ENTRIES )
  {
      ASSERT(nr);
      offset = alloc_intremap_entry(iommu, bdf, nr);
      ...
      *remap_index = offset;
      fresh = true;
  }
  entry = get_intremap_entry(iommu, req_id, offset);
  update_intremap_entry(iommu, entry, vector, delivery_mode, dest_mode, dest);
  spin_unlock_irqrestore(lock, flags);

  if ( !fresh )
  {
      amd_iommu_flush_intremap(iommu, req_id);
      if ( alias_id != req_id )
          amd_iommu_flush_intremap(iommu, alias_id);
  }
  ```
  Consequences:
  - `shown`: Between Thread A's `spin_unlock_irqrestore(lock, flags)` (`:432`) and its `amd_iommu_flush_intremap()` (`:436`), Thread B can acquire `lock`, immediately reclaim the same IRTE slot via `alloc_intremap_entry()` (because `inuse` was already cleared before the flush), write its new IRTE, set `fresh = true`, unlock, and skip `amd_iommu_flush_intremap()` (`:472`).
  - `inferred`: If Thread B programs its PCI device with the reclaimed IRTE index and an interrupt arrives before Thread A's flush completes, the AMD IOMMU may translate it using the stale cached IRTE from Thread A (delivering an interrupt to Thread A's previous host CPU/vector, which may already have been destroyed or reassigned to another domain). Contrast VT-d `free_remap_entry()` (`xen/drivers/passthrough/vtd/intremap.c:216-226,530-533`), which keeps `iommu->intremap.lock` held across `iommu_flush_iec_index()`.

- **Preconditions under Qubes defaults:**
  Requires two concurrent threads modifying the same IRT without a shared outer lock. Under Qubes defaults (`amd_iommu_perdev_intremap = true`, `iommu_init.c:38`), each non-aliased PCI device has its own per-device IRT, Xen's IOMMU group check (`amd_iommu_group_id`) keeps devices with the same `req_id` in one domain, and within one domain `d->event_lock` write-lock (`irq.c:3056`, `physdev.c:160`) serializes `map_domain_pirq` and `unmap_domain_pirq`. Reaching the race concurrently therefore requires either non-default `iommu=no-perdev-intremap` (shared IRT across domains) or a platform quirk where an IO-APIC or a separate domain's device shares the same IRT with a passthrough device.

- **Decisive observation for a lab test:**
  On an AMD-Vi host booted with `iommu=no-perdev-intremap` (or with instrumentation delaying Thread A between `:432` and `:436`), run concurrent `PHYSDEVOP_unmap_pirq` and `PHYSDEVOP_map_pirq` across two domains sharing `shared_intremap_table`: observe Thread B reclaiming the exact freed IRTE slot with `fresh == true` and skipping `amd_iommu_flush_intremap()` while Thread A has not yet issued its invalidation command.

- **Duplicate search:**
  - Newest upstream `dev-qubes` (`HEAD` `119f9b8f47`): `git log -L 450,470:xen/drivers/passthrough/amd/iommu_intr.c` confirms the `fresh` flush skip (`b953a99da9`, 2025-01-20) and pre-flush unlock (`:432`) are unchanged and unfixed.
  - `xsa-history.tsv`: `XSA-36` (`94d4a1119d93`) addressed shared-IRT isolation and stale entries; `b953a99da9` re-introduced the flush-skip optimization assuming newly allocated slots are uncached.
  - `/srv/qubes-lab/tracker`: zero matches for this free-before-flush / `fresh` reuse race across `/srv/qubes-lab/tracker/` and `docs/submissions.md`.

- **Comparison with `r43`:**
  Identical code in `r43` (`xen/drivers/passthrough/amd/iommu_intr.c:428-441,454-477`; `b953a99da9` was backported into `r43` Xen 4.19.6 as well).

- **Variants checked:**
  - `xenidx.py similar r44:xen/drivers/passthrough/amd/iommu_intr.c:update_intremap_entry_from_msi_msg` and `xenidx.py query --tree r44 "release spinlock after freeing interrupt remapping entry before flushing IOMMU cache allowing reuse without flush"`:
    - `update_intremap_entry_from_ioapic()` (`iommu_intr.c:305,314`) has the identical `if (!fresh)` skip-flush side (can race with a concurrent `free_intremap_entry()` when sharing an IRT).
    - VT-d `free_remap_entry()` (`xen/drivers/passthrough/vtd/intremap.c:209-227,530-533`) is NOT affected because it holds `iommu->intremap.lock` across `iommu_flush_iec_index()`.

- **Optional features/modes/parameters:**
  - `amd_iommu_perdev_intremap`: default `true` (`xen/drivers/passthrough/amd/iommu_init.c:38`); only `iommu=no-perdev-intremap` (host boot cmdline, not guest-changeable) enables `shared_intremap_table` across domains.
  - `iommu_intremap`: default `iommu_intremap_full` (`x86/iommu.c:38`); guest cannot change.

- **Ratings:**
  - `defect: medium` — freeing bitmap ownership and releasing the lock before invalidating the hardware IRT cache violates the `fresh == true` assumption that newly allocated slots have no cached IOMMU entries.
  - `trigger under Qubes defaults: low` — Qubes defaults keep `amd_iommu_perdev_intremap = true`, IOMMU groups prevent cross-domain `req_id` sharing, and `d->event_lock` serializes map/unmap within a single domain.

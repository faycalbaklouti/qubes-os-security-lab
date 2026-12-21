# Bug-Class Checklist: X44-0163 (`xen/drivers/passthrough/vtd/intremap.c:1-839`, tree `r44`)

## Scope and Reachability Check (`scope.tsv`)

`scope.tsv` lists `xen/drivers/passthrough/vtd/intremap.c` as class `G` with note: "PCI passthrough to sys-net/sys-usb: IOMMU mappings and fault handling for device DMA, pirq and MSI binding from the stub domain, EOI and MSI-X table writes from the qube, interrupts from the device."

Checking the code against that note:
- Accurate for PV64 stub domains (`sys-net-dm`, `sys-usb-dm`): `PHYSDEVOP_map_pirq` / `PHYSDEVOP_unmap_pirq` (`XSM_DM_PRIV`, `physdev.c:112,145`) and `XEN_DOMCTL_bind_pt_irq` / `unbind_pt_irq` (`XSM_DM_PRIV`, `domctl.c:624,662`) reach `msi_msg_write_remap_rte()` -> `msi_msg_to_remap_entry()` -> `alloc_remap_entry()`, `free_remap_entry()`, `set_msi_source_id()`, `set_ire_sid()`, and `update_irte()`.
- Accurate in part for HVM driver domains (`sys-net`, `sys-usb`): legacy INTx passthrough EOI/mask/unmask reaches `io_apic_read_remap_rte()` and `io_apic_write_remap_rte()` (and helpers `remap_entry_to_ioapic_rte`, `ioapic_rte_to_remap_entry`, `set_ioapic_source_id`, `apicid_to_bdf`), with Xen-owned `irq_2_pin` parameters only.
- Inaccurate parts of the `scope.tsv` note for this file:
  - Guest MSI-X table MMIO writes do not directly call into `intremap.c` (only mask/unmask or QEMU-mediated `PHYSDEVOP_map_pirq` / `XEN_DOMCTL_bind_pt_irq` does, and stock QEMU does not invoke `MAP_PIRQ_TYPE_MULTI_MSI`).
  - DMA mappings and VT-d fault handling live in `iommu.c`, not `intremap.c`.
  - PVH AppVMs without PCI passthrough cannot reach any function in `intremap.c`.
  - Seven functions (`init_apic_pin_2_ir_idx`, `intel_iommu_supports_eim`, `intel_setup_hpet_msi`, `enable_intremap`, `disable_intremap`, `intel_iommu_enable_eim`, `intel_iommu_disable_eim`) are host boot, S3 suspend/resume, or shutdown paths only; two functions (`hpetid_to_bdf`, `set_hpet_source_id`) serve only Xen's internal HPET broadcast timer.

## Bug-Class Review

### a. Sizes, counts, and indices from a guest
- Checked `alloc_remap_entry()` (`233-268`) and `msi_msg_to_remap_entry()` (`499-611`): `nr` for `PCI_CAP_ID_MSI` comes from `msi_desc->msi.nvec` (set from `PHYSDEVOP_map_pirq` `MAP_PIRQ_TYPE_MULTI_MSI` `entry_nr`, bounded by `dev->msi_maxvec <= 32` at `msi.c:608`). `alloc_remap_entry()` breaks at `++found == nr` (`257-258`) and returns end index `i` (`267`) instead of start index `i - nr + 1`; `msi_msg_to_remap_entry()` then assigns `msi_desc[k].remap_index = index + k` (`540-541`) and only checks `index > IREMAP_ENTRY_NR - 1` (`547`) instead of `index > IREMAP_ENTRY_NR - nr`.
- Checked `msi_msg_to_remap_entry()` (`525-535`) and `free_remap_entry()` (`209-227`): `free_remap_entry()` bounds-checks `index < 0 || index > IREMAP_ENTRY_NR - 1` (`213`), but `msi_msg_to_remap_entry()` loops `for ( i = 0; i < nr; ++i ) free_remap_entry(iommu, msi_desc->remap_index + i)` (`528-530`) without checking `msi_desc->remap_index < 0`. When `remap_index == -1` and `nr > 1`, `-1 + i` becomes `0 .. nr - 2` for `i >= 1`.
- Checked `remap_entry_to_ioapic_rte()` (`276`), `ioapic_rte_to_remap_entry()` (`336,341`), `io_apic_read_remap_rte()` (`399,406`), `io_apic_write_remap_rte()` (`417-433`), `intel_setup_hpet_msi()` (`636`): `apic`/`pin`/`reg` are dom0-only (`XSM_PRIV` at `physdev.c:387,401`) or Xen `irq_2_pin` values; `io_apic_read_remap_rte()` lacks an upper check on `ioapic_pin < nr_ioapic_entries[apic]` for dom0 `PHYSDEVOP_apic_read`.
- Leads: `X44-0163-01`, `X44-0163-02`

### b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all array indexing in `intremap.c`: `apic_pin_2_ir_idx[apic][ioapic_pin]` (`332,337,406`), `GET_IREMAP_ENTRY` (`218,249,253,286,350,559`), and `msi_desc[i]` (`531,541,553`).
- `apic`/`ioapic_pin` are never untrusted; IRTE indices are Xen-allocated; `msi_desc[i]` loops over `0 .. nr - 1` matching the `xmalloc_array(struct msi_desc, nvec)` allocation (`msi.c:616`).
- Leads: none

### c. Guest memory read twice (double fetch) and guest handle copies
- Checked the full file (`1-839`): `intremap.c` contains no `copy_from_guest`, `copy_to_guest`, `__copy_*`, `guest_handle_okay`, or direct guest-memory reads.
- Leads: none

### d. Locking, lock order, lock drops, RCU, teardown races, use-after-free
- Checked `alloc_remap_entry()` (`233-268`) and `msi_msg_to_remap_entry()` (`523-608`): `alloc_remap_entry()` identifies free slots strictly by `p->val == 0` (`255`) and does not reserve slots `1 .. nr - 1`. `msi_msg_to_remap_entry()` populates only slot 0 and unlocks `iommu->intremap.lock` (`608`) while slots `1 .. nr - 1` stay zero. `physdev_map_pirq()` (`physdev.c:124-128`) holds only per-domain `d->pci_lock` (read) and `d->event_lock` (write), so concurrent `alloc_remap_entry()` calls from another domain or IO-APIC setup on the same DRHD can allocate those zero slots before `map_domain_pirq()` (`irq.c:2289-2342`) populates `msi_desc[1..nr-1]`.
- Checked lock ordering across `intremap.c`: `ioapic_lock` / `desc->lock` -> `iommu->intremap.lock` -> `iommu->register_lock` (via `iommu_flush_iec_index` -> `queue_invalidate_iec_sync`). `set_msi_source_id()` (`find_upstream_bridge` -> `bus2bridge_lock`) runs before `iommu->intremap.lock` (`512,523`).
- Checked `msi_desc->pi_desc` read at `507` before `iommu->intremap.lock` vs `msi_desc->gvec` read at `581` under the lock: all writers (`vmx_pi_update_irte` via `XEN_DOMCTL_bind_pt_irq` / `unbind_pt_irq`, `domctl.c:638,672`) and `unmap_domain_pirq()` (`physdev.c:159`) hold `pcidevs_lock()`.
- Checked `io_apic_read_remap_rte()` (`405-406`): reads `apic_pin_2_ir_idx` under `ioapic_lock` (which serializes `io_apic_write_remap_rte()`).
- Leads: `X44-0163-03`

### e. Reference counts, page mappings, and entry counters
- Checked all `map_vtd_domain_page` / `unmap_vtd_domain_page` pairs: `free_remap_entry()` (`218,225`), `alloc_remap_entry()` (`246-250,261-262`), `remap_entry_to_ioapic_rte()` (`286,294,312`), `ioapic_rte_to_remap_entry()` (`350,391`), and `msi_msg_to_remap_entry()` (`559,607`). All are balanced on every path.
- Checked `iommu->intremap.num` increments/decrements (`226,265,693`): `free_remap_entry()` unconditionally decrements `intremap.num--` (`226`), so unallocated teardown (`530`) decrements `intremap.num` by `nr - 1` without a matching increment; conversely, an end-of-table multi-MSI return (`265,267`) increments by `nr` while `free_remap_entry()` skips indices `>= IREMAP_ENTRY_NR`, inflating `intremap.num`.
- Leads: `X44-0163-01`, `X44-0163-02`, `X44-0163-03`

### f. Error paths leaving state half-updated
- Checked `msi_msg_to_remap_entry()` (`525-535`): teardown on failed/unallocated multi-MSI (`remap_index == -1`) clears IRTEs `0 .. nr - 2` and leaves `msi_desc[i].remap_index` unmodified.
- Checked `msi_msg_to_remap_entry()` (`547-557`): when `msi_desc[k]` (`k >= 1`, `nr == 0`) fails the `index > IREMAP_ENTRY_NR - 1` check due to `alloc_remap_entry()` returning near `IREMAP_ENTRY_NR - 1`, `for ( i = 0; i < nr; ++i )` executes 0 iterations.
- Checked boot-only error paths (unreachable from guests): `init_apic_pin_2_ir_idx()` (`74-79`) calls `xfree(apic_pin_2_ir_idx)` without clearing the global pointer to `NULL`; `intel_setup_hpet_msi()` (`627-631`) dereferences `hpet_to_iommu()` without a NULL check; `intel_iommu_enable_eim()` (`812-821`) does not disable earlier DRHDs on failure of a later DRHD.
- Checked `ioapic_rte_to_remap_entry()` (`336-348`) and `io_apic_write_remap_rte()` (`427-429`): on allocation failure, `apic_pin_2_ir_idx` is not updated and hardware RTE is not written.
- Leads: `X44-0163-01`, `X44-0163-02`

### g. Hypercall continuations and preemption
- Checked all loops in `intremap.c`: no hypercall continuations; `alloc_remap_entry()` (`240`) loops at most `IREMAP_ENTRY_NR` (65,536 entries, ~1 MiB direct-mapped scan) under `iommu->intremap.lock`, stopping at the first free run; `msi_msg_to_remap_entry()` (`528,540,552`) loops at most `MAX_MSI_IRQS` (32); ACPI/DRHD/IO-APIC loops (`69,85,99,112,166,175,784,800,812,834,837`) are bounded by host hardware counts.
- Leads: none

### h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- Checked every assertion and panic macro in `intremap.c`: `ASSERT` at `194,205,216,238` (lock held by all callers; `cmpxchg16b` alignment and `ret == old_ire.val` hold under `intremap.lock`) and `654` (boot/S3 only); `IOMMU_WAIT_OP` (`711,723,746,765`) is in boot/S3/shutdown-only `enable_intremap()`/`disable_intremap()`. The `r43` non-CX16 `BUG()` in `update_irte()` was removed in `r44`.
- Leads: none

### i. Uninitialized data copied to a guest
- Checked all stack structures and return values: `intremap.c` copies nothing to guest memory; `new_ire = { }` (`211,503`), `old_rte = {}` (`401,420`), `remap_rte->reserved = 0` (`383`), and `ioapic_rte_to_remap_entry()` (`353`) starts from zero-initialized IRTE table memory or prior Xen-written entries.
- Leads: none

### j. 32-bit compat translation; PV/HVM/PVH differences; state of other vCPUs
- Checked `r44/xen/.config`: `CONFIG_PV32` is not set; `intremap.c` has no compat paths.
- Checked domain-type reachability: PV64 stub domains reach `msi_msg_write_remap_rte()` via `XSM_DM_PRIV`; HVM driver domains trigger IO-APIC RTE helpers indirectly on INTx passthrough; PVH AppVMs have no path into `intremap.c`.
- Checked cross-PCPU interaction: multi-MSI allocation in `msi_msg_to_remap_entry()` races with concurrent `alloc_remap_entry()` on other PCPUs (see class d).
- Leads: `X44-0163-03`

### k. XSM checks
- `intremap.c` relies on caller XSM checks: `xsm_apic(XSM_PRIV)` for `PHYSDEVOP_apic_read`/`write` (`physdev.c:387,401`), `xsm_map_domain_pirq(XSM_DM_PRIV, d)` / `xsm_unmap_domain_pirq(XSM_DM_PRIV, d)` (`physdev.c:112,145`), and `xsm_bind_pt_irq(XSM_DM_PRIV, d)` / `xsm_unbind_pt_irq(XSM_DM_PRIV, d)` (`domctl.c:624,662`). `CONFIG_XSM` is disabled in Qubes `r44`, so `xen/include/xsm/dummy.h` grants `XSM_DM_PRIV` to PV stub domains over their target HVM domain (`dummy.h:94`). No missing XSM check in `intremap.c` itself; the defects let an `XSM_DM_PRIV` stub domain corrupt IRTEs belonging to dom0 or other domains on the same VT-d unit.
- Leads: `X44-0163-01`, `X44-0163-02`, `X44-0163-03`

### l. Chunk XSA history (`XSA-33`, `XSA-49`, `XSA-321`, `XSA-467`)
- `XSA-33` (`54eec36d9294`): changed `DEV_TYPE_LEGACY_PCI_BRIDGE` in `set_msi_source_id()` (`474-479`) from `SVT_VERIFY_BUS` to `SVT_VERIFY_SID_SQ`. `DEV_TYPE_PCIe2PCI_BRIDGE` (`475-476`) still uses `SVT_VERIFY_BUS` with `(bus << 8) | pdev->bus` (matching `vtd/iommu.c:1810-1828` mapping both bridge primary bus and secondary bus; unused local `secbus` at `439`).
- `XSA-49` (`63cec00679cc`) and follow-up `07d2320427`: `set_msi_source_id()` (`435-497`) no longer leaves `SVT_NO_VERIFY` for unknown types or missing upstream bridge and returns `-ENXIO`/`-EOPNOTSUPP`. In `msi_msg_to_remap_entry()` (`512-515`), returning early before `alloc_remap_entry()` happens before `msg == NULL` (`525`), so teardown on the same failing `pdev` also returns early at `515` rather than hitting `530`.
- `XSA-321` (`62298825b9a4`): replaced `iommu_flush_cache_entry` with `iommu_sync_cache`; verified all three `update_irte()` call sites (`221-223`, `387-389`, `601-605`) invoke `iommu_sync_cache()` followed by `iommu_flush_iec_index()`.
- `XSA-467` (`a22223ae4485`): moved `set_msi_source_id()` / `set_hpet_source_id()` ahead of `iommu->intremap.lock` (`510-523`); verified no PCI config reads or bridge locks remain inside `iommu->intremap.lock`.
- Leads: none

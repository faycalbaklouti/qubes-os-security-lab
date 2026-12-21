# Findings — Chunk X44-0147 (`xen/arch/x86/msi.c:1-1443`, tree `r44`)

All eight leads below were verified against `/srv/lanes/xenwave/trees/r44`, compared with `/srv/lanes/xenwave/trees/r43`, and checked against newest upstream Xen (`ssh aws`, `/srv/qubes-lab/repos/xen`), `xsa-history.tsv`, and `/srv/qubes-lab/tracker/`. Every consequence is tagged `shown` (proved by the quoted code) or `inferred`.

---

## LEAD X44-0147R-01 | xen/arch/x86/msi.c:1093 | Unchecked msix->used_entries decrement in _pci_cleanup_msix via __pci_enable_msi->__pci_disable_msix drops mmio_ro_ranges, unmaps adj_access_idx without RCU, and underflows used_entries to UINT_MAX

- **Path:**
  1. PV64 stub domain (`sys-net-dm` / `sys-usb-dm`, `current->domain->target == d`) invokes `do_physdev_op(PHYSDEVOP_map_pirq)` (`xen/arch/x86/physdev.c:317-352`) with `map.domid = d->domain_id`, `map.type = MAP_PIRQ_TYPE_MSI` (or `MAP_PIRQ_TYPE_MULTI_MSI`), and `map.table_base = 0` on an assigned PCI device `pdev` that already has at least one active MSI-X `msi_desc` on `pdev->msi_list`.
  2. `physdev_map_pirq()` (`xen/arch/x86/physdev.c:95-128`) passes `xsm_map_domain_pirq(XSM_DM_PRIV, d)` (`:112`, allowed for `current->domain->target == d` in `xen/include/xsm/dummy.h:93-95`) and calls `allocate_and_map_msi_pirq()` (`xen/arch/x86/irq.c:3020-3064`) -> `map_domain_pirq()` (`xen/arch/x86/irq.c:2183-2264`).
  3. `pci_enable_msi()` (`xen/arch/x86/msi.c:1186-1198`) sees `msi->table_base == 0` and dispatches to `__pci_enable_msi()` (`xen/arch/x86/msi.c:1002-1028`).
  4. `__pci_enable_msi()` finds the existing MSI-X entry via `find_msi_entry(pdev, -1, PCI_CAP_ID_MSIX)` (`msi.c:1020`) and calls `__pci_disable_msix(old_desc)` (`msi.c:1024`) -> `_pci_cleanup_msix(dev->msix)` (`msi.c:1153`), which executes `if ( !--msix->used_entries )` (`msi.c:1093`).
  5. For the adjacent-page fixmap race: concurrently, a vCPU of the HVM domain `d` (`sys-net` / `sys-usb`) accesses an adjacent MMIO offset on the first or last MSI-X table page, entering `msixtbl_read()` / `msixtbl_write()` (`xen/arch/x86/hvm/vmsi.c:341-353, 414-427`) -> `adjacent_read()` / `adjacent_write()` (`vmsi.c:289-327`) -> `get_adjacent_idx()` (`vmsi.c:229-287`).

- **What the attacker controls and what goes wrong:**
  The stub domain controls the sequence and repetition count of `PHYSDEVOP_map_pirq` calls (`table_base = 0`, `type = MAP_PIRQ_TYPE_MSI` or `MAP_PIRQ_TYPE_MULTI_MSI` with `entry_nr > dev->msi_maxvec`), as well as subsequent `MMU_NORMAL_PT_UPDATE` / `XEN_DOMCTL_memory_mapping` (`XSM_DM_PRIV`) calls. `__pci_enable_msi()` calls `__pci_disable_msix(old_desc)` without removing `old_desc` from `pdev->msi_list` and before `msi_capability_init()` (which can fail with `-ENODEV` if the device has no MSI capability or return `dev->msi_maxvec > 0` for `nvec > dev->msi_maxvec`), and `_pci_cleanup_msix()` decrements `unsigned int msix->used_entries` with no zero/underflow check and releases `adj_access_idx` fixmaps before zeroing them and without RCU synchronization:

  ```c
  // xen/arch/x86/msi.c:1020-1027
  old_desc = find_msi_entry(pdev, -1, PCI_CAP_ID_MSIX);
  if ( old_desc )
  {
      printk(XENLOG_WARNING "MSI-X already in use on %pp\n", &pdev->sbdf);
      __pci_disable_msix(old_desc);
  }

  return msi_capability_init(pdev, msi->irq, desc, msi->entry_nr);
  ```

  ```c
  // xen/arch/x86/msi.c:1091-1118
  static void _pci_cleanup_msix(struct arch_msix *msix)
  {
      if ( !--msix->used_entries )
      {
          if ( rangeset_remove_range(mmio_ro_ranges, msix->table.first,
                                     msix->table.last) )
              WARN();
          msix->table.first = 0;
          msix->table.last = 0;

          if ( msix->adj_access_idx[ADJ_IDX_FIRST] )
          {
              msix_put_fixmap(msix, msix->adj_access_idx[ADJ_IDX_FIRST]);
              msix->adj_access_idx[ADJ_IDX_FIRST] = 0;
          }
          if ( msix->adj_access_idx[ADJ_IDX_LAST] )
          {
              msix_put_fixmap(msix, msix->adj_access_idx[ADJ_IDX_LAST]);
              msix->adj_access_idx[ADJ_IDX_LAST] = 0;
          }

          if ( rangeset_remove_range(mmio_ro_ranges, msix->pba.first,
                                     msix->pba.last) )
              WARN();
          msix->pba.first = 0;
          msix->pba.last = 0;
      }
  }
  ```

  Consequences of this defect:
  1. `shown`: Calling `PHYSDEVOP_map_pirq(..., table_base=0)` `N` times (where `N` equals `msix->used_entries`, e.g., 2 calls when dom0 prepared MSI-X and 1 MSI-X entry is mapped) repeatedly hits `__pci_disable_msix(old_desc)` -> `_pci_cleanup_msix(dev->msix)` on the same unremoved `old_desc` and drives `msix->used_entries` to `0` while active MSI-X descriptors and `msixtbl_entry` remain registered.
  2. `shown`: At `used_entries == 0`, `_pci_cleanup_msix()` removes `msix->table.first..last` and `msix->pba.first..last` from `mmio_ro_ranges` (`msi.c:1095,1112`) and zeroes `msix->table` and `msix->pba`. Because `libxl_pci.c:1362` grants `iomem_permission` on PCI BAR pages to both the stub domain and target HVM domain `d`, `get_page_from_l1e()` (`xen/arch/x86/mm.c:911`) then permits the PV64 stub domain to create a writable L1 mapping of the physical MSI-X table page, and `XEN_DOMCTL_memory_mapping` (`xen/common/domctl.c:441-479`, `XSM_DM_PRIV`) -> `p2m-ept.c:107` / `p2m-pt.c:89` permits mapping the physical MSI-X table page writably into `d` at any GPA outside `entry->gtable`, bypassing `msixtbl_mmio_ops` and XSA-120/129/337 write protection. (`inferred`: With VT-d/AMD-Vi interrupt remapping enabled, hardware source-ID verification still confines forged MSIs to the device's own IRTEs; without interrupt remapping, writable MSI-X table access allows arbitrary physical interrupt address/data programming.)
  3. `shown`: When the MSI-X table does not start or end on a page boundary, `_pci_cleanup_msix()` calls `msix_put_fixmap()` (`clear_fixmap(idx)` + `msix_fixmap_free(idx)`) at `msi.c:1103,1108` *before* clearing `msix->adj_access_idx[]` (`msi.c:1104,1109`) and with no lock or RCU barrier against `vmsi.c` `adjacent_read()`/`adjacent_write()` (`vmsi.c:260-327`, holding only `rcu_read_lock(&msixtbl_rcu_lock)`). If the adjacent page has `table_refcnt == 1` (for example `ADJ_IDX_LAST` on a separate page from mapped vectors), a concurrent HVM adjacent MMIO access reads the non-zero `fixmap_idx` and dereferences `fix_to_virt(fixmap_idx)` after `clear_fixmap(idx)` (Ring 0 page fault crash) or after `msix_fixmap_alloc()` reallocates that fixmap slot to another device's MSI-X table (cross-device MMIO read/write).
  4. `shown`: One additional call to `PHYSDEVOP_map_pirq(..., table_base=0)` — or the normal teardown `unmap_domain_pirq()` of `old_desc` (`irq.c:2458`) — executes `!--msix->used_entries` when `used_entries == 0`, wrapping `unsigned int used_entries` to `0xffffffff` (`UINT_MAX`). Subsequent `PHYSDEVOP_release_msix` (`pci_prepare_msix`, `msi.c:1168`: `pdev->msix->used_entries != 1`) permanently returns `-EBUSY`, and subsequent guest MSI-X setup returns `-ENODATA` (`msi.c:854-858`) because `msix->table.first == 0`, preventing recovery through pciback until host reboot.

- **Preconditions under Qubes defaults:**
  HVM qube (`sys-net` or `sys-usb`) with a passed-through MSI-X PCI device and a PV64 Linux stub domain (`target == d`); `CONFIG_XSM` is unset (`dummy.h` grants `XSM_DM_PRIV` to stubdom). Notice the device does *not* even need an MSI capability for consequences 1, 2, 3, and 4, because `__pci_enable_msi()` calls `__pci_disable_msix(old_desc)` at line 1024 *before* `msi_capability_init()` checks `if ( !pos ) return -ENODEV;` at line 605. Consequence 3 additionally requires a device whose MSI-X table does not start or end on a 4 KiB page boundary and an active HVM adjacent MMIO access racing with `_pci_cleanup_msix()`. Whether any specific Qubes user's NIC/USB hardware has a sub-page-aligned MSI-X table offset could not be established from source alone.

- **Decisive observation for a lab test:**
  1. In a stubdom for an HVM qube with one mapped MSI-X vector on an assigned PCI device (`used_entries == 2`), issue `PHYSDEVOP_map_pirq(MAP_PIRQ_TYPE_MSI, table_base=0)` twice (using `MAP_PIRQ_TYPE_MULTI_MSI` with `entry_nr = 32` if `msi_maxvec < 32`, or unmapping the MSI pirq between calls). Observe in Xen debug key `'M'` (`dump_msi`) / console that `msix->table` disappears from `mmio_ro_ranges`, a writable mapping of the MSI-X table MFN succeeds in the stubdom or via `XEN_DOMCTL_memory_mapping`, and a third call or unmap of the original MSI-X pirq wraps `msix->used_entries` to `0xffffffff`, causing dom0 `PHYSDEVOP_release_msix` to fail with `-EBUSY` and next-owner MSI-X setup to return `-ENODATA`.
  2. For a device with a non-page-aligned MSI-X table, observe Ring 0 `#PF` in `adjacent_read()`/`adjacent_write()` when an HVM vCPU accesses the adjacent MMIO offset concurrently with `_pci_cleanup_msix()` clearing `adj_access_idx`.

- **Duplicate search:**
  - Newest upstream (`/srv/qubes-lab/repos/xen`, `4.23-unstable`): `git log -L 1002,1028:xen/arch/x86/msi.c` and `git log -L 1091,1118:xen/arch/x86/msi.c` confirm both `__pci_enable_msi()` and `_pci_cleanup_msix()` are **unfixed** (latest touching commit `79a7206451` on Nov 18, 2026 only dropped redundant `if (!pdev)` checks).
  - `xsa-history.tsv`: `XSA-129`, `XSA-237`, `XSA-337` touched `msi.c` for MSI-X masking and table protection; this bypasses `mmio_ro_ranges` protection from XSA-337.
  - Tracker (`/srv/qubes-lab/tracker/`): **Partial overlap** with `advisories/02-outside-threat-model-worth-fixing/87-LOW-xen-msi-enable-leaves-next-qube-without-msix.md` and `proofs/xenproject__xen__msi-enable-breaks-msix-for-next-owner/`, which reported the single-call `__pci_enable_msi()` + teardown `-ENODATA` DoS and noted `mmio_ro_ranges` removal under VT-d IR, while explicitly listing a second call under "What was not tested". The `unsigned int used_entries` underflow to `UINT_MAX` in `_pci_cleanup_msix()`, the fact that an MSI-X-only device (without MSI capability) is also affected, and the unsynchronized `msix_put_fixmap()` vs `vmsi.c` `adjacent_read`/`adjacent_write` fixmap UAF/page-fault race are **not** in the tracker.

- **`r43` comparison:**
  Identical vulnerable code in `/srv/lanes/xenwave/trees/r43/xen/arch/x86/msi.c`: `__pci_enable_msi()` line 1043 (`__pci_disable_msix(old_desc)`), `_pci_cleanup_msix()` lines 1110-1137 (`if ( !--msix->used_entries )` and `msix_put_fixmap()` before zeroing `adj_access_idx`), and `r43/xen/arch/x86/hvm/vmsi.c:260-327`.

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:xen/arch/x86/msi.c:_pci_cleanup_msix -k 10`: checked `xen/drivers/vpci/msix.c:cleanup_msix` (`663-710`, uses `iounmap` on teardown under vPCI locks, not built/used for Qubes domU), `xen/arch/x86/hvm/vmsi.c:msixtbl_pt_cleanup` (`742-756`, uses `call_rcu` via `del_msixtbl_entry`), `xen/arch/x86/msi.c:pci_cleanup_msi` (`1223-1229`, dom0-only device unplug), `xen/drivers/passthrough/msi.c:pdev_msi_deinit` (`75-78`, calls `XFREE(pdev->msix)`).
  - `xenidx.py similar r44:xen/arch/x86/msi.c:__pci_enable_msi -k 8`: checked `__pci_enable_msix` (`msi.c:1057-1089`, which has the symmetric unlinked-`old_desc` bug reported separately in `X44-0147R-06`).
  - `xenidx.py query --tree r44 "decrement reference count without underflow check and remove range from mmio_ro_ranges or unmap fixmap" -k 10`: checked `xen/arch/x86/mm.c:subpage_mmio_ro_remove_page` (`5036-5058`, `__init` only, uses bitmap check rather than counter). No other `mmio_ro_ranges` removal path exists in `r44`.

- **Optional features / modes / parameters and Qubes defaults:**
  - HVM qube with PCI passthrough (`sys-net`, `sys-usb`): Qubes default (`qubes-core-admin/templates/libvirt/xen.xml:10,178`). Guest cannot change.
  - PV64 Linux stub domain (`linux-stubdom`): Qubes default `True` (`qubes-core-admin/templates/libvirt/xen.xml:196-197`, `type="stubdom-linux"`). Guest cannot change.
  - `iomem_permission` granted to stubdom and HVM target for PCI BARs: default in `tools/libs/light/libxl_pci.c:1362,1652-1656`. Guest cannot change.
  - `use_msi` Xen boot parameter: default `-1` -> enabled unless `ACPI_FADT_NO_MSI` (`msi.c:41,1440`). Guest cannot change.
  - `CONFIG_XSM`: unset in Qubes `xen/.config` (uses `xsm/dummy.h`). Guest cannot change.
  - Interrupt remapping (`iommu=intremap`): enabled by default on VT-d/AMD-Vi hardware that supports it; mitigates forged cross-device MSIs via source-ID checks, does not prevent `used_entries` underflow, `-ENODATA`/`-EBUSY` DoS, or the `adj_access_idx` fixmap UAF/crash.

- **Ratings:**
  - `defect: high` — Unchecked refcount decrement and unremoved list entry violate both `mmio_ro_ranges` write protection and RCU/fixmap lifetime invariants and underflow an unsigned counter to `UINT_MAX`.
  - `trigger under Qubes defaults: high` — Reachable directly from `sys-net-dm`/`sys-usb-dm` via standard `PHYSDEVOP_map_pirq` (`XSM_DM_PRIV`) on any MSI-X passthrough device (`adj_access_idx` race additionally requires a non-page-aligned MSI-X table).

---

## LEAD X44-0147R-02 | xen/arch/x86/msi.c:1278 | Locking mismatch after commit 4f78438b45: physdev_map_pirq mutates/frees pdev->msi_list without pcidevs_lock(), racing with pci_msi_conf_write_intercept and pci_restore_msi_state

- **Path:**
  - **Writer thread (CPU 1):** PV64 stub domain (`sys-net-dm` / `sys-usb-dm`) calls `do_physdev_op(PHYSDEVOP_map_pirq)` (`xen/arch/x86/physdev.c:317-352`) -> `physdev_map_pirq()` (`physdev.c:125`, acquires **`read_lock(&d->pci_lock)` only, NOT `pcidevs_lock()`**) -> `allocate_and_map_msi_pirq()` (`xen/arch/x86/irq.c:3056`, acquires `write_lock(&d->event_lock)`) -> `map_domain_pirq()` (`irq.c:2264`) -> `pci_enable_msi()` -> `msi_capability_init()` (`msi.c:646`: `list_add_tail(&entry->list, &dev->msi_list)`) or `msix_capability_init()` (`msi.c:901`: `list_add_tail(&entry->list, &dev->msi_list)`). On error at `irq.c:2277` (`desc->handler != &no_irq_type`) or `irq.c:2289` (`setup_msi_irq()` fails, e.g. `!msix_memory_decoded`), `map_domain_pirq()` sets `msi_desc->irq = -1` (`irq.c:2283,2371`) and calls `msi_free_irq(msi_desc)` (`irq.c:2284,2372` -> `msi.c:564-565`: `list_del(&entry->list); xfree(entry);`) still without `pcidevs_lock()`.
  - **Reader/Mutator thread A (CPU 2):** Stub domain issues PCI config writes via `pcifront` -> dom0 `xen-pciback` -> PV dom0 I/O port `0xcfc` or MMCFG write -> `pv/emul-priv-op.c:264` or `pv/ro-page-fault.c:332` -> `pci_conf_write_intercept()` (`xen/arch/x86/pci.c:94`, acquires **`pcidevs_lock()` only, NOT `d->pci_lock` and NOT `d->event_lock`**) -> `pci_msi_conf_write_intercept()` (`xen/arch/x86/msi.c:1270-1326`) -> `find_msi_entry(pdev, ...)` (`msi.c:1278,1295`) traversing `pdev->msi_list` and reading/writing `entry` (`msi.c:1296-1318`).
  - **Reader/Mutator thread B (CPU 2):** Dom0 invokes `PHYSDEVOP_restore_msi` / `PHYSDEVOP_restore_msi_ext` (`physdev.c:569-573,585-589`, acquires **`pcidevs_lock()` only**) -> `pci_restore_msi_state()` (`xen/arch/x86/msi.c:1328-1435`), iterating `pdev->msi_list` (`:1350`) and indexing `irq_desc[entry->irq]` (`:1355`) and `irq_desc[entry[++i].irq]` (`:1410`).

- **What the attacker controls and what goes wrong:**
  Commit `4f78438b45` replaced `pcidevs_lock()` in `allocate_and_map_msi_pirq()` with `read_lock(&d->pci_lock)` in `physdev_map_pirq()`, assuming `d->event_lock` protected all other `pdev->msi_list` and `pdev->msix` users. In fact, `pci_conf_write_intercept()`, `pci_restore_msi_state()`, and `pci_prepare_msix()` hold only `pcidevs_lock()` and neither `d->pci_lock` nor `d->event_lock` (and `xen/include/xen/pci.h:209-211` explicitly documents that `ASSERT_PDEV_LIST_IS_READ_LOCKED` does *not* protect the contents of `pci_dev` entries):

  ```c
  // xen/arch/x86/physdev.c:123-128
  case MAP_PIRQ_TYPE_MSI:
  case MAP_PIRQ_TYPE_MULTI_MSI:
      read_lock(&d->pci_lock);
      ret = allocate_and_map_msi_pirq(d, *index, pirq_p, type, msi);
      read_unlock(&d->pci_lock);
      break;
  ```

  ```c
  // xen/arch/x86/pci.c:94-100
  pcidevs_lock();
  pdev = pci_get_pdev(NULL, PCI_SBDF(seg, bdf));
  if ( pdev )
      rc = pci_msi_conf_write_intercept(pdev, reg, size, data);
  pcidevs_unlock();
  ```

  ```c
  // xen/arch/x86/msi.c:1278,1295-1318 (called under pcidevs_lock() only)
  entry = find_msi_entry(pdev, -1, PCI_CAP_ID_MSI);
  if ( entry && entry->msi_attrib.maskbit )
  {
      ...
      for ( pos = 0; pos < nvec; ++pos, ++entry )
      {
          entry->msi_attrib.guest_masked =
              *data >> entry->msi_attrib.entry_nr;
          if ( entry->msi_attrib.host_masked )
              *data |= 1 << pos;
  ```

  ```c
  // xen/arch/x86/msi.c:1350-1356,1410 (called under pcidevs_lock() only)
  list_for_each_entry_safe( entry, tmp, &pdev->msi_list, list )
  {
      ...
      irq = entry->irq;
      desc = &irq_desc[irq];
      ...
      desc = &irq_desc[entry[++i].irq];
  ```

  Consequences of this defect:
  1. `shown`: CPU 1 (`PHYSDEVOP_map_pirq` error path via `irq.c:2284,2372` -> `msi_free_irq`) concurrently executes `list_add_tail`, `list_del`, and `xfree(entry)` on `pdev->msi_list` with zero mutual exclusion against CPU 2 (`pci_msi_conf_write_intercept` traversing `pdev->msi_list` via `find_msi_entry` and reading/writing `entry->msi_attrib` under `pcidevs_lock()` only). This produces concurrent doubly-linked list corruption and Ring 0 use-after-free reads and writes to freed `struct msi_desc` heap memory.
  2. `shown`: Against concurrent `pci_restore_msi_state()` (holding only `pcidevs_lock()`), CPU 1 can cause (a) Ring 0 UAF on `entry` freed by `msi_free_irq()`, (b) out-of-bounds negative array indexing `desc = &irq_desc[-1]` at `msi.c:1355` when `map_domain_pirq()` sets `msi_desc->irq = -1` (`irq.c:2283,2371`) or at `msi.c:1410` during multi-MSI setup while `entry[1..nvec-1].irq` is still `-1` (before `irq.c:2320`), followed by `spin_lock_irqsave(&desc->lock, flags)` on out-of-bounds memory, and (c) reading uninitialised `entry->msg` (`msi.c:1396`) before `setup_msi_irq()` writes it.
  3. `shown`: Even without `xfree(entry)`, `pci_msi_conf_write_intercept()` (`msi.c:1313-1315`) modifies `entry->msi_attrib.guest_masked` without holding `desc->lock`, performing a non-atomic RMW on the same bitfield byte as `entry->msi_attrib.host_masked` written by `msi_set_mask_bit()` (`msi.c:382-383`, holding only `desc->lock`).

- **Preconditions under Qubes defaults:**
  HVM qube (`sys-net` or `sys-usb`) with PCI passthrough and PV64 Linux stub domain (`currd->target == d`), `>= 2` host CPUs. Stubdom can trigger `PHYSDEVOP_map_pirq` failures on one vCPU (e.g., passing an in-use `irq` or disabling `PCI_COMMAND_MEMORY`) while simultaneously driving dom0 `xen-pciback` PCI config writes to the MSI/MSI-X capability registers (`allow_interrupt_control` granted by `libxl_pci.c:1427`) on another vCPU. The `pci_restore_msi_state()` path additionally requires dom0 to invoke `PHYSDEVOP_restore_msi[_ext]` (e.g., during host S3 resume or pciback device reset).

- **Decisive observation for a lab test:**
  Run two concurrent loops: a stubdom vCPU repeatedly failing `PHYSDEVOP_map_pirq` (forcing `list_add_tail` + `msi_free_irq` -> `list_del`/`xfree`) while another thread issues PCI config writes through `pcifront`/`xen-pciback` to the device's MSI mask or MSI-X control register (or dom0 loops `PHYSDEVOP_restore_msi`). On a Xen build with `CONFIG_DEBUG=y` / memory poisoning (`xfree` poison `0x7a`), observe list pointer fault (`LIST_POISON1`/`0x7a7a...` dereference) or UAF read/write in `find_msi_entry()` / `pci_msi_conf_write_intercept()`, or `irq_desc[-1]` fault / `ASSERT(desc->msi_desc == entry)` failure in `pci_restore_msi_state()`.

- **Duplicate search:**
  - Newest upstream (`/srv/qubes-lab/repos/xen`, `4.23-unstable`): **unfixed**. `physdev.c:125` still holds only `read_lock(&d->pci_lock)`, `pci.c:94` and `physdev.c:569,585` still hold only `pcidevs_lock()`. Commit `931eaa21cd` (Nov 2024) fixed one SR-IOV assertion regression from `4f78438b45` but left the `pdev->msi_list` / `pdev->msix` locking mismatch intact.
  - `xsa-history.tsv`: no XSA covers this locking mismatch.
  - Tracker (`/srv/qubes-lab/tracker/`): **no hits** for `4f78438b45`, `pci_msi_conf_write_intercept`, or `pdev->msi_list` locking mismatch (novel).

- **`r43` comparison:**
  Identical vulnerable locking in `/srv/lanes/xenwave/trees/r43`: `r43/xen/arch/x86/physdev.c:121` (`read_lock(&d->pci_lock)`), `r43/xen/arch/x86/pci.c` (`pcidevs_lock()`), `r43/xen/arch/x86/msi.c:1287` (`pci_msi_conf_write_intercept`) and `:1346` (`pci_restore_msi_state`).

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:xen/arch/x86/msi.c:pci_msi_conf_write_intercept -k 10`: checked `xen/arch/x86/pci.c:pci_conf_write_intercept` (the caller taking `pcidevs_lock()`), `xen/drivers/vpci/msix.c:control_write` (`76-154`, calls `pci_msi_conf_write_intercept` under `d->pci_lock` + `vpci->lock`, not enabled in Qubes).
  - `xenidx.py query --tree r44 "traverse pdev->msi_list under pcidevs_lock without d->pci_lock or d->event_lock" -k 10`: checked `xen/drivers/passthrough/msi.c:pdev_dump_msi` (`80-91`, called from dom0 debug keyhandler under `pcidevs_lock()` only — same unlocked traversal vs `physdev_map_pirq`), `xen/arch/x86/msi.c:msi_free_irqs` (`1212-1221`, called from `pci_remove_device` after taking `write_lock(&pdev->domain->pci_lock)` and unlinking `pdev->domain_list`, so `pci_get_pdev(d, ...)` cannot find it afterwards), and `xen/arch/x86/msi.c:pci_restore_msi_state` (`1328-1435`, covered in this lead).

- **Optional features / modes / parameters and Qubes defaults:**
  - HVM qube with PCI passthrough and PV64 Linux stub domain: Qubes default for `sys-net`/`sys-usb` (`qubes-core-admin/templates/libvirt/xen.xml:10,196-197`). Guest cannot change.
  - `xen-pciback` `allow_interrupt_control` / `allow_msi_enable`: enabled automatically for stubdoms by `tools/libs/light/libxl_pci.c:1425-1435`. Guest cannot change.
  - `CONFIG_XSM` unset (`xen/.config`). Guest cannot change.

- **Ratings:**
  - `defect: high` — Clear mutual-exclusion break between `d->pci_lock` and `pcidevs_lock()` causing concurrent list mutation and Ring 0 UAF/OOB on `struct msi_desc` and `irq_desc[-1]`.
  - `trigger under Qubes defaults: high` — Both sides (`PHYSDEVOP_map_pirq` and `pcifront` -> dom0 `xen-pciback` -> `pci_msi_conf_write_intercept`) are directly driven concurrently by a compromised stub domain on `sys-net`/`sys-usb`.

---

## LEAD X44-0147R-03 | xen/arch/x86/msi.c:425 | Unchecked desc->msi_desc dereference in guest_mask_msi_irq crashes Xen via stubdom XEN_DOMCTL_unbind_pt_irq (and bind_pt_irq) on a permitted GSI pirq

- **Path:**
  1. PV64 stub domain (`sys-net-dm` / `sys-usb-dm`) invokes `do_domctl(XEN_DOMCTL_unbind_pt_irq)` (`xen/common/domctl.c:540` -> `xen/arch/x86/domctl.c:653-683`) with `domid = d->domain_id`, `bind->irq_type = PT_IRQ_TYPE_MSI`, and `bind->machine_irq = <GSI pirq>` (the PCI device's legacy INTx GSI, already mapped to `d` and permitted to stubdom by `libxl_pci.c:1397-1405`).
  2. `arch_do_domctl()` (`domctl.c:656-673`) resolves `irq = domain_pirq_to_irq(d, bind->machine_irq)` (> 0), passes `is_hvm_domain(d)` (`:659`), `xsm_unbind_pt_irq(XSM_DM_PRIV, d, bind)` (`:662`, allowed for `current->domain->target == d`), `irq_access_permitted(currd, irq)` (`:668`), and `is_iommu_enabled(d)` (`:670`), and calls `pt_irq_destroy_bind(d, bind)` (`xen/drivers/passthrough/x86/hvm.c:574-614`).
  3. `pt_irq_destroy_bind()` immediately switches on `pt_irq_bind->irq_type` (`hvm.c:583`) -> `case PT_IRQ_TYPE_MSI:` (`:599-614`), locks `desc = domain_spin_lock_irq_desc(d, machine_gsi, &flags)` (`:602`, returns the GSI's `irq_desc`, whose `desc->msi_desc` is `NULL`), and calls `guest_mask_msi_irq(desc, true)` (`:611`).
  4. `guest_mask_msi_irq()` (`xen/arch/x86/msi.c:423-426`) dereferences `desc->msi_desc->msi_attrib.host_masked` (`:425`) -> Ring 0 NULL pointer dereference.
  5. Second entry path: `XEN_DOMCTL_bind_pt_irq` (`domctl.c:615-651`) -> `pt_irq_create_bind()` (`hvm.c:282-408`) with `irq_type = PT_IRQ_TYPE_MSI`, `gtable = 0`, `gflags = XEN_DOMCTL_VMSI_X86_UNMASKED` hits `guest_mask_msi_irq(desc, false)` (`hvm.c:406`) if `pirq_guest_bind()` succeeds on the GSI.

- **What the attacker controls and what goes wrong:**
  The stub domain controls `bind->irq_type` (`PT_IRQ_TYPE_MSI`) and `bind->machine_irq` (selecting a mapped legacy GSI pirq whose `irq_desc->msi_desc` is `NULL`). Neither `pt_irq_destroy_bind()`, `pt_irq_create_bind()`, nor `guest_mask_msi_irq()` checks `desc->msi_desc != NULL` (unlike `arch_evtchn_bind_pirq()` at `irq.c:2919` and `msixtbl_write()` at `vmsi.c:476`):

  ```c
  // xen/drivers/passthrough/x86/hvm.c:599-614
  case PT_IRQ_TYPE_MSI:
  {
      unsigned long flags;
      struct irq_desc *desc = domain_spin_lock_irq_desc(d, machine_gsi,
                                                        &flags);

      if ( !desc )
          return -EINVAL;
      /*
       * Leave the MSI masked, so that the state when calling
       * pt_irq_create_bind is consistent across bind/unbinds.
       */
      guest_mask_msi_irq(desc, true);
      spin_unlock_irqrestore(&desc->lock, flags);
      break;
  }
  ```

  ```c
  // xen/arch/x86/msi.c:423-426
  void guest_mask_msi_irq(struct irq_desc *desc, bool mask)
  {
      msi_set_mask_bit(desc, desc->msi_desc->msi_attrib.host_masked, mask);
  }
  ```

  Consequences of this defect:
  1. `shown`: In `XEN_DOMCTL_unbind_pt_irq` -> `pt_irq_destroy_bind()`, `guest_mask_msi_irq(desc, true)` runs *before* checking `hvm_irq_dpci`, `pirq_dpci->flags`, or `pirq_guest_unbind()` — so it bypasses the `-EBUSY` shared-GSI rejection that blocked `pt_irq_create_bind()` on shipped Qubes OS. A single hypercall from the stub domain dereferences `NULL` at `msi.c:425` in Ring 0 and immediately panics the Xen hypervisor (whole-host crash).
  2. `shown`: On an unshared/unbound GSI, `XEN_DOMCTL_bind_pt_irq` -> `pt_irq_create_bind()` (`hvm.c:406`) likewise reaches `guest_mask_msi_irq(desc, false)` with `desc->msi_desc == NULL` and panics Xen.

- **Preconditions under Qubes defaults:**
  HVM qube (`sys-net` or `sys-usb`) with IOMMU enabled (`is_iommu_enabled(d)` true), PV64 Linux stub domain (`target == d`), and any assigned PCI device that has a legacy INTx GSI (`libxl_pci.c:1394-1413` maps the GSI into both `stubdom` and `d` and calls `xc_domain_irq_permission(..., 1)` for both). `CONFIG_XSM` is unset (`XSM_DM_PRIV` passes for stubdom).

- **Decisive observation for a lab test:**
  From a test program inside `sys-net-dm` or `sys-usb-dm`, issue a single `XEN_DOMCTL_unbind_pt_irq` hypercall targeting `sys-net`/`sys-usb` with `irq_type = PT_IRQ_TYPE_MSI` and `machine_irq` set to the PCI device's mapped INTx GSI pirq. Observe an immediate `FATAL PAGE FAULT` at address `0x0000000000000002` (offset of `msi_attrib` in `struct msi_desc`) inside `guest_mask_msi_irq` on the Xen serial console.

- **Duplicate search:**
  - Newest upstream (`/srv/qubes-lab/repos/xen`, `4.23-unstable`): **unfixed**. Commit `82959c8a2e` (Oct 1, 2026) simplified lock flags at `hvm.c:402-415` and `hvm.c:609-621` without adding any `desc->msi_desc` or MSI-type check; `msi.c:423-426` is unchanged.
  - `xsa-history.tsv`: no XSA covers this.
  - Tracker (`/srv/qubes-lab/tracker/`): **Partial overlap** with `proofs/xenproject__xen__pt-irq-msi-type-checks/` bug `04`, which reported the `pt_irq_create_bind()` (`XEN_DOMCTL_bind_pt_irq`) path and observed `-EBUSY` (no crash) on shipped Qubes OS 4.3.2 because the GSI was already bound/shared. The `XEN_DOMCTL_unbind_pt_irq` -> `pt_irq_destroy_bind()` (`hvm.c:611`) -> `guest_mask_msi_irq()` path bypasses `pirq_guest_bind()` and crashes shipped Qubes OS deterministically in one hypercall (not tested in `pt-irq-msi-type-checks`).

- **`r43` comparison:**
  Identical vulnerable code in `/srv/lanes/xenwave/trees/r43`: `r43/xen/arch/x86/msi.c:423-426`, `r43/xen/drivers/passthrough/x86/hvm.c:405,609`, and `r43/xen/arch/x86/domctl.c` (`XEN_DOMCTL_bind_pt_irq` / `unbind_pt_irq`).

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:xen/arch/x86/msi.c:guest_mask_msi_irq -k 10` and `xenidx.py query --tree r44 "dereference desc->msi_desc without null check when masking or unbinding passthrough IRQ" -k 10`: checked all callers of `guest_mask_msi_irq()` — `arch_evtchn_bind_pirq()` (`irq.c:2919`) and `msixtbl_write()` (`vmsi.c:476`) both check `if ( desc->msi_desc )`; `vpci_mask_pirq()` (`vmsi.c:817-826`) omits the check too (only called for vPCI MSI/MSI-X pirqs, and vPCI is disabled in Qubes). Checked `mask_msi_irq`, `unmask_msi_irq`, `startup_msi_irq`, `shutdown_msi_irq` (only installed on `pci_msi_maskable` alongside non-NULL `desc->msi_desc`).

- **Optional features / modes / parameters and Qubes defaults:**
  - HVM qube with PCI passthrough and PV64 Linux stub domain (`sys-net`, `sys-usb`): Qubes default (`qubes-core-admin/templates/libvirt/xen.xml:10,196-197`). Guest cannot change.
  - Legacy INTx GSI mapped and `irq_permission` granted to stubdom: default in `tools/libs/light/libxl_pci.c:1394-1413,1652-1656` for any PCI device with a non-zero `/sys/bus/pci/devices/.../irq`. Guest cannot change.
  - `CONFIG_XSM` unset (`xen/.config`). Guest cannot change.

- **Ratings:**
  - `defect: high` — Missing NULL / IRQ-type check in both `guest_mask_msi_irq()` and `pt_irq_destroy_bind()`/`pt_irq_create_bind()` causes a deterministic Ring 0 NULL pointer dereference.
  - `trigger under Qubes defaults: high` — Single hypercall from `sys-net-dm`/`sys-usb-dm` using the default INTx GSI permission granted by `libxl`.

---

## LEAD X44-0147R-04 | xen/arch/x86/msi.c:363 | Incomplete XSA-129/XSA-237 host_maskall fallback when guest_maskall is set and memory decoding is off in msi_set_mask_bit and __pci_disable_msix

- **Path:**
  1. Stub domain (or HVM guest via stubdom QEMU + dom0 `xen-pciback`, granted `allow_interrupt_control` by `libxl_pci.c:1427`) writes `PCI_MSIX_FLAGS_MASKALL` to the assigned PCI device's MSI-X control register -> `pci_conf_write_intercept()` (`arch/x86/pci.c:98`) -> `pci_msi_conf_write_intercept()` (`msi.c:1287-1291`), setting `pdev->msix->guest_maskall = 1` and hardware `PCI_MSIX_FLAGS_MASKALL = 1` while `pdev->msix->host_maskall` stays `0`.
  2. Stub domain / guest clears `PCI_COMMAND_MEMORY` via `xen-pciback`, making `memory_decoded(pdev)` return `false` (`msi.c:131-142`).
  3. Xen attempts either:
     - to mask/shut down an MSI-X vector via `mask_msi_irq()` (`msi.c:411`), `shutdown_msi_irq()` (`msi.c:437`), or `guest_mask_msi_irq(desc, true)` (`msi.c:425`) -> `msi_set_mask_bit(desc, host, guest)` (`msi.c:315-386`, with `flag == true`); or
     - to disable/unmap an MSI-X vector via `PHYSDEVOP_unmap_pirq` -> `unmap_domain_pirq()` (`irq.c:2458`) -> `pci_disable_msi()` -> `__pci_disable_msix()` (`msi.c:1120-1154`).
  4. Stub domain / guest then re-enables `PCI_COMMAND_MEMORY` and clears `PCI_MSIX_FLAGS_MASKALL` via `xen-pciback` -> `pci_msi_conf_write_intercept()` (`msi.c:1287-1291`).

- **What the attacker controls and what goes wrong:**
  The stub domain controls `PCI_MSIX_FLAGS_MASKALL` (`guest_maskall`) and `PCI_COMMAND_MEMORY` on its assigned PCI device via `xen-pciback` (`allow_interrupt_control`). Both `msi_set_mask_bit()` (`msi.c:363`) and `__pci_disable_msix()` (`msi.c:1142`) check `!(control & PCI_MSIX_FLAGS_MASKALL)` (the hardware register bit) instead of `!maskall` (Xen's `host_maskall` flag) when `memory_decoded(pdev)` is false:

  ```c
  // xen/arch/x86/msi.c:339-378 (msi_set_mask_bit)
  maskall = pdev->msix->host_maskall;
  control = pci_conf_read16(pdev->sbdf,
                            msix_control_reg(entry->msi_attrib.pos));
  ...
  if ( likely(memory_decoded(pdev)) )
  {
      writel(flag, entry->mask_base + PCI_MSIX_ENTRY_VECTOR_CTRL_OFFSET);
      ...
  }
  else if ( flag && !(control & PCI_MSIX_FLAGS_MASKALL) )
  {
      domid_t domid = pdev->domain->domain_id;

      maskall = true;
      ...
  }
  pdev->msix->host_maskall = maskall;
  if ( maskall || pdev->msix->guest_maskall )
      control |= PCI_MSIX_FLAGS_MASKALL;
  pci_conf_write16(pdev->sbdf,
                   msix_control_reg(entry->msi_attrib.pos), control);
  return flag;
  ```

  ```c
  // xen/arch/x86/msi.c:1140-1151 (__pci_disable_msix)
  if ( likely(memory_decoded(dev)) )
      writel(1, entry->mask_base + PCI_MSIX_ENTRY_VECTOR_CTRL_OFFSET);
  else if ( !(control & PCI_MSIX_FLAGS_MASKALL) )
  {
      printk(XENLOG_WARNING "cannot disable IRQ %d: masking MSI-X on %pp\n",
             entry->irq, &dev->sbdf);
      maskall = true;
  }
  dev->msix->host_maskall = maskall;
  ```

  Consequences of this defect:
  1. `shown`: Because `guest_maskall` has already set `PCI_MSIX_FLAGS_MASKALL` in hardware `control`, `!(control & PCI_MSIX_FLAGS_MASKALL)` evaluates to `false`. Both `msi_set_mask_bit()` and `__pci_disable_msix()` skip setting `maskall = true`, leaving `pdev->msix->host_maskall == false` while also skipping the per-vector MMIO mask write (`writel(1, ...)`). `msi_set_mask_bit()` still returns `true` (`flag`), and `unmap_domain_pirq()` proceeds to call `msi_free_irq()` (freeing the IRQ and IRTE).
  2. `shown`: When the stub domain / guest later re-enables `PCI_COMMAND_MEMORY` and writes `PCI_MSIX_FLAGS_MASKALL = 0`, `pci_msi_conf_write_intercept()` (`msi.c:1287-1290`) sets `guest_maskall = 0`, sees `pdev->msix->host_maskall == false`, and permits clearing hardware `PCI_MSIX_FLAGS_MASKALL`. The previously masked, shut-down, or unmapped MSI-X table entry remains **unmasked in hardware**, defeating XSA-129/XSA-237's `host_maskall` protection.
  3. `inferred`: The device can continue generating MSI-X interrupts from an unmapped or host-masked vector — causing IOMMU interrupt-remapping faults under VT-d/AMD-Vi, an unmasked interrupt storm for a host-masked vector, or delivery to a reallocated x86 IRQ vector if interrupt remapping is disabled.

- **Preconditions under Qubes defaults:**
  HVM qube (`sys-net` or `sys-usb`) with an MSI-X PCI device and PV64 Linux stub domain. `libxl_pci.c:1425-1435` enables `allow_interrupt_control` in `xen-pciback` for stubdoms, allowing control of `PCI_MSIX_FLAGS_MASKALL` and `PCI_COMMAND_MEMORY`.

- **Decisive observation for a lab test:**
  Map and unmask an MSI-X vector on an assigned PCI device (`vector_ctrl == 0`), set `PCI_MSIX_FLAGS_MASKALL = 1` and clear `PCI_COMMAND_MEMORY = 0` via `pciback`, then unmap the pirq via `PHYSDEVOP_unmap_pirq` (or trigger `shutdown_msi_irq`). Observe no `"cannot disable IRQ ... masking MSI-X"` warning, `host_maskall` remaining `0` (verified by re-enabling `PCI_COMMAND_MEMORY` and writing `PCI_MSIX_FLAGS_MASKALL = 0` and reading back `PCI_MSIX_FLAGS_MASKALL == 0`), and the hardware MSI-X vector control bit still `0` (unmasked) after the pirq has been freed.

- **Duplicate search:**
  - Newest upstream (`/srv/qubes-lab/repos/xen`, `4.23-unstable`): **unfixed**. `git log -L 338,380:xen/arch/x86/msi.c` and `git log -L 1120,1154:xen/arch/x86/msi.c` show both `!(control & PCI_MSIX_FLAGS_MASKALL)` checks are still present verbatim.
  - `xsa-history.tsv`: `XSA-129` (`aa7c1fdf9d`) and `XSA-237` (`a46126fec2`) introduced `guest_maskall` and `memory_decoded()` + `host_maskall` fallback; this check misses the interaction between them.
  - Tracker (`/srv/qubes-lab/tracker/`): **no hits** for `guest_maskall` bypass in `msi_set_mask_bit` or `__pci_disable_msix` (novel).

- **`r43` comparison:**
  Identical vulnerable code in `/srv/lanes/xenwave/trees/r43/xen/arch/x86/msi.c`: line 363 (`msi_set_mask_bit`) and line 1159 (`__pci_disable_msix`).

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:xen/arch/x86/msi.c:msi_set_mask_bit -k 10` and `xenidx.py query --tree r44 "skip setting host_maskall when hardware PCI_MSIX_FLAGS_MASKALL is already set by guest_maskall" -k 8`: checked `msi_set_mask_bit` (`315-386`) and `__pci_disable_msix` (`1120-1154`) — **both** contain the identical `!(control & PCI_MSIX_FLAGS_MASKALL)` defect and are reported together here. Checked `pci_reset_msix_state` (`1249-1268`, checks hardware `MASKALL` intentionally to detect unreset hardware) and `vpci_msi_arch_mask`/`vpci_msix_arch_mask_entry` (delegate to `guest_mask_msi_irq` -> `msi_set_mask_bit`).

- **Optional features / modes / parameters and Qubes defaults:**
  - HVM qube with MSI-X PCI passthrough and PV64 Linux stubdom (`sys-net`/`sys-usb`): Qubes default (`qubes-core-admin/templates/libvirt/xen.xml:10,196-197`). Guest cannot change.
  - `xen-pciback` `allow_interrupt_control`: default for stubdoms (`tools/libs/light/libxl_pci.c:1425-1435`). Guest cannot change.
  - Interrupt remapping (`iommu=intremap`): enabled by default on VT-d/AMD-Vi; limits post-unmap stale vector firing to IOMMU fault/DoS rather than cross-domain vector delivery.

- **Ratings:**
  - `defect: high` — Direct logic bug in XSA-129/XSA-237 security enforcement checks (`control & MASKALL` vs `host_maskall`) at two sites (`msi.c:363,1142`).
  - `trigger under Qubes defaults: high` — Deterministically reachable by a stubdom with an MSI-X device via `xen-pciback` and `PHYSDEVOP_unmap_pirq`.

---

## LEAD X44-0147R-05 | xen/arch/x86/msi.c:339 | Unlocked per-device RMW race on pdev->msix->host_maskall and PCI MSI-X control register in msi_set_mask_bit across concurrent vectors

- **Path:**
  1. Two vCPUs of an HVM qube (`sys-net` / `sys-usb`) concurrently write the MSI-X vector control registers of two distinct mapped vectors (IRQ A and IRQ B) of the same passed-through PCI device `pdev` -> `msixtbl_write()` (`xen/arch/x86/hvm/vmsi.c:481`, holds per-IRQ `desc_A->lock` on CPU 1 and distinct `desc_B->lock` on CPU 2) -> `guest_mask_msi_irq()` (`msi.c:425`) -> `msi_set_mask_bit()` (`msi.c:315-386`).
  2. Alternatively, one CPU runs `msi_set_mask_bit()` (holding only `desc_A->lock`) concurrently with another CPU running `setup_msi_irq()` (`msi.c:507-521`, holding `desc_B->lock` + `d->event_lock`), `__pci_disable_msix()` (`msi.c:1124-1151`), or `pci_msi_conf_write_intercept()` (`msi.c:1287-1291`, holding `pcidevs_lock()`).

- **What the attacker controls and what goes wrong:**
  The HVM guest controls concurrent MMIO writes to multiple MSI-X vector control entries across vCPUs, and the stubdom controls `PCI_COMMAND_MEMORY` and `PCI_MSIX_FLAGS_ENABLE` via `xen-pciback`. `msi_set_mask_bit()` holds only per-IRQ `desc->lock`, yet reads and writes per-device `pdev->msix->host_maskall`, `pdev->msix->warned_domid`/`warned_kind`, and performs an unsynchronized RMW of the per-device PCI register `msix_control_reg(pos)`:

  ```c
  // xen/arch/x86/msi.c:338-378
  case PCI_CAP_ID_MSIX:
      maskall = pdev->msix->host_maskall;
      control = pci_conf_read16(pdev->sbdf,
                                msix_control_reg(entry->msi_attrib.pos));
      if ( unlikely(!(control & PCI_MSIX_FLAGS_ENABLE)) )
      {
          pdev->msix->host_maskall = 1;
          pci_conf_write16(pdev->sbdf,
                           msix_control_reg(entry->msi_attrib.pos),
                           control | (PCI_MSIX_FLAGS_ENABLE |
                                      PCI_MSIX_FLAGS_MASKALL));
      }
      if ( likely(memory_decoded(pdev)) )
      {
          ...
      }
      else if ( flag && !(control & PCI_MSIX_FLAGS_MASKALL) )
      {
          ...
          maskall = true;
          if ( MSIX_CHECK_WARN(pdev->msix, domid, maskall) )
              ...
      }
      pdev->msix->host_maskall = maskall;
      if ( maskall || pdev->msix->guest_maskall )
          control |= PCI_MSIX_FLAGS_MASKALL;
      pci_conf_write16(pdev->sbdf,
                       msix_control_reg(entry->msi_attrib.pos), control);
      return flag;
  ```

  Consequences of this defect:
  1. `shown`: If CPU 2 reads `maskall = pdev->msix->host_maskall` (`0`) and `control` (`MASKALL=0`) before CPU 1 (masking IRQ A while `!memory_decoded(pdev)`) sets `pdev->msix->host_maskall = true` and writes `control | PCI_MSIX_FLAGS_MASKALL`, CPU 2's epilogue (`msi.c:373-377`, e.g., when unmasking IRQ B with `flag == false`) overwrites `pdev->msix->host_maskall = 0` and writes `control` with `PCI_MSIX_FLAGS_MASKALL` cleared back to hardware — silently dropping `host_maskall` while IRQ A remains unmasked in hardware.
  2. `shown`: In `setup_msi_irq()` (`msi.c:509-521`), temporarily writing `control | ENABLE | MASKALL` without setting `host_maskall` and then restoring stale `control` at line 521 can likewise clobber `PCI_MSIX_FLAGS_MASKALL` set concurrently by `msi_set_mask_bit()` on another vector.

- **Preconditions under Qubes defaults:**
  HVM qube (`sys-net` or `sys-usb`, 2 vCPUs by default) with a passed-through MSI-X device having `>= 2` mapped vectors, with `PCI_COMMAND_MEMORY` or `PCI_MSIX_FLAGS_ENABLE` cleared via stubdom/pciback while two vCPUs race MSI-X vector control writes.

- **Decisive observation for a lab test:**
  With `PCI_COMMAND_MEMORY` cleared on an assigned MSI-X device with two mapped vectors, have one vCPU write `vector_ctrl = 1` on vector 0 while another vCPU concurrently writes `vector_ctrl = 0` on vector 1 in a tight loop. Observe hardware `PCI_MSIX_FLAGS_MASKALL` and `pdev->msix->host_maskall` returning to `0` after the `"cannot mask IRQ ... masking MSI-X"` warning has already fired for vector 0.

- **Duplicate search:**
  - Newest upstream (`/srv/qubes-lab/repos/xen`, `4.23-unstable`): **unfixed**. `msi_set_mask_bit()` still holds only `desc->lock` while mutating `pdev->msix->host_maskall` and `msix_control_reg(pos)`.
  - `xsa-history.tsv`: `XSA-129` / `XSA-237` added `host_maskall` updates inside `msi_set_mask_bit()` without adding a per-device lock.
  - Tracker (`/srv/qubes-lab/tracker/`): **no hits** (novel).

- **`r43` comparison:**
  Identical vulnerable code in `/srv/lanes/xenwave/trees/r43/xen/arch/x86/msi.c:338-378`.

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:xen/arch/x86/msi.c:msi_set_mask_bit -k 10` and `xenidx.py query --tree r44 "skip setting host_maskall when hardware PCI_MSIX_FLAGS_MASKALL is already set by guest_maskall" -k 8`: checked `__pci_disable_msix` (`msi.c:1124-1151`), `setup_msi_irq` (`msi.c:507-521`), and `pci_msi_conf_write_intercept` (`msi.c:1287-1291`) — all touch the same unlocked `pdev->msix->host_maskall` / `msix_control_reg` pair.

- **Optional features / modes / parameters and Qubes defaults:**
  - HVM qube with `>= 2` vCPUs (`sys-net`, `sys-usb` default to 2 vCPUs in Qubes OS) and an MSI-X PCI device with `>= 2` vectors. Guest cannot change host vCPU count beyond assigned vCPUs; guest/stubdom controls MMIO writes and `PCI_COMMAND_MEMORY`.

- **Ratings:**
  - `defect: medium` — Missing per-device synchronization on shared `arch_msix` flags and PCI config register RMW across independent per-IRQ locks.
  - `trigger under Qubes defaults: medium` — Requires winning a timing race across two vCPUs while memory decoding or MSI-X enable is off (whereas `X44-0147R-04` achieves the same `host_maskall` bypass deterministically without a race).

---

## LEAD X44-0147R-06 | xen/arch/x86/msi.c:1085 | __pci_enable_msix disables MSI without unlinking old_desc, allowing mixed MSI and MSI-X descriptors on pdev->msi_list and crashing pci_restore_msi_state

- **Path:**
  1. PV64 stub domain (`sys-net-dm` / `sys-usb-dm`) maps an MSI pirq via `PHYSDEVOP_map_pirq(MAP_PIRQ_TYPE_MSI, table_base=0)` (`physdev.c:317` -> `msi_capability_init` `msi.c:646`), adding a `PCI_CAP_ID_MSI` entry to `pdev->msi_list`.
  2. Without unmapping the MSI pirq, the stub domain maps an MSI-X pirq on the same `pdev` via `PHYSDEVOP_map_pirq(MAP_PIRQ_TYPE_MSI, table_base!=0)` -> `pci_enable_msi()` (`msi.c:1197`) -> `__pci_enable_msix()` (`msi.c:1057-1089`).
  3. `__pci_enable_msix()` finds the MSI entry (`:1081`), calls `__pci_disable_msi(old_desc)` (`:1085`) *without* removing it from `pdev->msi_list`, and calls `msix_capability_init()` (`:1088`), appending a `PCI_CAP_ID_MSIX` entry to `pdev->msi_list`. (The reverse order via `__pci_enable_msi()` `:1024` also creates a mixed list when `msi_capability_init()` succeeds.)
  4. Dom0 later invokes `PHYSDEVOP_restore_msi` / `PHYSDEVOP_restore_msi_ext` (`physdev.c:572,587`, e.g., on host S3 resume or pciback device reset) -> `pci_restore_msi_state(pdev)` (`xen/arch/x86/msi.c:1328-1435`).

- **What the attacker controls and what goes wrong:**
  The stub domain controls the order and mode (`table_base == 0` vs `!= 0`) of `PHYSDEVOP_map_pirq` calls on its assigned device, as well as `PCI_COMMAND_MEMORY` (via `xen-pciback`) and MSI-X vector masking (`msixtbl_write`). Because `__pci_enable_msix()` leaves `old_desc` (`PCI_CAP_ID_MSI`) on `pdev->msi_list`, `pdev->msi_list` violates the invariant assumed by `pci_restore_msi_state()` that all entries share one `msi_attrib.type`:

  ```c
  // xen/arch/x86/msi.c:1081-1088 (__pci_enable_msix)
  old_desc = find_msi_entry(pdev, -1, PCI_CAP_ID_MSI);
  if ( old_desc )
  {
      printk(XENLOG_WARNING "MSI already in use on %pp\n", &pdev->sbdf);
      __pci_disable_msi(old_desc);
  }

  return msix_capability_init(pdev, msi, desc);
  ```

  ```c
  // xen/arch/x86/msi.c:1373-1433 (pci_restore_msi_state)
  ASSERT(!type || type == entry->msi_attrib.type);
  pos = entry->msi_attrib.pos;
  if ( entry->msi_attrib.type == PCI_CAP_ID_MSI )
  {
      msi_set_enable(pdev, 0);
      nr = entry->msi.nvec;
  }
  else if ( !type && entry->msi_attrib.type == PCI_CAP_ID_MSIX )
  {
      control = pci_conf_read16(pdev->sbdf, msix_control_reg(pos));
      pci_conf_write16(pdev->sbdf, msix_control_reg(pos),
                       control | (PCI_MSIX_FLAGS_ENABLE |
                                  PCI_MSIX_FLAGS_MASKALL));
      if ( unlikely(!memory_decoded(pdev)) )
          ...
  }
  type = entry->msi_attrib.type;
  ...
  if ( unlikely(!msi_set_mask_bit(desc,
                                  entry[i].msi_attrib.host_masked,
                                  entry[i].msi_attrib.guest_masked)) )
      BUG();
  ...
  if ( type == PCI_CAP_ID_MSI )
  {
      control = pci_conf_read16(pdev->sbdf, cpos) & ~PCI_MSI_FLAGS_QSIZE;
      ...
  }
  ...
  if ( type == PCI_CAP_ID_MSIX )
      pci_conf_write16(pdev->sbdf, msix_control_reg(pos),
                       control | PCI_MSIX_FLAGS_ENABLE);
  ```

  Consequences of this defect:
  1. `shown`: In a debug build (`CONFIG_DEBUG=y`), `pci_restore_msi_state()` immediately panics on `ASSERT(!type || type == entry->msi_attrib.type)` (`msi.c:1373`).
  2. `shown`: In a Qubes release build (`CONFIG_DEBUG` unset), `ASSERT()` is compiled out. After processing the first entry (`PCI_CAP_ID_MSI`), `type` is non-zero (`PCI_CAP_ID_MSI`) and `control` holds the *MSI* control register value (`:1422`). On the second entry (`PCI_CAP_ID_MSIX`), `else if ( !type && ... )` (`:1380`) is **skipped**, so `control` is not reloaded from `msix_control_reg(pos)` and `memory_decoded(pdev)` (`:1386`) is **never checked**. If the guest/stubdom cleared `PCI_COMMAND_MEMORY` and unmasked the MSI-X vector (`host_masked == 0 && guest_masked == 0`), `msi_set_mask_bit()` returns `0` (`flag == false`) and line `1404` executes **`BUG()`** -> Ring 0 hypervisor crash.
  3. `shown`: If `memory_decoded(pdev)` is true so line `1404` does not panic, line `1431` writes the stale **MSI** `control` value (from line `1422`) OR'd with `PCI_MSIX_FLAGS_ENABLE` into **`msix_control_reg(pos)`**, corrupting hardware MSI-X flags while also leaving MSI enabled (line `1426`) — enabling both MSI and MSI-X simultaneously on the hardware device.
  4. `shown`: Separately, `__pci_enable_msix()` (`msi.c:1073`) checks only for duplicate `msi->irq` and not duplicate `msi->entry_nr`, allowing multiple active `msi_desc` entries on `pdev->msi_list` to alias the same hardware MSI-X table slot.

- **Preconditions under Qubes defaults:**
  HVM qube (`sys-net` or `sys-usb`) with PV64 Linux stubdom and a passed-through PCI device supporting both MSI and MSI-X (common for NICs and xHCI controllers), plus dom0 invoking `PHYSDEVOP_restore_msi[_ext]` (e.g., on host S3 resume or pciback device restore). Whether dom0's Linux kernel calls `PHYSDEVOP_restore_msi` during routine Qubes runtime outside S3 resume/device reset could not be established from Xen source alone (`unknown` for non-S3 triggers).

- **Decisive observation for a lab test:**
  From a stubdom on a PCI device supporting both MSI and MSI-X, map one MSI pirq (`table_base = 0`), then map and unmask one MSI-X pirq (`table_base != 0`, `host_masked = 0`, `guest_masked = 0`), clear `PCI_COMMAND_MEMORY`, and trigger `PHYSDEVOP_restore_msi` from dom0. Observe `ASSERT` failure at `msi.c:1373` on a debug build and `BUG()` host panic at `msi.c:1404` on a release build.

- **Duplicate search:**
  - Newest upstream (`/srv/qubes-lab/repos/xen`, `4.23-unstable`): **unfixed**. `__pci_enable_msix()` and `pci_restore_msi_state()` have identical logic.
  - `xsa-history.tsv`: no XSA covers mixed-list `pci_restore_msi_state()`.
  - Tracker (`/srv/qubes-lab/tracker/`): **no hits** for `__pci_enable_msix()` mixed-list creation or `pci_restore_msi_state()` `BUG()` at line 1404 (distinct from `87-LOW`, which only covered `__pci_enable_msi()`'s `used_entries` decrement).

- **`r43` comparison:**
  Identical vulnerable code in `/srv/lanes/xenwave/trees/r43/xen/arch/x86/msi.c`: `__pci_enable_msix()` line 1104 and `pci_restore_msi_state()` lines 1346-1452 (`ASSERT` at `:1391`, skipped `else if (!type)` at `:1398`, `BUG()` at `:1422`, corrupt write at `:1449`).

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:xen/arch/x86/msi.c:pci_restore_msi_state -k 10`: checked `pci_reset_msix_state` (`1249-1268`, checks hardware `MASKALL` only), `pci_enable_msi` (`1186-1199`), `__pci_enable_msi` (`1002-1028`, symmetric bug covered in `X44-0147R-01`).
  - `xenidx.py similar r44:xen/arch/x86/msi.c:__pci_enable_msi -k 8`: `__pci_enable_msix` ranked #2 (`0.9771`), confirming the exact symmetric pattern.

- **Optional features / modes / parameters and Qubes defaults:**
  - PCI device supporting both MSI and MSI-X: hardware-dependent, common on Intel/Realtek NICs and xHCI USB controllers in Qubes (`sys-net`/`sys-usb`).
  - Dom0 calling `PHYSDEVOP_restore_msi[_ext]`: occurs on host suspend/resume (S3) and Linux PCI restore paths (`xen_pci_resume` / `pciback`); guest cannot call `PHYSDEVOP_restore_msi` directly (`XSM_PRIV` at `msi.c:1344`), trigger timing depends on dom0 S3 resume or pciback restore (`unknown` whether a guest can induce pciback to invoke `PHYSDEVOP_restore_msi` on demand).
  - `CONFIG_DEBUG`: unset in Qubes `xen/.config` (so `ASSERT` at `:1373` is compiled out and execution reaches `:1380`/`:1404`).

- **Ratings:**
  - `defect: high` — Leaves mixed MSI and MSI-X descriptors on `pdev->msi_list`, breaking `pci_restore_msi_state()`'s invariant and reaching an unguarded `BUG()` on release builds.
  - `trigger under Qubes defaults: medium` — Stubdom trivially constructs the mixed list, but reaching `pci_restore_msi_state()` requires dom0 to invoke `PHYSDEVOP_restore_msi` (e.g., on host S3 resume).

---

## LEAD X44-0147R-07 | xen/arch/x86/msi.c:780 | Early error returns in msix_capability_init fail to restore msix->host_maskall, permanently latching MASKALL on the device

- **Path:**
  1. PV64 stub domain (`sys-net-dm` / `sys-usb-dm`) disables `PCI_COMMAND_MEMORY` on its assigned MSI-X PCI device via `xen-pciback` (`allow_interrupt_control`, `libxl_pci.c:1427`).
  2. Stub domain calls `do_physdev_op(PHYSDEVOP_map_pirq)` (`physdev.c:317`) with `map.type = MAP_PIRQ_TYPE_MSI` and `map.table_base != 0` -> `physdev_map_pirq()` (`physdev.c:112,126`, `XSM_DM_PRIV`) -> `allocate_and_map_msi_pirq()` (`irq.c:3064`) -> `map_domain_pirq()` (`irq.c:2264`) -> `pci_enable_msi()` (`msi.c:1197`) -> `__pci_enable_msix()` (`msi.c:1088`) -> `msix_capability_init()` (`msi.c:751-785`).

- **What the attacker controls and what goes wrong:**
  The stub domain controls `PCI_COMMAND_MEMORY` (triggering `!memory_decoded(dev)` at `msi.c:780`) and `PHYSDEVOP_map_pirq` timing. `msix_capability_init()` saves `maskall = msix->host_maskall` (`:760`), sets `msix->host_maskall = 1` (`:775`), and then returns early on five error paths (`:784`, `:794`, `:828`, `:858`, `:883`) without restoring `msix->host_maskall = maskall`:

  ```c
  // xen/arch/x86/msi.c:760,775-785
  bool maskall = msix->host_maskall, zap_on_error = false;
  ...
  msix->host_maskall = 1;
  pci_conf_write16(dev->sbdf, msix_control_reg(pos),
                   control | (PCI_MSIX_FLAGS_ENABLE |
                              PCI_MSIX_FLAGS_MASKALL));

  if ( unlikely(!memory_decoded(dev)) )
  {
      pci_conf_write16(dev->sbdf, msix_control_reg(pos),
                       control & ~PCI_MSIX_FLAGS_ENABLE);
      return -ENXIO;
  }
  ```

  Consequences of this defect:
  1. `shown`: `msix->host_maskall` remains stuck at `1` after the `-ENXIO` return (and likewise after `-ENOMEM` at `:794`, `-ENXIO` at `:828`, `-ENODATA` at `:858`, and `idx < 0` at `:883`).
  2. `shown`: Subsequent PCI config writes to `msix_control_reg(pos)` intercepted by `pci_msi_conf_write_intercept()` (`msi.c:1288-1289`) unconditionally force `PCI_MSIX_FLAGS_MASKALL` on in hardware. If the device does not clear `PCI_MSIX_FLAGS_MASKALL` via hardware reset before reassignment, `pci_reset_msix_state()` (`msi.c:1260-1262`) rejects assigning the device to the next domain with `-EBUSY` until host reboot.

- **Preconditions under Qubes defaults:**
  HVM qube (`sys-net` or `sys-usb`) with an MSI-X PCI device and PV64 Linux stub domain (`XSM_DM_PRIV` + `xen-pciback` `allow_interrupt_control`). Persistent cross-qube `-EBUSY` on reassignment additionally requires a device without a working FLR/bus reset (or reassignment without reset).

- **Decisive observation for a lab test:**
  Clear `PCI_COMMAND_MEMORY` on an assigned MSI-X device, invoke `PHYSDEVOP_map_pirq(MAP_PIRQ_TYPE_MSI, table_base != 0)` (returns `-ENXIO`), re-enable `PCI_COMMAND_MEMORY`, and write `0x0000` to `msix_control_reg(pos)`. Observe `PCI_MSIX_FLAGS_MASKALL` (`0x4000`) forced on in hardware readback and `assign_device()` returning `-EBUSY` if the device is reassigned without FLR.

- **Duplicate search:**
  - Newest upstream (`/srv/qubes-lab/repos/xen`, `4.23-unstable`): **unfixed**. All five early returns in `msix_capability_init()` still omit restoring `msix->host_maskall = maskall`.
  - `xsa-history.tsv`: `XSA-237` introduced the `memory_decoded()` check at line 780 without restoring `host_maskall`.
  - Tracker (`/srv/qubes-lab/tracker/`): **Duplicate** of `proofs/xenproject__xen__msix-host-maskall-leak/` (live-verified on VT-d and AMD TCG, tracked as `bug:low`).

- **`r43` comparison:**
  Identical vulnerable code in `/srv/lanes/xenwave/trees/r43/xen/arch/x86/msi.c:786-890`.

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:xen/arch/x86/msi.c:msix_capability_init -k 8`: checked `msi_capability_init` (`msi.c:593-663`, no `host_maskall` field), `xen/drivers/vpci/msix.c:init_msix` (`712-806`, frees `msix` cleanly on error), `pdev_msi_init` (`drivers/passthrough/msi.c:21-73`, frees/returns cleanly).
  - `xenidx.py query --tree r44 "early error return leaves host_maskall flag set or computes PBA range with BITS_TO_LONGS without sizeof long" -k 8`: no other `host_maskall` error leaks outside `msix_capability_init()`.

- **Optional features / modes / parameters and Qubes defaults:**
  - HVM qube with MSI-X PCI passthrough and PV64 Linux stubdom (`sys-net`/`sys-usb`): Qubes default (`qubes-core-admin/templates/libvirt/xen.xml:10,196-197`).
  - `xen-pciback` `allow_interrupt_control`: default for stubdoms (`libxl_pci.c:1425-1435`).
  - Hardware FLR/PM reset availability on reassignment: device-dependent.

- **Ratings:**
  - `defect: medium` — Clear error-path state leak on all five early returns of `msix_capability_init()`.
  - `trigger under Qubes defaults: high` — Easily triggered by a stubdom clearing `PCI_COMMAND_MEMORY` and calling `PHYSDEVOP_map_pirq` (impact is device-level DoS, especially on devices lacking reset).

---

## LEAD X44-0147R-08 | xen/arch/x86/msi.c:848 | msix_capability_init computes msix->pba.last using BITS_TO_LONGS(nr_entries) without * sizeof(long), omitting tail PBA pages from mmio_ro_ranges

- **Path:**
  1. Dom0 prepares an MSI-X PCI device via `PHYSDEVOP_prepare_msix` (`physdev.c:522`) -> `pci_prepare_msix(..., false)` (`msi.c:1176`) -> `msix_capability_init(pdev, NULL, NULL)` (`msi.c:751-853, 947-949`).
  2. When the device is assigned to an HVM qube (`sys-net` / `sys-usb`) and its PV64 stub domain, `libxl_pci.c:1362` grants `iomem_permission` on the BAR pages (including the PBA pages) to both the stub domain and HVM qube.
  3. The stub domain or HVM qube maps the BAR pages (`get_page_from_l1e()` at `mm.c:911` or `XEN_DOMCTL_memory_mapping` -> `p2m-ept.c:107`), or the HVM qube accesses adjacent MMIO via `get_adjacent_idx()` (`vmsi.c:270-284`).

- **What the attacker controls and what goes wrong:**
  `msix_capability_init()` computes the last PFN of the MSI-X Pending Bit Array (PBA) by adding `BITS_TO_LONGS(msix->nr_entries) - 1` (a count of 8-byte `unsigned long` words, at most 32 for 2048 entries) directly to the byte physical address `pba_paddr`, omitting `* sizeof(long)` (at most 256 bytes):

  ```c
  // xen/arch/x86/msi.c:846-850
  msix->pba.first = PFN_DOWN(pba_paddr);
  msix->pba.last = PFN_DOWN(pba_paddr +
                            BITS_TO_LONGS(msix->nr_entries) - 1);
  WARN_ON(rangeset_overlaps_range(mmio_ro_ranges, msix->pba.first,
                                  msix->pba.last));
  ```

  Compare `xen/drivers/vpci/msix.c:747`, which correctly calculates the PBA size in bytes as `ROUNDUP(DIV_ROUND_UP(max_entries, 8), 8)`.

  Consequences of this defect:
  1. `shown`: Whenever a PCI device's MSI-X PBA starts near the end of a 4 KiB page and its true byte length `BITS_TO_LONGS(nr_entries) * sizeof(long)` crosses into the next page while `pba_paddr + BITS_TO_LONGS(nr_entries) - 1` stays in the first page (for example `nr_entries = 1024`, true PBA = 128 bytes, `BITS_TO_LONGS(1024) = 16`, `pba_paddr` page offset `0xfc0`), `msix->pba.last` equals `msix->pba.first` and omits the second PBA page.
  2. `shown`: `rangeset_add_range(mmio_ro_ranges, msix->pba.first, msix->pba.last)` (`msi.c:947`) fails to add that tail PBA page to `mmio_ro_ranges`, leaving it writable to the stub domain / HVM guest, and `get_adjacent_idx()` (`vmsi.c:273-275`: `msix->table.first == msix->pba.last`) fails to recognize PBA overlap if the MSI-X table resides on that second page. (`inferred`: Per the PCIe specification the PBA is read-only for software, so practical security impact is low unless non-PBA sensitive registers or an unaligned MSI-X table share the omitted page.)

- **Preconditions under Qubes defaults:**
  A passed-through PCI device assigned to `sys-net`/`sys-usb` whose hardware MSI-X PBA has `> 64` entries and crosses a 4 KiB page boundary such that `PAGE_OFFSET(pba_paddr) + BITS_TO_LONGS(nr_entries) <= PAGE_SIZE < PAGE_OFFSET(pba_paddr) + BITS_TO_LONGS(nr_entries) * sizeof(long)`. Whether common Qubes hardware exhibits such a PBA layout is hardware-dependent (`unknown`).

- **Decisive observation for a lab test:**
  Expose an emulated PCI device with `nr_entries = 1024` and PBA offset `0xfc0` (spanning two 4 KiB pages) and prepare MSI-X from dom0. Inspect `mmio_ro_ranges` / attempt a writable mapping of the second PBA page from the assigned guest/stubdom and observe that the second PBA page is absent from `mmio_ro_ranges` and maps writably.

- **Duplicate search:**
  - Newest upstream (`/srv/qubes-lab/repos/xen`, `4.23-unstable`): **unfixed**. `git log -L 840,853:xen/arch/x86/msi.c` shows `BITS_TO_LONGS(msix->nr_entries) - 1` is unchanged.
  - `xsa-history.tsv`: `XSA-337` touched MSI-X table/PBA `mmio_ro_ranges` protection; this byte-vs-long unit bug remained.
  - Tracker (`/srv/qubes-lab/tracker/`): **Duplicate** of `docs/audits/exp-u39-2026-12-14.md:68` (item 11).

- **`r43` comparison:**
  Identical vulnerable code in `/srv/lanes/xenwave/trees/r43/xen/arch/x86/msi.c:867`.

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:xen/arch/x86/msi.c:msix_capability_init -k 8`: checked `xen/drivers/vpci/msix.c:init_msix` (`745-747`), which computes PBA size correctly in bytes (`ROUNDUP(DIV_ROUND_UP(max_entries, 8), 8)`).
  - `xenidx.py query --tree r44 "early error return leaves host_maskall flag set or computes PBA range with BITS_TO_LONGS without sizeof long" -k 8`: no other PBA sizing bugs found in `r44`.

- **Optional features / modes / parameters and Qubes defaults:**
  - HVM qube with MSI-X PCI passthrough (`sys-net`/`sys-usb`): Qubes default (`qubes-core-admin/templates/libvirt/xen.xml:10`).
  - Specific hardware PBA layout crossing a 4 KiB page boundary: fixed in PCI device hardware; guest cannot change.

- **Ratings:**
  - `defect: high` — Unambiguous unit error (adding count of `long`s to a byte address instead of bytes).
  - `trigger under Qubes defaults: low` — Requires specific hardware with a multi-page PBA crossing a page boundary, and PCIe PBAs are hardware read-only.

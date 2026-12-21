# Findings — X43-0052

Chunk: `X43-0052` (`r43`, Xen 4.19.6 + Qubes release4.3 rel 9)
Files: `xen/drivers/passthrough/vtd/x86/ats.c:1-170`, `xen/drivers/passthrough/vtd/x86/vtd.c:1-48`

All four leads below are in `xen/drivers/passthrough/vtd/x86/ats.c` and require the non-default Xen boot command-line option `ats=1` (`ats_enabled == true`), which is disabled by default in Xen (`xen/drivers/passthrough/ats.c:21`, warned unsafe in `docs/misc/xen-command-line.pandoc:222-231`) and not enabled by Qubes OS defaults. `xen/drivers/passthrough/vtd/x86/vtd.c` produced no leads.

---

## LEAD X43-0052-01 | xen/drivers/passthrough/vtd/x86/ats.c:124 | dev_invalidate_iotlb() traverses iommu->ats_devices without pcidevs_lock or RCU, racing with list_add()/list_del()/free_pdev()

- **Path from attacker to line:**
  - **Reader (no `pcidevs_lock`, no `iommu->lock`, no RCU):** A driver domain (`sys-net` or `sys-usb`) with PCI passthrough on an Intel VT-d host booted with `ats=1` triggers P2M or IOMMU mapping changes (e.g. `HYPERVISOR_memory_op` `XENMEM_decrease_reservation` / `XENMEM_add_to_physmap` or `HYPERVISOR_grant_table_op` map/unmap) -> `ept_set_entry()` (`xen/arch/x86/mm/p2m-ept.c:975`) or `iommu_map()`/`iommu_unmap()`/`iommu_legacy_map()`/`iommu_legacy_unmap()` (`xen/drivers/passthrough/iommu.c:380,396,452,464`) -> `iommu_iotlb_flush()` / `iommu_iotlb_flush_all()` -> `vtd_ops.iotlb_flush` = `iommu_flush_iotlb()` (`xen/drivers/passthrough/vtd/iommu.c:730`, comment at `:752` explicitly notes `pcidevs_lock` is not held) -> `iommu_flush_iotlb_dsi()`/`:644` or `iommu_flush_iotlb_psi()`/`:662` -> `flush_iotlb_qi()` (`xen/drivers/passthrough/vtd/qinval.c:385`, when `flush_dev_iotlb` is true via `find_ats_dev_drhd()`) -> `dev_invalidate_iotlb()` (`xen/drivers/passthrough/vtd/x86/ats.c:115,124`).
  - **Concurrent writer (holds `pcidevs_lock` only):** Another domain sharing the same VT-d DRHD shuts down or crashes itself (`SCHEDOP_shutdown` -> `domain_relinquish_resources()` at `xen/arch/x86/domain.c:2417` -> `pci_release_devices()` at `xen/drivers/passthrough/pci.c:971` -> `deassign_device()` at `pci.c:904` -> `reassign_device_ownership(d, dom_io, ...)` at `vtd/iommu.c:2784,2822`, taking the `QUARANTINE_SKIP` branch for non-RMRR devices under `CONFIG_IOMMU_QUARANTINE_BASIC=y`) -> `domain_context_unmap()` (`vtd/iommu.c:1994`) -> `disable_ats_device(pdev)` (`xen/drivers/passthrough/ats.c:80`, `list_del(&pdev->ats.list)`). Alternatively, dom0 runs `PHYSDEVOP_pci_device_remove` -> `pci_remove_device()` (`pci.c:893-895`, calling `iommu_remove_device()` -> `disable_ats_device()` then `free_pdev(pseg, pdev)` -> `xfree(pdev)`), or attaches/assigns an ATS device via `enable_ats_device()` (`xen/drivers/passthrough/ats.c:60`, `list_add(&pdev->ats.list, ats_list)`).

- **What the attacker controls and what goes wrong:**
  - On CPU 1, a driver domain continuously drives `iommu_flush_iotlb()` -> `dev_invalidate_iotlb()` while CPU 2 (triggered by a second driver domain crashing/shutting down or by dom0 PCI attach/detach/hot-remove on the same DRHD) adds, unlinks, or frees a `struct pci_dev` on `&iommu->ats_devices`:
  ```c
  /* xen/drivers/passthrough/vtd/x86/ats.c:124-139 */
      list_for_each_entry_safe( pdev, temp, &iommu->ats_devices, ats.list )
      {
          bool sbit;
          int rc = 0;

          switch ( type )
          {
          case DMA_TLB_DSI_FLUSH:
              if ( !device_in_domain(iommu, pdev, did) )
                  break;
              /* fall through if DSI condition met */
          case DMA_TLB_GLOBAL_FLUSH:
              /* invalidate all translations: sbit=1,bit_63=0,bit[62:12]=1 */
              sbit = 1;
              addr = (~0UL << PAGE_SHIFT_4K) & 0x7FFFFFFFFFFFFFFF;
              rc = qinval_device_iotlb_sync(iommu, pdev, did, sbit, addr);
              break;
  ```
  ```c
  /* xen/drivers/passthrough/ats.c:80 */
      list_del(&pdev->ats.list);
  /* xen/include/xen/list.h:186-187 */
      entry->next = LIST_POISON1;  /* (void *)0x00100100 */
      entry->prev = LIST_POISON2;  /* (void *)0x00200200 */
  ```
  - Consequences:
    1. `[shown]` **Hypervisor crash via `LIST_POISON1` dereference:** `list_for_each_entry_safe()` only allows the traversing thread itself to unlink `pdev`; it provides no concurrency protection against another CPU modifying `temp` (the cached next entry) or `ats_devices` links. While CPU 1 executes `device_in_domain()` or spins in `qinval_device_iotlb_sync()` on `pdev`, CPU 2 calls `disable_ats_device(temp)` -> `list_del(&temp->ats.list)`, writing `LIST_POISON1` (`0x00100100`) to `temp->ats.list.next`. When CPU 1 advances `pdev = temp` and evaluates `temp = list_entry(pdev->ats.list.next, ...)`, Xen dereferences `LIST_POISON1` and takes a fatal hypervisor page fault. Concurrent non-RCU `list_add()` in `enable_ats_device()` also races with traversal.
    2. `[shown]` **Use-after-free on `struct pci_dev`:** When CPU 2 runs `pci_remove_device()` (`pci.c:893-895`), `free_pdev()` immediately calls `xfree(pdev)` after `iommu_remove_device()` returns, without waiting for concurrent `dev_invalidate_iotlb()` readers on CPU 1 that still hold `pdev` or `temp` and read `pdev->bus`, `pdev->devfn`, `pdev->sbdf`, and `pdev->ats.queue_depth` (`ats.c:93,97`, `qinval.c:268,270`).

- **Preconditions under Qubes defaults and unknowns:**
  - Requires Intel VT-d hardware with Queued Invalidation (`ecap_queued_inval`) and Device-TLB (`ecap_dev_iotlb`), at least one ATS-capable PCIe endpoint behind an ATSR or RCIEP, and Xen booted with non-default `ats=1`.
  - Under Qubes OS defaults (`ats=false`, `CONFIG_IOMMU_QUARANTINE_BASIC=y`, XSM dummy policy), `ats_enabled` is `false`, so `find_ats_dev_drhd()` returns `NULL` and `dev_invalidate_iotlb()` is unreachable.
  - Note: Under `CONFIG_IOMMU_QUARANTINE_BASIC=y` (Qubes default), non-RMRR PCIe devices take the `QUARANTINE_SKIP` branch on domain teardown (`iommu.c:2791,2822,3255-3256`) and invoke `disable_ats_device()`, so two driver domains sharing a DRHD with `ats=1` suffice without needing physical hot-unplug.

- **Decisive observation for a lab test:**
  - On an Intel VT-d system booted with `ats=1` and two ATS-capable PCIe endpoints on the same DRHD (at least one without an RMRR), drive repeated IOMMU IOTLB flushes from one driver domain while concurrently shutting down/restarting the second driver domain (or detaching/reattaching its ATS device); observe a Xen hypervisor page fault at `LIST_POISON1` (`0x00100100`) or freed `struct pci_dev` memory inside `dev_invalidate_iotlb()`.

- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (`119f9b8f47`, `4.23-unstable`): `git log -n 5 -L 286,381:xen/drivers/passthrough/vtd/qinval.c` shows commit `15b90f90b4` ("VT-d: move dev_invalidate_iotlb() to the sole file it's used from", 2026-01-07) moved `dev_invalidate_iotlb()` verbatim to `xen/drivers/passthrough/vtd/qinval.c:323-381`; unfixed upstream.
  - `xsa-history.tsv`: no XSAs listed for `xen/drivers/passthrough/vtd/x86/ats.c`.
  - Tracker `/srv/qubes-lab/tracker`: **duplicate of `X44-0167-03`** (`work/XF44-0167/FINDINGS.md:136`) and **`V-016-03`** (`work/XV-016/VARIANTS.md:42`), both filed against the moved `r44` copy at `xen/drivers/passthrough/vtd/qinval.c:333` (and also noted as Path C in `work/XF44-0159/FINDINGS.md:163`).

- **Other tree (`r44`):**
  - Yes. `r44` has the identical loop moved to `xen/drivers/passthrough/vtd/qinval.c:333` (`list_for_each_entry_safe ( pdev, temp, &iommu->ats_devices, ats.list )`).

- **Variants:**
  - `xenidx.py similar r43:xen/drivers/passthrough/vtd/x86/ats.c:dev_invalidate_iotlb -k 12` and `xenidx.py query --tree r43 "device IOTLB ATS invalidation list traversal without lock or stale context entry after reassignment" -k 12`:
    - Checked `xen/drivers/passthrough/amd/iommu_cmd.c:amd_iommu_flush_all_iotlbs` (`312-327`): iterates `for_each_pdev(d, pdev)` without `pcidevs_lock` or `d->pci_lock` during `amd_iommu_flush_pages()` (already tracked in `X44-0153-03`).
    - Checked `xen/drivers/passthrough/vtd/iommu.c:iommu_flush_iotlb` (`730-788`): iterates boot-immutable `acpi_drhd_units` (`LIST_HEAD_READ_MOSTLY`, safe), then calls `find_ats_dev_drhd()` (see `X43-0052-03`) and `flush_iotlb_qi()`.
    - Checked `xen/drivers/passthrough/vtd/qinval.c:flush_iotlb_qi` (`355-390`) and `qinval_device_iotlb_sync` (`254-283`): acquires `iommu->register_lock` for QI descriptor writes only, not `pcidevs_lock`.

- **Optional features / parameters and Qubes defaults:**
  - `ats` (Xen boot command-line boolean, `xen/drivers/passthrough/ats.c:21-22`): default `false` (`docs/misc/xen-command-line.pandoc:225`). Qubes OS does not set `ats=1` in `GRUB_CMDLINE_XEN_DEFAULT` (`qubes-anaconda/qubesos.conf:56`, `qubes-vmm-xen/xen.spec.in:779,783`). A guest cannot change it.
  - `iommu_qinval` (`xen/drivers/passthrough/vtd/iommu.c:58`): default `true`. Guest cannot change it.
  - `iommu_quarantine` (`xen/.config`: `CONFIG_IOMMU_QUARANTINE_BASIC=y`): default `IOMMU_quarantine_basic`. Guest cannot change it.

- **Ratings:**
  - `defect: high` — Unsynchronized list traversal over `iommu->ats_devices` directly dereferences `LIST_POISON1` or freed `struct pci_dev` memory under concurrent device detach/removal.
  - `trigger under Qubes defaults: low` — Completely gated off by Xen's default `ats=false`, which Qubes OS preserves and which Xen explicitly marks unsafe.

---

## LEAD X43-0052-02 | xen/drivers/passthrough/vtd/x86/ats.c:132 | dev_invalidate_iotlb() skips Device-TLB (ATC) invalidation on device reassignment and quarantine because device_in_domain() checks the already-updated context entry

- **Path from attacker to line:**
  - **Path 1 (dom0 -> untrusted driver domain assignment without FLR, e.g. Qubes `no-strict-reset=True`):**
    1. At boot (`ats=1`, default `iommu_hwdom_passthrough == false` in `xen/drivers/passthrough/iommu.c:56`), dom0 owns an ATS-capable PCIe endpoint `pdev` mapped with `CONTEXT_TT_DEV_IOTLB` (`vtd/iommu.c:1550-1551`), `ATS_ENABLE` set (`enable_ats_device()` at `vtd/iommu.c:1780`), and `did = dom0_did`. DMA/driver activity populates `pdev`'s PCIe Address Translation Cache (ATC / Device-TLB) with dom0 host physical addresses.
    2. Dom0/toolstack assigns `pdev` to an untrusted driver domain (`sys-net`/`sys-usb`) via `XEN_DOMCTL_assign_device` -> `assign_device()` (`xen/drivers/passthrough/pci.c:1530,1570`) -> `intel_iommu_assign_device()` (`vtd/iommu.c:2942`) -> `reassign_device_ownership(dom0, target, devfn, pdev)` (`vtd/iommu.c:2784,2807`, `!QUARANTINE_SKIP(target, ...)` is true) -> `domain_context_mapping()` (`vtd/iommu.c:1698,1774`) -> `domain_context_mapping_one()` (`vtd/iommu.c:1477`).
    3. `domain_context_mapping_one()` reads `prev_did = context_domain_id(lctxt)` (`dom0_did`, `:1511`), builds `lctxt` with `target`'s `new_did` (`:1558`) and `CONTEXT_TT_DEV_IOTLB` (`:1551`), and **writes `lctxt` into `*context` BEFORE flushing** (`cmpxchg16b` at `:1590` or `write_atomic` at `:1614-1636`).
    4. `domain_context_mapping_one()` then calls `iommu_flush_iotlb_dsi(iommu, prev_did, !prev_dom, flush_dev_iotlb)` (`:1645`, where `!prev_dom` is `false`) -> `flush_iotlb_qi()` (`vtd/qinval.c:385`) -> `dev_invalidate_iotlb(iommu, prev_did, 0, 0, DMA_TLB_DSI_FLUSH)` (`xen/drivers/passthrough/vtd/x86/ats.c:115,131-132`) -> `device_in_domain(iommu, pdev, prev_did)` (`ats.c:78,97`).
  - **Path 2 (compromised driver domain self-shutdown/crash -> `dom_io` quarantine with RMRR or `iommu=quarantine=scratch-page`):**
    1. A compromised driver domain (`sys-net`/`sys-usb`) owning an ATS-capable PCIe device `pdev` (either having an ACPI RMRR under Qubes default `CONFIG_IOMMU_QUARANTINE_BASIC=y`, or any PCIe endpoint under `iommu=quarantine=scratch-page`) populates `pdev`'s ATC with its guest RAM HPA translations and then shuts down or crashes itself (`SCHEDOP_shutdown` or fatal fault) — no PCI FLR is performed before Xen quarantines the device.
    2. `domain_relinquish_resources()` (`xen/arch/x86/domain.c:2417`) calls `pci_release_devices(d)` (`pci.c:971`) -> `deassign_device(d)` (`pci.c:904,923,948`) -> `intel_iommu_quarantine_init()` (`vtd/iommu.c:3182`, leaving `pdev->arch.vtd.pgd_maddr != 0` because `rmrr_found || scratch_page` at `:3255`) -> `reassign_device_ownership(d, dom_io, devfn, pdev)` (`vtd/iommu.c:2791`, `!QUARANTINE_SKIP(dom_io, pgd_maddr)` is true) -> `domain_context_mapping(dom_io, ...)` -> `domain_context_mapping_one(dom_io, ..., domid=pdev->arch.pseudo_domid, ...)`.
    3. `domain_context_mapping_one()` overwrites `*context` with `pseudo_domid`'s `new_did` and `CONTEXT_TT_DEV_IOTLB` (`:1551,1590`) before calling `iommu_flush_iotlb_dsi(iommu, prev_did, false, true)` (`:1645`) -> `dev_invalidate_iotlb()` (`ats.c:131-132`) -> `device_in_domain(iommu, pdev, prev_did)` (`ats.c:97`).
    4. Next, `domain_relinquish_resources()` frees `d`'s IOMMU page tables and RAM pages (`xen/arch/x86/domain.c:2423+`) back to Xen's heap for reallocation to dom0 or other qubes; any later `iommu_flush_iotlb(d)` also passes `d`'s `did` (not `pseudo_domid`), so `device_in_domain()` still returns `false`.
  - **Path 3 (`domain_context_unmap_one()`):** `domain_context_unmap_one()` (`vtd/iommu.c:1913-1922`) calls `context_clear_present(*context); context_clear_entry(*context);` BEFORE `iommu_flush_iotlb_dsi(iommu, iommu_domid, 0, flush_dev_iotlb)` -> `dev_invalidate_iotlb()` -> `device_in_domain()`, which reads zero (`did == 0`, `tt == CONTEXT_TT_MULTI_LEVEL != CONTEXT_TT_DEV_IOTLB`) and skips `qinval_device_iotlb_sync()` (on single-function endpoints, `disable_ats_device()` subsequently clears `ATS_ENABLE` at `iommu.c:1994`, which flushes ATC per PCIe spec, leaving the `dev_invalidate_iotlb()` call dead on unmap as well).

- **What the attacker controls and what goes wrong:**
  - Quoted code showing the mismatch between context-entry update order and `device_in_domain()` filtering:
  ```c
  /* xen/drivers/passthrough/vtd/iommu.c:1590, 1642-1645 */
      __uint128_t res = cmpxchg16b(context, &old, &lctxt.full);
      ...
      rc = iommu_flush_context_device(iommu, prev_did, PCI_BDF(bus, devfn),
                                      DMA_CCMD_MASK_NOBIT, !prev_dom);
      flush_dev_iotlb = !!find_ats_dev_drhd(iommu);
      ret = iommu_flush_iotlb_dsi(iommu, prev_did, !prev_dom, flush_dev_iotlb);
  ```
  ```c
  /* xen/drivers/passthrough/vtd/x86/ats.c:92-104 (device_in_domain) */
      root_entry = map_vtd_domain_page(iommu->root_maddr);
      if ( !root_present(root_entry[pdev->bus]) )
          goto out;

      ctxt_entry = map_vtd_domain_page(root_entry[pdev->bus].val);
      if ( context_domain_id(ctxt_entry[pdev->devfn]) != did )
          goto out;

      tt = context_translation_type(ctxt_entry[pdev->devfn]);
      if ( tt != CONTEXT_TT_DEV_IOTLB )
          goto out;

      found = true;
  ```
  ```c
  /* xen/drivers/passthrough/vtd/x86/ats.c:131-140 (dev_invalidate_iotlb) */
      case DMA_TLB_DSI_FLUSH:
          if ( !device_in_domain(iommu, pdev, did) )
              break;
          /* fall through if DSI condition met */
      case DMA_TLB_GLOBAL_FLUSH:
          /* invalidate all translations: sbit=1,bit_63=0,bit[62:12]=1 */
          sbit = 1;
          addr = (~0UL << PAGE_SHIFT_4K) & 0x7FFFFFFFFFFFFFFF;
          rc = qinval_device_iotlb_sync(iommu, pdev, did, sbit, addr);
          break;
  ```
  - Immediately after `domain_context_mapping_one()` returns, `domain_context_mapping()` (`vtd/iommu.c:1779-1780`) calls `enable_ats_device()`, which (`xen/drivers/passthrough/ats.c:35-52`) sees `ATS_ENABLE` already set and performs no toggle or ATC invalidation.
  - Consequences:
    1. `[shown]` **Unconditional omission of Device-TLB invalidation on reassignment/quarantine:** Because `*context` already contains `new_did` (`target`'s DID or quarantine `pseudo_domid`), `context_domain_id(ctxt_entry[pdev->devfn]) != prev_did` is always true for the reassigned device. `device_in_domain()` returns `false` and `dev_invalidate_iotlb()` breaks out without calling `qinval_device_iotlb_sync()`.
    2. `[shown]` **`CONTEXT_TT_DEV_IOTLB` and `ATS_ENABLE` both remain active across the transition:** `domain_context_mapping_one()` sets `CONTEXT_TT_DEV_IOTLB` (`vtd/iommu.c:1550-1551`) for both guest targets and `dom_io` quarantine, and never disables ATS on reassignment. VT-d therefore continues accepting PCIe Translated DMA Requests from `pdev` without consulting the new IOMMU page tables.
    3. `[inferred]` **Cross-domain / dom0 DMA isolation bypass:** On Path 1 (reassignment from dom0 or another domain without FLR, e.g. `no-strict-reset=True`), stale cached HPA translations from `prev_dom` remain usable in `pdev`'s ATC from the new untrusted domain. On Path 2 (driver-domain crash/shutdown into RMRR or `scratch-page` quarantine, where no FLR occurs before page release), `pdev` retains cached HPA translations to the dying domain's freed pages after Xen reallocates those pages to dom0 or other qubes, defeating IOMMU quarantine.

- **Preconditions under Qubes defaults and unknowns:**
  - Requires Intel VT-d with Queued Invalidation + Device-TLB, an ATS-capable PCIe endpoint behind an ATSR or RCIEP, and Xen booted with non-default `ats=1`.
  - Path 1 additionally requires that no PCI FLR/bus reset clears `ATS_ENABLE` before `assign_device()` (e.g. Qubes per-device `no-strict-reset=True` feature, commonly used for PCI devices lacking FLR) and that `iommu_hwdom_passthrough` is `false` (Xen/Qubes default). (Note: when FLR *does* clear `ATS_ENABLE`, reassignment instead triggers the `enable_ats_device()` duplicate `list_add()` infinite loop in `X44-0159-05`.)
  - Path 2 requires either a device with an ACPI RMRR under Qubes default `CONFIG_IOMMU_QUARANTINE_BASIC=y` or Xen booted with `iommu=quarantine=scratch-page`, plus a PCIe device (or compromised device firmware) that continues issuing Translated DMA Requests using its ATC after domain teardown.
  - Under Qubes OS defaults (`ats=false`), `ats_enabled` is `false` and `CONTEXT_TT_DEV_IOTLB` / `dev_invalidate_iotlb()` are never used.

- **Decisive observation for a lab test:**
  - On an Intel VT-d host (or emulated VT-d with ATS/QI tracing) booted with `ats=1`, assign an ATS-capable endpoint from dom0 to a guest without FLR (or move an RMRR / `scratch-page` ATS device from a crashing guest to `dom_io` quarantine) and trace `qinval_device_iotlb_sync()` / VT-d Queued Invalidation `TYPE_INVAL_DEVICE_IOTLB` descriptors: observe that `domain_context_mapping_one()` issues `TYPE_INVAL_CONTEXT` and `TYPE_INVAL_IOTLB` for `prev_did`, `device_in_domain(iommu, pdev, prev_did)` returns `false`, and **zero** `TYPE_INVAL_DEVICE_IOTLB` descriptors are emitted for `pdev` while `CONTEXT_TT_DEV_IOTLB` and `ATS_ENABLE` remain enabled.

- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (`119f9b8f47`, `4.23-unstable`): `git log -n 5 -L 286,381:xen/drivers/passthrough/vtd/qinval.c` shows `device_in_domain()` (`qinval.c:286-321`) and `dev_invalidate_iotlb()` (`qinval.c:323-381`) moved unchanged from `vtd/x86/ats.c` by `15b90f90b4`, and `domain_context_mapping_one()` (`vtd/iommu.c:1625-1630`) still overwrites `*context` before calling `iommu_flush_iotlb_dsi(iommu, prev_did, !prev_dom)`; **unfixed upstream**.
  - `xsa-history.tsv`: no XSAs listed for `xen/drivers/passthrough/vtd/x86/ats.c`.
  - Tracker `/srv/qubes-lab/tracker`: **no duplicate**. Grepped for `device_in_domain`, `dev_invalidate_iotlb`, and `CONTEXT_TT_DEV_IOTLB`; `work/XF44-0167/CHECKLIST.md:27` reviewed `device_in_domain()` only for locking and missed the post-update `prev_did` mismatch completely.

- **Other tree (`r44`):**
  - Yes. Identical bug exists in `r44` across `xen/drivers/passthrough/vtd/qinval.c:286-381` (`device_in_domain`, `dev_invalidate_iotlb`) and `xen/drivers/passthrough/vtd/iommu.c:1625-1630` (`domain_context_mapping_one`) and `:1891-1899` (`domain_context_unmap_one`).

- **Variants:**
  - `xenidx.py similar r43:xen/drivers/passthrough/vtd/x86/ats.c:device_in_domain -k 10` and `xenidx.py query --tree r43 "flush device IOTLB or ATS after updating IOMMU context entry or domain reassignment" -k 10`:
    - **Confirmed AMD IOMMU variant** in `xen/drivers/passthrough/amd/pci_amd_iommu.c:amd_iommu_setup_domain_device` (`264-284`, rank 2 of `similar`) and `xen/drivers/passthrough/amd/iommu_cmd.c:amd_iommu_flush_device` (`367-379`, rank 5 of `query`): `amd_iommu_flush_device()` only invalidates the DTE and IOMMU pages (`invalidate_dev_table_entry()` + `invalidate_iommu_pages()`), NOT the device's ATS IOTLB; then `pci_amd_iommu.c:277-284` calls `amd_iommu_flush_iotlb(devfn, pdev, INV_IOMMU_ALL_PAGES_ADDRESS, 0)` ONLY when `!pci_ats_enabled(...)`. When reassigning or quarantining a device that already has `ATS_ENABLE` set (no FLR), `!pci_ats_enabled(...)` is false, so AMD IOMMU also skips Device-TLB invalidation and leaves stale ATC translations active across domain boundaries.
    - Checked `vtd/iommu.c:domain_context_unmap_one` (`1913-1922`): same post-clear `device_in_domain()` skip (masked on single-function endpoints by subsequent `disable_ats_device()`, but dead on phantom functions / `me_wifi_quirk`).
    - Checked `vtd/iommu.c:iommu_flush_iotlb` (`730-788`): flushes current domain's own `iommu_domid` while context entry still holds that `did`, so normal same-domain P2M flushes match `device_in_domain()`.

- **Optional features / parameters and Qubes defaults:**
  - `ats` (`xen/drivers/passthrough/ats.c:21-22`): default `false`, not enabled by Qubes (`qubes-anaconda/qubesos.conf:56`, `qubes-vmm-xen/xen.spec.in:779,783`). Guest cannot change it.
  - `dom0-iommu=passthrough` (`iommu_hwdom_passthrough`, `xen/drivers/passthrough/iommu.c:56`): default `false` (dom0 uses translated IOMMU mappings, hence `CONTEXT_TT_DEV_IOTLB` when `ats=1`). Guest cannot change it.
  - `iommu_quarantine` (`xen/.config`: `CONFIG_IOMMU_QUARANTINE_BASIC=y`): default `IOMMU_quarantine_basic` (uses `pgd_maddr != 0` quarantine page tables for RMRR devices; `scratch-page` uses them for all devices). Guest cannot change it.
  - Per-device `no-strict-reset` (`qubes-core-admin/templates/libvirt/devices/pci.xml:2`): default `False` per PCI assignment, but routinely enabled by Qubes users for devices lacking FLR. Guest cannot change it.

- **Ratings:**
  - `defect: high` — Deterministic omission of Device-TLB (ATC) invalidation on every VT-d context reassignment/quarantine transition leaves stale HPA DMA translations usable across domain/dom0/quarantine isolation boundaries.
  - `trigger under Qubes defaults: low` — Unreachable under Qubes OS defaults because `ats_enabled` defaults to `false`.

---

## LEAD X43-0052-03 | xen/drivers/passthrough/vtd/x86/ats.c:73 | ats_device() inserts into ats_dev_drhd_units without locking against lockless find_ats_dev_drhd() and ignored -ENOMEM causes BUG_ON(!cap_pos) on unmap

- **Path from attacker to line:**
  - **Race path (r43-only):**
    - Reader: A driver domain (`sys-net`/`sys-usb`) triggers P2M/IOMMU map/unmap -> `iommu_flush_iotlb()` (`xen/drivers/passthrough/vtd/iommu.c:765`, holds neither `pcidevs_lock` nor `iommu->lock`) -> `find_ats_dev_drhd(iommu)` (`xen/drivers/passthrough/vtd/x86/ats.c:33-42`).
    - Writer: Concurrently, dom0 adds or assigns the first ATS-capable PCIe device behind that DRHD (e.g. PCIe/Thunderbolt/SR-IOV hot-add via `PHYSDEVOP_pci_device_add` -> `pci_add_device()` at `pci.c:811,823` -> `intel_iommu_add_device()`/`intel_iommu_enable_device()`, or `XEN_DOMCTL_assign_device` -> `domain_context_mapping()` at `vtd/iommu.c:1779`) -> `ats_device()` (`ats.c:44,69-74`, holding `pcidevs_lock` only).
  - **Ignored `-ENOMEM` path (r43-only):**
    - `domain_context_mapping()` (`vtd/iommu.c:1779`) calls `ats_device(pdev, drhd)` during device add/assign. If `xmalloc(struct acpi_drhd_unit)` at `ats.c:69` fails under memory pressure, `ats_device()` returns `-ENOMEM` (`ats.c:71`), which `domain_context_mapping()` ignores (`ats_device(pdev, drhd) > 0` is false; `ret` remains `0`). Later, when the driver domain shuts down/crashes or dom0 removes the device, `domain_context_unmap()` (`vtd/iommu.c:1993`) calls `ats_device(pdev, drhd) > 0` (which succeeds once memory is free) and invokes `disable_ats_device(pdev)` (`xen/drivers/passthrough/ats.c:74`).

- **What the attacker controls and what goes wrong:**
  ```c
  /* xen/drivers/passthrough/vtd/x86/ats.c:31-42 */
  static LIST_HEAD(ats_dev_drhd_units);

  struct acpi_drhd_unit *find_ats_dev_drhd(struct vtd_iommu *iommu)
  {
      struct acpi_drhd_unit *drhd;
      list_for_each_entry ( drhd, &ats_dev_drhd_units, list )
      {
          if ( drhd->iommu == iommu )
              return drhd;
      }
      return NULL;
  }

  /* xen/drivers/passthrough/vtd/x86/ats.c:64-75 */
      ats_drhd = find_ats_dev_drhd(drhd->iommu);
      pos = pci_find_ext_capability(pdev->sbdf, PCI_EXT_CAP_ID_ATS);

      if ( pos && (ats_drhd == NULL) )
      {
          ats_drhd = xmalloc(struct acpi_drhd_unit);
          if ( !ats_drhd )
              return -ENOMEM;
          *ats_drhd = *drhd;
          list_add_tail(&ats_drhd->list, &ats_dev_drhd_units);
      }
      return pos;
  ```
  ```c
  /* xen/drivers/passthrough/vtd/iommu.c:1779-1780 */
          if ( !ret && devfn == pdev->devfn && ats_device(pdev, drhd) > 0 )
              enable_ats_device(pdev, &drhd->iommu->ats_devices);
  ```
  - Consequences:
    1. `[shown]` **Unsynchronized list insertion vs traversal (`ats.c:36,73`):** `xmalloc()` returns uninitialized memory, `*ats_drhd = *drhd` copies `drhd->list` (pointing into `acpi_drhd_units`!), and `list_add_tail()` (`xen/include/xen/list.h:65-73,96-99`) links `ats_drhd` without locks, `WRITE_ONCE`, or `list_add_tail_rcu()`. Without compiler/memory barriers, the compiler may reorder `prev->next = &ats_drhd->list` before writing `ats_drhd->list.next = &ats_dev_drhd_units` or `ats_drhd->iommu`, causing a concurrent `find_ats_dev_drhd()` reader in `iommu_flush_iotlb()` to follow a stale `acpi_drhd_units` link or uninitialized pointer (wrong traversal / hypervisor crash).
    2. `[shown]` **Silent `-ENOMEM` discard -> `BUG_ON(!pdev->ats.cap_pos)` on unmap:** If `xmalloc` returns `NULL` at `ats.c:70`, `domain_context_mapping()` (`vtd/iommu.c:1779`) leaves `ret == 0`, leaves `CONTEXT_TT_DEV_IOTLB` installed, and skips `enable_ats_device()` (`pdev->ats.cap_pos` remains `0`). On subsequent `domain_context_unmap()` (`vtd/iommu.c:1993`), if `ats_device()` now succeeds (`> 0`), `disable_ats_device(pdev)` hits `BUG_ON(!pdev->ats.cap_pos)` (`xen/drivers/passthrough/ats.c:74`) and panics the host.

- **Preconditions under Qubes defaults and unknowns:**
  - Requires `r43` (Xen 4.19.x), Intel VT-d with QI + Device-TLB, non-default `ats=1`, and either (a) runtime addition/assignment of the first ATS device on a DRHD concurrently with guest IOTLB flushes, or (b) Xen heap exhaustion during `xmalloc(struct acpi_drhd_unit)` on the first ATS device on that DRHD.
  - Under Qubes OS defaults (`ats=false`), `ats_device()` returns `0` at line 49 and neither path executes.

- **Decisive observation for a lab test:**
  - On `r43` booted with `ats=1`: (a) inject an allocation failure in `ats_device()` at `ats.c:69` during `domain_context_mapping()` and then unmap the device via `domain_context_unmap()` with allocation restored -> observe Xen panic at `BUG_ON(!pdev->ats.cap_pos)` (`xen/drivers/passthrough/ats.c:74`); (b) inspect generated assembly / run KCSAN-equivalent race testing on concurrent `ats_device()` `list_add_tail()` vs `find_ats_dev_drhd()` in `iommu_flush_iotlb()`.

- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (`119f9b8f47`): **fixed upstream by commit `050db33837` ("VT-d: replace find_ats_dev_drhd()", 2026-01-07)**, which deleted `ats_dev_drhd_units`, `find_ats_dev_drhd()`, and the `xmalloc` in `ats_device()`, replacing them with a `bool flush_dev_iotlb` field on `struct vtd_iommu`. Still present in Qubes 4.3 (`r43`, Xen 4.19.6-9).
  - `xsa-history.tsv`: no XSAs listed for `xen/drivers/passthrough/vtd/x86/ats.c`.
  - Tracker `/srv/qubes-lab/tracker`: **no duplicate** (grepped `find_ats_dev_drhd` and `ats_dev_drhd_units` across `/srv/qubes-lab/tracker`; only chunk metadata and upstream commit index `pt.tsv` mention them).

- **Other tree (`r44`):**
  - No. Fixed/removed in `r44` by `050db33837` (`xen/drivers/passthrough/vtd/iommu.c:1460-1485`).

- **Variants:**
  - `xenidx.py similar r43:xen/drivers/passthrough/vtd/x86/ats.c:find_ats_dev_drhd -k 10`, `xenidx.py similar r43:xen/drivers/passthrough/vtd/x86/ats.c:ats_device -k 12`, and `xenidx.py query --tree r43 "list_add_tail without lock racing with list_for_each_entry traversal" -k 10`:
    - Checked `dmar.c:ioapic_to_drhd`, `acpi_find_matched_drhd_unit`, `hpet_to_drhd`, `drhd_to_rhsa`, `acpi_find_matched_atsr_unit`: all traverse `LIST_HEAD_READ_MOSTLY` lists (`acpi_drhd_units`, `acpi_atsr_units`, `acpi_rhsa_units`) populated strictly during `__init` boot parsing, so they do not have this runtime mutation race.

- **Optional features / parameters and Qubes defaults:**
  - `ats` (`xen/drivers/passthrough/ats.c:21-22`): default `false`, not set by Qubes (`qubes-anaconda/qubesos.conf:56`, `qubes-vmm-xen/xen.spec.in:779,783`). Guest cannot change it.

- **Ratings:**
  - `defect: medium` — Genuine lockless list-insertion race and unchecked `-ENOMEM` leading to `BUG_ON` crash in `r43`, though narrow window (only on first ATS device per DRHD) and already removed in `r44` / upstream by `050db33837`.
  - `trigger under Qubes defaults: low` — Unreachable under Qubes defaults (`ats=false`) and additionally requires hot-add timing or Xen heap exhaustion on the first ATS device behind a DRHD.

---

## LEAD X43-0052-04 | xen/drivers/passthrough/vtd/x86/ats.c:65 | ats_device() reports static PCIe capability presence rather than enabled state, causing domain_context_unmap() to double-call disable_ats_device() on LIST_POISON during removal of a quarantined device

- **Path from attacker to line:**
  1. On an Intel VT-d host booted with `ats=1` and Qubes default `CONFIG_IOMMU_QUARANTINE_BASIC=y`, an ATS-capable PCIe endpoint `pdev` without an RMRR is initialized in dom0 (linking `pdev->ats.list` on `drhd->iommu->ats_devices` and setting `pdev->ats.cap_pos != 0` via `enable_ats_device()`), then assigned to a driver domain `d` (`sys-net`/`sys-usb`).
  2. The driver domain `d` shuts down or crashes (`SCHEDOP_shutdown` -> `domain_relinquish_resources()` at `xen/arch/x86/domain.c:2417` -> `pci_release_devices(d)` at `pci.c:971` -> `deassign_device(d)` at `pci.c:904,923,948`).
  3. Because `CONFIG_IOMMU_QUARANTINE_BASIC=y` (`scratch_page == false`) and `pdev` has no RMRR, `intel_iommu_quarantine_init()` (`vtd/iommu.c:3255-3256`) calls `quarantine_teardown()`, leaving `pdev->arch.vtd.pgd_maddr == 0`. `reassign_device_ownership(d, dom_io, devfn, pdev)` (`vtd/iommu.c:2791,2818-2822`) therefore takes the `QUARANTINE_SKIP` branch and calls `domain_context_unmap(d, devfn, pdev)`.
  4. `domain_context_unmap()` (`vtd/iommu.c:1992-1994`) calls `domain_context_unmap_one()` (clears `*context`, returns `0`), sees `ats_device(pdev, drhd) > 0`, and calls `disable_ats_device(pdev)` (`xen/drivers/passthrough/ats.c:70-84`), which clears `ATS_ENABLE` and executes `list_del(&pdev->ats.list)` — writing `LIST_POISON1` / `LIST_POISON2` into `pdev->ats.list` while leaving `pdev->ats.cap_pos` non-zero. `pdev->domain` is updated to `dom_io` (`vtd/iommu.c:2838`).
  5. While `pdev` remains in `dom_io` quarantine (`is_iommu_enabled(dom_io)` is `true` per `xen/drivers/passthrough/iommu.c:547`), dom0 removes `pdev` (e.g. sysfs PCI `remove`, SR-IOV VF teardown, or `PHYSDEVOP_pci_device_remove` while the device still answers config reads) -> `pci_remove_device()` (`pci.c:893`) -> `iommu_remove_device(pdev)` (`pci.c:1504`) -> `intel_iommu_remove_device()` (`vtd/iommu.c:2406`) -> `domain_context_unmap(dom_io, devfn, pdev)` (`vtd/iommu.c:1992-1994`) -> `domain_context_unmap_one()` returns `0` for `!context_present(*context)` (`vtd/iommu.c:1904-1909`) -> `ats_device(pdev, drhd)` (`ats.c:65,75`) returns `pos > 0` again -> `disable_ats_device(pdev)` is called a **second time**.

- **What the attacker controls and what goes wrong:**
  ```c
  /* xen/drivers/passthrough/vtd/x86/ats.c:64-75 */
      ats_drhd = find_ats_dev_drhd(drhd->iommu);
      pos = pci_find_ext_capability(pdev->sbdf, PCI_EXT_CAP_ID_ATS);
      ...
      return pos;
  ```
  ```c
  /* xen/drivers/passthrough/vtd/iommu.c:1904-1909 (domain_context_unmap_one) */
      if ( !context_present(*context) )
      {
          spin_unlock(&iommu->lock);
          unmap_vtd_domain_page(context_entries);
          return 0;
      }

  /* xen/drivers/passthrough/vtd/iommu.c:1992-1994 (domain_context_unmap) */
          ret = domain_context_unmap_one(domain, iommu, bus, devfn);
          if ( !ret && devfn == pdev->devfn && ats_device(pdev, drhd) > 0 )
              disable_ats_device(pdev);
  ```
  ```c
  /* xen/drivers/passthrough/ats.c:70-80 */
  void disable_ats_device(struct pci_dev *pdev)
  {
      u32 value;

      BUG_ON(!pdev->ats.cap_pos);
      ...
      list_del(&pdev->ats.list);
  ```
  - Consequences:
    1. `[shown]` **Deterministic hypervisor crash via `LIST_POISON` dereference on second `disable_ats_device()`:** Unlike AMD (`pci_amd_iommu.c:421-423`, which checks `pci_ats_device(...) && pci_ats_enabled(...)`), Intel VT-d's `domain_context_unmap()` uses `ats_device(pdev, drhd) > 0` as its sole predicate before `disable_ats_device(pdev)`. Because `ats_device()` only queries static PCIe capability presence (and does not check `ATS_ENABLE` or list membership) while `domain_context_unmap_one()` returns `0` on an already-cleared context entry, removing any basic-quarantined ATS device invokes `disable_ats_device(pdev)` twice and dereferences `LIST_POISON1` (`0x00100100`) / `LIST_POISON2` (`0x00200200`) inside `list_del(&pdev->ats.list)` — crashing the Xen host without relying on the dead `-ETIMEDOUT` path (`iommu_dev_iotlb_flush_timeout()`).
    2. `[shown]` **`BUG_ON(!pdev->ats.cap_pos)` crash on removal of an unmapped/never-enabled ATS device:** If `pdev` was never mapped with `enable_ats_device()` (for example after an error in `domain_context_mapping()` or `ats_device()`), `domain_context_unmap_one()` returns `0` on `!context_present(*context)`, `ats_device() > 0` returns `pos` (and even registers the DRHD in `ats_dev_drhd_units` / sets `flush_dev_iotlb = true` during an unmap!), and `disable_ats_device()` panics at `BUG_ON(!pdev->ats.cap_pos)`.

- **Preconditions under Qubes defaults and unknowns:**
  - Requires Intel VT-d with QI + Device-TLB, an ATS-capable PCIe endpoint (no RMRR under default `CONFIG_IOMMU_QUARANTINE_BASIC=y`), non-default Xen boot option `ats=1`, driver domain shutdown/crash into `dom_io` quarantine, and subsequent dom0 `PHYSDEVOP_pci_device_remove` while the device still responds to PCI config reads (e.g. sysfs PCI remove or SR-IOV VF disable; if the device was physically yanked and returns `0xffffffff`, `pci_find_ext_capability()` returns `0` and avoids the second call).
  - Under Qubes OS defaults (`ats=false`), `ats_device()` returns `0` at line 49 and this path is unreachable.

- **Decisive observation for a lab test:**
  - On an Intel VT-d system booted with `ats=1` and default `CONFIG_IOMMU_QUARANTINE_BASIC=y`, assign a non-RMRR ATS-capable PCIe endpoint (or SR-IOV VF) to a guest, destroy/shut down the guest so the device moves to `dom_io` quarantine (calling `disable_ats_device()` once), and then remove the device from dom0 (`echo 1 > /sys/bus/pci/devices/<sbdf>/remove` or disable SR-IOV VFs so `PHYSDEVOP_pci_device_remove` runs while config space is readable); observe an immediate Xen page fault dereferencing `LIST_POISON1`/`LIST_POISON2` inside `disable_ats_device()` <- `domain_context_unmap()`.

- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (`119f9b8f47`, `4.23-unstable`): `git log -n 5 -L 1460,1485:xen/drivers/passthrough/vtd/iommu.c` shows `ats_device()` moved to `vtd/iommu.c:1460-1485` (`f3759045b0`, `c1f0c43262`), `domain_context_unmap_one()` still returns `0` on `!context_present(*context)`, and `domain_context_unmap()` (`vtd/iommu.c:1970-1971`) still gates `disable_ats_device(pdev)` solely on `ats_device(pdev, drhd) > 0`; **unfixed upstream**.
  - `xsa-history.tsv`: no XSAs listed for `xen/drivers/passthrough/vtd/x86/ats.c`.
  - Tracker `/srv/qubes-lab/tracker`: **related to / extends `X44-0159-03`** (`work/XF44-0159/FINDINGS.md:156`), which flagged double `disable_ats_device()` via `iommu_dev_iotlb_flush_timeout()` + `domain_context_unmap()`. However, `work/XF44-0161/LEDGER.tsv:8` later showed `iommu_dev_iotlb_flush_timeout()` is dead code after XSA-373; the quarantine-then-`pci_remove_device()` path above is a live, deterministic trigger in `ats_device()` + `domain_context_unmap()` that does not depend on `-ETIMEDOUT`.

- **Other tree (`r44`):**
  - Yes. `r44` has the same `ats_device()` capability-only check in `xen/drivers/passthrough/vtd/iommu.c:1460-1485` and the same `domain_context_unmap()` caller at `vtd/iommu.c:1970-1971` (with `domain_context_unmap_one()` returning `0` on `!context_present`).

- **Variants:**
  - `xenidx.py similar r43:xen/drivers/passthrough/vtd/x86/ats.c:ats_device -k 12` and `xenidx.py query --tree r43 "disable ATS device without checking if ATS is enabled or linked on list" -k 10`:
    - Checked `xen/drivers/passthrough/amd/pci_amd_iommu.c:amd_iommu_disable_domain_device` (`421-423`): checks `pci_ats_device(...) && pci_ats_enabled(...)`, which avoids double-disable after `disable_ats_device()` clears `ATS_ENABLE`, but still lacks `use_ats()`/`cap_pos` and `devfn == pdev->devfn` checks (tracked as `X44-0158-03`).
    - Checked `xen/drivers/passthrough/ats.c:disable_ats_device` (`70-84`): unconditionally executes `BUG_ON(!pdev->ats.cap_pos)` and `list_del(&pdev->ats.list)` without clearing `cap_pos` or checking list membership (tracked as `X44-0159-03`).

- **Optional features / parameters and Qubes defaults:**
  - `ats` (`xen/drivers/passthrough/ats.c:21-22`): default `false`, not set by Qubes (`qubes-anaconda/qubesos.conf:56`, `qubes-vmm-xen/xen.spec.in:779,783`). Guest cannot change it.
  - `iommu_quarantine` (`xen/.config`: `CONFIG_IOMMU_QUARANTINE_BASIC=y`): default `IOMMU_quarantine_basic`, which enables `dom_io` (`is_iommu_enabled(dom_io) == true`) while setting `pgd_maddr = 0` (`QUARANTINE_SKIP`) for non-RMRR devices. Guest cannot change it.

- **Ratings:**
  - `defect: high` — Deterministic hypervisor crash (`LIST_POISON` dereference or `BUG_ON`) on standard device lifecycle (`dom0` -> guest -> basic quarantine -> PCI remove) when `ats=1`.
  - `trigger under Qubes defaults: low` — Unreachable under Qubes defaults (`ats=false`), and the second unmap step requires dom0 `PHYSDEVOP_pci_device_remove` while the quarantined device still answers PCI config reads.

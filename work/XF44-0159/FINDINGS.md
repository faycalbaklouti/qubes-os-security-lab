# Findings for Chunk X44-0159

Chunk scope (`r44`): `xen/drivers/passthrough/ats.c:1-82`, `xen/drivers/passthrough/ats.h:1-52`, `xen/drivers/passthrough/iommu.c:1-766`, `xen/drivers/passthrough/msi.c:1-101`.

Note on `scope.tsv` reachability: `scope.tsv` lists `iommu.c` as reachable via PCI passthrough to `sys-net`/`sys-usb` and stub domains. Code review shows that any unprivileged PVH or HVM AppVM without PCI passthrough directly reaches `iommu_do_domctl()` (`iommu.c:628`) via `XEN_DOMCTL_get_device_group` and `iommu_get_reserved_device_memory()` (`iommu.c:678`) via `XENMEM_reserved_device_memory_map`. Conversely, `ats.c` and `ats.h` are gated off by `ats_enabled = false` under Qubes defaults, and `msi.c` is only invoked from dom0/boot PCI management and debug keyhandler paths.

---

## LEAD X44-0159-01 | xen/drivers/passthrough/iommu.c:634 | iommu_do_domctl() checks is_iommu_enabled(d) before xsm_get_device_group(), leaking live non-IOMMU domids and per-domain IOMMU status

- **Path from attacker to line:**
  1. Unprivileged guest (PVH, HVM, PV64 stub domain, or driver domain) invokes `__HYPERVISOR_domctl` (enabled for all domain types in `xen/include/hypercall-defs.c:278`).
  2. `do_domctl()` (`xen/common/domctl.c:315-374`) copies `struct xen_domctl` from guest (`domctl.c:322`), verifies `op->interface_version == XEN_DOMCTL_INTERFACE_VERSION` (`domctl.c:325-327`), and resolves `d = rcu_lock_domain_by_id(op->domain)` (`domctl.c:370`). If `!d`, `domctl.c:372` returns `-EPERM` to non-control domains specifically to hide `-ESRCH`.
  3. Before calling `xsm_domctl(XSM_PRIV, d, op)` at `domctl.c:550`, `do_domctl()` dispatches `case XEN_DOMCTL_get_device_group:` (`domctl.c:531-533`) directly to `iommu_do_domctl(op, d, u_domctl)`.
  4. `iommu_do_domctl()` (`xen/drivers/passthrough/iommu.c:628-639`) executes `if ( !(d ? is_iommu_enabled(d) : iommu_enabled) ) return -EOPNOTSUPP;` at `iommu.c:634-635` **before** calling `iommu_do_pci_domctl()` (`iommu.c:638`), where `xsm_get_device_group(XSM_PRIV, ...)` runs at `xen/drivers/passthrough/pci.c:1776`.

- **Attacker-controlled inputs and what goes wrong:**
  The unprivileged guest controls `op->domain` (arbitrary `domid_t`), `op->cmd = XEN_DOMCTL_get_device_group`, and `op->interface_version`.
  ```c
  /* xen/common/domctl.c:369-373 */
    default:
        d = rcu_lock_domain_by_id(op->domain);
        if ( !d )
            return is_control_domain(current->domain) ? -ESRCH : -EPERM;
        break;

  /* xen/common/domctl.c:531-533 */
    case XEN_DOMCTL_get_device_group:
        ret = iommu_do_domctl(op, d, u_domctl);
        goto domctl_out_unlock_rcuonly;

  /* xen/drivers/passthrough/iommu.c:628-639 */
  int iommu_do_domctl(
      struct xen_domctl *domctl, struct domain *d,
      XEN_GUEST_HANDLE_PARAM(xen_domctl_t) u_domctl)
  {
      int ret = -ENODEV;

      if ( !(d ? is_iommu_enabled(d) : iommu_enabled) )
          return -EOPNOTSUPP;

  #ifdef CONFIG_HAS_PCI
      ret = iommu_do_pci_domctl(domctl, d, u_domctl);
  #endif
  ```
  Consequences:
  1. `shown`: For every existing domain `d` whose `XEN_DOMCTL_CDF_iommu` bit is unset (all standard Qubes AppVMs, DispVMs, `sys-firewall`, `sys-whonix`, and stub domains), `iommu.c:635` returns `-EOPNOTSUPP` before `xsm_get_device_group()` at `pci.c:1776` can return `-EPERM`, whereas non-existent `domid`s return `-EPERM` at `domctl.c:372`. This defeats `domctl.c:372`'s anti-enumeration guard and lets any unprivileged qube enumerate all live non-passthrough `domid`s on the host and distinguish IOMMU-disabled domains (`-EOPNOTSUPP`) from IOMMU-enabled or absent `domid`s (`-EPERM`).
  2. `inferred`: Repeated polling of `domid`s reveals qube start/stop events and disposable VM activity across the host (cross-qube metadata / activity leak and covert signaling channel).

- **Preconditions under Qubes defaults:**
  Any unprivileged PVH, HVM, or PV64 guest under default Qubes OS (`CONFIG_XSM` unset / dummy XSM policy, `CONFIG_HAS_PASSTHROUGH=y`, `CONFIG_HAS_PCI=y`). No PCI passthrough, no stub domain privileges, and no non-default Xen options are required. `XEN_DOMCTL_INTERFACE_VERSION` is a public header constant (and mismatch returns `-EACCES` at `domctl.c:327`). Nothing required to reach this defect remained unestablished.

- **Decisive observation for lab verification:**
  From an unprivileged PVH AppVM on a default Qubes OS host with at least one other running non-PCI AppVM (domid `A`), one PCI-passthrough driver domain such as `sys-net` (domid `B`), and an unused domid `C`, invoke `HYPERVISOR_domctl` with `cmd = XEN_DOMCTL_get_device_group` and `interface_version = XEN_DOMCTL_INTERFACE_VERSION`: observe `-EOPNOTSUPP` (`-95`) for domid `A`, and `-EPERM` (`-1`) for domids `B` and `C`. After starting a new AppVM or DispVM (domid `D`), observe domid `D` change from `-EPERM` to `-EOPNOTSUPP`.

- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (`119f9b8f47`, `4.23-dev-636`): `xen/drivers/passthrough/iommu.c:628-647` is identical (`git log -n 2 -L 628,647:xen/drivers/passthrough/iommu.c` shows latest commit `215fd869b2 xen: Split HAS_DEVICE_TREE in two`; bug unfixed upstream).
  - `xsa-history.tsv`: none of `XSA-36`, `XSA-80`, `XSA-207`, `XSA-302`, `XSA-306`, or `XSA-400` addresses pre-XSM checks in `iommu_do_domctl()`.
  - Tracker `/srv/qubes-lab/tracker`: **duplicate of prior wave findings** — already recorded in `work/XF44-0018/FINDINGS.md:15,44`, `work/XF44-0005/FINDINGS.md:429,527`, and `work/XV-001B/VARIANTS.md:7,17` (`LEAD V-001B-01`).

- **Comparison with `r43`:**
  Present with identical logic in `r43` (`xen/drivers/passthrough/iommu.c:627-646`; only difference is `#ifdef CONFIG_HAS_DEVICE_TREE` vs `CONFIG_HAS_DEVICE_TREE_DISCOVERY`).

- **Variants:**
  - `xenidx.py similar r44:xen/drivers/passthrough/iommu.c:iommu_do_domctl -k 10`: checked `do_domctl` (`common/domctl.c:315-965`), `iommu_do_pci_domctl` (`pci.c:1758-1882`), and `arch_do_domctl` (`arch/x86/domctl.c:209-1446`). In `do_domctl()`, `XEN_DOMCTL_set_target` (`domctl.c:490-512`), `XEN_DOMCTL_iomem_permission` (`domctl.c:399-410`), and `XEN_DOMCTL_vm_event_op` (`domctl.c:514-527`) also execute domain/parameter checks before XSM (covered by `XF44-0018` / `XV-001B-01`). `assign_device`/`test_assign_device`/`deassign_device` (`domctl.c:921-925`) are behind `xsm_domctl(XSM_PRIV, d, op)` at `domctl.c:550` and do not share the bug.
  - `xenidx.py query --tree r44 "domctl checks domain property or iommu enabled before xsm security check" -k 10`: top hits were `iommu_do_domctl`, `xsm_domctl`, `is_iommu_enabled`, and `check_hwdom_reqs`; no other pre-XSM checks exist inside chunk `X44-0159`.

- **Optional features / Qubes defaults:**
  - `CONFIG_HAS_PASSTHROUGH=y`, `CONFIG_HAS_PCI=y`, `CONFIG_XSM` unset (`r44/xen/.config`); guest cannot change.
  - Per-domain `XEN_DOMCTL_CDF_iommu`: set by `tools/libs/light/libxl_create.c:691-692,1220-1231` only when `d_config->num_pcidevs || d_config->num_dtdevs` (`LIBXL_PASSTHROUGH_DEFAULT` resolves to `LIBXL_PASSTHROUGH_DISABLED` for non-PCI qubes); guest cannot change.

- **Ratings:**
  - `defect: high` — straight-line check ordering in `iommu_do_domctl()` directly contradicts `domctl.c:372`'s non-control-domain anti-enumeration behavior by returning `-EOPNOTSUPP` prior to `xsm_get_device_group()`.
  - `trigger under Qubes defaults: high` — any unprivileged PVH or HVM qube reaches the exact line under stock Qubes OS defaults with zero special preconditions.

---

## LEAD X44-0159-02 | xen/drivers/passthrough/iommu.c:678 | iommu_get_reserved_device_memory() via XENMEM_reserved_device_memory_map has no XSM check, exposing host RMRR/IVRS ranges and reaching AMD 65536-BDF pcidevs_lock loop

- **Path from attacker to line:**
  1. Unprivileged guest (PVH, HVM, 32-bit HVM compat, PV64 stub domain, or driver domain) invokes `__HYPERVISOR_memory_op` with `cmd = XENMEM_reserved_device_memory_map` (27).
  2. `do_memory_op()` (`xen/common/memory.c:1995-2020`) or `compat_memory_op()` (`xen/common/compat/memory.c:382-407`) copies `struct xen_reserved_device_memory_map` from guest, verifies `guest_handle_okay`/`compat_handle_okay` and `!(flags & ~XENMEM_RDM_ALL)`, and calls `iommu_get_reserved_device_memory(get_reserved_device_memory, &grdm)` (`common/memory.c:2010`, `common/compat/memory.c:397`) with **no** `xsm_*` or privilege check.
  3. `iommu_get_reserved_device_memory()` (`xen/drivers/passthrough/iommu.c:678-690`) performs no privilege check and dispatches directly to `ops->get_reserved_device_memory(func, ctxt)`: `intel_iommu_get_reserved_device_memory()` (`vtd/dmar.c:1155`) on Intel VT-d or `amd_iommu_get_reserved_device_memory()` (`amd/iommu_map.c:694`) on AMD-Vi.

- **Attacker-controlled inputs and what goes wrong:**
  The unprivileged guest controls `grdm.map.flags` (`0` or `XENMEM_RDM_ALL`), `grdm.map.dev.pci` (`seg`, `bus`, `devfn`), `grdm.map.nr_entries`, and `grdm.map.buffer`.
  ```c
  /* xen/common/memory.c:1995-2011 */
    case XENMEM_reserved_device_memory_map:
    {
        struct get_reserved_device_memory grdm;

        if ( unlikely(start_extent) )
            return -EINVAL;

        if ( copy_from_guest(&grdm.map, arg, 1) ||
             !guest_handle_okay(grdm.map.buffer, grdm.map.nr_entries) )
            return -EFAULT;

        if ( grdm.map.flags & ~XENMEM_RDM_ALL )
            return -EINVAL;

        grdm.used_entries = 0;
        rc = iommu_get_reserved_device_memory(get_reserved_device_memory,
                                              &grdm);

  /* xen/drivers/passthrough/iommu.c:678-690 */
  int iommu_get_reserved_device_memory(iommu_grdm_t *func, void *ctxt)
  {
      const struct iommu_ops *ops;

      if ( !iommu_enabled )
          return 0;

      ops = iommu_get_ops();
      if ( !ops->get_reserved_device_memory )
          return 0;

      return iommu_call(ops, get_reserved_device_memory, func, ctxt);
  }
  ```
  Although `xen/include/public/memory.h:581-584` documents this hypercall as for the toolstack (`tools/libs/light/libxl_dm.c:393,405` is the only caller in the entire Xen tree), neither `do_memory_op()`/`compat_memory_op()` nor `iommu_get_reserved_device_memory()` restricts callers.
  Consequences:
  1. `shown`: Any unprivileged qube can enumerate all host ACPI DMAR RMRR (Intel) or IVRS unity-map / exclusion (AMD) physical PFN ranges (`start_pfn`, `nr_pages`) using `XENMEM_RDM_ALL`, and can probe individual host PCI `seg:bus:devfn` addresses (`flags = 0`) to discover which physical host PCI devices have RMRR/IVRS reservations (host physical memory layout and hardware topology disclosure).
  2. `shown`: On AMD IOMMU hosts, every call enters `amd_iommu_get_reserved_device_memory()` (`xen/drivers/passthrough/amd/iommu_map.c:702-723`), which runs a non-preemptible loop `for ( bdf = 0; bdf < ivrs_bdf_entries; ++bdf )` (up to 65,536 iterations; `start_extent != 0` is rejected at `memory.c:1999`), acquiring and releasing the global `pcidevs_lock()` on every BDF whose `ivrs_mappings[bdf].iommu` is NULL (`amd/iommu_map.c:715-717`) and calling `pci_get_pdev(NULL, sbdf)` (which walks `pseg->alldevs_list`).
  3. `inferred`: On AMD hosts with many unmapped BDFs in `[0, ivrs_bdf_entries)`, repeated concurrent calls from an unprivileged qube can induce severe pCPU hogging and global `pcidevs_lock()` contention affecting dom0 PCI/IOMMU operations (latency/DoS).

- **Preconditions under Qubes defaults:**
  Any unprivileged PVH, HVM (64-bit or 32-bit), or PV64 guest on a default Qubes OS host with IOMMU enabled (`iommu_enable = 1` default in `iommu.c:32`, `CONFIG_HAS_PASSTHROUGH=y`, `CONFIG_XSM` unset). The AMD `pcidevs_lock()` loop applies specifically on AMD-Vi hosts (`amd1bm` / AMD Ryzen Qubes systems) where `ivrs_bdf_entries` is large and some BDFs lack `ivrs_mappings[bdf].iommu`; the exact `ivrs_bdf_entries` count and unmapped-BDF ratio on a given AMD board are platform-dependent and not statically established here.

- **Decisive observation for lab verification:**
  From an unprivileged PVH AppVM, call `HYPERVISOR_memory_op(XENMEM_reserved_device_memory_map, ...)` with `flags = XENMEM_RDM_ALL` and `nr_entries = 64`: observe `rc == 0` with host RMRR/IVRS `start_pfn`/`nr_pages` entries populated (matching dom0's ACPI DMAR/IVRS tables). On an AMD host, measure single-hypercall execution duration and `pcidevs_lock` contention under repeated calls from an unprivileged qube.

- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (`119f9b8f47`, `4.23-dev-636`): `xen/drivers/passthrough/iommu.c:678-690`, `xen/common/memory.c:1995-2020`, and `xen/drivers/passthrough/amd/iommu_map.c:694-768` are unchanged (`git log -n 2 -L 678,690:xen/drivers/passthrough/iommu.c` shows `f66e3d6afc IOMMU/x86: switch to alternatives-call patching in further instances`; unfixed upstream).
  - `xsa-history.tsv`: no XSA on `iommu.c` covers `iommu_get_reserved_device_memory()` or `XENMEM_reserved_device_memory_map`.
  - Tracker `/srv/qubes-lab/tracker`: **partial duplicate** — `work/EXP-U19/covered-clean.md:73` and `work/XF44-0007/CHECKLIST.md:79` noted the missing XSM check for static RMRR/IVMD PFN disclosure, but neither noted the unprivileged AMD non-preemptible 65,536-iteration `pcidevs_lock()` loop reachable through `iommu_get_reserved_device_memory()`.

- **Comparison with `r43`:**
  Present with identical logic in `r43` (`xen/drivers/passthrough/iommu.c:677-689`; `r43` `amd/iommu_map.c:708-782` has the same `for ( bdf = 0; bdf < ivrs_bdf_entries; ++bdf )` + `pcidevs_lock()` loop).

- **Variants:**
  - `xenidx.py similar r44:xen/drivers/passthrough/iommu.c:iommu_get_reserved_device_memory -k 10`: checked `intel_iommu_get_reserved_device_memory` (`vtd/dmar.c:1155-1181` — iterates only ACPI RMRR units, bounded and lock-free), `amd_iommu_get_reserved_device_memory` (`amd/iommu_map.c:694-768` — unbounded up to 65,536 BDFs with `pcidevs_lock()` per unmapped BDF, noted above), `get_reserved_device_memory` (`common/memory.c:1227-1254` and `common/compat/memory.c:27-54` — both lack XSM checks), `iommu_get_extra_reserved_device_memory` (`iommu.c:727-757` — `__init` boot-only, unreachable), `libxl__xc_device_get_rdm` (`tools/libs/light/libxl_dm.c:379-417` — confirms toolstack-only intended use).
  - `xenidx.py query --tree r44 "memory_op hypercall enumerating host reserved device memory without xsm check" -k 10`: returned the same `memory.c` / `compat/memory.c` / `iommu.c` / `vtd/dmar.c` / `amd/iommu_map.c` chain and `hvm_memory_op` (`arch/x86/hvm/hypercall.c:22-38`, which does not block `XENMEM_reserved_device_memory_map`).

- **Optional features / Qubes defaults:**
  - `iommu_enable = 1` default (`xen/drivers/passthrough/iommu.c:32`); `CONFIG_HAS_PASSTHROUGH=y`, `CONFIG_XSM` unset (`r44/xen/.config`); guest cannot change.
  - AMD-Vi (`amd_iommu_get_reserved_device_memory`) applies on AMD hardware; Intel VT-d (`intel_iommu_get_reserved_device_memory`) applies on Intel hardware; guest cannot change.

- **Ratings:**
  - `defect: medium` — missing XSM/privilege gate on a toolstack-only hypercall exposes host firmware RMRR/IVRS topology and lets unprivileged guests invoke an unpreempted AMD 65,536-BDF `pcidevs_lock()` loop.
  - `trigger under Qubes defaults: high` — any unprivileged PVH or HVM qube reaches `iommu_get_reserved_device_memory()` directly under default Qubes OS settings (with the `pcidevs_lock` loop specific to AMD hosts).

---

## LEAD X44-0159-03 | xen/drivers/passthrough/ats.c:78 | disable_ats_device() calls list_del() without clearing ats.cap_pos or checking membership, causing LIST_POISON dereference on repeat disable or concurrent timeout

- **Path from attacker to line:**
  1. **Path A (VT-d timeout followed by domain teardown):** A driver domain (`sys-net`/`sys-usb`) with an ATS-capable PCIe endpoint on an Intel VT-d host booted with `ats=1` triggers an IOTLB flush (e.g., via `XENMEM_decrease_reservation` or grant unmap -> `iommu_legacy_unmap()` -> `iommu_iotlb_flush()` -> `iommu_flush_iotlb()` -> `dev_invalidate_iotlb()` at `xen/drivers/passthrough/vtd/qinval.c:333` -> `qinval_device_iotlb_sync()` -> `invalidate_sync()` at `vtd/qinval.c:230`). If the passthrough device fails to acknowledge the Device-IOTLB invalidation within `iommu_dev_iotlb_timeout` (`rc == -ETIMEDOUT && !pdev->broken`), `vtd/qinval.c:241` calls `iommu_dev_iotlb_flush_timeout(d, pdev)` (`xen/drivers/passthrough/pci.c:1734`).
  2. `iommu_dev_iotlb_flush_timeout()` (`pci.c:1736-1755`) acquires `pcidevs_lock()`, calls `disable_ats_device(pdev)` (`pci.c:1738` -> `ats.c:68`), sets `pdev->broken = true`, and calls `domain_crash(d)` (`pci.c:1753`).
  3. On domain teardown, `pci_release_devices(d)` -> `deassign_device()` (`pci.c:894`) -> `reassign_device_ownership(d, dom_io, ...)` (`vtd/iommu.c:2794`, taking the `QUARANTINE_SKIP` branch under Qubes's `CONFIG_IOMMU_QUARANTINE_BASIC=y`) -> `domain_context_unmap()` (`vtd/iommu.c:1970-1971`) tests `ats_device(pdev, drhd) > 0` (which checks capability presence, not whether ATS is still enabled/linked) and calls `disable_ats_device(pdev)` (`ats.c:68`) a **second time**.
  4. **Path B (concurrent timeout race across 2 vCPUs):** Two vCPUs in the driver domain issue concurrent IOTLB flushes; `vtd/qinval.c:230` checks `!pdev->broken` without `pcidevs_lock()`, so both enter `iommu_dev_iotlb_flush_timeout()` -> `disable_ats_device(pdev)` (`pci.c:1738` runs even before checking `pdev->broken` or `d != pdev->domain`).
  5. **Path C (unlocked list traversal vs `list_del`):** `dev_invalidate_iotlb()` (`vtd/qinval.c:333`) walks `&iommu->ats_devices` with `list_for_each_entry_safe()` without holding `pcidevs_lock()`, concurrently with `disable_ats_device()` calling `list_del(&pdev->ats.list)` under `pcidevs_lock()`.

- **Attacker-controlled inputs and what goes wrong:**
  When `ats=1` is active, a driver domain with an ATS-capable PCIe device can cause Device-IOTLB invalidation timeouts (by placing the device in reset/D3/wedged state or via compromised device firmware) and trigger concurrent IOTLB flushes via memory/grant hypercalls.
  ```c
  /* xen/drivers/passthrough/ats.c:68-82 */
  void disable_ats_device(struct pci_dev *pdev)
  {
      uint16_t value;

      BUG_ON(!pdev->ats.cap_pos);

      value = pci_conf_read16(pdev->sbdf, pdev->ats.cap_pos + ATS_REG_CTL);
      value &= ~ATS_ENABLE;
      pci_conf_write16(pdev->sbdf, pdev->ats.cap_pos + ATS_REG_CTL, value);

      list_del(&pdev->ats.list);

      if ( iommu_verbose )
          dprintk(XENLOG_INFO, "%pp: ATS is disabled\n", &pdev->sbdf);
  }
  ```
  ```c
  /* xen/drivers/passthrough/vtd/iommu.c:1969-1971 */
        ret = domain_context_unmap_one(domain, iommu, bus, devfn);
        if ( !ret && devfn == pdev->devfn && ats_device(pdev, drhd) > 0 )
            disable_ats_device(pdev);

  /* xen/drivers/passthrough/pci.c:1734-1748 */
  void iommu_dev_iotlb_flush_timeout(struct domain *d, struct pci_dev *pdev)
  {
      pcidevs_lock();

      disable_ats_device(pdev);

      ASSERT(pdev->domain);
      if ( d != pdev->domain )
      ...
      pdev->broken = true;
  ```
  Consequences:
  1. `shown`: On the first `disable_ats_device(pdev)` call, `list_del(&pdev->ats.list)` (`xen/include/xen/list.h:181-188`) writes `LIST_POISON1` into `pdev->ats.list.next` and `LIST_POISON2` into `pdev->ats.list.prev`, while `pdev->ats.cap_pos` remains non-zero. On the second call (Path A via `domain_context_unmap()` after `domain_crash(d)`, or Path B via concurrent timeout), `BUG_ON(!pdev->ats.cap_pos)` passes and `list_del(&pdev->ats.list)` executes `__list_del(entry->prev, entry->next)` on `LIST_POISON1`/`LIST_POISON2`, triggering a hypervisor page fault / `#GP` and crashing the Xen host.
  2. `shown`: If `domain_context_unmap()` (`vtd/iommu.c:1971`) is reached on an ATS-capable device whose `enable_ats_device()` was never called (for example, an error path in `domain_context_mapping()` before `enable_ats_device()`), `pdev->ats.cap_pos` is `0` and `ats.c:72` `BUG_ON(!pdev->ats.cap_pos)` crashes the host.
  3. `shown`: In Path C, concurrent `list_del(&pdev->ats.list)` writes `LIST_POISON1` into `pdev->ats.list.next` while another CPU traverses `&iommu->ats_devices` without `pcidevs_lock()` in `dev_invalidate_iotlb()` (`vtd/qinval.c:333`), risking poison-pointer traversal and host crash if `temp` is concurrently unlinked.

- **Preconditions under Qubes defaults:**
  Requires non-default Xen boot command-line option `ats=1` (`ats_enabled = true`), an Intel VT-d host with Queued Invalidation and Device-IOTLB support (`ecap_dev_iotlb` + ATSR/RCiEP), and an ATS-capable PCIe endpoint assigned to a driver domain. Under default Qubes OS, `ats_enabled` is `false`, so `disable_ats_device()` is unreachable.

- **Decisive observation for lab verification:**
  On an Intel VT-d host booted with `ats=1` and an ATS-capable PCIe endpoint assigned to a non-dom0 domain under `CONFIG_IOMMU_QUARANTINE_BASIC=y`, induce a single Device-IOTLB invalidation timeout so `iommu_dev_iotlb_flush_timeout()` crashes the domain; observe a Xen hypervisor `#PF`/`#GP` crash inside `disable_ats_device()` (`list_del` on `LIST_POISON1`/`LIST_POISON2`) when domain teardown executes `domain_context_unmap()`.

- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (`119f9b8f47`, `4.23-dev-636`): `xen/drivers/passthrough/ats.c:68-82` is identical (`git log -n 2 -L 68,82:xen/drivers/passthrough/ats.c` shows latest commit `31bebd739b PCI/ATS: tidy {en,dis}able_ats_device() a little`; unfixed upstream).
  - `xsa-history.tsv`: no XSAs listed for `xen/drivers/passthrough/ats.c`.
  - Tracker `/srv/qubes-lab/tracker`: zero hits for `disable_ats_device` (not previously reported).

- **Comparison with `r43`:**
  Present with identical logic in `r43` (`xen/drivers/passthrough/ats.c:70-84`; only `u32 value` vs `uint16_t value` differs).

- **Variants:**
  - `xenidx.py similar r44:xen/drivers/passthrough/ats.c:disable_ats_device -k 10`: checked `enable_ats_device` (`ats.c:24-66` — separate lead `X44-0159-05`), `pci_ats_enabled` (`ats.h:30-41` — separate lead `X44-0159-04`), `amd_iommu_disable_domain_device` (`pci_amd_iommu.c:406-460` — guards with `pci_ats_device(pdev) && pci_ats_enabled(pdev)`, which avoids double `list_del` when hardware cleared `ATS_ENABLE` but instead leaks `pdev` on `iommu->ats_devices` if the device was reset before disable), and `pci_check_disable_device` (`pci.c:1181-1207` — no list mutation, clean).
  - `xenidx.py query --tree r44 "list_del without checking membership or clearing position" -k 10`: returned `list.h:list_del`, `mm.h:page_list_del`, and `libxl_device.c` helpers; no other `list_del` defect in chunk `X44-0159`.

- **Optional features / Qubes defaults:**
  - `ats` Xen boot parameter (`xen/drivers/passthrough/ats.c:21-22`): defaults to `false` (`docs/misc/xen-command-line.pandoc:222-231` warns against enabling it); `qubes-vmm-xen/xen.spec.in:779,783` does not add `ats=1` to `GRUB_CMDLINE_XEN_DEFAULT`. Guest cannot change it.
  - `CONFIG_IOMMU_QUARANTINE_BASIC=y` (`r44/xen/.config`): Qubes default (`iommu_quarantine = 1`); guest cannot change it.

- **Ratings:**
  - `defect: high` — guaranteed hypervisor crash (`LIST_POISON` dereference in `list_del`) on VT-d teardown following any Device-IOTLB timeout, plus unlocked list traversal race and `BUG_ON(!pdev->ats.cap_pos)`.
  - `trigger under Qubes defaults: low` — completely gated off by `ats_enabled = false` under Qubes OS defaults (requires non-default Xen boot option `ats=1`).

---

## LEAD X44-0159-04 | xen/drivers/passthrough/ats.h:36 | pci_ats_enabled() executes BUG_ON(!pos), crashing Xen on AMD IOTLB flush for any non-ATS or unresponsive PCI device, and misreads 0xffff as enabled

- **Path from attacker to line:**
  1. On an AMD-Vi host booted with `ats=1`, any domain with a passed-through PCI device (e.g., `sys-net` or `sys-usb`), or dom0 itself, triggers an IOMMU page flush (e.g., guest memory/grant/p2m operation -> `iommu_legacy_map()`/`iommu_legacy_unmap()` -> `iommu_iotlb_flush()` -> `amd_iommu_flush_iotlb_pages()` -> `amd_iommu_flush_pages()` -> `_amd_iommu_flush_pages()` at `xen/drivers/passthrough/amd/iommu_cmd.c:330`).
  2. `_amd_iommu_flush_pages()` (`amd/iommu_cmd.c:343-345`) checks `if ( ats_enabled )` and calls `amd_iommu_flush_all_iotlbs(d, daddr, order)` (`amd/iommu_cmd.c:312-327`).
  3. `amd_iommu_flush_all_iotlbs()` loops `for_each_pdev( d, pdev )` over **every** PCI device assigned to `d` and calls `amd_iommu_flush_iotlb(devfn, pdev, daddr, order)` (`amd/iommu_cmd.c:322`).
  4. `amd_iommu_flush_iotlb()` (`amd/iommu_cmd.c:285-289`) checks `if ( !ats_enabled ) return;` and immediately calls `if ( !pci_ats_enabled(pdev) ) return;` **without** checking `pci_ats_device(pdev)` first.
  5. `pci_ats_enabled()` (`xen/drivers/passthrough/ats.h:30-41`) runs `pos = pci_find_ext_capability(pdev, PCI_EXT_CAP_ID_ATS);` and `BUG_ON(!pos);` at `ats.h:36`.

- **Attacker-controlled inputs and what goes wrong:**
  When `ats=1` is active on an AMD host, a driver domain triggers IOMMU flushes via ordinary memory/grant operations, and also controls the PCIe state (D3cold/reset/link state) of its passed-through device.
  ```c
  /* xen/drivers/passthrough/amd/iommu_cmd.c:279-289 */
  void amd_iommu_flush_iotlb(u8 devfn, const struct pci_dev *pdev,
                             daddr_t daddr, unsigned int order)
  {
      ...
      if ( !ats_enabled )
          return;

      if ( !pci_ats_enabled(pdev) )
          return;

  /* xen/drivers/passthrough/ats.h:30-41 */
  static inline int pci_ats_enabled(const struct pci_dev *pdev)
  {
      u32 value;
      int pos;

      pos = pci_find_ext_capability(pdev, PCI_EXT_CAP_ID_ATS);
      BUG_ON(!pos);

      value = pci_conf_read16(pdev->sbdf, pos + ATS_REG_CTL);

      return value & ATS_ENABLE;
  }
  ```
  Consequences:
  1. `shown`: For **any** PCI/PCIe device in `d` (or in `dom0`/`dom_xen` via `amd/iommu_cmd.c:352`) that lacks an ATS extended capability (or lacks extended config space `pdev->ext_cfg == false`), `pci_find_ext_capability()` returns `0`, and `ats.h:36` `BUG_ON(!pos)` immediately panics the entire Xen host.
  2. `shown`: Even if all devices in `d` support ATS, if a driver domain puts its passed-through PCIe device into D3cold/reset/disconnected state such that PCI config reads return `0xffffffff`, `pci_find_ext_capability()` returns `0` and `ats.h:36` `BUG_ON(!pos)` panics the Xen host.
  3. `shown`: If `pci_find_ext_capability()` succeeds and the subsequent `pci_conf_read16(pdev->sbdf, pos + ATS_REG_CTL)` at `ats.h:38` returns `0xffff` (device unresponsive/disconnected), `0xffff & ATS_ENABLE` (`1 << 15`) evaluates non-zero, falsely reporting ATS as enabled.

- **Preconditions under Qubes defaults:**
  Requires an AMD-Vi host booted with non-default Xen boot option `ats=1`. Under default Qubes OS (`ats_enabled = false`), `amd_iommu_flush_iotlb()` returns at `amd/iommu_cmd.c:286` before calling `pci_ats_enabled()`.

- **Decisive observation for lab verification:**
  Boot an AMD-Vi host with Xen option `ats=1` with any non-ATS PCI device assigned to dom0 or a driver domain and trigger an AMD IOMMU page flush: observe an immediate Xen host panic at `BUG_ON(!pos)` in `pci_ats_enabled()` (`xen/drivers/passthrough/ats.h:36`).

- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (`119f9b8f47`, `4.23-dev-636`): `xen/drivers/passthrough/ats.h:30-41` is identical (`git log -n 2 -L 30,41:xen/drivers/passthrough/ats.h` shows `c1f0c43262 PCI: pass pdev to pci_find_{,next_}ext_capability()`; unfixed upstream).
  - `xsa-history.tsv`: no XSAs listed for `xen/drivers/passthrough/ats.h`.
  - Tracker `/srv/qubes-lab/tracker`: zero hits for `pci_ats_enabled` (not previously reported).

- **Comparison with `r43`:**
  Present with identical logic in `r43` (`xen/drivers/passthrough/ats.h:30-42`; `r43` passed `(seg, bus, devfn)` instead of `pdev`, keeping `BUG_ON(!pos)` and `value & ATS_ENABLE`).

- **Variants:**
  - `xenidx.py similar r44:xen/drivers/passthrough/ats.h:pci_ats_enabled -k 10`: checked `pci_ats_device` (`ats.h:43-49` — no `BUG_ON`, clean), `enable_ats_device` (`ats.c:29` — also has `BUG_ON(!pos)`, see `X44-0159-05`), `disable_ats_device` (`ats.c:72` — `BUG_ON(!pdev->ats.cap_pos)`, see `X44-0159-03`), `pci_enable_acs` (`pci.c:584-612` — properly checks `if (!pos) return;`, clean).
  - `xenidx.py query --tree r44 "pci_find_ext_capability followed by BUG_ON when capability missing" -k 10` plus `grep -rn 'BUG_ON(!pos)'`: found `xen/drivers/passthrough/pci.c:374` inside `alloc_pdev()` (outside chunk `X44-0159`, same TOCTOU pattern for `PCI_CAP_ID_EXP` on `DEV_TYPE_PCIe_ENDPOINT` during dom0/boot `alloc_pdev`).

- **Optional features / Qubes defaults:**
  - `ats` Xen boot parameter (`xen/drivers/passthrough/ats.c:21-22`): defaults to `false`; Qubes does not pass `ats=1` (`qubes-vmm-xen/xen.spec.in:779,783`). Guest cannot change it.

- **Ratings:**
  - `defect: high` — deterministic host panic (`BUG_ON(!pos)`) on AMD systems whenever `ats=1` is enabled and any non-ATS device exists in a flushing domain, plus guest-triggerable via D3cold/reset on ATS devices.
  - `trigger under Qubes defaults: low` — unreachable under Qubes OS defaults because `ats_enabled` defaults to `false`.

---

## LEAD X44-0159-05 | xen/drivers/passthrough/ats.c:35 | enable_ats_device() checks ats_list membership only when ATS_ENABLE is set, causing duplicate list_add() list cycle after device reset/FLR, plus TOCTOU BUG_ON(!pos)

- **Path from attacker to line:**
  1. On a host booted with `ats=1`, `enable_ats_device(pdev, ats_list)` is called at boot or device add (`intel_iommu_enable_device()` at `vtd/iommu.c:2368`, `setup_hwdom_device()` -> `domain_context_mapping()` at `vtd/iommu.c:1759`, or `amd_iommu_setup_domain_device()` at `pci_amd_iommu.c:280`), setting `ATS_ENABLE` in PCIe config space and linking `pdev->ats.list` onto `iommu->ats_devices` (`ats.c:58`).
  2. When dom0/toolstack assigns `pdev` from dom0 to a guest (`assign_device()` -> `reassign_device_ownership(dom0, target, ...)` at `vtd/iommu.c:2779` -> `domain_context_mapping()` at `vtd/iommu.c:1759`), or reassigns `pdev` from a driver domain back to dom0/another domain without an intervening `disable_ats_device()` (which `reassign_device_ownership()` does not call when `!QUARANTINE_SKIP(target, ...)`), `domain_context_mapping()` invokes `enable_ats_device(pdev, &drhd->iommu->ats_devices)` while `pdev` is **already** linked on `ats_list`.
  3. If a Function Level Reset (FLR), secondary bus reset (performed routinely by `pciback`/toolstack before assignment, or triggered by a driver domain owning the device), D3cold->D0 transition, or PCIe config write cleared `ATS_ENABLE` in `ATS_REG_CTL` while `pdev` remained on `ats_list`, `enable_ats_device()` reaches `ats.c:35` with `(value & ATS_ENABLE) == 0`.
  4. On AMD (`pci_amd_iommu.c:277`), `amd_iommu_setup_domain_device()` checks `use_ats(...) && !pci_ats_enabled(pdev)` and calls `enable_ats_device(pdev, &iommu->ats_devices)` under the exact same condition (hardware `ATS_ENABLE` cleared by FLR/reset while `pdev` remained on `iommu->ats_devices`, because `amd_iommu_disable_domain_device()` at `pci_amd_iommu.c:420` also skips `disable_ats_device()` whenever `!pci_ats_enabled(pdev)`!).

- **Attacker-controlled inputs and what goes wrong:**
  A driver domain owning an ATS-capable device (when `ats=1`) can clear `ATS_ENABLE` via device FLR/reset/D3cold or compromised device firmware, or cause config reads to return `0xffffffff` across the TOCTOU window between `ats_device()`/`use_ats()` and `enable_ats_device()`.
  ```c
  /* xen/drivers/passthrough/ats.c:24-66 */
  int enable_ats_device(struct pci_dev *pdev, struct list_head *ats_list)
  {
      uint16_t value;
      unsigned int pos = pci_find_ext_capability(pdev, PCI_EXT_CAP_ID_ATS);

      BUG_ON(!pos);
      ...
      value = pci_conf_read16(pdev->sbdf, pos + ATS_REG_CTL);
      if ( value & ATS_ENABLE )
      {
          const struct pci_dev *other;

          list_for_each_entry ( other, ats_list, ats.list )
              if ( other == pdev )
              {
                  pos = 0;
                  break;
              }
      }
      else
      {
          value |= ATS_ENABLE;
          pci_conf_write16(pdev->sbdf, pos + ATS_REG_CTL, value);
      }

      if ( pos )
      {
          pdev->ats.cap_pos = pos;
          value = pci_conf_read16(pdev->sbdf, pos + ATS_REG_CAP);
          pdev->ats.queue_depth = value & ATS_QUEUE_DEPTH_MASK ?:
                                  ATS_QUEUE_DEPTH_MASK + 1;
          list_add(&pdev->ats.list, ats_list);
      }
  ```
  Consequences:
  1. `shown`: Because duplicate-membership detection (`ats.c:39-44`) only executes inside `if ( value & ATS_ENABLE )`, when `ATS_ENABLE` is `0` the `else` branch leaves `pos` non-zero and `ats.c:58` executes `list_add(&pdev->ats.list, ats_list)` on a `list_head` already linked in `ats_list`. If `pdev` is at the head of `ats_list`, `list_add` creates a self-loop (`pdev->ats.list.next == &pdev->ats.list`); otherwise it creates a cycle / corrupts neighbor links. Subsequent list traversals in `dev_invalidate_iotlb()` (`vtd/qinval.c:333`) or `enable_ats_device()` (`ats.c:39`) loop infinitely, hanging the host until NMI watchdog panic.
  2. `shown`: Between the caller's capability check (`ats_device()` at `vtd/iommu.c:1480` or `use_ats()` at `pci_amd_iommu.c:124`) and `ats.c:27`, if the PCIe device drops off the bus or returns `0xffffffff` (e.g., reset/D3cold), `pci_find_ext_capability()` returns `0` and `ats.c:29` `BUG_ON(!pos)` panics the Xen host.

- **Preconditions under Qubes defaults:**
  Requires non-default Xen boot option `ats=1` and an ATS-capable PCIe endpoint undergoing FLR/reset before or during reassignment (standard during PCI passthrough assignment in Qubes/libxl). Under default Qubes OS, `ats_enabled` is `false` so `enable_ats_device()` is unreachable.

- **Decisive observation for lab verification:**
  On an Intel VT-d host booted with `ats=1` and an ATS-capable PCIe endpoint initially added to dom0 (linked on `drhd->iommu->ats_devices`), issue a PCIe FLR (clearing `ATS_ENABLE` in `ATS_REG_CTL`) and then assign the device to a guest (`XEN_DOMCTL_assign_device`): observe `enable_ats_device()` entering the `else` branch and re-adding `pdev->ats.list` to `ats_list`, causing an infinite loop / host hang on the next `dev_invalidate_iotlb()` or `enable_ats_device()` call.

- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (`119f9b8f47`, `4.23-dev-636`): `xen/drivers/passthrough/ats.c:24-66` is identical (`git log -n 2 -L 34,59:xen/drivers/passthrough/ats.c` shows `31bebd739b PCI/ATS: tidy {en,dis}able_ats_device() a little`; unfixed upstream).
  - `xsa-history.tsv`: no XSAs listed for `xen/drivers/passthrough/ats.c`.
  - Tracker `/srv/qubes-lab/tracker`: zero hits for `enable_ats_device` (not previously reported).

- **Comparison with `r43`:**
  Present with identical logic in `r43` (`xen/drivers/passthrough/ats.c:24-68`; `r43` used two `if` statements `if ( value & ATS_ENABLE )` / `if ( !(value & ATS_ENABLE) )` instead of `if/else`, with the exact same missing membership check when `ATS_ENABLE` is clear).

- **Variants:**
  - `xenidx.py similar r44:xen/drivers/passthrough/ats.c:enable_ats_device -k 10`: checked `disable_ats_device` (`X44-0159-03`), `pci_ats_enabled` (`X44-0159-04`), `ats_device` (`vtd/iommu.c:1460-1485`, read-only), `use_ats` (`pci_amd_iommu.c:117-125`, read-only), `intel_iommu_enable_device` (`vtd/iommu.c:2358-2371`, calls `enable_ats_device`), `pci_enable_acs` (`pci.c:584-612`, checks `!pos` and does no list manipulation).
  - `xenidx.py query --tree r44 "pci_conf_read16 check before list_add to device list" -k 10`: checked `pci_add_device` (`pci.c:665-832`) and `iommu_add_device` (`pci.c:1488-1517`); `alloc_pdev()` checks `alldevs_list` unconditionally before allocating/adding, unlike `enable_ats_device()`.

- **Optional features / Qubes defaults:**
  - `ats` Xen boot parameter (`xen/drivers/passthrough/ats.c:21-22`): defaults to `false`; Qubes does not pass `ats=1` (`qubes-vmm-xen/xen.spec.in:779,783`). Guest cannot change it.

- **Ratings:**
  - `defect: high` — clear linked-list corruption (self-loop / cycle causing host hang) on normal PCIe FLR + assignment lifecycle when `ats=1`, plus `BUG_ON(!pos)` on config-read TOCTOU.
  - `trigger under Qubes defaults: low` — unreachable under Qubes OS defaults because `ats_enabled` defaults to `false`.

---

## LEAD X44-0159-06 | xen/drivers/passthrough/iommu.c:425 | iommu_unmap() passes flags | IOMMUF_order(order) as the order argument to unmap_page(), corrupting level calculation if IOMMUF_preempt is passed

- **Path from attacker to line:**
  1. `iommu_unmap()` (`xen/drivers/passthrough/iommu.c:399-454`) is called by `iommu_legacy_unmap()` (`iommu.c:459`, reachable by guests via grant unmap, PV page-type transitions, and HVM/PVH p2m removal), `iommu_map()` rollback (`iommu.c:364`), and `mark_pv_pt_pages_rdonly()` (`arch/x86/pv/dom0_build.c:80`).
  2. All three current call sites pass `flags = 0`, so the bug is currently latent (no caller passes `IOMMUF_preempt` to `iommu_unmap()` today). If any future or out-of-tree caller uses the documented `IOMMUF_preempt` flag (`xen/include/xen/iommu.h:183-193`, `iommu.c:410,419`), execution reaches `iommu.c:424-425`.

- **Attacker-controlled inputs and what goes wrong:**
  Not triggerable with non-zero `flags` by current callers; defect is in `iommu_unmap()`'s interface to `platform_ops->unmap_page`.
  ```c
  /* xen/include/xen/iommu.h:155,160,349-351 */
  #define IOMMUF_order(n)  ((n) & 0x3f)
  #define IOMMUF_preempt   (1u << 8)
  ...
      int __must_check (*unmap_page)(struct domain *d, dfn_t dfn,
                                     unsigned int order,
                                     unsigned int *flush_flags);

  /* xen/drivers/passthrough/iommu.c:410,419-425 */
      ASSERT(!(flags & ~IOMMUF_preempt));
  ...
          if ( (flags & IOMMUF_preempt) &&
               ((!(++j & 0xfff) && general_preempt_check()) ||
                i > LONG_MAX - (1UL << order)) )
              return i;

          err = iommu_call(hd->platform_ops, unmap_page, d, dfn,
                           flags | IOMMUF_order(order), flush_flags);
  ```
  Consequences:
  1. `shown`: Whereas `map_page` takes `unsigned int flags` and extracts `IOMMUF_order(flags)`, every `unmap_page` backend (`intel_iommu_unmap_page` at `vtd/iommu.c:2192`, `amd_iommu_unmap_page` at `amd/iommu_map.c:486`, `arm_iommu_unmap_page` at `arm/iommu_helpers.c:55`) takes raw `unsigned int order`. Passing `flags | IOMMUF_order(order)` with `flags = IOMMUF_preempt` (`256`) supplies `order = 256 | order >= 256`.
  2. `shown`: In `intel_iommu_unmap_page()` (`vtd/iommu.c:2198,2204`) and `amd_iommu_unmap_page()` (`amd/iommu_map.c:490,497`), `ASSERT((hd->platform_ops->page_sizes >> order) & PAGE_SIZE_4K)` shifts a 64-bit value by `>= 256` (C undefined behavior; fails assertion in debug builds), and `level = (order / 9) + 1` computes `level = 29` (far above page-table depth 3 or 4). In VT-d `addr_to_dma_page_maddr()`, the walk loop `while ( level > target )` skips descending and returns the root page table, after which `address_level_offset(addr, 29)` shifts `addr` by 264 (UB) and clears an unintended root-table PTE.

- **Preconditions under Qubes defaults:**
  Requires a caller passing `IOMMUF_preempt` to `iommu_unmap()`. Exhaustive grep of `\biommu_unmap\b` in `r44/xen/` confirms all 3 existing callers pass `flags = 0`, so this is a latent API bug today.

- **Decisive observation for lab verification:**
  Not applicable to a live guest test without a caller passing `IOMMUF_preempt` to `iommu_unmap()`. In a unit/kernel check, calling `iommu_unmap(d, dfn, 1, IOMMUF_preempt, &flush_flags)` passes `order = 256` into `intel_iommu_unmap_page`/`amd_iommu_unmap_page` instead of `0`.

- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (`119f9b8f47`, `4.23-dev-636`): `xen/drivers/passthrough/iommu.c:424-425` is identical (`git log -n 2 -L 419,426:xen/drivers/passthrough/iommu.c` shows `c519819ff5 iommu: add preemption support to iommu_{un,}map()`; unfixed upstream).
  - `xsa-history.tsv`: no XSA addresses `iommu.c:425`.
  - Tracker `/srv/qubes-lab/tracker`: `work/EXP-U68/covered-clean.md:51` reviewed `iommu_unmap()` only for IOTLB flush behavior and did not note this bug; zero tracker entries report `flags | IOMMUF_order(order)` at `iommu.c:425`.

- **Comparison with `r43`:**
  Present with identical code in `r43` (`xen/drivers/passthrough/iommu.c:426-427`).

- **Variants:**
  - `xenidx.py similar r44:xen/drivers/passthrough/iommu.c:iommu_unmap -k 10`: checked `iommu_map` (`iommu.c:352-353` — `map_page` actually takes `unsigned int flags` and extracts `IOMMUF_order(flags)`, so `iommu_map` is correct), `iommu_legacy_unmap` (`iommu.c:459` — passes `0`), `intel_iommu_unmap_page` (`vtd/iommu.c:2191-2270`), `amd_iommu_unmap_page` (`amd/iommu_map.c:485-550`), and `arm_iommu_unmap_page` (`arm/iommu_helpers.c:54-59` — all three expect `order`, confirming `iommu.c:425` is the sole mismatch).
  - `xenidx.py query --tree r44 "iommu unmap_page passing flags ORed with order" -k 10`: returned the same functions plus `guest_physmap_remove_page` (takes `order` directly, clean); no other occurrence.

- **Optional features / Qubes defaults:**
  No runtime option enables this path because no caller currently passes `IOMMUF_preempt` to `iommu_unmap()`.

- **Ratings:**
  - `defect: high` — unambiguous type/contract mismatch at `iommu.c:425` (`flags | IOMMUF_order(order)` passed to an `unsigned int order` parameter), corrupting page-table level calculation whenever documented `IOMMUF_preempt` support is used.
  - `trigger under Qubes defaults: low` — latent bug; zero current callers pass `IOMMUF_preempt` to `iommu_unmap()`, so no domain can trigger it today.

---

## LEAD X44-0159-07 | xen/drivers/passthrough/msi.c:33 | pdev_msi_init() stores multi_msi_capable(ctrl) without bounding <= 32, allowing reserved QMASK 6/7 (64/128) and causing shift UB in arch/x86/msi.c

- **Path from attacker to line:**
  1. Xen discovers or adds a PCI device via `_scan_pci_devices()` (boot) or dom0 `PHYSDEVOP_pci_device_add` / `PHYSDEVOP_manage_pci_add*` -> `pci_add_device()` (`xen/drivers/passthrough/pci.c:693`) -> `alloc_pdev()` (`pci.c:318`).
  2. `alloc_pdev()` calls `pdev_msi_init(pdev)` (`pci.c:341` -> `xen/drivers/passthrough/msi.c:21-73`).
  3. If the PCI device advertises `PCI_CAP_ID_MSI`, `msi.c:30-33` reads 16-bit MSI Message Control (`ctrl`) and assigns `pdev->msi_maxvec = multi_msi_capable(ctrl);` without validating that `MASK_EXTR(ctrl, PCI_MSI_FLAGS_QMASK) <= 5` (max 32 MSI vectors per PCI spec).
  4. Later, when MSI is enabled or intercepted for that device (`msi_capability_init()` at `xen/arch/x86/msi.c:608,643`, `pci_msi_conf_write_intercept()` at `arch/x86/msi.c:1310`, or vPCI `init_msi()` at `xen/drivers/vpci/msi.c:287`), Xen relies on `pdev->msi_maxvec <= 32`.

- **Attacker-controlled inputs and what goes wrong:**
  A non-compliant or malicious hot-plugged PCIe/Thunderbolt device (or a passed-through PCIe device whose firmware was modified by a compromised driver domain and subsequently re-added by dom0, or a device returning `0xffff` on config read during `pdev_msi_init()`) supplies the 3-bit `PCI_MSI_FLAGS_QMASK` field (`0..7`).
  ```c
  /* xen/arch/x86/include/asm/msi.h:159-160 */
  #define multi_msi_capable(control) \
      (1U << MASK_EXTR(control, PCI_MSI_FLAGS_QMASK))

  /* xen/drivers/passthrough/msi.c:27-34 */
      pos = pci_find_cap_offset(pdev->sbdf, PCI_CAP_ID_MSI);
      if ( pos )
      {
          uint16_t ctrl = pci_conf_read16(pdev->sbdf, msi_control_reg(pos));

          pdev->msi_pos = pos;
          pdev->msi_maxvec = multi_msi_capable(ctrl);
      }

  /* xen/arch/x86/msi.c:642-644 */
          maskbits = pci_conf_read32(dev->sbdf, mpos);
          maskbits |= ~(uint32_t)0 >> (32 - dev->msi_maxvec);
          pci_conf_write32(dev->sbdf, mpos, maskbits);

  /* xen/arch/x86/msi.c:1310 */
          unused = ~(uint32_t)0 >> (32 - pdev->msi_maxvec);

  /* xen/drivers/vpci/msi.c:287 */
      ASSERT(pdev->msi_maxvec <= 32);
  ```
  Consequences:
  1. `shown`: For reserved PCI `QMASK` encodings `6` (`64`) and `7` (`128`, including `ctrl == 0xffff` on hot-unplug/link-down), `pdev->msi_maxvec` is set to `64` or `128`, violating the `<= 32` invariant checked only by `ASSERT(pdev->msi_maxvec <= 32)` in `drivers/vpci/msi.c:287`.
  2. `shown`: When per-vector masking is supported, `arch/x86/msi.c:643` and `arch/x86/msi.c:1310` evaluate `~(uint32_t)0 >> (32 - pdev->msi_maxvec)` with shift count `-32` or `-96` (unsigned wrap to `0xffffffe0` / `0xffffffa0`), invoking C undefined behavior on 32-bit right shift. (Note: `map_domain_pirq()` in `arch/x86/irq.c:2943` does reject `*nr > MAX_MSI_IRQS` (32) when `pirq < 0` on `MAP_PIRQ_TYPE_MULTI_MSI`, preventing `nvec > 32` through that entry point, though `arch/x86/msi.c:643,1310` still uses `pdev->msi_maxvec` directly even when `nvec == 1`!)

- **Preconditions under Qubes defaults:**
  `pdev_msi_init()` is only called by dom0/boot `alloc_pdev()`, not directly by a qube or stub domain. Reaching `msi_maxvec > 32` requires either a physical hot-plugged PCIe/Thunderbolt device advertising reserved `QMASK` 6 or 7, a device dropping off the bus (`0xffff`) between `pci_find_cap_offset()` (`msi.c:27`) and `pci_conf_read16()` (`msi.c:30`), or a compromised driver domain reflashing device firmware before dom0 removes and re-adds the device. Whether any compiler codegen on Qubes's Fedora 41 gcc 14.3 turns `>> (32 - 64)` into anything worse than masking mod 32 (`>> 0`, setting all 32 mask bits) was not established by disassembly here.

- **Decisive observation for lab verification:**
  Attach a simulated/emulated PCI device (e.g., in nested QEMU) whose MSI capability `PCI_MSI_FLAGS_QMASK` is `6` or `7` and register it with Xen (`PHYSDEVOP_pci_device_add`): observe `pdev->msi_maxvec` set to `64` or `128` (and UBSAN shift-out-of-bounds or debug `ASSERT(pdev->msi_maxvec <= 32)` failure when MSI/vPCI initializes).

- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (`119f9b8f47`, `4.23-dev-636`): `xen/drivers/passthrough/msi.c:27-34` is identical (`git log -n 2 -L 27,35:xen/drivers/passthrough/msi.c` shows `c01855bec5 x86/msi: harden stale pdev handling`; unfixed upstream).
  - `xsa-history.tsv`: no XSAs listed for `xen/drivers/passthrough/msi.c`.
  - Tracker `/srv/qubes-lab/tracker`: `work/XFC-0001/FINDINGS.md:49` (calibration chunk) mentioned `multi_msi_capable()` returning 64/128 in the context of `arch/x86/irq.c` stack bitmaps, but no tracker finding covers `pdev_msi_init()` (`xen/drivers/passthrough/msi.c:33`) or `arch/x86/msi.c:643,1310`.

- **Comparison with `r43`:**
  Present with identical logic in `r43` (`xen/drivers/passthrough/msi.c:27-33`; `r44` only added `pdev->msi_pos = pos;`).

- **Variants:**
  - `xenidx.py similar r44:xen/drivers/passthrough/msi.c:pdev_msi_init -k 10`: checked `drivers/vpci/msi.c:init_msi` (`257-333` — relies on `ASSERT(pdev->msi_maxvec <= 32)` at line 287), `arch/x86/msi.c:msi_capability_init` (`593-663` — shifts by `32 - dev->msi_maxvec` at line 643), `drivers/vpci/msix.c:init_msix` (`712-806` — uses `msix_table_size()` which is masked to 11 bits `1..2048`, valid per spec), `pdev_msix_assign` (`msi.c:6-19` — clean).
  - `xenidx.py query --tree r44 "multi_msi_capable msi_maxvec shift by 32 minus vectors" -k 10`: confirmed `arch/x86/msi.c:643` and `arch/x86/msi.c:1310` (`pci_msi_conf_write_intercept`) are the two shift-UB sites consuming `pdev->msi_maxvec`.

- **Optional features / Qubes defaults:**
  - `CONFIG_HAS_PCI=y`, `CONFIG_HAS_PCI_MSI=y`, `CONFIG_DEBUG` unset (`r44/xen/.config`); `ASSERT()` is compiled out in Qubes release builds. Guest cannot directly invoke `alloc_pdev()`.

- **Ratings:**
  - `defect: medium` — missing PCI-spec upper bound (`<= 32`) on hardware-read `QMASK` field violates Xen's own `ASSERT(pdev->msi_maxvec <= 32)` and causes undefined right-shift behavior in `arch/x86/msi.c:643,1310`.
  - `trigger under Qubes defaults: low` — `pdev_msi_init()` is only called from dom0/boot `alloc_pdev()`, requiring a non-compliant/malicious PCIe device, hot-unplug `0xffff` race, or reflashed device re-added by dom0; not directly triggerable from an unprivileged qube or stub domain.

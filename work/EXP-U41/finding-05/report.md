# EXP-U41-05: Xen 4.19.6 `assign_device()` Missing PF-vs-VF Cross-Check (Hardening / Source Reading Only)

**Evidence tier:** Source reading of shipped Qubes OS 4.3.2 Xen `4.19.6-7` (`xen/drivers/passthrough/pci.c:1507-1614, 1742-1785`).
**Routing:** `tracker-only (code analysis, no user report)`.

`device_assigned()` and `assign_device()` (`XEN_DOMCTL_assign_device`) verify only that the target `pdev` is owned by `hardware_domain`/`dom_io` and not `broken`. Neither checks `!list_empty(&pdev->vf_list)` when assigning a PF, nor checks `pdev->pf_pdev->domain == hardware_domain` when assigning a VF. Enforcement therefore relies entirely on dom0 `qubesd` / `xen-pciback` / the PF driver. See `xen-sriov-audit.md` for full Xen VF registration, MSI-X, VT-d per-VF isolation, and parallel `EXP-U39` cross-check.

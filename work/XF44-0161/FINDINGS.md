# Findings for X44-0161 (`xen/drivers/passthrough/pci.c:1486-1951`)

## LEAD X44-0161-01 | xen/drivers/passthrough/pci.c:1776 | Late xsm_get_device_group() after is_iommu_enabled(d) leaks live domids and per-domain IOMMU status

- **Path from attacker to line:**
  1. Any unprivileged PVH AppVM, HVM qube, PV64 stub domain, or driver domain invokes `HYPERVISOR_domctl` (`xen/include/hypercall-defs.c:278`, enabled as `do` for all domain types) with `cmd = XEN_DOMCTL_get_device_group`, `interface_version = XEN_DOMCTL_INTERFACE_VERSION`, and arbitrary `op->domain = target_domid`.
  2. `do_domctl()` (`xen/common/domctl.c:322-327`) copies the request and checks `interface_version`.
  3. `do_domctl()` (`xen/common/domctl.c:369-374`) looks up `d = rcu_lock_domain_by_id(op->domain)`; if `d == NULL`, it returns `-EPERM` to non-control domains specifically to hide domain existence (`domctl.c:372`).
  4. `do_domctl()` (`xen/common/domctl.c:531-533`) dispatches `XEN_DOMCTL_get_device_group` directly to `iommu_do_domctl(op, d, u_domctl)` before `xsm_domctl(XSM_PRIV, d, op)` (`domctl.c:550`).
  5. `iommu_do_domctl()` (`xen/drivers/passthrough/iommu.c:634-638`) checks `if ( !(d ? is_iommu_enabled(d) : iommu_enabled) ) return -EOPNOTSUPP;` before calling `iommu_do_pci_domctl()`.
  6. Only if `is_iommu_enabled(d)` is true does execution reach `iommu_do_pci_domctl()` (`xen/drivers/passthrough/pci.c:1776`), where `xsm_get_device_group(XSM_PRIV, domctl->u.get_device_group.machine_sbdf)` finally returns `-EPERM`.

- **Attacker-controlled inputs, faulty check, and consequences:**
  The guest controls `domctl->domain` (any `domid_t`). Because `xsm_get_device_group(XSM_PRIV, ...)` sits at `xen/drivers/passthrough/pci.c:1776` instead of running before target-domain state inspection:

  ```c
  /* xen/common/domctl.c:370-372 */
  d = rcu_lock_domain_by_id(op->domain);
  if ( !d )
      return is_control_domain(current->domain) ? -ESRCH : -EPERM;

  /* xen/common/domctl.c:531-533 */
  case XEN_DOMCTL_get_device_group:
      ret = iommu_do_domctl(op, d, u_domctl);
      goto domctl_out_unlock_rcuonly;

  /* xen/drivers/passthrough/iommu.c:634-638 */
  if ( !(d ? is_iommu_enabled(d) : iommu_enabled) )
      return -EOPNOTSUPP;
  ret = iommu_do_pci_domctl(domctl, d, u_domctl);

  /* xen/drivers/passthrough/pci.c:1776-1778 */
  ret = xsm_get_device_group(XSM_PRIV, domctl->u.get_device_group.machine_sbdf);
  if ( ret )
      break;
  ```

  Consequences:
  - Cross-domain existence oracle (`shown`): for every running domain without IOMMU (standard Qubes PVH AppVMs, DispVMs, TemplateVMs, HVM qubes without PCI passthrough, and PV64 stub domains), `HYPERVISOR_domctl(XEN_DOMCTL_get_device_group)` returns `-EOPNOTSUPP` instead of `-EPERM`, defeating `domctl.c:372`.
  - Per-domain IOMMU status oracle (`shown`): running domains with IOMMU enabled (`dom0`, `sys-net`, `sys-usb`, and any PCI-passthrough qube) return `-EPERM`, distinguishing IOMMU-enabled domains from non-IOMMU domains when combined with domain-existence probing.
  - Cross-qube activity monitoring (`inferred`): polling `domid` ranges lets an isolated qube observe when other qubes start and stop on the host.

- **Preconditions under Qubes defaults:**
  None beyond running code in any unprivileged qube (PVH, HVM, stub domain, or driver domain) on a default Qubes OS host (`CONFIG_XSM` unset; `iommu` active on host; non-passthrough qubes created without `XEN_DOMCTL_CDF_iommu`). Everything needed is established from source.

- **Decisive lab observation:**
  From an unprivileged qube, invoke `HYPERVISOR_domctl` with `cmd = XEN_DOMCTL_get_device_group` and `interface_version = XEN_DOMCTL_INTERFACE_VERSION` against (1) an unused domid, (2) a running AppVM without PCI passthrough, and (3) `dom0` or `sys-net`. Observe `-EPERM` for (1) and (3) versus `-EOPNOTSUPP` for (2).

- **Duplicate search:**
  - Newest upstream tree (`ssh aws` `/srv/qubes-lab/repos/xen` HEAD `119f9b8f47`): still present and unfixed (`iommu_do_pci_domctl` at `pci.c:1758-1778`, `iommu_do_domctl` at `iommu.c:634`, introduced by XSA-492 commit `471b377747` "domctl: handle XEN_DOMCTL_get_device_group without acquiring domctl lock").
  - `xsa-history.tsv`: `XSA-492` (`eab54f074f` / series commit `471b377747`) introduced this pre-XSM ordering while moving `XEN_DOMCTL_get_device_group` out from under the domctl lock.
  - Tracker (`/srv/qubes-lab/tracker`): **duplicate of existing wave findings** `/srv/qubes-lab/tracker/work/XF44-0018/FINDINGS.md` and `/srv/qubes-lab/tracker/work/XV-001B/VARIANTS.md` (`V-001B-01`, confirmed-source), which already report this `XEN_DOMCTL_get_device_group` pre-XSM oracle alongside the other lockless `do_domctl` pre-XSM checks.

- **Comparison with `r43`:**
  `r43` (`xen-4.19.6` + release4.3 queue) has the identical pre-XSM ordering (`r43/xen/common/domctl.c:552-554` -> `r43/xen/drivers/passthrough/iommu.c:633-637` -> `r43/xen/drivers/passthrough/pci.c:1713`), and additionally lacks `is_control_domain()` masking at `r43/xen/common/domctl.c:372` (returning `-ESRCH` directly on missing domids).

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:xen/drivers/passthrough/pci.c:iommu_do_pci_domctl -k 15`: checked `xen/drivers/passthrough/iommu.c:iommu_do_domctl` (rank 3, site of the pre-XSM `is_iommu_enabled(d)` check at line 634), `xen/common/domctl.c:do_domctl` (rank 5, lines 399-543 contain related pre-XSM checks on `XEN_DOMCTL_iomem_permission` wrap at line 406, `XEN_DOMCTL_memory_mapping` wrap/paddr_bits at lines 436-438, `XEN_DOMCTL_set_target` domain lookup, and `XEN_DOMCTL_vm_event_op` `XEN_VM_EVENT_GET_VERSION` at line 515, already tracked in `XF44-0018`/`V-001B-01`), and `xen/arch/x86/domctl.c:arch_do_domctl` (rank 10, `ioport_mapping`/`gsi_permission`/`bind_pt_irq` sub-ops dispatched before `xsm_domctl`).
  - `xenidx.py query --tree r44 "domctl hypercall checks target domain feature or state before XSM privilege check" -k 15`: returned `xsm_domctl` (`dummy.h:151`, listing all 12 domctl sub-ops exempted from `xsm_domctl` in `ASSERT_UNREACHABLE()`), `is_stable_domctl`, and `iommu_do_domctl`. Confirmed no other function in chunk `X44-0161` has a pre-XSM check.

- **Optional features/modes/parameters:**
  - `CONFIG_XSM`: unset in Qubes `r44/xen/.config` (uses `xen/include/xsm/dummy.h`); guest cannot change it.
  - Per-domain IOMMU (`XEN_DOMCTL_CDF_iommu`): set by libxl/dom0 only on `dom0` and qubes with PCI devices (`sys-net`, `sys-usb`), unset on normal AppVMs/DispVMs/stubdoms; guest cannot change it.

- **Ratings:**
  - `defect: medium` — clear XSM-ordering defect introduced by XSA-492 (`471b377747`) that bypasses `domctl.c:372` domain-existence hiding, but impact is limited to cross-domain metadata (live non-IOMMU domids and IOMMU presence), not memory corruption, data read/write, or host crash.
  - `trigger under Qubes defaults: high` — reachable from any unprivileged PVH, HVM, stub, or driver domain under default Qubes OS configuration with zero special options.

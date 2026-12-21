# Bug-Class Checklist for X44-0161 (`xen/drivers/passthrough/pci.c:1486-1951`)

- **a. Sizes, counts, and indices from a guest:**
  Checked `max_sdevs` (`u32` at `pci.c:1773,1783` narrowed to signed `int` in `iommu_get_device_group` at `pci.c:1681,1716`: negative values skip copying safely and are dom0-only behind `xsm_get_device_group`), `machine_sbdf` shift/mask extraction (`pci.c:1780-1782, 1826-1828, 1867-1869`), `phantom_stride` loop termination on `u8`/`unsigned int devfn` (`pci.c:1509-1511, 1552-1554, 1638-1640`, terminates when `PCI_SLOT(devfn)` changes even on `u8` wrap at slot 31), and `unsigned int segment` passed to `get_pseg(u16)` (`pci.c:1922,1926`, dom0-only with `uint16_t` caller field). Leads: none.

- **b. Guest-controlled array indices without nospec:**
  Checked all 11 functions for array indexing. None index arrays using guest-controlled values; lookups use `radix_tree_lookup` (`get_pseg`) or linked-list traversals (`alldevs_list`, `pdev_list`). All `pcidevs_lock()` sites (`pci.c:1697, 1736, 1830, 1871, 1935`) use the inline speculation-barrier wrapper (`pcidevs_lock()`, not `pcidevs_lock_unsafe()`). Leads: none.

- **c. Guest memory access, double fetch, and handle checks:**
  Checked `copy_to_guest_offset(buf, i, &bdf, 1)` (`pci.c:1720`, full checked helper, dom0-only) and `__copy_field_to_guest(u_domctl, domctl, u.get_device_group)` (`pci.c:1797`, handle previously validated by `copy_from_guest(op, u_domctl, 1)` at `xen/common/domctl.c:322`, dom0-only). No guest memory is fetched twice in this chunk. Leads: none.

- **d. Locking, RCU, teardown races, and use-after-free:**
  Checked `pcidevs_lock()` / `pcidevs_unlock()` balance across every return path in `iommu_get_device_group` (`pci.c:1697, 1712, 1722, 1729`), `iommu_dev_iotlb_flush_timeout` (`pci.c:1736, 1743, 1755`), `iommu_do_pci_domctl` (`pci.c:1830, 1843, 1871, 1873`), and `pci_segment_iterate` (`pci.c:1935, 1939`), plus `write_lock(&...->pci_lock)` in `assign_device` (`pci.c:1616-1618, 1648-1650`). `iommu_remove_device` (`pci.c:1536`) omits `ASSERT(pcidevs_locked())` though its sole caller `pci_remove_device` (`pci.c:849, 883`) holds it. `iommu_dev_iotlb_flush_timeout` (`pci.c:1738`) calls `disable_ats_device(pdev)` (`list_del(&pdev->ats.list)`) before checking `d != pdev->domain` (`pci.c:1741`) and without checking `pdev->broken`, which would double-`list_del` poisoned pointers if invoked, but its sole call site (`vtd/qinval.c:241`) is dead code because `queue_invalidate_wait()` (`vtd/qinval.c:153-214`) never returns `-ETIMEDOUT` after commit `7c893abc4e` (XSA-373). Leads: none.

- **e. Reference counts:**
  Checked all 11 functions for `get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain*`/`rcu_unlock_domain`, and grant refcounts. None are acquired or released inside this chunk; `do_domctl()` manages `rcu_lock_domain_by_id`/`rcu_unlock_domain` around `iommu_do_pci_domctl()`. Leads: none.

- **f. Error paths leaving state half-updated:**
  Checked error handling in `iommu_add_device` (`pci.c:1513-1515`, warns on phantom failure and returns 0, dom0-only), `iommu_remove_device` (`pci.c:1562`, returns early on phantom removal failure without removing primary `pdev->devfn`, dom0-only), and `assign_device` (`pci.c:1616-1671`, dom0-only: `vpci_deassign_device` at `1617` is not restored on failure; if `vpci_assign_device` at `1649` fails with `phantom_stride == 0`, `devfn == pdev->devfn` skips `deassign_device` at `1659`, and with `phantom_stride != 0` `devfn` holds the next slot's devfn in the warning at `1656`). None are guest-reachable under Qubes defaults (dom0-only; vPCI unused on Qubes PV dom0 and HVM stubdom guests). Leads: none.

- **g. Hypercall continuations and preemption:**
  Checked `hypercall_create_continuation(__HYPERVISOR_domctl, "h", u_domctl)` at `pci.c:1844-1846`: `pcidevs_unlock()` runs first at `1843`, no guest-controlled continuation counter exists, and the path is dom0-only (`XEN_DOMCTL_assign_device`). `iommu_get_device_group` (`pci.c:1698`) iterates `d->pdev_list` without preemption (dom0-only). Leads: none.

- **h. Release-build ASSERTs, BUG/BUG_ON, domain_crash, and panic paths:**
  Checked all `ASSERT` sites (`pci.c:1497, 1526, 1575, 1606, 1608-1609, 1740, 1803`) under Qubes `CONFIG_DEBUG` unset: caller invariants (`pcidevs_lock()`, `device_assigned()`, non-NULL `d` for `assign_device`) hold in all callers. Checked `domain_crash(d)` at `pci.c:1669` (dom0-only phantom rollback failure, skips `hardware_domain` and `dom_io`) and `pci.c:1753` (dead code in `iommu_dev_iotlb_flush_timeout`). No `BUG`/`BUG_ON`/`panic` in this chunk. Leads: none.

- **i. Uninitialized data copied to a guest:**
  Checked `copy_to_guest_offset(buf, i, &bdf, 1)` (`pci.c:1718-1720`): `u32 bdf` is fully assigned `(b << 16) | (df << 8)`. Checked `__copy_field_to_guest(u_domctl, domctl, u.get_device_group)` (`pci.c:1797`): `domctl` was populated from the caller via `copy_from_guest` (`domctl.c:322`) and only `num_sdevs` is modified; dom0-only once `xsm_get_device_group` succeeds. Leads: none.

- **j. 32-bit compat translation and PV/HVM/PVH differences:**
  `CONFIG_PV32` is disabled in Qubes `r44/xen/.config`. Checked `xen/include/hypercall-defs.c:278`: `domctl` uses `do` across PV64, HVM, and PVH, so PVH AppVMs, HVM qubes, PV64 stubdoms, and driver domains all reach `do_domctl()` -> `iommu_do_domctl()` -> `iommu_do_pci_domctl()` identically on `XEN_DOMCTL_get_device_group`. Leads: X44-0161-01.

- **k. XSM checks for stub domains and driver domains:**
  Checked every XSM hook reaching or inside this chunk with `CONFIG_XSM` unset (`xen/include/xsm/dummy.h`): `xsm_resource_plug_pci(XSM_PRIV)` (`pci.c:683`), `xsm_resource_unplug_pci(XSM_PRIV)` (`pci.c:840`), `xsm_resource_setup_misc(XSM_PRIV)` (`arch/x86/physdev.c:530`), `xsm_domctl(XSM_PRIV)` (`domctl.c:550`), and `xsm_get_device_group(XSM_PRIV)` (`pci.c:1706, 1776`). On `XEN_DOMCTL_get_device_group`, `do_domctl()` (`domctl.c:531`) skips `xsm_domctl()` and calls `iommu_do_domctl()` (`iommu.c:634`), which inspects `is_iommu_enabled(d)` and returns `-EOPNOTSUPP` before `iommu_do_pci_domctl()` runs `xsm_get_device_group(XSM_PRIV)` (`pci.c:1776`). Leads: X44-0161-01.

- **l. Chunk XSA history re-check:**
  Checked all 9 XSAs listed in `xsa-history.tsv` for `xen/drivers/passthrough/pci.c`:
  - `XSA-59` (`1cc37ba8db`), `XSA-360` (`4170218cb965`), `XSA-467` (`39bc6af3ba`, `bus2bridge_lock` IRQ-safety in `find_upstream_bridge`): outside lines 1486-1951; `find_upstream_bridge` (called via `iommu_get_device_group`) holds IRQ-safe lock.
  - `XSA-302` (`319f9a0ba9`), `XSA-306` (`ba2ab00bbb`), `XSA-400` (`14dd241aad`): PCI quarantine (`dom_io`) checks in `device_assigned` (`1585-1586`) and `assign_device` (`1608-1629, 1673-1674`) are intact under `CONFIG_IOMMU_QUARANTINE_BASIC=y`.
  - `XSA-449` (`cb4ecb3cc1`): phantom-function rollback in `assign_device` (`1636-1671`) handles phantom assignment failure; later `vpci_assign_device` addition (`1648-1650`) left a dom0-only non-phantom rollback omission noted under (f).
  - `XSA-453` (`197ecd838a`): all `pcidevs_lock()` sites in this chunk use the inline speculation-barrier wrapper.
  - `XSA-492` (`471b377747`, `eab54f074f`): `eab54f074f` moved `assign`/`deassign` checks cleanly into `xsm_domctl()`, whereas `471b377747` moved `XEN_DOMCTL_get_device_group` ahead of `xsm_domctl()` without moving `xsm_get_device_group()` ahead of `iommu_do_domctl()`'s `is_iommu_enabled(d)` check, introducing the pre-XSM oracle in `X44-0161-01`. Leads: X44-0161-01.

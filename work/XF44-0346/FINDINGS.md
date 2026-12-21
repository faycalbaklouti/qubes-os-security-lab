# Findings — X44-0346

No security leads were found in chunk `X44-0346`: the five functions moved to `G` (`mmio_config_read{b,w,l}` and `mmio_config_write{w,l}` in `xen/arch/x86/x86_64/mmconfig.h`) are clean single-instruction `%eax`-register MMIO accessors, and all remaining functions in the chunk are boot-only or dom0-only (`XSM_PRIV` / `is_hardware_domain`).

One dom0-only memory-safety `code-note` was found in `pci_mmcfg_reserved()`.

## LEAD X44-0346-01 | xen/arch/x86/x86_64/mmconfig-shared.c:478 | code-note: pci_mmcfg_reserved enables/disables MMCFG mappings without locking or RCU synchronization against lockless pci_mmcfg_read/write

- **Kind:** `code-note` (not security: requires dom0 / `XSM_PRIV`, which is trusted under the Qubes OS threat model).
- **Path:**
  - `do_physdev_op()` (`xen/arch/x86/physdev.c:527-539`, `case PHYSDEVOP_pci_mmcfg_reserved`)
  - `xsm_resource_setup_misc(XSM_PRIV)` (`xen/arch/x86/physdev.c:530` -> `xen/include/xsm/dummy.h:420`)
  - `pci_mmcfg_reserved()` (`xen/arch/x86/x86_64/mmconfig-shared.c:451-483`)
  - `pci_mmcfg_arch_enable(i)` / `pci_mmcfg_arch_disable(i)` (`xen/arch/x86/x86_64/mmconfig-shared.c:476-478` -> `xen/arch/x86/x86_64/mmconfig_64.c:136-180`)
  - Concurrent lockless readers/writers: `pci_mmcfg_read()` / `pci_mmcfg_write()` (`xen/arch/x86/x86_64/mmconfig_64.c:58-114`) -> `pci_dev_base()` -> `get_virt()` (`mmconfig_64.c:29-46`) -> `mmio_config_{read,write}{b,w,l}()` (`xen/arch/x86/x86_64/mmconfig.h:33-67`).
- **What goes wrong:**
  `do_physdev_op()` and `pci_mmcfg_reserved()` hold no lock and perform no RCU grace period before calling `pci_mmcfg_arch_enable(i)` or `pci_mmcfg_arch_disable(i)`:

  ```c
  /* xen/arch/x86/x86_64/mmconfig-shared.c:475-478 */
              if ( flags & XEN_PCI_MMCFG_RESERVED )
                  return pci_mmcfg_arch_enable(i);

              return pci_mmcfg_arch_disable(i);
  ```

  ```c
  /* xen/arch/x86/x86_64/mmconfig_64.c:164-179 */
  int pci_mmcfg_arch_disable(unsigned int idx)
  {
      const typeof(pci_mmcfg_config[0]) *cfg = pci_mmcfg_virt[idx].cfg;
      int ret = !pci_mmcfg_virt[idx].virt;

      pci_mmcfg_virt[idx].virt = NULL;
      mcfg_ioremap(cfg, idx, 0);
      printk(KERN_WARNING "PCI: Not using MCFG for segment %04x bus %02x-%02x\n",
             cfg->pci_segment, cfg->start_bus_number, cfg->end_bus_number);

      return ret;
  }
  ```

  `pci_mmcfg_read()` and `pci_mmcfg_write()` operate completely locklessly (`mmconfig_64.c:4`) and dereference the returned `pci_mmcfg_virt[cfg_num].virt` address with raw `mov` instructions in `mmio_config_*` (no exception-table fixup). Two memory-safety races result:
  1. **Use-after-unmap:** If CPU A fetches a non-NULL `pci_mmcfg_virt[i].virt` in `get_virt()` while CPU B executes `pci_mmcfg_reserved(..., flags=0)` -> `pci_mmcfg_arch_disable(i)` -> `mcfg_ioremap(cfg, i, 0)` (which clears the L1 PTEs and shoots down TLBs via `map_pages_to_xen(..., 0)`), CPU A dereferences the unmapped virtual address in `mmio_config_*`, causing an unhandled hypervisor `#PF` (host panic).
  2. **Stale pointer over unmapped PTEs:** If two dom0 vCPUs invoke `PHYSDEVOP_pci_mmcfg_reserved` concurrently for the same MCFG entry (one with `flags = XEN_PCI_MMCFG_RESERVED`, one with `flags = 0`), `pci_mmcfg_arch_enable(i)` (`mmconfig_64.c:144`) can write the returned `virt` address into `pci_mmcfg_virt[i].virt` after `pci_mmcfg_arch_disable(i)` cleared `.virt` and unmapped the PTEs, leaving `pci_mmcfg_virt[i].virt` permanently non-NULL over unmapped Xen virtual memory so any subsequent MMCFG access faults in Xen.
- **Preconditions (with Qubes defaults):**
  - `CONFIG_HAS_PCI=y` (default in Qubes `xen/.config:126`), `CONFIG_ACPI=y` (`xen/.config:114`), at least one MCFG entry registered at boot (`pci_mmcfg_config_num > 0`).
  - Caller must be dom0 (`CONFIG_XSM` is disabled in Qubes `xen/.config:83`, so `xsm_resource_setup_misc(XSM_PRIV)` in `xen/include/xsm/dummy.h:420` permits only the control domain).
  - Concurrent `PHYSDEVOP_pci_mmcfg_reserved` with `flags = 0` against either another `PHYSDEVOP_pci_mmcfg_reserved` call or a concurrent `pci_mmcfg_read`/`pci_mmcfg_write` (from dom0 or from a stub domain / driver domain accessing a non-zero PCI segment or extended config space). Under Qubes defaults, trusted dom0 calls `PHYSDEVOP_pci_mmcfg_reserved` sequentially during boot PCI setup.
- **Decisive observation (for any future verification):**
  Concurrent dom0 `PHYSDEVOP_pci_mmcfg_reserved` disable/enable calls alongside `pci_mmcfg_read`/`pci_mmcfg_write` on the same segment trigger a fatal Xen hypervisor page fault at `pci_mmcfg_read`/`pci_mmcfg_write` (`mmio_config_*`) on a non-present `PCI_MCFG_VIRT_START` address; serializing enable/disable with an RCU grace period (or rwlock around `pci_mmcfg_{read,write}` and `pci_mmcfg_arch_{enable,disable}`) prevents the fault.
- **Duplicate search:**
  - Newest upstream tree (`ssh aws` `/srv/qubes-lab/repos/xen` at `119f9b8f47`): `xen/arch/x86/x86_64/mmconfig-shared.c` is byte-identical to `r44` (md5 `59f1f406e6d1734decb521cfe515ee8f`); `git log -L 451,483:xen/arch/x86/x86_64/mmconfig-shared.c` shows only `d96694508a` ("x86/PCI: avoid re-evaluation of extended config space accessibility") and original `857ee6b191`; `mmconfig_64.c:136-180` likewise still has no locking or RCU synchronization in upstream HEAD.
  - `xsa-history.tsv`: no XSAs listed for `mmconfig-shared.c`, `mmconfig_64.c`, `acpi_mmcfg.c`, `mmconf-fam10h.c`, or `mmconfig.h`.
  - Public tracker (`/srv/qubes-lab/tracker`): grep for `pci_mmcfg_reserved` and `pci_mmcfg_arch_disable` returned only wave-setup metadata and build logs; no prior finding or advisory.
- **Other tree (`r43`):**
  Present identically in `r43` (`xen/arch/x86/x86_64/mmconfig-shared.c:439-470`, `xen/arch/x86/x86_64/mmconfig_64.c:136-176`).
- **Variants checked (`xenidx.py`):**
  - `xenidx.py similar r44:xen/arch/x86/x86_64/mmconfig-shared.c:pci_mmcfg_reserved -k 10`: checked `pci_mmcfg_arch_enable` / `pci_mmcfg_arch_disable` (the callee pair in `mmconfig_64.c` participating in the same bug) and `register_vpci_mmcfg_handler` (`xen/arch/x86/hvm/io.c:492-536`, which properly holds `write_lock(&d->arch.hvm.mmcfg_lock)`).
  - `xenidx.py query --tree r44 "unmapping virtual MMIO aperture without locking against concurrent lockless reads" -k 10`: checked `unmap_iommu_mmio_region` (`xen/drivers/passthrough/amd/iommu_init.c:45-52`, `__init` boot-only) and `apei_post_unmap` (`xen/drivers/acpi/apei/apei-io.c:142-154`, `__init` and holds `apei_iomaps_lock`). Neither shares this runtime race.
- **Ratings:**
  - `defect: medium` — concrete use-after-unmap hypervisor `#PF` and stale-mapping race between `pci_mmcfg_reserved` (`pci_mmcfg_arch_{enable,disable}`) and lockless `pci_mmcfg_{read,write}`.
  - `trigger under Qubes defaults: low` — dom0-only (`XSM_PRIV`), and trusted Linux dom0 invokes `PHYSDEVOP_pci_mmcfg_reserved` sequentially during boot PCI initialization rather than concurrently with active MMCFG readers/writers.

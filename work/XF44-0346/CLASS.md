# Class Changes — X44-0346

The setup lane classed all four files in `X44-0346` (`acpi_mmcfg.c`, `mmconf-fam10h.c`, `mmconfig-shared.c`, `mmconfig.h`) as `BOOT`. Checking every caller across `r44` moves **8 functions** out of `BOOT`: **5 to `G`** and **3 to `D0`**. The remaining 13 functions are strictly `__init` boot/firmware code and stay `BOOT`.

Note on companion files outside this chunk: `xen/arch/x86/x86_64/mmconfig_64.c` (`pci_mmcfg_read`/`pci_mmcfg_write`) and `xen/arch/x86/x86_64/pci.c` (`pci_conf_read{8,16,32}`/`pci_conf_write{16,32}`) lie on the `G` call paths below (both are in chunk `X44-0290`, which is already classed `G` in `chunks.tsv`, though `scope.tsv` still lists those two files as `D0`). `xen/arch/x86/x86_64/mmconfig.h` itself should be classed `G` because five of its six inline functions are reachable from stub domains and HVM driver domains.

## Moved `BOOT` -> `G` (5 functions)

1. **`xen/arch/x86/x86_64/mmconfig.h:mmio_config_readb` (lines 33-38)**
   - **Path:** PV64 stub domain `do_physdev_op(PHYSDEVOP_map_pirq)` (`xen/arch/x86/physdev.c:314`, `MAP_PIRQ_TYPE_MSI_SEG` or `MAP_PIRQ_TYPE_MULTI_MSI` with `seg = map.bus >> 16`) -> `physdev_map_pirq()` (`physdev.c:97`, `xsm_map_domain_pirq(XSM_DM_PRIV, d)` at `:112` permits stub domain for its target HVM domain `d`) -> `allocate_and_map_msi_pirq()` (`physdev.c:124`) -> `map_domain_pirq()` (`xen/arch/x86/irq.c:2183`, `pci_get_pdev(d, msi->sbdf)` at `:2260`) -> `pci_enable_msi()` (`xen/arch/x86/msi.c:1186`) -> `msi_capability_init()` / `msix_capability_init()` -> `pci_find_cap_offset()` (`xen/drivers/pci/pci.c:24,29`) or `read_pci_mem_bar()` (`xen/arch/x86/msi.c:708`) -> `pci_conf_read8()` (`xen/arch/x86/x86_64/pci.c:14`, enters MMCFG whenever `sbdf.seg != 0`) -> `pci_mmcfg_read(..., len=1)` (`xen/arch/x86/x86_64/mmconfig_64.c:75`) -> `mmio_config_readb()`.
   - **Attacker control:** Stub domain chooses `msi->sbdf` among devices assigned to `d`; a compromised/rogue passed-through PCI device supplies capability list bytes.

2. **`xen/arch/x86/x86_64/mmconfig.h:mmio_config_readw` (lines 40-45)**
   - **Path (stub domain):** `PHYSDEVOP_map_pirq` / `PHYSDEVOP_unmap_pirq` (`physdev.c:112,145`, `XSM_DM_PRIV`) and `XEN_DOMCTL_{bind,unbind}_pt_irq` (`xen/drivers/passthrough/x86/hvm.c:406,611`) -> `msi.c` (`pci_enable_msi`, `pci_disable_msi`, `msi_set_mask_bit`, `read_pci_mem_bar` SR-IOV extended capability reads at `msi.c:680-683` where `pos >= 0x100 > 255` **even on segment 0**) and `pci_find_cap_offset` (`drivers/pci/pci.c:18`) -> `pci_conf_read16()` (`x86_64/pci.c:33`, enters MMCFG when `sbdf.seg != 0 || reg > 255`) -> `pci_mmcfg_read(..., len=2)` (`mmconfig_64.c:78`) -> `mmio_config_readw()`.
   - **Path (HVM driver domain):** MSI-X table MMIO write (`_msixtbl_write` -> `msixtbl_write` -> `guest_mask_msi_irq` at `xen/arch/x86/hvm/vmsi.c:481`) or `PHYSDEVOP_eoi` -> `pirq_guest_eoi` -> `unmask_msi_irq` -> `msi_set_mask_bit` (`msi.c:340`) -> `pci_conf_read16()` -> `pci_mmcfg_read(..., len=2)` -> `mmio_config_readw()` (on `sbdf.seg != 0`).

3. **`xen/arch/x86/x86_64/mmconfig.h:mmio_config_readl` (lines 47-52)**
   - **Path (stub domain):** `PHYSDEVOP_map_pirq` (`XSM_DM_PRIV`) -> `pci_enable_msi()` -> `msi_capability_init()` (`msi.c:642`), `msix_capability_init()` (`msi.c:800,840`), `read_pci_mem_bar()` (`msi.c:679` -> `pci_find_ext_capability()` -> `pci_find_next_ext_capability()` at `drivers/pci/pci.c:122,138`, where `reg >= 0x100 > 255` **even on segment 0**, and `msi.c:726,735`) -> `pci_conf_read32()` (`x86_64/pci.c:46`) -> `pci_mmcfg_read(..., len=4)` (`mmconfig_64.c:81`) -> `mmio_config_readl()`.
   - **Path (HVM driver domain):** `PHYSDEVOP_eoi` / `msixtbl_write` / `XEN_DOMCTL_{bind,unbind}_pt_irq` -> `guest_mask_msi_irq` -> `msi_set_mask_bit` (`msi.c:332`) -> `pci_conf_read32()` -> `pci_mmcfg_read(..., len=4)` -> `mmio_config_readl()` (on `sbdf.seg != 0`, or MSI capability `mpos > 255`).

4. **`xen/arch/x86/x86_64/mmconfig.h:mmio_config_writew` (lines 59-62)**
   - **Path (stub domain):** `PHYSDEVOP_map_pirq` / `PHYSDEVOP_unmap_pirq` (`XSM_DM_PRIV`) and `XEN_DOMCTL_{bind,unbind}_pt_irq` -> `msi.c` (`write_msi_msg` `:228`, `msi_set_enable` `:282`, `msix_set_enable` `:304`, `setup_msi_irq` `:511,521`, `msi_capability_init` `:660`, `msix_capability_init` `:776,...`, `__pci_disable_msix` `:1133,1151`) and `pci_intx()` (`drivers/pci/pci.c:151`) -> `pci_conf_write16()` (`x86_64/pci.c:64`, when `sbdf.seg != 0`) -> `pci_mmcfg_write(..., len=2)` (`mmconfig_64.c:106`) -> `mmio_config_writew()`.
   - **Path (HVM driver domain):** `msixtbl_write` (`vmsi.c:481`) / `PHYSDEVOP_eoi` -> `guest_mask_msi_irq` -> `msi_set_mask_bit` (`msi.c:345,376`) -> `pci_conf_write16()` -> `pci_mmcfg_write(..., len=2)` -> `mmio_config_writew()` (on `sbdf.seg != 0`).

5. **`xen/arch/x86/x86_64/mmconfig.h:mmio_config_writel` (lines 64-67)**
   - **Path (stub domain):** `PHYSDEVOP_map_pirq` (`XSM_DM_PRIV`) and `XEN_DOMCTL_{bind,unbind}_pt_irq` -> `msi.c` (`write_msi_msg` `:223,226`, `msi_capability_init` `:644`, `msi_set_mask_bit` `:335`) -> `pci_conf_write32()` (`x86_64/pci.c:72`, when `sbdf.seg != 0` or `mpos > 255`) -> `pci_mmcfg_write(..., len=4)` (`mmconfig_64.c:109`) -> `mmio_config_writel()`.
   - **Path (HVM driver domain):** `PHYSDEVOP_eoi` / `msixtbl_write` -> `guest_mask_msi_irq` -> `msi_set_mask_bit` (`msi.c:335`) -> `pci_conf_write32()` -> `pci_mmcfg_write(..., len=4)` -> `mmio_config_writel()` (on `sbdf.seg != 0`, or MSI `mpos > 255`).

## Moved `BOOT` -> `D0` (3 functions)

6. **`xen/arch/x86/x86_64/mmconfig.h:mmio_config_writeb` (lines 54-57)**
   - **Path:** Dom0 PV write fault on a read-only MMCFG page: `pv_ro_page_fault()` (`xen/arch/x86/pv/ro-page-fault.c:436`, gated by `is_hardware_domain(currd)`) -> `mmio_ro_do_page_fault()` (`:413`) -> `mmcfg_intercept_write()` (`:334`, 1-byte write) -> `pci_mmcfg_write(..., len=1)` (`mmconfig_64.c:103`) -> `mmio_config_writeb()`. Also reachable from PVH dom0 `vpci.c` (disabled for domUs under Qubes defaults). No guest, stub domain, or driver domain calls `pci_conf_write8()` or reaches `mmcfg_intercept_write()`.

7. **`xen/arch/x86/x86_64/mmconfig-shared.c:pci_mmcfg_reserved` (lines 451-483)**
   - **Path:** Runtime dom0 hypercall `do_physdev_op(PHYSDEVOP_pci_mmcfg_reserved)` (`xen/arch/x86/physdev.c:527-539`), gated by `xsm_resource_setup_misc(XSM_PRIV)` at `physdev.c:530` (control domain / dom0 only under dummy XSM policy). Not `__init` and invoked at runtime after boot.

8. **`xen/arch/x86/x86_64/mmconf-fam10h.c:fam10h_check_enable_mmcfg` (lines 142-186)**
   - **Path:** Not `__init`; called from `init_amd()` (`xen/arch/x86/cpu/amd.c:1279`) <- `identify_cpu()` (`xen/arch/x86/cpu/common.c:575`), which runs both at boot (`setup.c:2050`, `smpboot.c:110`) and at runtime on dom0-triggered ACPI S3 resume (`XENPF_enter_acpi_sleep` -> `acpi/power.c:270` -> `recheck_cpu_features()` -> `identify_cpu()`) and CPU hotplug (`XENPF_cpu_online` -> `smp_store_cpu_info()` -> `identify_cpu()`), both gated by `xsm_platform_op(XSM_PRIV)` (`xen/arch/x86/platform_hypercall.c:254`).

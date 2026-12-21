No leads

## Why the function-by-function review and bug-class pass found no leads in X44-0151

`xen/drivers/passthrough/amd/iommu.h:1-377` contains AMD-Vi data structure definitions, logging/list macros, function prototypes, and 11 small `static inline` helper functions:

1. **Four guest-, stub-domain-, or driver-domain-reachable helpers are defect-free (`clean`):**
   - `get_field_from_reg_u32` (`iommu.h:298-303`) and `iommu_get_devid_from_cmd` (`iommu.h:352-356`) perform unsigned 32-bit `(reg_value & mask) >> shift` extraction using compile-time constant masks and shifts strictly below 32 (`16`, `28`, and `0`). In `parse_event_log_entry` (`iommu_init.c:543-548`), `iommu_read_log` (`iommu_init.c:317-336`) filters out `code == 0` before invoking the parser, preventing `code - 1` underflow, and in `parse_ppr_log_entry` (`iommu_init.c:633-638`) the masked `uint16_t` device ID is looked up via `pci_get_real_pdev()` under `pcidevs_lock()`.
   - `set_field_in_reg_u32` (`iommu.h:305-313`) performs unsigned 32-bit bitfield insertion `((field << shift) & mask)` into a caller-supplied stack `u32` after checking `if (reg)`, with compile-time constant shifts strictly below 32 at all call sites and explicit `& mask` clamping so oversized `field` values cannot corrupt adjacent bits.
   - `iommu_has_cap` (`iommu.h:346-349`) reads `iommu->cap.header` (populated once at boot in `get_iommu_capabilities`, `iommu_detect.c:48`, and immutable thereafter) with unsigned `1u << bit` and compile-time constant `bit` values in `{24, 25, 27}`.

2. **Seven inline helpers are not reachable by any qube, stub domain, or driver domain under Qubes defaults (`unreachable`):**
   - `region_to_pages` (`iommu.h:315-318`) and `iommu_set_devid_to_cmd` (`iommu.h:358-362`) are unreferenced dead `static inline` helpers with zero callers anywhere in `trees/r44/` (`built=no`).
   - `amd_iommu_get_paging_mode` (`iommu.h:320-334`) is called only from `__init` boot ACPI IVMD parsers (`iommu_acpi.c:153,400`) and `amd_iommu_domain_init` (`pci_amd_iommu.c:371`), which runs only during boot or `XEN_DOMCTL_createdomain` (`xsm_domctl(XSM_PRIV)` -> dom0-only under Qubes defaults with `# CONFIG_XSM is not set`), passing Xen-derived `1UL << (domain_max_paddr_bits(d) - PAGE_SHIFT)` in `[2^24, 2^40]`.
   - `__alloc_amd_iommu_tables` (`iommu.h:336-339`) and `__free_amd_iommu_tables` (`iommu.h:341-344`) run only during `__init` boot and dom0-only `pci_add_device` / `pci_remove_device` (`xsm_resource_plug_pci(XSM_PRIV)` / `xsm_resource_unplug_pci(XSM_PRIV)` at `xen/drivers/passthrough/pci.c:683,840`).
   - `iommu_set_addr_lo_to_reg` (`iommu.h:365-369`) and `iommu_set_addr_hi_to_reg` (`iommu.h:371-375`) run only from `enable_iommu` (`iommu_init.c:868-874`) during `__init` boot and dom0-only host S3 resume (`XENPF_enter_acpi_sleep`, `xsm_platform_op(XSM_PRIV)`).

## Check of `scope.tsv` reachability note

`scope.tsv` assigns `xen/drivers/passthrough/amd/iommu.h` class `G` with the directory-wide note: *"PCI passthrough to sys-net/sys-usb: IOMMU mappings and fault handling for device DMA, pirq and MSI binding from the stub domain, EOI and MSI-X table writes from the qube, interrupts from the device"*.

- Class `G` and the listed entry paths accurately describe the 4 reachable helpers (`set_field_in_reg_u32` on IOMMU page flushes and MSI/IO-APIC IRTE flushes including level-triggered EOI unmasking via `io_apic.c:309` -> `amd_iommu_ioapic_update_ire`; `get_field_from_reg_u32` and `iommu_get_devid_from_cmd` on IOMMU event/PPR fault interrupts from a passed-through PCI device; plus `iommu_has_cap` via `use_ats` during driver-domain teardown `pci_release_devices`).
- The note overstates reachability for the remaining 7 of the 11 inline functions in `iommu.h`, which are either unreferenced (`region_to_pages`, `iommu_set_devid_to_cmd`) or restricted to hypervisor boot and dom0-only `XSM_PRIV` operations (`amd_iommu_get_paging_mode`, `__alloc_amd_iommu_tables`, `__free_amd_iommu_tables`, `iommu_set_addr_lo_to_reg`, `iommu_set_addr_hi_to_reg`).

## Out-of-chunk observations noted for other chunks / existing tracker items

- **Missing XSA-524 backport in `r44` (already tracked in `EXP-U16/finding-01`):** Comparing `trees/r44/xen/drivers/passthrough/amd/iommu.h:54-58` with `trees/r43/xen/drivers/passthrough/amd/iommu.h:54-57` (patched by `release4.3` Patch `0503`) confirms `r44` (`qubes-vmm-xen` `main` `9b0525df4bcc`, Xen 4.22.0-1) does not include XSA-524 (`d7378932b1fc` + `ab77da87e9`). In `iommu.h:57`, `struct table_struct` merely retains the `unsigned long alloc_size;` field; the unpatched Device Table allocation and DTE initialization logic lives in `xen/drivers/passthrough/amd/iommu_init.c:83,950,1092,1258` and is already reported in `EXP-U16/finding-01`.
- **Caller constant mismatch in `iommu_cmd.c:215` (chunk `X44-0153`):** `invalidate_iotlb_pages` (`xen/drivers/passthrough/amd/iommu_cmd.c:213-215`) calls `set_field_in_reg_u32(sflag, 0, IOMMU_INV_IOTLB_PAGES_S_FLAG_MASK, IOMMU_INV_IOTLB_PAGES_S_FLAG_MASK, &entry)`, passing `_MASK` (`1`) instead of `_SHIFT` (`0`) for `shift`, which zeroes `S_FLAG` (`((1 << 1) & 1) == 0`) on multi-page / all-pages ATS IOTLB invalidations when `ats=1` (ATS is disabled by default in Xen/Qubes). That defect is in `iommu_cmd.c` (chunk `X44-0153`), not in `set_field_in_reg_u32`.

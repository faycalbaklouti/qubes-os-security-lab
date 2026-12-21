# Class Verification - X44-0329

Chunk: `X44-0329` (`r44`, assigned class `BOOT`)
Files: `xen/arch/x86/dom0_build.c:1-666` (16 functions), `xen/arch/x86/e820.c:1-693` (14 functions)
Class changes: **0** (all 30 functions confirmed `BOOT`).

## Verification summary

Every one of the 30 functions in this chunk is marked `__init` (`.init.text`), and all mutable module-local state in `dom0_build.c` and `e820.c` (except `struct e820map e820`) is `__initdata` (`.init.data`). At the end of Xen boot, `init_done()` (`xen/arch/x86/setup.c:832-878`) unregisters the init virtual region, zeroes every page from `__init_begin` to `__init_end` (`clear_page(va)`, lines 853-854), destroys Xen's virtual mappings for `.init` (`destroy_xen_mappings()`, line 868), and returns those pages to the xenheap (`init_xenheap_pages()`, line 869) right after unpausing dom0 and before any untrusted HVM/PVH qube, stub domain, or driver domain can exist.

Exhaustive call-graph checks (`xenidx.py callers` plus full-tree grep across `r44/xen`) confirm no runtime hypercall, trap, MSR, MMIO, xenstore, or device-model path reaches any function in either file:

1. **`xen/arch/x86/dom0_build.c` (16 functions, all `BOOT`):**
   - Command-line parameter handlers (`parse_dom0_mem`, `parse_amt`, `parse_dom0_max_vcpus`, `parse_dom0_nodes`, `parse_arch_dom0_param` via `xen/common/domain.c:625`): registered strictly with `custom_param()` (`.init.setup`, `xen/include/xen/param.h:47-52`), NOT `custom_runtime_param()` / `.data.paramhypfs`. They execute only in `cmdline_parse()` during early `__start_xen()` (plus `parse_dom0_mem(CONFIG_DOM0_MEM)` from `dom0_compute_nr_pages()` at boot).
   - Dom0 construction functions (`dom0_max_vcpus`, `alloc_dom0_vcpu0`, `construct_dom0`, `dom0_compute_nr_pages`, `memsize_gt_zero`, `get_memsize`, `default_nr_pages`, `dom0_paging_pages`, `initdom_check_parms`, `dom0_setup_permissions`, `process_dom0_ioports_disable`): called exclusively from `create_dom0()` (`xen/arch/x86/setup.c:1047,1083,1122` <- `__start_xen()` line 2212) and its `__init` callees `dom0_construct_pv()` / `dom0_construct_pvh()`. `CONFIG_LATE_HWDOM` is not enabled in Qubes `xen/.config`.

2. **`xen/arch/x86/e820.c` (14 functions, all `BOOT`):**
   - Core boot E820 setup (`init_e820`, `machine_specific_memory_setup`, `sanitize_e820_map`, `copy_e820_map`, `add_memory_region`, `find_max_pfn`, `clip_to_limit`, `mtrr_top_of_ram`, `reserve_dmi_region`, `print_e820_memory_map`): called solely from `__start_xen()` (`xen/arch/x86/setup.c:1476`) and `dom0_construct_pvh()` (`xen/arch/x86/hvm/dom0_build.c:1406`). (`pvh-boot.c:92` is also `__init` and not compiled because `CONFIG_XEN_GUEST` is disabled.)
   - Boot E820 query and update helpers (`e820_all_mapped`, `e820_add_range`, `e820_change_range_type`, `reserve_e820_ram`):
     - `e820_all_mapped`: called from `is_mmconf_reserved()` (`__init`, via `acpi_mmcfg_init()` <- `pci_setup()` <- `__start_xen()`) and `iommu_unity_region_ok()` (`__init`, via `acpi_iommu_init()` <- `__start_xen()`).
     - `e820_add_range`: called from `iommu_unity_region_ok()` (`__init`), `get_fam10h_pci_mmconf_base()` (`__init`), and unbuilt guest/shim paths (`hyperv.c:195`, `pv/shim.c:103`). Note that `fam10h_check_enable_mmcfg()` (`mmconf-fam10h.c:142`) is not annotated `__init` because `init_amd()` runs on APs too, but `get_fam10h_pci_mmconf_base()` is guarded by `if (!fam10h_pci_mmconf_base)` and the BSP executes `init_amd()` during `__start_xen()` (`setup.c:2050`), where either `fam10h_pci_mmconf_base` becomes non-zero or `PCI_CHECK_ENABLE_AMD_MMCONF` is cleared at line 174; neither AP startup nor S3 resume can reach `e820_add_range()`, and no untrusted guest reaches `init_amd()`.
     - `e820_change_range_type` and `reserve_e820_ram`: called solely from `__init` boot paths (`clip_to_limit`, `reserve_dmi_region`, `__start_xen`, `tboot_protect_mem_regions`, `iommu_get_extra_reserved_device_memory`, and disabled `kexec_reserve_area` / `pv/shim.c`).
   - Runtime consumers of the populated global `struct e820map e820` (such as `XENMEM_machine_memory_map` in `xen/arch/x86/mm.c:4846`) are gated by `xsm_machine_memory_map(XSM_PRIV)` (dom0 only under Qubes defaults where `CONFIG_XSM` is disabled) and only read boot-initialized firmware data.

## Functions moved to another class

None.

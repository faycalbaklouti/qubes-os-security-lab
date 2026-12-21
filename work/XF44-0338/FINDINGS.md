No leads

All 7 functions in chunk X44-0338 (`xen/arch/x86/pv/dom0_build.c:1-1107`, tree r44) remain class BOOT and are unreachable by any untrusted HVM/PVH qube, PV stub domain, or driver domain under Qubes OS defaults. No clear memory-safety defect (`code-note`) was found during the line-by-line review of the entire file.

## Class check summary

Every function in `xen/arch/x86/pv/dom0_build.c` is annotated `__init` and linked into `.init.text`. In the Qubes r44 configuration (`CONFIG_PV=y`, `CONFIG_PV32` unset, `CONFIG_SHADOW_PAGING` unset, `CONFIG_PV_SHIM` unset, `CONFIG_XSM` unset), the only call chain into this file is:

- `__start_xen()` (`xen/arch/x86/setup.c:2212`)
- `create_dom0()` (`xen/arch/x86/setup.c:1122`)
- `construct_dom0()` (`xen/arch/x86/dom0_build.c:645`)
- `dom0_construct_pv()` (`xen/arch/x86/pv/dom0_build.c:1068`)
- `dom0_construct()` (`xen/arch/x86/pv/dom0_build.c:358`) and its file-local `__init` helpers (`dom0_update_physmap`, `mark_pv_pt_pages_rdonly`, `iommu_memory_setup`, `setup_pv_physmap`, `alloc_chunk`).

`dom0_update_physmap()` also appears in `pv_shim_setup_dom()` (`xen/arch/x86/pv/shim.c:203,235`), which is likewise `__init` and is not compiled because `CONFIG_PV_SHIM` is disabled in Qubes `xen/.config`.

When boot finishes, `init_done()` (`xen/arch/x86/setup.c:847-870`) unpauses dom0, unregisters the `.init` virtual region, zeroes `[__init_begin, __init_end)`, destroys Xen's mappings for that range, and frees the pages to the xenheap. Neither dom0 nor any guest exists when these functions run, and only trusted bootloader-provided dom0 boot modules and firmware memory maps are processed.

## Memory-safety and XSA-history review

- `dom0_update_physmap` (35-44): all call sites in `dom0_construct` keep `pfn < nr_pages`, within the `vphysmap` region sized for `nr_pages` entries.
- `mark_pv_pt_pages_rdonly` (46-117): domain-page maps and unmaps are balanced across L1/L2/L3 page-boundary wraps because `vpt_end` is followed by `vstack` and at least 512 KiB of mapped padding inside `[v_start, v_end)`; `iommu_unmap()` removes pre-mapped page-table pages before marking them read-only and setting `count_info`/`type_info` (with L4 pinned).
- `iommu_memory_setup` (119-161): handles `iommu_map()` preemption (`rc > 0`) and error rollback (`rc < 0`) cleanly, marking `PGT_writable_page | PGT_validated` only on successfully mapped pages.
- `setup_pv_physmap` (163-305): panics on `[v_start, v_end]` overlap, insufficient `nr_pages`, or allocation failure; checks alignment and range bounds before installing 1 GiB/2 MiB superpages; unmaps `pl1e`, `pl2e`, `pl3e`, and `l4start` on completion.
- `alloc_chunk` (307-356): clamps `order` to `last_order` and `<= max_pages`, clears `dom0_memflags` before its single-depth recursive fallback, and maintains exact `domain_tot_pages(d)` accounting when replacing an allocation with a higher-address smaller chunk.
- `dom0_construct` (358-1066): validates ELF/bzImage headers, architecture compatibility, `initdom_check_parms()`, Xen private VA overlap, and `parms.virt_hypercall` bounds; restores idle CR3 via `switch_cr3_cr4(current, ...)` on both error exits (lines 843 and 853) and the normal exit (line 995), carrying the XSA-494 (`622c9a5ba9`) loaded-vCPU tracking fix as well as XSA-55 (`8207314d985f`) and XSA-243 (`824785e469f4`); `sizeof(struct start_info) + sizeof(struct dom0_vga_console_info)` fits well within one 4 KiB page before `vpt_start`; `BUG_ON(pfn != domain_tot_pages(d))` verifies full page-list accounting.
- `dom0_construct_pv` (1068-1097): saves CR4, clears `X86_CR4_SMAP` only across `dom0_construct()`, and unconditionally restores original CR4 before returning.
- Upstream comparison (`r43` and `/srv/qubes-lab/repos/xen` `dev-qubes` at `119f9b8f47`): the only change in `xen/arch/x86/pv/dom0_build.c` after `r44` is `8ec581a118` ("x86/PV: make better use of assign_pages()"), a cleanup replacing the per-page initrd `assign_pages()` loop with a single batched call.

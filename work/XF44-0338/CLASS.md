# Class Check: X44-0338 (`xen/arch/x86/pv/dom0_build.c:1-1107`)

Class changes: 0.

All 7 functions in chunk `X44-0338` were verified as class `BOOT` (no function moved to `G` or `D0`).

## Verification summary

Every function in `xen/arch/x86/pv/dom0_build.c` is marked `__init` and runs strictly once during host boot on the BSP before dom0 is unpaused and before any HVM/PVH qube, PV stub domain, or driver domain exists. Immediately upon unpausing dom0, `init_done()` (`xen/arch/x86/setup.c:847-870`) zeroes, unmaps, and frees `.init` memory.

| Function | Lines | Setup class | Verified class | Call chain confirming BOOT |
|---|---|---|---|---|
| `dom0_update_physmap` | 35-44 | BOOT | BOOT | `dom0_construct` (`pv/dom0_build.c:908,926,950`) <- `dom0_construct_pv` <- `construct_dom0` (`x86/dom0_build.c:645`) <- `create_dom0` (`x86/setup.c:1122`) <- `__start_xen` (`x86/setup.c:2212`). Other source reference `pv_shim_setup_dom` (`pv/shim.c:203,235`) is also `__init` and not compiled (`CONFIG_PV_SHIM` unset in Qubes `xen/.config`). |
| `mark_pv_pt_pages_rdonly` | 46-117 | BOOT | BOOT | `static __init`; called only by `dom0_construct` (`pv/dom0_build.c:818`) <- `dom0_construct_pv` <- `construct_dom0` <- `create_dom0` <- `__start_xen`. |
| `iommu_memory_setup` | 119-161 | BOOT | BOOT | `static __init`; called only by `setup_pv_physmap` (`pv/dom0_build.c:234,264`) and `dom0_construct` (`pv/dom0_build.c:662,701,942`) <- `dom0_construct_pv` <- `construct_dom0` <- `create_dom0` <- `__start_xen`. |
| `setup_pv_physmap` | 163-305 | BOOT | BOOT | `static __init`; called only by `dom0_construct` (`pv/dom0_build.c:888`) <- `dom0_construct_pv` <- `construct_dom0` <- `create_dom0` <- `__start_xen`. |
| `alloc_chunk` | 307-356 | BOOT | BOOT | `static __init`; called only by `dom0_construct` (`pv/dom0_build.c:939`) and single-depth self-recursion (`pv/dom0_build.c:332`) <- `dom0_construct_pv` <- `construct_dom0` <- `create_dom0` <- `__start_xen`. |
| `dom0_construct` | 358-1066 | BOOT | BOOT | `static __init`; called only by `dom0_construct_pv` (`pv/dom0_build.c:1086`) <- `construct_dom0` <- `create_dom0` <- `__start_xen`. |
| `dom0_construct_pv` | 1068-1097 | BOOT | BOOT | `__init`; called only by `construct_dom0` (`x86/dom0_build.c:645`) <- `create_dom0` (`x86/setup.c:1122`) <- `__start_xen` (`x86/setup.c:2212`). |

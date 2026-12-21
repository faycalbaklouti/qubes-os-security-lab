# Class Verification for X44-0364

No functions moved to another class (0 class changes). All 37 functions in `xen/common/zstd/decompress.c:1501-2519` remain in class `BOOT`.

## Verification evidence

1. **Hypervisor compilation and section placement (`r44`):**
   - `xen/common/zstd/decompress.c` is included exclusively by `xen/common/unzstd.c:62` (`#include "zstd/decompress.c"`).
   - `xen/common/Makefile:67` compiles `unzstd.c` as `unzstd.init.o` (`obj-bin-$(CONFIG_X86)`).
   - All 26 compiled functions (`built=yes`) are annotated `__init`; the remaining 11 functions (`built=no`) are guarded by `#ifdef BUILD_DEAD_CODE`, which is never defined in the Xen build.
   - `init_done()` (`xen/arch/x86/setup.c:853-870`) zeroes `__init_begin..__init_end`, destroys Xen's mappings for the `.init` section, and returns the pages to xenheap before dom0 or any guest executes.
2. **Complete hypervisor call chain:**
   - Every compiled function in `X44-0364` is called only inside `xen/common/zstd/decompress.c` or `xen/common/unzstd.c` (confirmed via `xenidx.py callers` and full-tree `grep`, including the three non-static `__init` functions `ZSTD_isSkipFrame`, `ZSTD_freeDDict`, and `ZSTD_freeDStream`).
   - `unzstd()` (`xen/common/unzstd.c:145`) is called only from `decompress()` (`xen/common/decompress.c:35`, `__init`), which passes `fill=NULL, flush=NULL` (taking `decompress_single()`).
   - `decompress()` is called only from `bzimage_parse()` (`xen/arch/x86/bzimage.c:130`, `__init`).
   - `bzimage_parse()` is called only from `pvh_load_kernel()` (`xen/arch/x86/hvm/dom0_build.c:667`) and `dom0_construct()` (`xen/arch/x86/pv/dom0_build.c:429`), both `__init`, reached only via `dom0_construct_pvh()` / `dom0_construct_pv()` -> `construct_dom0()` (`xen/arch/x86/dom0_build.c:630`) -> `create_dom0()` (`xen/arch/x86/setup.c:1122,2212`) -> `__start_xen()`.
   - The only input ever processed is the boot-supplied dom0 bzImage kernel payload; no hypercall, xenstore value, device model request, or guest-controlled buffer can reach this code.
3. **Dom0 tools / stubdom exclusion:**
   - `tools/libs/guest/xg_dom_decompress_unsafe_zstd.c:38` also includes `../../xen/common/unzstd.c`, but `tools/libs/guest/Makefile.common:58-66` only compiles it when `CONFIG_LIBXC_MINIOS=y` (`stubdom/Makefile:292`, Mini-OS stubdomains).
   - It is not compiled into dom0 `libxenguest` (`meta/r44/tools/cus.tsv` has zero zstd/decompress entries; `xg_dom_bzimageloader.c` uses system `<zstd.h>` when `HAVE_ZSTD` is set), and Qubes OS boots qubes from dom0-supplied kernels or in-guest PVGRUB2 and uses Linux PV64 stubdomains for HVM.

# Class Check for Chunk X44-0358

No functions changed class (`0` class changes). All 10 functions across all 4 files remain **BOOT**.

## Verification per File

1. **`xen/common/unlzo.c`** (`get_unaligned_be16`, `get_unaligned_be32`, `parse_header`, `unlzo`) — **BOOT** (unchanged):
   - Hypervisor build: `xen/common/Makefile:67` builds `unlzo.init.o` under `obj-bin-$(CONFIG_X86)` with `-DINIT_SECTIONS_ONLY` (`xen/Rules.mk:133,273`). `init_done()` (`xen/arch/x86/setup.c:852-867`) zeros, unmaps, and frees `__init_begin..__init_end` right after unpausing dom0, before any guest domain can exist.
   - `get_unaligned_be16` (39-46) and `get_unaligned_be32` (48-55) sit in `#else` of `#ifdef __XEN__` and are not built in Xen (`built=no`; Xen uses `xen/include/xen/unaligned.h`).
   - Sole hypervisor caller of `unlzo()` is `xen/common/decompress.c:29` (`decompress()`, `__init`) <- `xen/arch/x86/bzimage.c:130` (`bzimage_parse()`, `__init`) <- `xen/arch/x86/hvm/dom0_build.c:667` (`pvh_load_kernel()`, `__init`) and `xen/arch/x86/pv/dom0_build.c:429` (`dom0_construct()`, `__init`), decompressing only the trusted dom0 kernel boot module (`bi->mods[0]`).
   - Tools check: `tools/libs/guest/xg_dom_decompress_unsafe_lzo1x.c:38` `#include`s `../../xen/common/unlzo.c`, but `tools/libs/guest/Makefile.common:58-66` builds it only under `ifeq ($(CONFIG_LIBXC_MINIOS),y)` (Mini-OS stubdoms). Qubes dom0 `libxenguest` builds the `!__MINIOS__` path in `xg_dom_bzimageloader.c` (using system libraries) and does not compile or ship Mini-OS domain-builder stubdoms.

2. **`xen/common/unxz.c`** (`unxz`) — **BOOT** (unchanged):
   - Hypervisor build: `xen/common/Makefile:67` builds `unxz.init.o` (`.init.*`, freed in `init_done()`).
   - Sole hypervisor caller: `xen/common/decompress.c:23` (`decompress()`, `__init`) <- `bzimage_parse()` <- `pvh_load_kernel()` / `dom0_construct()` (trusted dom0 kernel only).
   - Tools check: `tools/libs/guest/xg_dom_decompress_unsafe_xz.c:40` is likewise `CONFIG_LIBXC_MINIOS=y` only, not built in Qubes dom0 `libxenguest`.

3. **`xen/common/unzstd.c`** (`handle_zstd_error`, `decompress_single`, `unzstd`) — **BOOT** (unchanged):
   - Hypervisor build: `xen/common/Makefile:67` builds `unzstd.init.o` (`.init.*`, freed in `init_done()`).
   - Sole hypervisor caller of `unzstd()`: `xen/common/decompress.c:35` (`decompress()`, `__init`) <- `bzimage_parse()` <- `pvh_load_kernel()` / `dom0_construct()` (trusted dom0 kernel only). `handle_zstd_error()` and `decompress_single()` are `static __init` helpers called only inside `unzstd.c`.
   - Tools check: `tools/libs/guest/xg_dom_decompress_unsafe_zstd.c:38` is likewise `CONFIG_LIBXC_MINIOS=y` only, not built in Qubes dom0 `libxenguest`.

4. **`xen/common/warning.c`** (`warning_add`, `warning_print`) — **BOOT** (unchanged):
   - Hypervisor build: `xen/common/Makefile:64` builds `warning.init.o` (`obj-bin-y`), placing both functions and `nr_warnings`/`warnings[]` (`__initdata`) in `.init.*`, freed in `init_done()`.
   - Every x86 caller of `warning_add()` executes strictly on the BSP during boot before `.init.*` is freed:
     - `xen/drivers/char/console.c:1152` (`console_init_preirq()`, `__init`, called at `xen/arch/x86/setup.c:1240`);
     - `xen/arch/x86/cpu/amd.c:1166` (`init_amd()`, gated by `if (c == &boot_cpu_data && ...)` — `identify_cpu(&boot_cpu_data)` is called solely at `xen/arch/x86/setup.c:2050`, while AP/hotplug bringup at `xen/arch/x86/smpboot.c:110` passes `&cpu_data[id]`, never `&boot_cpu_data`);
     - `xen/arch/x86/hvm/hvm.c:206` (`hvm_enable()`, `presmp_initcall`);
     - `xen/arch/x86/spec_ctrl.c:1046,2205,2333` (`div_calculations()`, `init_speculation_mitigations()`, `__init`, called at `xen/arch/x86/setup.c:2088`);
     - `xen/common/sched/cpupool.c:162` (`cpupool_gran_init()`, `__init`, called from `cpupool_init()`, `__initcall`);
     - `xen/arch/x86/extable.c:215` (`stub_selftest()`, `__initcall` and `init_done():845`, guarded by `CONFIG_SELF_TESTS` which is disabled in Qubes `xen/.config`).
     - Arm callers (`xen/arch/arm/*`) are not compiled on x86.
   - Sole caller of `warning_print()` is `xen/drivers/char/console.c:1185` (`console_endboot()`, `__init`), called solely at `xen/arch/x86/setup.c:2220` (`__start_xen()`).

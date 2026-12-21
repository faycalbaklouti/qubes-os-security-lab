# Reachability Class Check - X43-0114

Chunk `X43-0114` (`xen/common/earlycpio.c:1-151`, 1 function, tree `r43`) was classed `BOOT` by the setup lane.

- **Moved to `G`:** `0` functions. No HVM or PVH qube, PV64 stub domain, or PCI-passthrough driver domain can reach `find_cpio_data()` directly or through data dom0 passes on.
- **Moved to `D0`:** `0` functions. No post-boot or dom0-hypercall path can invoke `find_cpio_data()`.
- **Remain `BOOT`:** `1` function (`find_cpio_data`, lines 71-150).

**Total class changes:** `0`.

## Class Verification for `xen/common/earlycpio.c:find_cpio_data` (lines 71-150)

- **Section placement and disposal:** `find_cpio_data()` is annotated `__init` (`xen/common/earlycpio.c:71`) and compiled as `common/earlycpio.init.o` (`xen/common/Makefile:62`), with `.rodata` renamed to `.init.rodata` and verified zero-sized `.text`/`.data`/`.bss`. At the end of `__start_xen()`, `init_done()` (`xen/arch/x86/setup.c:755-777`) zeroes every page in `[__init_begin, __init_end)`, unmaps the region via `destroy_xen_mappings()`, and frees the pages to `xenheap` before any unprivileged guest exists.
- **Complete call graph in `r43`** (verified via `xenidx.py callers` and full-tree `grep` for `find_cpio_data` and `earlycpio`):
  1. `microcode_scan_module()` (`xen/arch/x86/cpu/microcode/core.c:155`, call at line 196, `static void __init`) <- `microcode_grab_module()` (`core.c:207`, call at line 220, `static void __init`) <- `early_microcode_init()` (`core.c:864`, call at line 911, `int __init`) <- `__start_xen()` (`xen/arch/x86/setup.c:1327`).
  2. `microcode_scan_module()` (`core.c:196`) <- `microcode_init_cache()` (`core.c:807`, call at line 818, `int __init`) <- `__start_xen()` (`xen/arch/x86/setup.c:1877`).
- **Inputs:** `path` is a compile-time literal (`"kernel/x86/microcode/AuthenticAMD.bin"` or `"kernel/x86/microcode/GenuineIntel.bin"`), `data` and `len` come solely from multiboot modules loaded by the host bootloader from dom0 `/boot` and mapped via `bootstrap_map(&mod[i])`, and `nextoff` points to a local stack variable `&offset`. Late microcode loading (`XENPF_microcode_update`) does not call `find_cpio_data()`.
- **Conclusion:** Setup class `BOOT` is accurate; no functions moved.

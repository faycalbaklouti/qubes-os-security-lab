# Class Check - X44-0321

Class changes: `0` (no functions moved from `BOOT` to `G`).

All 4 functions in chunk `X44-0321` (`xen/arch/x86/bzimage.c:1-149`, tree `r44`) were traced across every direct and indirect caller in both `r44` and `r43` using `xenidx.py callers` and full-tree `grep` under Qubes OS defaults (`CONFIG_XSM` disabled, `CONFIG_PV=y`, `CONFIG_HVM=y`, `CONFIG_PV32` disabled, `CONFIG_SHADOW_PAGING` disabled, `CONFIG_XEN_GUEST` disabled so `CONFIG_PV_SHIM` is not built, `CONFIG_KEXEC` disabled, PVH AppVMs, PV64 stub domains, and PCI-passthrough driver domains). None of the 4 functions can be reached by an untrusted guest, stub domain, or driver domain, and no dom0 runtime tool or hypercall passes guest-controlled data into them.

## Reachability gates verified

1. **Init-only compilation and unmapping before any guest runs (`bzimage.init.o` + `init_done()`):**
   - `xen/arch/x86/Makefile:18` builds `xen/arch/x86/bzimage.c` as `obj-bin-y += bzimage.init.o`, which verifies that `.text`, `.data`, and `.bss` have size `0` and moves all read-only data into `.init.rodata`.
   - Every function in the file is marked `__init` (`output_length`, `bzimage_check`, `bzimage_headroom`, `bzimage_parse`), and the only file-scope variable (`orig_image_len` at line 71) is marked `__initdata`.
   - At the end of hypervisor boot, `init_done()` (`xen/arch/x86/setup.c:832-877`) zeroes every page in `[__init_begin, __init_end)` (lines 853-854), destroys Xen's virtual mappings for the init region (`destroy_xen_mappings()`, line 868), and returns the physical pages to the xenheap (`init_xenheap_pages()`, line 869) right as dom0 is unpaused and before any unprivileged guest exists.

2. **Exclusive `__start_xen()` boot call chains on trusted bootloader module `bi->mods[0]`:**
   - `bi->mods[0]` is unconditionally designated as the dom0 kernel module at `xen/arch/x86/setup.c:1330-1331` (`bi->mods[0].kind = BOOTMOD_KERNEL; bi->domains[0].kernel = &bi->mods[0];`), with `MAX_NR_BOOTDOMS == 1` (`xen/arch/x86/include/asm/bootinfo.h:20`).
   - `bzimage_headroom()` has exactly one call site in Xen: `__start_xen()` at `xen/arch/x86/setup.c:1521` (`bzimage_headroom(bootstrap_map_bm(&bi->mods[0]), bi->mods[0].size)`), executed during early boot before SMP bring-up and before any domain exists.
   - `bzimage_parse()` has exactly two call sites in Xen:
     - PV dom0 construction: `dom0_construct()` (`xen/arch/x86/pv/dom0_build.c:429`) <- `dom0_construct_pv()` (`pv/dom0_build.c:1086`) <- `construct_dom0()` (`xen/arch/x86/dom0_build.c:645`) <- `create_dom0()` (`xen/arch/x86/setup.c:1122`) <- `__start_xen()` (`xen/arch/x86/setup.c:2212`).
     - PVH dom0 construction: `pvh_load_kernel()` (`xen/arch/x86/hvm/dom0_build.c:667`) <- `dom0_construct_pvh()` (`hvm/dom0_build.c:1382`) <- `construct_dom0()` (`xen/arch/x86/dom0_build.c:643`) <- `create_dom0()` (`xen/arch/x86/setup.c:1122`) <- `__start_xen()` (`xen/arch/x86/setup.c:2212`).
   - `output_length()` and `bzimage_check()` are `static __init` helpers called only from `bzimage_headroom()` and `bzimage_parse()`.

3. **No PV shim, hyperlaunch, kexec, or userspace cross-reachability:**
   - `CONFIG_XEN_GUEST` is not set in Qubes `r44` (`xen/.config`), so `CONFIG_PV_SHIM` (`depends on PV && XEN_GUEST` in `xen/arch/x86/Kconfig:288-290`) is not built (confirmed absent from `meta/r44/build/dwarf-functions.tsv`).
   - `CONFIG_KEXEC` is not set in Qubes `r44` (`xen/.config`), and kexec does not reference `bzimage.c`.
   - `tools/libs/guest/xg_dom_bzimageloader.c` is a separate userspace toolstack file (outside `X44-0321` and excluded in `tools-selection.tsv` because Qubes boots guests from dom0-supplied kernels or in-guest GRUB).

## Per-function class verification

| Function | Lines | Built | Setup class | Verified class | Reachability path and gate |
|---|---:|---|---|---|---|
| `output_length` | 11-14 | yes | BOOT | BOOT (unchanged) | `static __init` in `bzimage.init.o`; called only by `bzimage_headroom` (`bzimage.c:94`) and `bzimage_parse` (`bzimage.c:127`) during `__start_xen()`; wiped and unmapped by `init_done()` (`setup.c:853-869`). |
| `bzimage_check` | 55-69 | yes | BOOT | BOOT (unchanged) | `static __init` in `bzimage.init.o`; called only by `bzimage_headroom` (`bzimage.c:80`) and `bzimage_parse` (`bzimage.c:110`) during `__start_xen()`; wiped and unmapped by `init_done()` (`setup.c:853-869`). |
| `bzimage_headroom` | 73-104 | yes | BOOT | BOOT (unchanged) | `__init` in `bzimage.init.o`; called solely by `__start_xen()` (`xen/arch/x86/setup.c:1521`) on bootloader-provided `bi->mods[0]` before any domain is created; wiped and unmapped by `init_done()`. |
| `bzimage_parse` | 106-139 | yes | BOOT | BOOT (unchanged) | `__init` in `bzimage.init.o`; called solely by `dom0_construct()` (`pv/dom0_build.c:429`) and `pvh_load_kernel()` (`hvm/dom0_build.c:667`) via `construct_dom0()` <- `create_dom0()` <- `__start_xen()` (`setup.c:2212`); wiped and unmapped by `init_done()`. |

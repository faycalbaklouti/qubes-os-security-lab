# Class check for X44-0359

No class changes (0 functions moved). All 14 functions in `xen/common/xz/crc32.c:1-49` and `xen/common/xz/dec_bcj.c:1-574` remain class `BOOT`.

## Justification

1. **Hypervisor build and linkage (`common/unxz.init.o`)**:
   - `xen/common/Makefile:67` builds `unxz.init.o` via `obj-bin-$(CONFIG_X86)`, which adds `-DINIT_SECTIONS_ONLY` (`xen/Rules.mk:133`).
   - `xen/common/unxz.c:103` defines `#define XZ_EXTERN static` before including `xz/crc32.c` (`unxz.c:144`) and `xz/dec_bcj.c` (`unxz.c:147`), giving all functions internal linkage in `common/unxz.init.o` and placing all code in `.init.text` (`__init`) and `xz_crc32_table` in `.init.data` (`__initdata`).
   - Under Qubes x86 `xen/.config` (`CONFIG_X86=y`; `CONFIG_PPC`, `CONFIG_ARM`, `CONFIG_IA64`, `CONFIG_SPARC` unset; `XZ_DEC_ARMTHUMB` never defined), `xen/common/unxz.c:109-123` enables only `XZ_DEC_X86`. Five architecture filters (`bcj_powerpc`, `bcj_ia64`, `bcj_arm`, `bcj_armthumb`, `bcj_sparc`) are compiled out (`built=no`).

2. **Exclusive boot-time caller chain**:
   - `__start_xen()` (`xen/arch/x86/setup.c:2212`)
   - `-> create_dom0()` (`xen/arch/x86/setup.c:1122`)
   - `-> construct_dom0()` (`xen/arch/x86/dom0_build.c:643,645`)
   - `-> dom0_construct_pvh() -> pvh_load_kernel()` (`xen/arch/x86/hvm/dom0_build.c:1382,667`) or `dom0_construct_pv() -> dom0_construct()` (`xen/arch/x86/pv/dom0_build.c:1086,429`)
   - `-> bzimage_parse()` (`xen/arch/x86/bzimage.c:130`)
   - `-> decompress()` (`xen/common/decompress.c:23`)
   - `-> unxz()` (`xen/common/unxz.c:160`)
   - The input is exclusively the bootloader-provided dom0 kernel module. Immediately after dom0 is unpaused, `init_done()` (`xen/arch/x86/setup.c:832-871`) zeroes, unmaps, and returns all `.init` memory to xenheap before any unprivileged guest, stub domain, or driver domain exists.

3. **Other tree references checked and ruled out under Qubes x86 defaults**:
   - `xen/arch/arm/efi/efi-dom0.c:32` includes `crc32.c` only on ARM builds (`CONFIG_ARM` is not set).
   - `tools/libs/guest/xg_dom_decompress_unsafe_xz.c:40` includes `xen/common/unxz.c` only when `CONFIG_LIBXC_MINIOS=y` (`tools/libs/guest/Makefile.common:58-65`, Mini-OS stubdoms). Qubes dom0 `libxenguest` builds without `CONFIG_LIBXC_MINIOS` (using system `liblzma` in `xg_dom_bzimageloader.c:156-288`), boots qubes with dom0-supplied kernels or in-guest GRUB, and runs Linux PV64 stub domains rather than Mini-OS stub domains.

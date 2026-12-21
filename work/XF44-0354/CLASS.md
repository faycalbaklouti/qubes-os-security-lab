# Class Check: X44-0354 (`xen/common/libelf/libelf-tools.c:1-391`)

No functions moved to another class (`0` class changes). All 30 functions in `xen/common/libelf/libelf-tools.c` remain `BOOT`.

## Justification

### 1. Hypervisor build (`xen/common/libelf/libelf-tools.c`)

- `xen/common/libelf/Makefile` links `libelf-tools.o`, `libelf-loader.o`, and `libelf-dominfo.o` into `libelf.o` and renames `.text`, `.data`, and `$(SPECIAL_DATA_SECTIONS)` to `.init.*` (`OBJCOPYFLAGS := $(foreach s,$(SECTIONS),--rename-section .$(s)=.init.$(s))`).
- `xen/arch/x86/setup.c:832-870` (`init_done()`) unpauses dom0, clears every page of `__init_begin..__init_end`, destroys their Xen mappings (`destroy_xen_mappings()`), and frees the pages to xenheap (`init_xenheap_pages()`). None of the 30 functions remains mapped after Xen boot completes, before dom0 runs or any guest domain can be created.
- Every hypervisor caller of `libelf` is `__init` and runs strictly from `__start_xen()` (`xen/arch/x86/setup.c`) on the bootloader-supplied dom0 boot module (`bi->mods[0]`):
  - `__start_xen()` (`setup.c:1521`) -> `bzimage_headroom()` (`xen/arch/x86/bzimage.c:73`) -> `elf_is_elfbinary()`.
  - `__start_xen()` (`setup.c:2212`) -> `create_dom0()` (`setup.c:1037`) -> `construct_dom0()` (`xen/arch/x86/dom0_build.c:630`) -> `dom0_construct_pv()` -> `dom0_construct()` (`xen/arch/x86/pv/dom0_build.c:358`) or `dom0_construct_pvh()` -> `pvh_load_kernel()` (`xen/arch/x86/hvm/dom0_build.c:646`) -> `bzimage_parse()`, `elf_init()`, `elf_parse_binary()`, `elf_xen_parse()`, `elf_load_binary()`, `elf_check_broken()`, `elf_round_up()`.
- `CONFIG_LIVEPATCH` and `CONFIG_KEXEC` are unset in `xen/.config` (and neither uses `libelf`), and no dom0less/hyperlaunch multi-domain builder is enabled on x86.
- `elf_sym_by_name()` (only called by uncalled `elf_lookup_addr()`) and `elf_sym_by_index()` have zero callers in `xen/` or `tools/` and are compiled into `.init.text`.

### 2. Dom0 tools copy cross-check (`tools/libs/guest/` and `tools/xcutils/readnotes.c`)

`xen/common/libelf/libelf-tools.c` is also compiled into `libxenguest` (`tools/libs/guest/Makefile.common:30`) and linked by `readnotes`, which `tools-selection.tsv` excluded. That exclusion was verified against the Qubes OS repositories:

- `qubes-vmm-xen/xen.spec.in:445` configures Xen with `--disable-pygrub`.
- `qubes-core-admin/templates/libvirt/xen.xml` and `qubes-core-admin/qubes/vm/qubesvm.py:2432` pass only dom0-owned binaries to `libxl`/`libxenguest`: dom0 `/var/lib/qubes/vm-kernels/<kernel>/vmlinuz` (or dom0 `pvgrub2-pvh`/`pvgrub2` when `kernel=""`, which loads guest kernels inside the guest), dom0 `hvmloader` or `/usr/share/edk2/xen/OVMF.fd`, and dom0 `qemu-stubdom-linux-kernel`.
- Qubes does not invoke `readnotes` on untrusted guest files and does not use `xc_domain_restore`.

No HVM/PVH qube, PV stub domain, or PCI driver domain can reach any function in `libelf-tools.c` directly or via data dom0 forwards.

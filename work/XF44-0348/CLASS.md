# Class check for X44-0348 (`xen/common/bunzip2.c`, `xen/common/decompress.c`)

**Result: 0 class changes.** All 8 functions remain class `BOOT`.

## Verification

1. **Hypervisor (`xen/`) reachability**:
   - `xen/common/Makefile:67` builds both files solely as `.init.o` objects gated on `CONFIG_X86`:
     `obj-bin-$(CONFIG_X86) += $(foreach n,decompress bunzip2 unxz unlzma lzo unlzo unlz4 unzstd,$(n).init.o)`
   - All 8 functions (`get_bits`, `get_next_block`, `read_bunzip`, `nofill`, `start_bunzip`, `bunzip2`, `error`, `decompress`) are annotated `__init`.
   - `xen/common/decompress.c:11` (`decompress`) has a single caller in the entire Xen tree: `bzimage_parse()` at `xen/arch/x86/bzimage.c:130`.
   - `bzimage_parse()` has only two callers: `dom0_construct_pv()` (`xen/arch/x86/pv/dom0_build.c:429`) and `pvh_load_kernel()` (`xen/arch/x86/hvm/dom0_build.c:667`), both invoked exclusively from `construct_dom0()` (`xen/arch/x86/dom0_build.c:630`) <- `create_dom0()` (`xen/arch/x86/setup.c:1122`) <- `__start_xen()` (`xen/arch/x86/setup.c:2212`).
   - `CONFIG_PV_SHIM` is not enabled in Qubes `xen/.config`, and `construct_dom0()` enforces `BUG_ON(!pv_shim && d->domain_id != 0)`.
   - After `create_dom0()` finishes, `init_done()` (`xen/arch/x86/setup.c:832-870`) zeroes `__init_begin..__init_end`, calls `destroy_xen_mappings()`, and returns the init pages to the xenheap before any guest domain can be created or run.
   - No hypercall, trap, MMIO, MSR, xenstore, event-channel, grant, or device-model path can reach any function in this chunk.

2. **Tools (`tools/`) inclusion check**:
   - `tools/libs/guest/xg_dom_decompress_unsafe_bzip2.c:8` includes `../../xen/common/bunzip2.c`.
   - However, `tools/libs/guest/Makefile.common:58-66` compiles `xg_dom_decompress_unsafe_bzip2.o` only when `CONFIG_LIBXC_MINIOS=y` (Mini-OS stubdomains).
   - Qubes OS sets `%define build_stubdom 0` in `qubes-vmm-xen/xen.spec.in:19` (Qubes uses Linux stubdomains rather than Mini-OS stubdomains), and `meta/r44/tools/` confirms `xg_dom_decompress_unsafe_bzip2.c` is not compiled in the Qubes tools build.
   - In dom0's `libxenguest.so`, `#ifndef __MINIOS__` in `tools/libs/guest/xg_dom_bzimageloader.c:38-140` uses system `libbz2` (`HAVE_BZLIB`, `BuildRequires: bzip2-devel`), and Qubes boots dom0-supplied kernels rather than parsing guest-controlled kernels in dom0 `libxenguest`.

No function in X44-0348 is reachable by an HVM/PVH qube, a stub domain, or a driver domain under Qubes OS defaults.

# Findings — X44-0333

No leads.

Both functions in `xen/arch/x86/hvm/quirks.c` (`dmi_hvm_deny_port80` at lines 17-26 and `check_port80` at lines 28-80) are `static __init` boot-only routines invoked once on the BSP via `__start_xen()` (`xen/arch/x86/setup.c:2173`) -> `do_initcalls()` (`xen/common/kernel.c:423`) before `create_dom0()` and freed in `init_done()` (`setup.c:854-873`). No HVM/PVH qube, stub domain, or driver domain can reach either function or control any input they process (Xen boot command line `hvm_port80` and host firmware DMI/SMBIOS strings).

Both functions were also checked for boot/dom0-only memory-safety defects:
- `dmi_hvm_deny_port80`: dereferences only `id->ident` (guaranteed non-NULL by `while (d->ident)` in `dmi_check_system()` at `xen/arch/x86/dmi_scan.c:712` and compile-time string literals in all 5 entries), passes `id->ident` safely via `%s` to `printk`, and conditionally assigns scalar `hvm_port80_allowed = 0`.
- `check_port80`: `hvm_no_port80_dmi_table` (`__initconstrel`) initializes `DMI_BOARD_VENDOR` (7) and `DMI_BOARD_NAME` (8) (`< DMI_STRING_MAX` = 10) with zero-filled trailing match slots (`DMI_NONE` = 0) and a `{ }` sentinel (`.ident = NULL`), runs after `dmi_scan_machine()` and before `dmi_end_boot()`, and `__set_bit(0x80, hvm_io_bitmap)` writes constant bit 128 within the statically allocated `3 * PAGE_SIZE` (`98,304`-bit) `hvm_io_bitmap` (`xen/arch/x86/hvm/hvm.c:89-90`).
- Boot ordering against all consumers of `hvm_port80_allowed` and `hvm_io_bitmap` is consistent: `hvm_enable()` (`presmp_initcall`, `hvm.c:212-221`) runs first, `check_port80()` (`__initcall`) runs before `create_dom0()` (`xen/arch/x86/dom0_build.c:548`) and before `.rodata/ro_after_init` is write-protected in `init_done()` (`setup.c:878`), and `nestedhvm_vcpu_iomap_get()` (`xen/arch/x86/hvm/nestedhvm.c:172`) checks `!hvm_port80_allowed` dynamically.
- Upstream (`QubesOS/xen` `/srv/qubes-lab/repos/xen`) is byte-identical to `r44`; `r43` differs only on line 14 (`s8 __read_mostly` vs `int8_t __ro_after_init`). `xsa-history.tsv` has no XSAs for `xen/arch/x86/hvm/quirks.c`.

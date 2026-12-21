# Reachability Class Check — X44-0333

No functions in chunk `X44-0333` were moved to another class. Both functions in `xen/arch/x86/hvm/quirks.c` remain class `BOOT` under Qubes OS defaults (`CONFIG_HVM=y`, `CONFIG_XSM` unset, AppVMs as PVH, HVM qubes with PV64 Linux stub domains, driver domains with PCI passthrough).

## Per-function verification

### `xen/arch/x86/hvm/quirks.c` (2 functions — remains BOOT)

- **`dmi_hvm_deny_port80` (`xen/arch/x86/hvm/quirks.c:17-26`) — remains BOOT:**
  - Declared `static int __init cf_check`; internal linkage and placed in `.init.text`.
  - Referenced only as `.callback` in the 5 entries of the function-local `static const struct dmi_system_id __initconstrel hvm_no_port80_dmi_table[]` inside `check_port80()` (`quirks.c:37,44,51,58,65`).
  - Reached exclusively through `__start_xen()` (`xen/arch/x86/setup.c:2173`) -> `do_initcalls()` (`xen/common/kernel.c:423`) -> `check_port80()` (`quirks.c:74`) -> `dmi_check_system()` (`xen/arch/x86/dmi_scan.c:721`).
  - Inputs are `id->ident` (compile-time string literals from `hvm_no_port80_dmi_table`) and `int8_t __ro_after_init hvm_port80_allowed` (initialized to `-1`, optionally set to `0` or `1` via `boolean_param("hvm_port80", hvm_port80_allowed)` during `cmdline_parse()` at `setup.c:1217`; not registered in hypfs and write-protected in `init_done()` at `setup.c:878`).
  - `.init` code and data are zeroed and unmapped/freed in `init_done()` (`setup.c:854-873`) before any unprivileged guest, stub domain, or driver domain exists. Neither firmware DMI tables nor Xen's boot command line are attacker-controlled under the threat model.

- **`check_port80` (`xen/arch/x86/hvm/quirks.c:28-80`) — remains BOOT:**
  - Declared `static int __init cf_check` and registered only via `__initcall(check_port80)` (`quirks.c:81`).
  - Called once on the BSP during `__start_xen()` -> `do_initcalls()` (`setup.c:2173`), after `cmdline_parse()` (`setup.c:1217`), `dmi_scan_machine()` (`setup.c:1961`), and `do_presmp_initcalls()` -> `hvm_enable()` (`setup.c:2129`, `xen/arch/x86/hvm/hvm.c:158-221`), and before `create_dom0()` (`setup.c:2212`), `dmi_end_boot()` (`setup.c:2225`), and `init_done()` (`setup.c:832-880`).
  - Reads only host firmware DMI strings populated by `dmi_scan_machine()` into `dmi_ident[]` and boot parameter `hvm_port80_allowed`, and sets constant bit `0x80` in `hvm_io_bitmap` (`hvm.c:89-90`, size `3 * PAGE_SIZE`) when `!hvm_port80_allowed`.
  - Unmapped and freed in `init_done()`; no hypercall, trap, I/O, xenstore, or dom0 runtime path can reach it.

# Class Changes for X44-0385

Setup lane class for chunk `X44-0385` (`xen/drivers/video/lfb.c`, `vesa.c`, `vga.c`): `BOOT`.

## Functions moved to another class (2)

### 1. `xen/drivers/video/vga.c:vga_noop_puts` (line 23): `BOOT` -> `G`
- **Justification / path:**
  Under Qubes OS defaults (`CONFIG_VIDEO=y`, `CONFIG_VGA=y`, `GRUB_CMDLINE_XEN_DEFAULT` with `console=none` and no `vga=keep`, release build with `NDEBUG`), `video_puts` is initialized to `vga_noop_puts` (`xen/drivers/video/vga.c:24`) and stays `vga_noop_puts` after boot (even when `console=vga` is enabled without `vga=keep`, `video_endboot()` resets `video_puts = vga_noop_puts` at `vga.c:101`).
  At runtime, any untrusted HVM/PVH qube, stub domain, or driver domain can trigger rate-limited `XENLOG_G_ERR` or `XENLOG_G_WARNING` messages (below `XENLOG_GUEST_UPPER_THRESHOLD=2` under `NDEBUG` in `xen/drivers/char/console.c:154`), for example via `gprintk(XENLOG_ERR, ...)` / `gprintk(XENLOG_WARNING, ...)` in `xen/arch/x86/hvm/mmio.c:41`, `xen/arch/x86/hvm/vioapic.c:186`, or `xen/arch/x86/hvm/viridian/viridian.c:987`. That executes:
  `guest_printk()` (`console.c:1068`) -> `vprintk_common()` (`console.c:1002`) -> `__putstr()` (`console.c:741`, `flags = CONSOLE_ALL` which includes `CONSOLE_VIDEO = BIT(2, U)`) -> `console_send()` (`console.c:718`) -> `video_puts(str, len)` (`console.c:727`) -> `vga_noop_puts(str, len)` (`vga.c:23`).
- **Audit result:** `clean` — the function body is an empty no-op `{}` that ignores `s` and `nr` and touches no memory or state.

### 2. `xen/drivers/video/vga.c:fill_console_start_info` (lines 199-203): `BOOT` -> `D0`
- **Justification / path:**
  In addition to the boot-time caller `dom0_construct()` (`xen/arch/x86/pv/dom0_build.c:973`, `__init`), `fill_console_start_info()` is called at runtime from the platform hypercall handler `do_platform_op()` (and `compat_platform_op()` built from the same source) in `xen/arch/x86/platform_hypercall.c:921-933` (`case XENPF_get_dom0_console`, calling `fill_console_start_info(&op->u.dom0_console)` at line 926).
  `do_platform_op()` enforces `xsm_platform_op(XSM_PRIV, op->cmd)` at `platform_hypercall.c:254` before dispatching `op->cmd`. Under Qubes defaults (`# CONFIG_XSM is not set`), `xen/include/xsm/dummy.h:606-610` checks `XSM_PRIV` (`is_control_domain(current->domain)`), restricting this runtime path strictly to dom0.
- **Audit result:** `unreachable` by any untrusted guest (`dom0 only`).

## Functions remaining `BOOT` (15)

- `xen/drivers/video/lfb.c`: `lfb_show_line`, `lfb_redraw_puts`, `lfb_scroll_puts`, `lfb_carriage_return`, `lfb_init`, `lfb_free`.
- `xen/drivers/video/vesa.c`: `parse_font_height`, `lfb_base`, `vesa_early_init`, `vesa_init`, `lfb_flush`, `vesa_endboot`.
- `xen/drivers/video/vga.c`: `video_init`, `video_endboot`, `vga_text_puts`.

Note on non-default `vga=keep`: under Qubes defaults (`console=none`, no `vga=keep`), `video_init()` does not run, `vesa_init()` returns early on `!font`, and even if `console=vga` is passed without `vga=keep`, `video_endboot()` (`setup.c:2220`) resets `video_puts = vga_noop_puts` before `init_done()` (`setup.c:847`) unpauses dom0. Only if an admin explicitly overrides Xen's boot command line with both `console=vga` and `vga=...,keep` (which hides the boot VGA PCI device from dom0 via `pci_hide_device()`) would `lfb_scroll_puts` -> `lfb_show_line` -> `lfb_flush` (LFB) or `vga_text_puts` (VGA text mode 3) remain installed as `video_puts` post-boot. Even in that non-default configuration, `lfb_redraw_puts`, `lfb_init`, `lfb_free`, `lfb_carriage_return`, `vesa_early_init`, `vesa_init`, `vesa_endboot`, `video_init`, `video_endboot`, `parse_font_height`, and `lfb_base` remain strictly boot-only.

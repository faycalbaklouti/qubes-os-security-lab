# Reachability Class Check — Chunk X44-0303 (`xen/drivers/char/ns16550.c:1-769`)

**Result:** 0 functions moved to another class.

All 27 compiled functions in `xen/drivers/char/ns16550.c:1-769` remain in their D0/BOOT classification (none are attacker-reachable G-class under Qubes OS defaults). One function (`ns16550_vuart_info`, lines 668–673) is `#ifdef CONFIG_ARM` (`built=no`, `not-built` on Qubes x86_64), matching `chunks/X44-0303.tsv`.

## Verification of all potential attacker-reachability paths

1. **Boot registration under Qubes defaults (`console=none`):**
   - Qubes OS boots Xen with `GRUB_CMDLINE_XEN_DEFAULT="console=none ..."` and no `com1=`/`com2=` options (`qubes-anaconda/qubesos.conf:56`, `qubes-lorax-templates`).
   - In `xen/arch/x86/setup.c:1148-1152` and `1232-1237`, `ns16550_init(0/1, &ns16550)` is called with `defaults.baud == 0`.
   - `ns16550_init()` sets `uart->baud = console_has("com1"/"com2") ? BAUD_AUTO : 0` (`ns16550.c:1919-1921`), which evaluates to `0` under `console=none`, and passes empty `opt_com1`/`opt_com2` to `ns16550_parse_port_config()`.
   - `ns16550_parse_port_config()` (`ns16550.c:1870-1876`) returns immediately without calling `check_existence()` or `serial_register_uart()`.
   - Consequently, `com[SERHND_COM1].driver == NULL`, `com[SERHND_COM2].driver == NULL`, and `sercon_handle == -1`.
   - Only `ns16550_init_common()` and `parse_parity_char()` execute under Qubes defaults, and strictly during early `__start_xen()` boot before any domain exists.

2. **Guest console output (`do_console_io`, `guest_printk`/`printk`, HVM port `0xe9`):**
   - `do_console_io()` (`xen/drivers/char/console.c:819-825`) calls `xsm_console_io(XSM_OTHER, current->domain, cmd)` (`xen/include/xsm/dummy.h:257-268`). Because `CONFIG_VERBOSE_DEBUG` is unset in Qubes `xen/.config` and `d->is_console` is only ever set on ARM/DT (`dom0less-build.c:906`), non-dom0 callers are rejected by `XSM_PRIV`.
   - `hvm_print_line()` (`xen/arch/x86/hvm/hvm.c:564`, I/O port `0xe9`) logs at `XENLOG_G_DEBUG` (level 3), which is dropped in release builds (`NDEBUG`, `XENLOG_GUEST_UPPER_THRESHOLD == 2`).
   - Rate-limited guest-provoked `guest_printk()` / `printk(XENLOG_G_ERR/WARNING)` calls `console_send()` -> `console_serial_puts()` -> `serial_puts(sercon_handle, ...)`. Under Qubes defaults `sercon_handle == -1`, so `serial_puts()` returns immediately at `xen/drivers/char/serial.c:204` (`if ( handle == -1 ) return;`).
   - Even if an administrator manually overrides Qubes defaults with `console=com1`: `ns16550_tx_ready()`, `ns16550_start_tx()`, and `ns16550_stop_tx()` take no guest data, and `ns16550_putc(port, char c)` writes the single byte `c` directly to hardware register `UART_THR` (`offset 0`) via `ns_write_reg()` with no indexing, sizing, or pointer computation depending on `c`.

3. **ACPI S3 suspend/resume (`ns16550_suspend`, `_ns16550_resume`, `ns16550_delayed_resume`, `ns16550_resume`):**
   - Reachable only through `do_platform_op(XENPF_enter_acpi_sleep)` (`xen/arch/x86/platform_hypercall.c:501`) -> `acpi_enter_sleep()` -> `enter_state()` -> `device_power_down()`/`device_power_up()` -> `console_suspend()`/`console_resume()` -> `serial_suspend()`/`serial_resume()`.
   - `do_platform_op()` enforces `xsm_platform_op(XSM_PRIV, op->cmd)` at `platform_hypercall.c:254` (dom0 only).
   - Under Qubes defaults, `com[0/1].state == serial_unused != serial_initialized`, so `serial_suspend()`/`serial_resume()` skip `ns16550` anyway.

4. **Driver domains with PCI passthrough:**
   - Under Qubes defaults, `ns16550` claims no PCI device.
   - Even if configured with `com1=...,pci` or `amt`, `ns16550_init_postirq()` (`ns16550.c:474-485`) calls `pci_ro_device()` (enforced via `ro_map` in `vpci.c`, `pv/emul-priv-op.c`, `mmconfig_64.c`, and `arch/x86/mm.c`) and adds MMIO BARs to `mmio_ro_ranges`.

5. **Boot-only (`__init`) and ARM-only functions:**
   - `ns16550_init_preirq`, `ns16550_init_irq`, `ns16550_init_postirq`, `ns16550_endboot`, `ns16550_irq`, `parse_parity_char`, and `check_existence` are all marked `__init` (freed after boot); `ns16550_init_common` is called on x86 solely from `__init` `ns16550_init()`.
   - `ns16550_vuart_info` is guarded by `#ifdef CONFIG_ARM` (`built=no`).

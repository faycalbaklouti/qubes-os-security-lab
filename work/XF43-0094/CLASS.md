# Class Check for Chunk X43-0094 (`xen/drivers/char/xhci-dbc.c`)

**Class changes:** 0 (all 56 functions remain D0 / boot-only / not-built; no function moves to class G).

## Reachability verification under Qubes OS defaults

1. **Boot-time gating (`dbgp=xhci` off by default):**
   - `xhci_parse_dbgp()` (`xhci-dbc.c:1351-1419`) is registered as a boot-only `custom_param("dbgp", xhci_parse_dbgp)` (not a runtime parameter). The Xen command line comes from the trusted bootloader/dom0.
   - Under Qubes OS defaults, Xen boots with `console=none` and without `dbgp=xhci`. `dbc_uart.dbc.enable` stays `false`.
   - `xhci_dbc_uart_init()` (`xhci-dbc.c:1422-1448`, `__init`, sole caller `__start_xen()` at `xen/arch/x86/setup.c:1061`) checks `if ( !dbc->enable ) return;` at line 1427 and exits without calling `dbc_open()`, `iommu_add_extra_reserved_device_memory()`, or `serial_register_uart(SERHND_XHCI, ...)`.
   - Because `com[SERHND_XHCI].driver` remains `NULL` and `sercon_handle` remains `-1`, no runtime function or timer in `xhci-dbc.c` is ever registered or reachable by any guest, stub domain, driver domain, or dom0 under Qubes defaults.

2. **Non-default `dbgp=xhci` + `console=xhci` paths checked:**
   - **Guest console hypercall (`do_console_io`):** Blocked for unprivileged guests by `xsm_console_io()` (`xen/include/xsm/dummy.h:255-266`), because `CONFIG_VERBOSE_DEBUG` is not set in Qubes `xen/.config` and guests do not have `d->is_console` or `XSM_PRIV`.
   - **Guest-triggered `printk` / `gprintk`:** Only reaches `console_serial_puts()` -> `serial_puts(sercon_handle, ...)` -> `dbc_uart_tx_ready()` / `dbc_uart_putc()` / `dbc_uart_flush()` if the administrator explicitly boots Xen with both `dbgp=xhci` and `console=xhci` (non-default developer debugging). Even then, guest output is rate-limited and formatted by Xen into `dbc_putc()` single characters, and `dbc_push_work()` strictly bounds-masks the output work ring.
   - **Driver domain (`sys-usb`) PCI passthrough:** With `dbgp=xhci` alone, `dbc->share` defaults to `XHCI_SHARE_HWDOM` (`0`), so `dbc_uart_init_postirq()` (`xhci-dbc.c:1219-1224`) calls `pci_hide_device()` (assigning the device to `dom_xen`), which prevents `assign_device()` (`xen/drivers/passthrough/pci.c:1522`) from passing the xHCI controller to any unprivileged guest. With `share=no`, `pci_ro_device()` hides it and marks PCI config space read-only. Only explicit `dbgp=xhci,share=yes` (`XHCI_SHARE_ANY`) leaves the xHCI controller assignable to a driver domain, and `docs/misc/xen-command-line.pandoc:767-773` explicitly states that assigning it to an untrusted domain is unsafe and `share=yes` is not security supported.
   - **Suspend/resume callbacks:** `dbc_uart_suspend()` and `dbc_uart_resume()` are reached only through `serial_suspend()`/`serial_resume()` <- `console_suspend()`/`console_resume()` <- `enter_state()` via dom0-only `XENPF_enter_acpi_sleep`.

3. **Build status breakdown:**
   - **Not built (3 functions):** `xhci_trb_norm_buf` (463-466, only used inside `ASSERT()` at line 643, compiled out because `CONFIG_DEBUG` is not set), `dbc_dump` (1451-1472, `#ifdef DBC_DEBUG`), `dbc_uart_dump` (1474-1480, `#ifdef DBC_DEBUG`).
   - **Boot-only built functions (9 functions):** `dbc_sys_map_xhc`, `dbc_init_xhc`, `dbc_do_reset_debug_port`, `dbc_reset_debug_port`, `dbc_open`, `dbc_uart_init_preirq`, `dbc_uart_init_postirq`, `xhci_parse_dbgp`, `xhci_dbc_uart_init`.
   - **Dom0/hardware runtime built functions gated by boot-time `dbgp=xhci` (44 functions):** all remaining TRB/ring/DbC/UART helpers and callbacks.

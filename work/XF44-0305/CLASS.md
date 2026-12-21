# Class Check — X44-0305 (`xen/drivers/char/serial.c`)

Class changes: **0** (file remains `D0`; no function moved to `G`).

## Verification summary

Every one of the 23 functions in `xen/drivers/char/serial.c:1-547` was traced to its transitive callers across `r44` (`xenidx.py callers` and tree-wide `grep`) under Qubes OS defaults (`console=none`, no `com1=`/`com2=`/`dbgp=`, `CONFIG_XSM` off, `CONFIG_VERBOSE_DEBUG` off, `CONFIG_EARLY_PRINTK` off):

1. **Early-return entry on guest-triggered logging (`serial_puts`, lines 199-232) — stays `D0`:**
   - Guest-triggered rate-limited `printk`/`guest_printk` (`XENLOG_G_ERR` / `XENLOG_G_WARNING`) reaches `vprintk_common` (`xen/drivers/char/console.c:983`) -> `__putstr` (`console.c:738`) -> `console_send(..., CONSOLE_ALL)` (`console.c:719`) -> `console_serial_puts` (`console.c:524`). Because `CONFIG_EARLY_PRINTK` is off on x86, `early_puts` is `NULL` (`include/xen/early_printk.h:12`), so `console_serial_puts` calls `serial_puts(sercon_handle, s, nr)` (`console.c:529`).
   - Under Qubes OS defaults (`console=none`, and even Xen x86's default `OPT_CONSOLE_STR = "vga"`), `console_init_preirq()` (`console.c:1089-1116`) never calls `serial_parse_handle()`, so `sercon_handle` remains `-1` (`console.c:129`).
   - `serial_puts` returns immediately on its first check `if ( handle == -1 ) return;` (`serial.c:203-204`) before reading `s`, inspecting `nr`, indexing `com[]`, acquiring `tx_lock`, or calling `__serial_putc`.
   - Per the xenwave classification rule (`README.md`: a check that returns at once because Qubes never sets the feature up leaves the code in its own class), `serial_puts` and `__serial_putc` stay `D0`.
   - `do_console_io` (`console.c:821`) is separately blocked for non-dom0 callers by `xsm_console_io` (`include/xsm/dummy.h:257-268`), which requires `XSM_PRIV` when `CONFIG_VERBOSE_DEBUG` is not set and `d->is_console` is false (always false on x86).

2. **Runtime hardware/dom0/fatal-crash functions (12 functions) — stay `D0`:**
   - `serial_start_tx` (36-40), `serial_stop_tx` (42-46), `__serial_putc` (121-197): internal static helpers reachable only when `sercon_handle != -1` or a UART IRQ/poll handler is active.
   - `serial_rx_interrupt` (48-72), `serial_tx_interrupt` (74-119): called only from `ns16550_interrupt`, `__ns16550_poll`, `_ehci_dbgp_poll`, and `dbc_uart_poll`. None of these UART drivers register into `com[]` or arm IRQs/timers under Qubes default `console=none` (no `com1=`/`com2=`/`dbgp=`).
   - `serial_force_unlock` (344-357): called only from `console_force_unlock` (`console.c:1252`) on fatal double fault, hardware NMI/MCE, NMI watchdog, or crash shutdown (`traps.c`, `mce.c`, `nmi.c`, `crash.c`), and returns at `handle == -1` under `console=none`.
   - `serial_start_sync` (359-392), `serial_end_sync` (394-409): called from boot (`opt_sync_console`), fatal crash/panic/shutdown paths, dom0 ACPI S3/S5 (`do_platform_op(XENPF_enter_acpi_sleep)` gated by `xsm_platform_op(XSM_PRIV)` at `platform_hypercall.c:254`), and debug keyhandlers (`do_sysctl(XEN_SYSCTL_debug_keys)` gated by `xsm_sysctl(XSM_PRIV)` at `sysctl.c:45`, or physical serial RX); return at `handle == -1` under `console=none`.
   - `serial_start_log_everything` (411-425), `serial_end_log_everything` (427-440): called only from `keyhandler.c` via dom0 `XEN_SYSCTL_debug_keys` (`xsm_sysctl(XSM_PRIV)`) or physical serial RX; return at `handle == -1` under `console=none`.
   - `serial_suspend` (500-506), `serial_resume` (508-514): called only from `console_suspend`/`console_resume` <- `arch/x86/acpi/power.c` <- dom0 `do_platform_op(XENPF_enter_acpi_sleep)` (`xsm_platform_op(XSM_PRIV)`).

3. **Boot-only `__init` functions (9 functions) — boot only, stay within `D0` chunk (not `G`):**
   - `serial_parse_handle` (234-299), `serial_set_rx_handler` (301-342), `serial_init_preirq` (442-448), `serial_init_irq` (450-457), `serial_init_postirq` (459-470), `serial_endboot` (472-478), `serial_irq` (480-487), `serial_register_uart` (518-524), `serial_async_transmit` (526-537). All are `__init` (discarded after boot) and called exclusively during `__start_xen`.

4. **Uncalled ARM-only helper (1 function) — stays `D0`:**
   - `serial_vuart_info` (489-496): compiled into `serial.o` as a non-static symbol, but has zero callers in the x86 build (called only by `arch/arm/vuart.c:50` and `arch/arm/vpl011.c:656`) and no x86 UART driver implements `.vuart_info`.

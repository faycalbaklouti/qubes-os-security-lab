# Class Check for X44-0306 (`xen/drivers/char/xhci-dbc.c`)

Setup classed all 56 functions of `xen/drivers/char/xhci-dbc.c` as `D0` ("serial and USB debug console drivers; Qubes boots with console=none by default").

Under Qubes OS defaults (`console=none`, no `dbgp=xhci` Xen boot parameter), `xhci_parse_dbgp()` is not invoked, `dbc_uart.dbc.enable` remains `false`, and `xhci_dbc_uart_init()` returns immediately at line 1429 without registering `dbc_uart_driver` or starting the poll timer. Therefore, **no function in this file moves to `G` under Qubes OS defaults**.

However, 12 functions move out of `D0` to more accurate static classes (`9` to `BOOT`, `3` to `NB`), and 42 of the 44 remaining `D0` runtime functions have an **opt-in conditional G-class path** when an administrator explicitly boots with `console=xhci dbgp=xhci,share=yes` (documented not security supported in `docs/misc/xen-command-line.pandoc:748-754`) and assigns the xHCI PCI device to a driver domain (`sys-usb`).

## Moved `D0 -> BOOT` (9 functions)

| Function | Lines | Justification / Call Path |
|---|---:|---|
| `dbc_sys_map_xhc` | 267-287 | Called solely by `__init dbc_init_xhc()` (`:367`) <- `__init dbc_open()` (`:969`) <- `__init xhci_dbc_uart_init()` (`:1441`) <- `__start_xen()` (`xen/arch/x86/setup.c:1239`). |
| `dbc_init_xhc` | 289-377 | Marked `__init`; called solely by `__init dbc_open()` (`:969`) during `__start_xen()`. |
| `dbc_do_reset_debug_port` | 781-800 | Called solely by `dbc_reset_debug_port()` (`:844`) <- `dbc_enable_dbc()` (`:867`) gated by `if ( !dbc->open )`; `dbc->open` is set `true` at boot in `__init dbc_open()` (`:979`) and never cleared. |
| `dbc_reset_debug_port` | 802-846 | Called solely by `dbc_enable_dbc()` (`:867`) gated by `if ( !dbc->open )`; executes only once during boot inside `__init dbc_open()`. |
| `dbc_open` | 964-982 | Marked `__init`; called solely by `__init xhci_dbc_uart_init()` (`:1441`) during `__start_xen()`. |
| `dbc_uart_init_preirq` | 1193-1197 | Marked `__init`; called solely via `dbc_uart_driver.init_preirq` <- `serial_init_preirq()` (`serial.c:447`) <- `console_init_preirq()` (`console.c:1086`) <- `__start_xen()` (`setup.c:1240`). |
| `dbc_uart_init_postirq` | 1199-1249 | Marked `__init`; called solely via `dbc_uart_driver.init_postirq` <- `serial_init_postirq()` (`serial.c:466`) / `serial_parse_handle()` (`serial.c:291`) <- `console_init_postirq()` (`console.c:1163`) <- `__start_xen()` (`setup.c:2125`). |
| `xhci_parse_dbgp` | 1353-1421 | Marked `__init`; `custom_param("dbgp", xhci_parse_dbgp)` (`:1422`) parsed solely from the Xen boot command line during `__start_xen()`. |
| `xhci_dbc_uart_init` | 1424-1450 | Marked `__init`; called solely by `__start_xen()` (`xen/arch/x86/setup.c:1239`). |

## Moved `D0 -> NB` (3 functions, `built=no`)

| Function | Lines | Justification |
|---|---:|---|
| `xhci_trb_norm_buf` | 463-466 | `built=no`: sole reference is inside `ASSERT()` at `xhci-dbc.c:643`, compiled out because `CONFIG_DEBUG` is not set in Qubes `xen/.config`. |
| `dbc_dump` | 1453-1474 | `built=no`: guarded by `#ifdef DBC_DEBUG`, which is commented out at `xhci-dbc.c:36`. |
| `dbc_uart_dump` | 1476-1482 | `built=no`: guarded by `#ifdef DBC_DEBUG`, which is commented out at `xhci-dbc.c:36`. |

## Remaining `D0` under Qubes Defaults (44 runtime functions) — Opt-in `G` Reachability Note

- **Suspend/resume callbacks (2 functions: `dbc_uart_suspend`, `dbc_uart_resume`):** Invoked only via `serial_suspend()`/`serial_resume()` <- `console_suspend()`/`console_resume()` <- dom0-only `XENPF_enter_acpi_sleep` (`XSM_PRIV`), and inactive unless `console=xhci dbgp=xhci` is set.
- **Runtime console/poll path (42 functions):** Inactive under Qubes defaults (`console=none`, no `dbgp=xhci`). If an administrator opts into `console=xhci dbgp=xhci,share=yes` and passes the xHCI controller through to `sys-usb`:
  1. `dbc_uart_init_postirq()` leaves the xHCI device unhidden (`XHCI_SHARE_ANY`, `:1221-1223`), protecting only the 64-byte `dbc_reg` range via `subpage_mmio_ro_add()` (`:1226`).
  2. `xhci_dbc_uart_init()` registers `dbc_dma_bufs` (65 pages in `.bss.page_aligned`) via `iommu_add_extra_reserved_device_memory()` (`:1443`). On PCI assignment to `sys-usb`, Intel VT-d (`vtd/iommu.c:2901`) and AMD-Vi (`amd/iommu_map.c:667`) call `iommu_identity_mapping(d, p2m_access_rw, ...)` -> `p2m_add_identity_entry()` (`p2m.c:1266`), mapping `dbc_dma_bufs` R/W directly into `sys-usb`'s P2M and IOMMU.
  3. Consequently, `sys-usb` directly controls untrusted inputs (`dbc_dma_bufs.{evt_trb,in_trb,in_wrk_buf}`, non-DbC xHCI MMIO resets such as `USBCMD.HCRST`, and PCI power/reset states) consumed by `dbc_uart_poll()`, `dbc_ensure_running()`, `dbc_pop_events()`, `dbc_rx_trb()`, `dbc_init_dbc()`, `xhci_find_dbc()`, `dbc_enable_dbc()`, `dbc_disable_dbc()`, `dbc_getc()`, and their helpers.
  4. In addition, under opt-in `console=xhci dbgp=xhci` (any `share=` mode), guest-triggered rate-limited `printk()` / `guest_printk()` calls pass console characters into `console_serial_puts()` -> `serial_puts()` -> `dbc_uart_tx_ready()` / `dbc_uart_putc()` / `dbc_uart_flush()`.
  All 44 runtime functions were audited against the full bug-class checklist (a-l) for these opt-in paths; five leads were recorded in `FINDINGS.md`.

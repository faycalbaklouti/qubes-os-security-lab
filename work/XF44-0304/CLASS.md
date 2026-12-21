# Class Check — X44-0304 (`xen/drivers/char/ns16550.c:770-2103`)

**Class changes: 0** (no function moves to `G`; file `xen/drivers/char/ns16550.c` remains `D0`).

## Summary

None of the 8 functions in chunk `X44-0304` (nor the static PCI tables at lines 770–1354 or the unbuilt ARM+ACPI `ns16550_acpi_uart_init()` at lines 2020–2093) can be reached by an HVM or PVH qube, a stub domain, or a driver domain with PCI passthrough, directly or through data dom0 passes on.

- **6 built functions are `__init` boot-only** (freed by `free_init_memory()` before dom0 or any guest starts; they inherit file class `D0` from `scope.tsv` because `ns16550.c` contains post-boot D0 callbacks).
- **1 built function (`enable_exar_enhanced_bits`) is genuinely `D0`**: called at early boot via `ns16550_init_preirq()` -> `ns16550_setup_preirq()`, and post-boot on ACPI S3 resume (`CONFIG_SYSTEM_SUSPEND` is selected on x86) via `do_platform_op(XENPF_enter_acpi_sleep)` -> `acpi_enter_sleep()` -> `enter_state()` -> `device_power_up()` -> `console_resume()` -> `serial_resume()` -> `ns16550_resume()` / `ns16550_delayed_resume()` -> `_ns16550_resume()` -> `ns16550_setup_preirq()`. `do_platform_op()` enforces `xsm_platform_op(XSM_PRIV, op->cmd)` at `xen/arch/x86/platform_hypercall.c:248` (`xen/include/xsm/dummy.h:606-610`), denying all non-dom0 callers. Furthermore, Qubes boots with `console=none` by default, so `ns16550` is not registered with `serial_register_uart()`, and when a PCI UART is claimed at boot, `ns16550_init_postirq()` marks its config space (`pci_ro_device`) and MMIO BAR (`mmio_ro_ranges`) read-only.
- **1 function (`ns16550_uart_dt_init`) is not built** (`CONFIG_HAS_DEVICE_TREE_DISCOVERY` is unset in Qubes x86_64 `xen/.config`, `built=no`).
- `opt_com1` and `opt_com2` use `string_param()` (`.init.setup` / `__initdata`), not `string_runtime_param()`, so neither hypfs nor any hypercall can modify them after boot.

## Per-Function Verification

| Function | Lines | Built | Current File Class | Attacker Reachable (G)? | Effective Scope & Justifying Path |
|---|---:|---|---|---|---|
| `pci_uart_config` | 1355–1520 | yes | D0 | No | Boot-only (`__init`): `__start_xen` (`xen/arch/x86/setup.c:1234,1237`) -> `ns16550_init` -> `ns16550_parse_port_config` -> `parse_positional` / `parse_namevalue_pairs` |
| `enable_exar_enhanced_bits` | 1522–1541 | yes | D0 | No | D0 (boot + dom0-only S3 resume): `ns16550_setup_preirq` <- `ns16550_init_preirq` (boot) and `_ns16550_resume` <- `do_platform_op(XENPF_enter_acpi_sleep)` gated by `xsm_platform_op(XSM_PRIV)` (`xen/arch/x86/platform_hypercall.c:248`) |
| `get_token` | 1607–1627 | yes | D0 | No | Boot-only (`__init`): `__start_xen` -> `ns16550_init` -> `ns16550_parse_port_config` -> `parse_namevalue_pairs` |
| `parse_positional` | 1642–1756 | yes | D0 | No | Boot-only (`__init`): `__start_xen` -> `ns16550_init` -> `ns16550_parse_port_config` |
| `parse_namevalue_pairs` | 1758–1861 | yes | D0 | No | Boot-only (`__init`): `__start_xen` -> `ns16550_init` -> `ns16550_parse_port_config` |
| `ns16550_parse_port_config` | 1863–1906 | yes | D0 | No | Boot-only (`__init`): `__start_xen` -> `ns16550_init` |
| `ns16550_init` | 1908–1932 | yes | D0 | No | Boot-only (`__init`): `__start_xen` (`xen/arch/x86/setup.c:1234,1237`) |
| `ns16550_uart_dt_init` | 1937–1999 | no | D0 | No | Not built (`CONFIG_HAS_DEVICE_TREE_DISCOVERY` unset in Qubes x86_64 `xen/.config`); boot-only DTB init where built |

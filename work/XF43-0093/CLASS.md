# Class Check - X43-0093

Class changes: **0** (no functions moved to class `G`).

All 7 functions in chunk `X43-0093` (`xen/drivers/char/ns16550.c:1490-2055`, tree `r43` = Xen `4.19.6` + `qubes-vmm-xen` `release4.3` `60777e871b5a` rel 9) remain non-G (`D0` chunk: 1 boot + dom0 S3-resume helper, 5 `__init` boot-only command-line parsing/init functions, and 1 `not-built` `#ifdef CONFIG_HAS_DEVICE_TREE` function).

## Reachability verification

Every direct and indirect caller was traced across `r43` using `xenidx.py callers` and tree-wide `grep`, under Qubes OS defaults (`# CONFIG_XSM is not set` so `xen/include/xsm/dummy.h` governs hypercalls via `xsm_default_action()`, `CONFIG_X86=y`, `CONFIG_HAS_PCI=y`, `CONFIG_HAS_NS16550=y`, `CONFIG_HAS_DEVICE_TREE` unset, `CONFIG_ARM` unset, PVH AppVMs, PV64 stub domains, PCI-passthrough driver domains, and Xen booted with `console=none`):

1. **Boot-only Xen command-line path (`ns16550_init` -> `ns16550_parse_port_config` -> `parse_positional`, `parse_namevalue_pairs` -> `get_token`)**:
   - All 5 functions are marked `__init` (freed after boot) and called solely from `xen/arch/x86/setup.c:__start_xen:1056,1059` before dom0 or any guest exists.
   - Their input `opt_com1[128]` / `opt_com2[128]` (`ns16550.c:1522-1525`) is `__initdata`, registered via `string_param()` (`OPT_STR`, not a runtime `hypfs` parameter) and populated once at boot by `cmdline_parse()` (`arch/x86/setup.c:1039` -> `xen/common/kernel.c:215`).
   - Under Qubes defaults (`console=none`, empty `opt_com1`/`opt_com2`), `ns16550_parse_port_config()` returns early at line 1827 without registering `ns16550_driver`.
   - No HVM/PVH qube, stub domain, or driver domain can invoke these functions or supply `opt_com1`/`opt_com2`.

2. **Boot and S3-resume hardware setup path (`enable_exar_enhanced_bits`)**:
   - Sole caller is `ns16550_setup_preirq()` (`ns16550.c:322`), which is called only from:
     - `ns16550_init_preirq()` (`__init`, `ns16550.c:376`) <- `serial_init_preirq()` (`serial.c:447`) <- `console_init_preirq()` (`console.c:995`) <- `__start_xen()` (`arch/x86/setup.c:1062`), strictly boot-only; and
     - `_ns16550_resume()` (`ns16550.c:544`) <- `ns16550_resume()` (`ns16550.c:583`) / `ns16550_delayed_resume()` (`ns16550.c:557`, armed by `ns16550_resume()` at line 580) <- `serial_resume()` (`serial.c:511`) <- `console_resume()` (`console.c:1330`) <- `device_power_up()` (`arch/x86/acpi/power.c:128`) <- `enter_state()` (`power.c:239,274`) <- `enter_state_helper()` (`power.c:341`) <- `acpi_enter_sleep()` (`power.c:348`) <- `do_platform_op()` `case XENPF_enter_acpi_sleep` (`arch/x86/platform_hypercall.c:459-460`).
   - `do_platform_op()` enforces `xsm_platform_op(XSM_PRIV, op->cmd)` at `platform_hypercall.c:231` before dispatching `op->cmd`. Under `# CONFIG_XSM is not set`, `xen/include/xsm/dummy.h:611-615` enforces `XSM_PRIV` (`is_control_domain(current->domain)` -> dom0 only).
   - `uart->param` is set only at boot in `__init pci_uart_config()` (`ns16550.c:1439`). When Xen claims a PCI serial card, `ns16550_init_postirq()` (`ns16550.c:432-440`) marks its MMIO range read-only in `mmio_ro_ranges` and its PCI config space read-only via `pci_ro_device()`, preventing driver-domain passthrough or modification.

3. **Unbuilt ARM/Device-Tree paths (`ns16550_uart_dt_init`, plus non-chunked `ns16550_acpi_uart_init`)**:
   - `ns16550_uart_dt_init` (`ns16550.c:1889-1951`) is guarded by `#ifdef CONFIG_HAS_DEVICE_TREE` (`ns16550.c:1888`), which is not set in Qubes x86_64 `xen/.config` (`built=no`).
   - Lines 1968-2047 (`ns16550_acpi_uart_init`, excluded from `chunks/X43-0093.tsv`) are guarded by `#if defined(CONFIG_ACPI) && defined(CONFIG_ARM)` and likewise not compiled on x86_64.

## Per-function class table

| File | Function | Lines | Built | Initial class | Verified class | Reachability path and gate |
|---|---|---:|---|---|---|---|
| `xen/drivers/char/ns16550.c` | `enable_exar_enhanced_bits` | 1491-1510 | yes | D0 | D0 | `ns16550_setup_preirq:322` <- `__init ns16550_init_preirq` (`__start_xen:1062`) and `_ns16550_resume` (`do_platform_op(XENPF_enter_acpi_sleep)`, gated by `xsm_platform_op(XSM_PRIV)` dom0-only at `platform_hypercall.c:231`). |
| `xen/drivers/char/ns16550.c` | `get_token` | 1576-1596 | yes | D0 | D0 (`__init` boot-only) | `parse_namevalue_pairs:1734` <- `ns16550_parse_port_config:1837` <- `ns16550_init:1883` <- `__start_xen:1056,1059`; trusted boot cmdline `opt_com1`/`opt_com2`. |
| `xen/drivers/char/ns16550.c` | `parse_positional` | 1611-1718 | yes | D0 | D0 (`__init` boot-only) | `ns16550_parse_port_config:1834` <- `ns16550_init:1883` <- `__start_xen:1056,1059`; trusted boot cmdline `opt_com1`/`opt_com2`. |
| `xen/drivers/char/ns16550.c` | `parse_namevalue_pairs` | 1720-1813 | yes | D0 | D0 (`__init` boot-only) | `ns16550_parse_port_config:1837` <- `ns16550_init:1883` <- `__start_xen:1056,1059`; trusted boot cmdline `opt_com1`/`opt_com2`. |
| `xen/drivers/char/ns16550.c` | `ns16550_parse_port_config` | 1815-1858 | yes | D0 | D0 (`__init` boot-only) | `ns16550_init:1883` <- `__start_xen:1056,1059`; trusted boot cmdline `opt_com1`/`opt_com2`. |
| `xen/drivers/char/ns16550.c` | `ns16550_init` | 1860-1884 | yes | D0 | D0 (`__init` boot-only) | `__start_xen:1056,1059` (`arch/x86/setup.c`); constant index 0/1 and boot defaults. |
| `xen/drivers/char/ns16550.c` | `ns16550_uart_dt_init` | 1889-1951 | no | D0 | D0 (`not-built`) | `#ifdef CONFIG_HAS_DEVICE_TREE` (`ns16550.c:1888`), unset in Qubes x86_64 `xen/.config`. |

# Findings — X44-0304 (`xen/drivers/char/ns16550.c:770-2103`)

## LEAD X44-0304-01 | xen/drivers/char/ns16550.c:1895 | code-note: unchecked reg_shift and MMIO page offset allow shift UB and out-of-bounds fixmap access

- **Classification:** `code-note` (not a security issue under the Qubes OS threat model; boot command line only, unreachable from guests, stub domains, or driver domains).
- **defect:** `low` — genuine undefined shift behavior and out-of-bounds virtual-memory access past the single mapped 4 KiB fixmap page, but triggerable only by the trusted host administrator supplying a malformed `com1=`/`com2=` MMIO boot parameter on Xen's command line (which already allows selecting arbitrary physical MMIO addresses via `io-base=`).
- **trigger under Qubes defaults:** `low` — Qubes OS boots with `console=none` and empty `com1`/`com2` options by default, so `ns16550_parse_port_config()` returns immediately without registering a UART, and no untrusted domain can supply or modify Xen's `__initdata` boot parameters.
- **confidence:** `high` — verified directly in `r44` source, `xen/arch/x86/include/asm/fixmap.h`, `xen/arch/x86/include/asm/config.h`, and the built `r44` `xen-syms` disassembly (`ns16550_setup_preirq+0x40..0x4d`).

### Path (boot only)
1. `__start_xen()` (`xen/arch/x86/setup.c:1234`, `:1237`) calls `ns16550_init(0/1, &ns16550)`.
2. `ns16550_init()` (`xen/drivers/char/ns16550.c:1931`) calls `ns16550_parse_port_config(uart, (index == 0) ? opt_com1 : opt_com2)`.
3. `ns16550_parse_port_config()` (`:1885`) calls `parse_namevalue_pairs(str, uart)`.
4. `parse_namevalue_pairs()` (`:1808-1810`) assigns `uart->reg_shift` directly from `simple_strtoul(param_value, NULL, 0)` without range validation.
5. `ns16550_parse_port_config()` (`:1888-1905`) runs sanity checks on `baud`, `data_bits`, `reg_width`, `stop_bits`, `io_base`, and `check_existence(uart)` — where `check_existence()` (`:736-737`) unconditionally returns `1` for any MMIO `uart->io_base >= 0x10000` — without validating `uart->reg_shift` or checking that the UART register block fits within the single 4 KiB fixmap page, then calls `serial_register_uart()`.
6. `console_init_preirq()` -> `serial_init_preirq()` -> `ns16550_init_preirq()` (`:408-412`) maps exactly one 4 KiB page at `FIX_COM_BEGIN + (uart - ns16550_com)` and adds `uart->io_base & ~PAGE_MASK` to `uart->remapped_io_base`.
7. `ns16550_setup_preirq()` calls `ns_write_reg()` (`:153`) and `ns_read_reg()` (`:132`), which compute `addr = uart->remapped_io_base + (reg << uart->reg_shift)`.

### Defect and Code
In `parse_namevalue_pairs()` (`xen/drivers/char/ns16550.c:1808-1810`):
```c
        case reg_shift:
            uart->reg_shift = simple_strtoul(param_value, NULL, 0);
            break;
```
In `ns16550_parse_port_config()` (`xen/drivers/char/ns16550.c:1888-1902`):
```c
 config_parsed:
    /* Sanity checks. */
    if ( (uart->baud != BAUD_AUTO) &&
         ((uart->baud < 1200) || (uart->baud > 115200)) )
        PARSE_ERR("Baud rate %d outside supported range.", uart->baud);
    if ( (uart->data_bits < 5) || (uart->data_bits > 8) )
        PARSE_ERR("%d data bits are unsupported.", uart->data_bits);
    if ( (uart->reg_width != 1) && (uart->reg_width != 4) )
        PARSE_ERR("Accepted values of reg_width are 1 and 4 only");
    if ( (uart->stop_bits < 1) || (uart->stop_bits > 2) )
        PARSE_ERR("%d stop bits are unsupported.", uart->stop_bits);
    if ( uart->io_base == 0 )
        PARSE_ERR("I/O base address must be specified.");
    if ( !check_existence(uart) )
        PARSE_ERR("16550-compatible serial UART not present");
```
And in `ns16550_init_preirq()` (`:408-412`) and `ns_read_reg()`/`ns_write_reg()` (`:132`, `:153`):
```c
        enum fixed_addresses idx = FIX_COM_BEGIN + (uart - ns16550_com);

        set_fixmap_nocache(idx, uart->io_base);
        uart->remapped_io_base = fix_to_virt(idx);
        uart->remapped_io_base += uart->io_base & ~PAGE_MASK;
...
    addr = uart->remapped_io_base + (reg << uart->reg_shift);
```
Two issues result when an MMIO `com1=`/`com2=` command-line option provides an out-of-range `reg-shift=` or page-straddling `io-base=`:
1. If `uart->reg_shift < 0` or `uart->reg_shift >= 32`, `reg << uart->reg_shift` (where `reg` is 32-bit `unsigned int`) invokes undefined shift behavior in C (masked mod 32 by x86 `shl %cl, %eax`, as confirmed in `r44` `xen-syms` at `ns16550_setup_preirq+0x4b`).
2. If `(uart->io_base & ~PAGE_MASK) + (max_reg << uart->reg_shift) + uart->reg_width > PAGE_SIZE` (for instance `reg-shift=10` with `UART_MCR` (4) giving `0x1000`, `reg-shift=12` with `UART_IER` (1) giving `0x1000`, or an `io-base` within 7 bytes of a 4 KiB page end), `ns_write_reg()` and `ns_read_reg()` access virtual addresses past the single mapped 4 KiB fixmap page (`FIX_COM_BEGIN` / `FIX_COM_END`). Because fixmap entries grow downwards from `FIXADDR_TOP = VMAP_VIRT_END - PAGE_SIZE`, positive offsets beyond `PAGE_SIZE` land in `FIX_RESERVED` (unmapped guard page -> boot `#PF` for `com1`), in `FIX_COM_BEGIN` (for `com2`), or above `VMAP_VIRT_END` in `RDWR_COMPAT_MPT_VIRT_START` / `XEN_VIRT_START` for larger shifts.

### Preconditions (Qubes Defaults)
- `CONFIG_HAS_NS16550=y` (Qubes default: `y`), `CONFIG_X86=y` (`y`), `CONFIG_HAS_IOPORTS=y` (`y`).
- Non-default Xen boot command line specifying `com1=` or `com2=` with MMIO `io-base >= 0x10000` and an oversized/negative `reg-shift` or page-straddling `io-base`. Under Qubes defaults (`console=none`, no `com1=`/`com2=`), this code does not register a UART.
- Only the trusted bootloader/admin sets Xen's command line; no guest, stub domain, or driver domain reaches it.

### Duplicate Search & Other Trees
- **Newest upstream (`QubesOS/xen` `dev-qubes` HEAD `119f9b8f47`):** Same code at `xen/drivers/char/ns16550.c:1860-1862` and `:1940-1955` (unfixed). Upstream commits `2c43b5611f` ("ns16550: harden positional parsing") and `b27d3b45c7` ("ns16550: harden name/value pair parsing") are already in `r44`, and did not add `reg_shift` or fixmap page-bounds validation.
- **r43 (`Xen 4.19.6`):** Same code at `xen/drivers/char/ns16550.c:1770-1772` and `:1840-1855`.
- **`xsa-history.tsv`:** No XSAs listed for `xen/drivers/char/ns16550.c` (`-`).
- **Tracker (`/srv/qubes-lab/tracker`):** No prior finding for `ns16550_parse_port_config` or `reg_shift`.

### Variants Checked
- `ns16550_uart_dt_init()` (`ns16550.c:1957-1961`, not built on Qubes x86_64) reads `reg-shift` from DTB without bounds validation.
- `ns16550_acpi_uart_init()` (`ns16550.c:2069`, `#if defined(CONFIG_ACPI) && defined(CONFIG_ARM)`, not built on Qubes x86_64) takes `spcr->serial_port.bit_offset` without bounds validation.
- Checked `xenidx.py similar r44:xen/drivers/char/ns16550.c:ns16550_parse_port_config` and `xenidx.py query` results (`parse_positional`, `parse_namevalue_pairs`, `pci_uart_config`, `serial_parse_handle`, `virt_to_fix`, `__set_fixmap`); no other built x86 `ns16550` path accepts an unchecked `reg_shift` from the command line.

---

## Non-Lead Observations (Not Security, Not Memory-Safety Leads)

1. **`pci_uart_config()` (`xen/drivers/char/ns16550.c:1445`):** In the I/O BAR branch, BAR sizing writes `~0u` to `PCI_BASE_ADDRESS_0 + bar_idx*4`, reads `len` from `PCI_BASE_ADDRESS_0` (omitting `+ bar_idx * 4`), and restores `PCI_BASE_ADDRESS_0 + bar_idx*4`. Latent logic bug only: every `!param->mmio` entry currently in `uart_param[]` has either `bar0 = 1` or `max_ports = 1` (so `idx == 1` decrements `idx` to `0` and skips), making `bar_idx` always `0` on the I/O path today.
2. **`enable_exar_enhanced_bits()` (`xen/drivers/char/ns16550.c:1526`):** `switch ( uart->param - uart_param )` subtracts `__initconst uart_param` from `uart->param`, which is `NULL` for all non-PCI UARTs (strict-C pointer-subtraction UB if UBSAN pointer-subtract is enabled). Verified against `r44` `xen-syms` disassembly (`ns16550_setup_preirq+0x79..0x96`) that neither `uart->param` nor `uart_param` is dereferenced (so no use-after-free on S3 resume after `free_init_memory()`), and `NULL - uart_param` yields `0x3e97dfdf812`, safely missing the Exar cases `8..10`.

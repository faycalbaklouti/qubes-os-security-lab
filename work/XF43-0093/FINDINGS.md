# Findings - Chunk X43-0093

Chunk: `X43-0093` (`r43` = Xen `4.19.6` + `qubes-vmm-xen` `release4.3` `60777e871b5a` rel 9, initial class `D0`, 7 functions in `xen/drivers/char/ns16550.c:1490-2055`).

3 leads total: 0 security leads, 3 boot-only memory-safety `code-note` leads (`X43-0093-01`, `X43-0093-02`, `X43-0093-03`). No function in this chunk is reachable from an HVM/PVH qube, a stub domain, or a driver domain under Qubes OS defaults (see `CLASS.md`).

---

## LEAD X43-0093-01 | xen/drivers/char/ns16550.c:1582 | [code-note] get_token() omits NULL check on remaining token after strsep(), causing NULL pointer dereference in parse_namevalue_pairs()

- **Class**: `code-note` (memory-safety defect in boot-only `__init` Xen command-line parsing; not a security issue under the Qubes threat model because only the trusted bootloader / dom0 admin supplies `com1=`/`com2=`).
- **Path**:
  1. `xen/arch/x86/setup.c:__start_xen:1039` calls `cmdline_parse(cmdline)` (`xen/common/kernel.c:215`), copying `com1=`/`com2=` values into `__initdata` `opt_com1[128]` / `opt_com2[128]` (`ns16550.c:1522-1525`).
  2. `xen/arch/x86/setup.c:__start_xen:1056,1059` calls `ns16550_init(0, &ns16550)` and `ns16550_init(1, &ns16550)`.
  3. `xen/drivers/char/ns16550.c:ns16550_init:1883` calls `ns16550_parse_port_config(uart, opt_comN)`.
  4. `xen/drivers/char/ns16550.c:ns16550_parse_port_config:1834,1837` calls `parse_positional(uart, &str)` (which sets `str` to the start of the first name-value token containing `'='`) and then `parse_namevalue_pairs(str, uart)`.
  5. `xen/drivers/char/ns16550.c:parse_namevalue_pairs:1732,1734` splits comma-separated tokens with `strsep(&start, ",")` and passes each token to `get_token(token, &param_value)` (`ns16550.c:1576-1596`).
- **What goes wrong (plain code terms)**:
  In `xen/drivers/char/ns16550.c:1576-1596`:
  ```c
  static enum __init serial_param_type get_token(char *token, char **value)
  {
      const char *param_name;
      unsigned int i;

      param_name = strsep(&token, "=");
      if ( param_name == NULL )
          return num_serial_params;

      /* Linear search for the parameter. */
      for ( i = 0; i < ARRAY_SIZE(sp_vars); i++ )
      {
          if ( strcmp(sp_vars[i].name, param_name) == 0 )
          {
              *value = token;
              return sp_vars[i].type;
          }
      }

      return num_serial_params;
  }
  ```
  In `xen/lib/strsep.c:18-30`, `strsep(&token, "=")` only returns `NULL` if `token` was `NULL` on entry. When `token` is a non-NULL string with no `'='` character (for example, `com1=baud=115200,parity` or `com1=baud=115200,baud`), `strsep()` returns `param_name` pointing to that token and sets `token = NULL`. Line 1582 checks only `param_name == NULL` and omits checking `token == NULL`. If `param_name` matches any of the 12 names in `sp_vars[]` (`ns16550.c:1553-1568`), line 1590 stores `*value = NULL` and returns the corresponding `enum serial_param_type`. Every non-default case in `parse_namevalue_pairs()` (`ns16550.c:1736-1805`) then unconditionally dereferences `param_value` (direct `*param_value` at line 1763 for `parity`, `simple_strtoul`/`simple_strtoull` at lines 1737-1775, `strncmp` at lines 1780/1785, or `parse_pci` -> `simple_strtoul` at lines 1793/1800), causing an immediate NULL pointer dereference during early boot.
- **Preconditions and Qubes defaults**:
  - Requires `CONFIG_X86=y` and `CONFIG_HAS_NS16550=y` (both `=y` in Qubes `xen/.config`).
  - Requires a malformed `com1=` or `com2=` Xen boot command-line option containing an `'='` pair followed by a comma-separated bare recognized parameter keyword without `'='` (for instance `com1=baud=115200,parity`).
  - Under Qubes OS defaults, Xen boots with `console=none` and no `com1=`/`com2=` option, so `ns16550_parse_port_config()` returns early at line 1827 and this code does not execute.
- **Duplicate search**:
  - **Newest upstream Xen** (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): **Fixed** by commit `b27d3b45c7` ("ns16550: harden name/value pair parsing", 2026-04-07, Jan Beulich, Reported-by Kamil Frankowicz), which changed line 1582 to `if ( !param_name || !token )`.
  - **Other tree (`r44`, Xen 4.22.0)**: **Fixed** (includes `b27d3b45c7`). Still unfixed in `r43` (Xen 4.19.6-9).
  - **`xsa-history.tsv`**: `-` (no XSA recorded for `xen/drivers/char/ns16550.c`).
  - **Tracker** (`/srv/qubes-lab/tracker`): no mention of `get_token` or `parse_namevalue_pairs`.
- **Variants checked**:
  - Ran `xenidx.py similar r43:xen/drivers/char/ns16550.c:get_token`, `xenidx.py query --tree r43 "strsep token parsing without checking remaining pointer for NULL"`, and grepped all `strsep(` callers in `r43/xen/`. The only other `strsep()` call in `r43/xen/` is `xen/arch/x86/dom0_build.c:444` (`while ( (t = strsep(&s, ",")) != NULL )`), which uses the returned token `t` rather than dereferencing the updated cursor `s`. `xen/common/efi/boot.c:split_string` and `xen/arch/x86/psr.c:parse_psr_param` both guard delimiter pointers before dereferencing.
- **Ratings**:
  - `defect: medium` - deterministic NULL pointer dereference and early-boot hypervisor crash on a malformed `com1=`/`com2=` option; fixed upstream (`b27d3b45c7`) in `r44` but missing in `r43`.
  - `trigger under Qubes defaults: low` - boot-only trusted Xen command line; Qubes defaults boot with `console=none` and no `com1=`/`com2=`.

---

## LEAD X43-0093-02 | xen/drivers/char/ns16550.c:1659 | [code-note] parse_positional() passes conf + 1 past NUL terminator without checking *conf, reading uninitialized or out-of-bounds stack memory

- **Class**: `code-note` (memory-safety defect in boot-only `__init` Xen command-line parsing; not a security issue under the Qubes threat model because only the trusted bootloader / dom0 admin supplies `com1=`/`com2=`).
- **Path**:
  1. `xen/arch/x86/setup.c:__start_xen:1039` -> `cmdline_parse()` populates `opt_com1[128]` / `opt_com2[128]` (`ns16550.c:1522-1525`).
  2. `xen/arch/x86/setup.c:__start_xen:1056,1059` -> `ns16550_init()` (`ns16550.c:1860-1884`) -> `ns16550_parse_port_config()` (`ns16550.c:1815-1858`).
  3. `ns16550_parse_port_config()` declares an uninitialized stack buffer `char com_console_options[128];` (`ns16550.c:1818`), copies `conf` with `strlcpy()` (`ns16550.c:1830`, which copies up to the NUL terminator without zero-padding the tail), and calls `parse_positional(uart, &str)` (`ns16550.c:1834`).
- **What goes wrong (plain code terms)**:
  In `xen/drivers/char/ns16550.c:1653-1660`:
  ```c
      if ( *conf == ',' && *++conf != ',' )
      {
          uart->data_bits = simple_strtoul(conf, &conf, 10);

          uart->parity = parse_parity_char(*conf);

          uart->stop_bits = simple_strtoul(conf + 1, &conf, 10);
      }
  ```
  If the positional DPS field ends before the parity character (for example, `com1=115200,8` or `com1=115200,`), `simple_strtoul(conf, &conf, 10)` at line 1655 leaves `conf` pointing at the NUL terminator `'\0'`. Line 1659 then evaluates `conf + 1` and passes it to `simple_strtoul(conf + 1, &conf, 10)` without checking `if ( !*conf )`:
  - For inputs shorter than 127 bytes, `conf + 1` reads uninitialized stack bytes past the NUL terminator inside `com_console_options[128]`, updates `conf` past the NUL terminator, and causes subsequent positional checks (`ns16550.c:1663-1716`) to continue parsing uninitialized stack contents (and potentially read beyond `com_console_options[127]`).
  - For a 127-byte `com1=`/`com2=` string ending in `,` or `,8` (so `conf == &com_console_options[127]`), `conf + 1` points directly to `&com_console_options[128]`, causing an out-of-bounds stack buffer over-read in `simple_strtoul()`.
- **Preconditions and Qubes defaults**:
  - Requires `CONFIG_X86=y` and `CONFIG_HAS_NS16550=y` (both `=y` in Qubes `xen/.config`).
  - Requires a truncated positional DPS field in `com1=` or `com2=` on Xen's boot command line (e.g., `com1=115200,8` or `com1=115200,`).
  - Under Qubes OS defaults, Xen boots with `console=none` and no `com1=`/`com2=` option, so `ns16550_parse_port_config()` returns early at line 1827.
- **Duplicate search**:
  - **Newest upstream Xen** (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): **Fixed** by commit `2c43b5611f` ("ns16550: harden positional parsing", 2026-04-07, Jan Beulich, Reported-by Kamil Frankowicz), which inserted `if ( !*conf ) PARSE_ERR_RET("bad DPS setting");` before line 1657.
  - **Other tree (`r44`, Xen 4.22.0)**: **Fixed** (includes `2c43b5611f`). Still unfixed in `r43` (Xen 4.19.6-9).
  - **`xsa-history.tsv`**: `-` (no XSA recorded for `xen/drivers/char/ns16550.c`).
  - **Tracker** (`/srv/qubes-lab/tracker`): no mention of `parse_positional`.
- **Variants checked**:
  - Checked all other pointer advances in `parse_positional()` (`ns16550.c:1639-1716`) and helper callees (`simple_strtoul`, `simple_strtoull`, `simple_strtol`, `parse_pci_seg`): all other advances occur only after matching non-NUL characters (`"auto"`, `'/'`, `','`, `"pci"`, `"amt"`, `"msi"`, `':'`, `'.'`, `'-'`).
  - Ran `xenidx.py similar r43:xen/drivers/char/ns16550.c:parse_positional` and `xenidx.py query --tree r43 "serial or command line parsing advancing pointer past NUL terminator"`. Checked top hits `serial_parse_handle` (`serial.c:234-299`), `parse_psr_param` (`psr.c:577-618`), and `parse_pci_param` (`pci.c:190-231`); each guards against NUL before advancing past a delimiter.
- **Ratings**:
  - `defect: medium` - out-of-bounds / uninitialized stack read on truncated DPS argument in `com1=`/`com2=`; fixed upstream (`2c43b5611f`) in `r44` but missing in `r43`.
  - `trigger under Qubes defaults: low` - boot-only trusted Xen command line; Qubes defaults boot with `console=none` and no `com1=`/`com2=`.

---

## LEAD X43-0093-03 | xen/drivers/char/ns16550.c:1847 | [code-note] ns16550_parse_port_config() omits validation of uart->reg_shift, allowing shift UB and out-of-bounds MMIO writes past the single-page FIX_COM fixmap

- **Class**: `code-note` (memory-safety defect in boot-only `__init` Xen command-line parsing; not a security issue under the Qubes threat model because only the trusted bootloader / dom0 admin supplies `com1=`/`com2=`).
- **Path**:
  1. `xen/arch/x86/setup.c:__start_xen:1039` -> `cmdline_parse()` populates `opt_com1[128]` / `opt_com2[128]`.
  2. `xen/arch/x86/setup.c:__start_xen:1056,1059` -> `ns16550_init()` (`ns16550.c:1883`) -> `ns16550_parse_port_config()` (`ns16550.c:1837`) -> `parse_namevalue_pairs()` (`ns16550.c:1770-1772`).
  3. `ns16550_parse_port_config()` validates other fields at lines 1842-1854, skips hardware probing in `check_existence()` (`ns16550.c:694`: returns `1` immediately whenever `uart->io_base >= 0x10000`), and registers the UART at line 1857.
  4. `xen/arch/x86/setup.c:__start_xen:1062` -> `console_init_preirq()` -> `serial_init_preirq()` -> `ns16550_init_preirq()` (`ns16550.c:365-376`) maps a single 4 KiB fixmap page (`FIX_COM_BEGIN + (uart - ns16550_com)`), sets `uart->remapped_io_base = fix_to_virt(idx) + (uart->io_base & ~PAGE_MASK)`, and calls `ns16550_setup_preirq()` -> `ns_write_reg()` / `ns_read_reg()` (`ns16550.c:119,137`).
- **What goes wrong (plain code terms)**:
  In `xen/drivers/char/ns16550.c:1770-1772` and `1841-1857`:
  ```c
        case reg_shift:
            uart->reg_shift = simple_strtoul(param_value, NULL, 0);
            break;
  ```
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

    /* Register with generic serial driver. */
    serial_register_uart(uart - ns16550_com, &ns16550_driver, uart);
  ```
  While `ns16550_parse_port_config()` validates `reg_width` (1 or 4), it never checks `uart->reg_shift` (a signed `int` at `ns16550.c:47`), nor does it check that the register span fits inside the single 4 KiB fixmap page mapped by `ns16550_init_preirq()` (`xen/arch/x86/include/asm/fixmap.h:45-46,84`). In `ns_read_reg()` / `ns_write_reg()` (`ns16550.c:119,137`):
  ```c
  void __iomem *addr = uart->remapped_io_base + (reg << uart->reg_shift);
  ```
  where `reg` is an `unsigned int` reaching at least `0x06` (`UART_MSR`, and `0x04` `UART_MCR` / `0x03` `UART_LCR` / `0x02` `UART_FCR` / `0x01` `UART_IER` during `ns16550_setup_preirq()`):
  - If `reg-shift` is negative (e.g. `0xffffffff` truncated to `int`) or `>= 32`, `reg << uart->reg_shift` triggers C shift undefined behavior.
  - For MMIO UARTs (`io-base >= 0x10000`), if `reg-shift >= 10` (e.g. `4 << 10 == 0x1000` for `UART_MCR`, or `1 << 12 == 0x1000` for `UART_IER`) - or smaller when `(io_base & ~PAGE_MASK)` is near a page end - `addr` steps past the single mapped 4 KiB fixmap page (`FIX_COM_BEGIN` / `FIX_COM_END`, which sit immediately below `FIX_RESERVED` and `VMAP_VIRT_END`, followed by `RDWR_COMPAT_MPT_VIRT_START` and `XEN_VIRT_START` in `xen/arch/x86/include/asm/config.h:214-220`), causing out-of-bounds `writeb`/`writel` writes and `readb`/`readl` reads on unmapped guard pages or unrelated Xen virtual address space.
- **Preconditions and Qubes defaults**:
  - Requires `CONFIG_X86=y` and `CONFIG_HAS_NS16550=y` (both `=y` in Qubes `xen/.config`).
  - Requires an MMIO `com1=` or `com2=` Xen boot option with an out-of-range `reg-shift=` value (e.g. `com1=baud=115200,io-base=0xfe000000,reg-shift=12`).
  - Under Qubes OS defaults, Xen boots with `console=none` and no `com1=`/`com2=` option, so `ns16550_parse_port_config()` returns early at line 1827.
- **Duplicate search**:
  - **Newest upstream Xen** (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): **Still present / unfixed** (`ns16550.c:1861` still assigns `uart->reg_shift = simple_strtoul(param_value, NULL, 0)` with no bounds check in `ns16550_parse_port_config()`).
  - **Other tree (`r44`, Xen 4.22.0)**: **Still present / unfixed** (`ns16550.c:1809`).
  - **`xsa-history.tsv`**: `-` (no XSA recorded for `xen/drivers/char/ns16550.c`).
  - **Tracker** (`/srv/qubes-lab/tracker`): no mention of `reg_shift` / `reg-shift`.
- **Variants checked**:
  - Checked all `reg_shift` assignments in `xen/drivers/char/ns16550.c`: `ns16550_uart_dt_init()` (`ns16550.c:1909-1913`, ARM/DT, `not-built` on x86_64) and `ns16550_acpi_uart_init()` (`ns16550.c:2021`, ARM/ACPI, `not-built` on x86_64) similarly copy firmware `reg-shift`/`bit_offset` without a `< 32` shift check before `<<`.
  - Ran `xenidx.py similar r43:xen/drivers/char/ns16550.c:parse_namevalue_pairs`; no other x86 driver parses a `reg-shift` command-line parameter into a single-page fixmap offset.
- **Ratings**:
  - `defect: low` - out-of-bounds virtual MMIO read/write past the single-page `FIX_COM` fixmap and shift UB, but only if an admin passes an invalid `reg-shift=` value on Xen's boot command line alongside an MMIO `io-base=` (which already lets an admin point Xen at arbitrary physical MMIO).
  - `trigger under Qubes defaults: low` - boot-only trusted Xen command line; Qubes defaults boot with `console=none` and no `com1=`/`com2=`.

---

## Bug-class checklist summary and non-lead observations

All 7 functions in `xen/drivers/char/ns16550.c:1490-2055` were verified against items `a` through `l` of `XEN-FINDER.template.md`:

- **Items a, b, c, i, j, k (guest sizes/indices/nospec/guest copies/uninit copy to guest/compat/XSM)**: Not applicable as security paths because 0 of 7 functions are reachable by an HVM/PVH qube, stub domain, or driver domain. The sole runtime path into the chunk (`enable_exar_enhanced_bits` via `ns16550_resume` -> `XENPF_enter_acpi_sleep`) is gated behind `xsm_platform_op(XSM_PRIV, op->cmd)` (`arch/x86/platform_hypercall.c:231` -> `xen/include/xsm/dummy.h:614`, dom0 `is_control_domain` only).
- **Items d, e, f, g, h (locking, refcounts, partial error paths, continuations, ASSERT/BUG)**: All 5 command-line parser functions are single-CPU early-boot `__init` code with no locks, refcounts, continuations, or guest-reachable `BUG()`. `enable_exar_enhanced_bits()` runs during single-CPU boot or S3 resume (`device_power_up()` with non-boot CPUs offline and IRQs disabled, or `ns16550_delayed_resume` timer on the single serial port) with no refcounts or allocations.
- **Item l (XSA history)**: `xsa-history.tsv` lists no XSAs for `xen/drivers/char/ns16550.c`.
- **Minor non-memory-safety observations (not filed as leads)**:
  1. `enable_exar_enhanced_bits()` (`ns16550.c:1495`): `switch ( uart->param - uart_param )` subtracts a non-NULL array address (`__initconst uart_param`) from `NULL` whenever `uart` is a non-PCI UART (`uart->param == NULL`). In ISO C this pointer subtraction is UB, though no memory is dereferenced (neither `uart->param` nor `__initconst uart_param` is read) and on x86_64 GCC `(0 - (uintptr_t)uart_param) >> 5` cannot collide with enum values `8..10`.
  2. `parse_positional()` (`ns16550.c:1621`): `while ( name_val_pos > *str )` compares `NULL > *str` when `strchr(conf, '=')` returns `NULL` (ISO C relational pointer comparison UB, harmless on x86_64 where `NULL == 0`).
  3. `parse_namevalue_pairs()` (`ns16550.c:1779-1790,1795,1802,1808`): silently accepts unknown `dev=` values without error (fixed in `r44` commit `550ee7c198`), and passes trailing `\n` inside `PARSE_ERR_RET()` which already appends `\n`.
  4. `ns16550_acpi_uart_init()` (`ns16550.c:1972-2038`, inside line span `1490-2055`, excluded from `chunks/X43-0093.tsv`): guarded by `#if defined(CONFIG_ACPI) && defined(CONFIG_ARM)`, completely compiled out on x86_64 Qubes builds.

# Summary - XF43-0093

## Scope

- **Chunk:** `X43-0093`
- **Tree:** `r43` (Xen `4.19.6` + `qubes-vmm-xen` `release4.3` `60777e871b5a`, rel 9; compared against `r44` Xen `4.22.0` and upstream `/srv/qubes-lab/repos/xen` `119f9b8f47`)
- **File and span:** `xen/drivers/char/ns16550.c:1490-2055` (566 lines, 7 functions; lines 1968-2047 contain ARM+ACPI `ns16550_acpi_uart_init`, compiled out on x86_64 and excluded from `chunks/X43-0093.tsv`)
- **Initial class:** `D0`
- **Verified class:** `D0` (0 functions moved to `G`; 0 class changes)

## Counts

- **Total functions:** 7
- **clean:** 0
- **lead:** 3 (all 3 are boot-only memory-safety `code-note` leads; 0 security leads)
- **unreachable:** 3 (`enable_exar_enhanced_bits`, `parse_namevalue_pairs`, `ns16550_init`)
- **not-built:** 1 (`ns16550_uart_dt_init`, `#ifdef CONFIG_HAS_DEVICE_TREE`)
- **Leads filed:** 3 (0 security, 3 `code-note`)
- **Class changes:** 0

## Leads overview

1. **`X43-0093-01` (`code-note`, `xen/drivers/char/ns16550.c:1582`, `defect: medium`, `trigger under Qubes defaults: low`):** `get_token()` checks `param_name == NULL` instead of `!token` after `strsep(&token, "=")`, returning a valid parameter enum with `*value = NULL` for bare keywords without `'='` (e.g. `com1=baud=115200,parity`) and causing an immediate NULL pointer dereference in `parse_namevalue_pairs()`. Fixed upstream in `b27d3b45c7` (`r44`), unfixed in `r43`.
2. **`X43-0093-02` (`code-note`, `xen/drivers/char/ns16550.c:1659`, `defect: medium`, `trigger under Qubes defaults: low`):** `parse_positional()` passes `conf + 1` to `simple_strtoul()` without checking `*conf`, reading uninitialized stack memory in `com_console_options[128]` or out-of-bounds past index 127 on a truncated DPS argument (e.g. `com1=115200,8` or `com1=115200,`). Fixed upstream in `2c43b5611f` (`r44`), unfixed in `r43`.
3. **`X43-0093-03` (`code-note`, `xen/drivers/char/ns16550.c:1847`, `defect: low`, `trigger under Qubes defaults: low`):** `ns16550_parse_port_config()` validates `reg_width` and other fields but omits any bounds check on `uart->reg_shift` (parsed unchecked at `parse_namevalue_pairs:1771`), permitting shift UB (`< 0` or `>= 32`) in `ns_read_reg()`/`ns_write_reg()` and out-of-bounds MMIO reads/writes past the single 4 KiB `FIX_COM` fixmap page (`reg-shift >= 10` or page-boundary overflow). Unfixed in `r43`, `r44`, and upstream `119f9b8f47`.

## Gate verification

- `python3 /srv/lanes/xenwave/ledger_check.py X43-0093 LEDGER.tsv`: `OK X43-0093 rows=7` (exit 0)

## Model record

- **Session model (verified from own transcript `PI_SESSION_FILE`):** `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`) performed all steps (reachability/class analysis, source review, duplicate/variant checks, ledger recording, and report writing; 100% of assistant messages in transcript, 0 fallback turns).

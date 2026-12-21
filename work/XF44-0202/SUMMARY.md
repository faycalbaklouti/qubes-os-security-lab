# Summary — X44-0202 (`xen/drivers/char/console.c:1-1415`)

## Function Counts

- Total functions: 59 (`ledger_check.py`: `OK X44-0202 rows=59`)
- `clean`: 15
- `lead`: 5 functions covering 4 distinct defects (`printk_prefix_check` and `vprintk_common` share `X44-0202-01`)
- `unreachable`: 38
- `not-built`: 1 (`xenlog_update_val` `#else` stub at lines 208-210; `CONFIG_HYPFS=y` in Qubes `r44` `xen/.config`)

## Leads by Trigger Confidence under Qubes Defaults

- **High (`defect: high`, `trigger under Qubes defaults: high`):**
  - `X44-0202-01` (`xen/drivers/char/console.c:885`, `printk_prefix_check` / `vprintk_common`): HVM and PVH guests writing `<0>` or `<1>` to unconditionally registered I/O port `0xE9` (`hvm_print_line`) overwrite `XENLOG_G_DEBUG` (`<G><3>`) after `vsnprintf`, bypassing `NDEBUG` `guest_loglvl=none/warning` suppression, injecting lines into Xen's console ring / dom0 `VIRQ_CON_RING`, and draining global `printk_ratelimit()` tokens.
- **Medium (`defect: high`, `trigger under Qubes defaults: medium`):**
  - `X44-0202-02` (`xen/drivers/char/console.c:1289`, `__printk_ratelimit`): unguarded unsigned subtraction `toks += ms - last_msg` wraps to `~ULONG_MAX` and clamps `toks` to the full 10-message burst (`50000`) whenever `ms < last_msg` with `toks < last_msg - ms` (out-of-order lock acquisition across direct `printk_ratelimit()` callers or cross-CPU `get_s_time()` skew across a 1 ms tick boundary).
- **Low (`defect: high`, `trigger under Qubes defaults: low` — dom0-only triggers):**
  - `X44-0202-03` (`xen/drivers/char/console.c:435`, `conring_flush`): lockless copy loop re-reads `conringp` without bounding `sofar` against the allocated `2 * conring_size` xenheap buffer (plus lockless `console_send()` -> `video_puts()` and stale-`p` `conringc` rollback in `read_console_ring()` at line 408); triggered via dom0 debug key `'w'`.
  - `X44-0202-04` (`xen/drivers/char/console.c:847`, `do_console_io` `CONSOLEIO_read`): lockless update of `serial_rx_cons` across concurrent dom0 callers can advance `serial_rx_cons > serial_rx_prod`, wrapping `idx + len` modulo `2^32` past the `SERIAL_RX_SIZE` check and reading out of bounds past `serial_rx_ring[128]` (dom0-only under Qubes defaults, and requires serial console enabled).

## Scope Note Verification

`scope.tsv` class `G` and reachability note are accurate, with the clarification that under Qubes defaults (`!CONFIG_VERBOSE_DEBUG`, `!CONFIG_XSM`, x86 `!d->is_console`), `do_console_io()` rejects all untrusted domains at `xsm_console_io()` (`-EPERM`), while HVM and PVH guests reach `console.c` debug output through `hvm_print_line()` on port `0xE9` -> `guest_printk()` -> `vprintk_common()`.

## Model Record

- Source review, ledger population, bug-class audit, duplicate/variant checks, and summary: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, verified from session transcript; no refusal fallbacks).
- No patches, PRs, issues, or public prose were written or queued (source review lane only).

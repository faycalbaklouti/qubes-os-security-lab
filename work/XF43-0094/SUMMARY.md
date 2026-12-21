# Summary for Lane XF43-0094 (Chunk X43-0094)

- **Chunk:** `X43-0094` | tree `r43` (Xen 4.19.6 + Qubes release4.3 rel 9, patches 302 and 306) | class `D0` | `xen/drivers/char/xhci-dbc.c:1-1481`
- **Model used (from transcript `out.jsonl`):** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; no refusal fallback)

## Counts

| Metric | Count |
|---|---:|
| Total functions | 56 |
| `clean` | 0 |
| `lead` (ledger rows, all `code-note`) | 4 (`dbc_sys_map_xhc`, `xhci_find_dbc`, `dbc_do_reset_debug_port`, `dbc_reset_debug_port`) |
| `unreachable` | 49 |
| `not-built` | 3 (`xhci_trb_norm_buf`, `dbc_dump`, `dbc_uart_dump`) |
| Unique `## LEAD` entries in `FINDINGS.md` | 2 (both `code-note`, 0 security) |
| Class changes (`CLASS.md`) | 0 (all 56 functions remain D0 / boot-only / not-built) |

## Class Check Result

All 56 functions remain in class `D0` (boot-only / dom0 / hardware). Under Qubes OS defaults (`console=none`, `dbgp=xhci` unset), `xhci_dbc_uart_init()` returns immediately at line 1427 without registering `dbc_uart_driver`, starting `dbc_uart_poll`, or mapping the xHCI BAR. Even when `dbgp=xhci` is manually enabled by dom0, the default `share=hwdom` hides the xHCI PCI device (`pci_hide_device()`) from guests; only explicitly configured `dbgp=xhci,share=yes` (documented as not security supported in `docs/misc/xen-command-line.pandoc:767-773`) allows assigning the controller to an untrusted driver domain.

## Leads (`FINDINGS.md`)

1. **`LEAD X43-0094-01` (`code-note`, high confidence)** — `xen/drivers/char/xhci-dbc.c:405` (and secondary sites `831`, `799`): `dbc_init_xhc()` discards `xhc_mmio_size`, and `xhci_find_dbc()`, `dbc_reset_debug_port()`, and `dbc_do_reset_debug_port()` walk MMIO extended capabilities (`xcap += next`, up to ~311 KB) and port registers without checking against the mapped BAR size (typically 64 KB), causing out-of-bounds fixmap reads (`#PF` crash on `0xFFFFFFFF` or invalid offsets). Present in `r43`, `r44`, and upstream `119f9b8f47`.
   - `defect: medium` | `trigger under Qubes defaults: low`
2. **`LEAD X43-0094-02` (`code-note`, high confidence)** — `xen/drivers/char/xhci-dbc.c:274`: `dbc_sys_map_xhc()` checks `size > MAX_XHCI_PAGES * PAGE_SIZE` but not `size < PAGE_SIZE`, so a zero or sub-page BAR size probe maps zero fixmap pages yet returns non-NULL unmapped `fix_to_virt(FIX_XHCI_END)`, faulting in `xhci_find_dbc()`. Present in `r43`, `r44`, and upstream `119f9b8f47`.
   - `defect: low` | `trigger under Qubes defaults: low`

## Non-Memory-Safety Observations (not promoted to leads per D0 rules)

- **Self-deadlock on `port->tx_lock` (`dbc_pop_events()` line 700):** `dbc_alert(...)` expands to `printk(...)`, which re-enters `serial_puts()` -> `spin_lock_irqsave(&port->tx_lock)` while the non-recursive `port->tx_lock` is already held by `dbc_uart_poll()`, `dbc_uart_putc()`, or `dbc_uart_flush()` when `console=xhci` is active.
- **Unbounded `DCE` busy-waits (`dbc_enable_dbc:866`, `dbc_disable_dbc:893`) and event loop (`dbc_pop_events:677`):** no timeout with IRQs disabled under `port->tx_lock` (e.g., if MMIO returns `0xFFFFFFFF`).
- **`ASSERT`-only checks and missed `cache_flush` on wrap (`dbc_rx_trb:643-654`):** underflow of `rx_len` in release builds corrupts `dbc_iwork.enq` (stays in-bounds via bitmask); filling to ring end wraps `end` to `0` and skips `cache_flush`.
- **Non-OOB ring off-by-ones and cache flushes:** `xhci_trb_ring_full()` (`531`) does not reserve the Link TRB slot; `dbc_work_ring_space_to_end()` (`555`) does not reserve the 1-byte sentinel gap; `dbc_uart_tx_ready()` (`1260`) returns `1` instead of `0` when `dbc_owork` is full; `dbc_init_dbc()` (`937-942`) omits `cache_flush(dbc->dbc_str, ...)` and `dbc_push_trb()` (`587`) omits `cache_flush(link, ...)`.

## Gate Verification

- `python3 /srv/lanes/xenwave/ledger_check.py X43-0094 LEDGER.tsv`: `OK X43-0094 rows=56` (exit 0).
- `LEDGER.times`: 56 timestamped rows matching `LEDGER.tsv` in source order.

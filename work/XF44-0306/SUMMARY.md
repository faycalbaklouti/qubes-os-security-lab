# Summary for XF44-0306 (`X44-0306`: `xen/drivers/char/xhci-dbc.c`)

## Scope and Counts

- **Chunk:** `X44-0306` | tree `r44` | initial class `D0` | 1,483 lines | 56 functions (`xen/drivers/char/xhci-dbc.c:1-1483`)
- **Total functions reviewed:** 56
- **Ledger verdicts (`LEDGER.tsv`):**
  - `lead`: 5 (`xhci_find_dbc`, `dbc_rx_trb`, `dbc_pop_events`, `dbc_enable_dbc`, `dbc_disable_dbc`)
  - `unreachable`: 48 (9 strictly boot-only `__init`/`!dbc->open` functions + 39 dom0/opt-in-only runtime functions audited clean or non-OOB logic notes)
  - `not-built`: 3 (`xhci_trb_norm_buf`, `dbc_dump`, `dbc_uart_dump`)
  - `clean`: 0
- **Class changes (`CLASS.md`):** 12 (9 moved `D0 -> BOOT`, 3 moved `D0 -> NB`; 0 moved to `G` under Qubes defaults because Qubes boots with `console=none` and no `dbgp=xhci`, while `CLASS.md` documents the opt-in `console=xhci dbgp=xhci,share=yes` driver-domain reachability path for the 42 runtime console/poll functions)
- **Ledger gate (`ledger_check.py`):** `OK X44-0306 rows=56`

## Leads (`FINDINGS.md`: 5 leads)

| Lead ID | Location | Summary | Defect | Trigger under Qubes defaults | Confidence |
|---|---|---|---|---|---|
| `X44-0306-01` | `xen/drivers/char/xhci-dbc.c:694` | `dbc_pop_events` calls `printk()` (`dbc_alert`) while holding non-recursive `port->tx_lock`, causing deterministic self-deadlock | high | low | high |
| `X44-0306-02` | `xen/drivers/char/xhci-dbc.c:405` | `xhci_find_dbc` walks xHCI extended capabilities without BAR size bounds checks, causing out-of-bounds fixmap reads and hypervisor `#PF` (also `code-note`) | high | low | high |
| `X44-0306-03` | `xen/drivers/char/xhci-dbc.c:673` | `dbc_pop_events` has an unbounded `while` loop and double-fetches DMA/guest-writable `evt_trb` under `port->tx_lock` with IRQs disabled | medium | low | high |
| `X44-0306-04` | `xen/drivers/char/xhci-dbc.c:643` | `dbc_rx_trb` uses debug-only `ASSERT()`s on DMA/guest-writable lengths (unsigned `rx_len` underflow in release builds) and `share=yes` R/W `dbc_dma_bufs` mapping allows Xen/dom0 console RX input injection | high | low | high |
| `X44-0306-05` | `xen/drivers/char/xhci-dbc.c:861` | `dbc_enable_dbc` (`:861`) and `dbc_disable_dbc` (`:888`) spin without timeouts on `DBC_CTRL_DCE` (and spin ~1-2.5 s on `DCR`) under `port->tx_lock` with IRQs disabled | high | low | high |

All 5 leads are still present in newest upstream `/srv/qubes-lab/repos/xen` (`dev-qubes` HEAD `119f9b8f47`) and in `r43`, with no duplicates in `xsa-history.tsv` or `/srv/qubes-lab/tracker`.

## Model Record (from session transcript)

- **Session file:** `/root/.omo/agent/sessions/--srv-lanes-XF44-0306--/2026-12-21T06-53-40-868Z_01a29760-9c84-7f9d-a4e9-b1683deb03cf.jsonl`
- **Model used for all steps** (class check, full 56-function source audit, bug-class checklist pass, upstream/tracker duplicate checks, `xenidx.py` variant checks, `LEDGER.tsv`/`LEDGER.times`/`FINDINGS.md`/`CLASS.md`/`CHECKLIST.md`/`SUMMARY.md`/`STATUS` generation): `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; 100% of assistant turns, no refusal fallbacks).
- **Host verified:** `qubes-lab-aws2` (boot_id `e8ad5338-df7d-4ce8-b79d-67546ebeb636`), deliverables copied to `aws:/srv/qubes-lab/runs/completion-20261212/XF44-0306/`.

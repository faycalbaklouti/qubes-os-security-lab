# Summary — Q43-D-0004

- **Chunk:** `Q43-D-0004` (`qubes-gui-daemon/gui-daemon/xside.c:893-1786`, tree `r43`, class `R43D`, 894 lines)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)
- **Ledger gate:** `python3 /srv/lanes/qubeswave/ledger_check.py Q43-D-0004 LEDGER.tsv` -> `OK Q43-D-0004 rows=22` (exit 0)

## Exact Function Counts (`LEDGER.tsv`)
- **Total functions:** `22`
- **clean:** `17`
- **lead:** `4` (`run_clipboard_rpc`, `fetch_qubes_clipboard_using_qrexec`, `paste_qubes_clipboard_using_qrexec`, `is_special_keypress` — covering `3` distinct leads in `FINDINGS.md`)
- **unreachable:** `0`
- **not-built:** `1` (`dump_mapped`, guarded by `#ifdef DEBUG`, not built by `Makefile`, zero callers)

## Leads Grouped by Confidence (`FINDINGS.md`, 3 leads total)

### High confidence (2)
1. **LEAD `Q43-D-0004-01`** (`qubes-gui-daemon/gui-daemon/xside.c:1177`, **NEW**, present in `r43` and `r44`): `fetch_qubes_clipboard_using_qrexec()` omits the QSB-013/QSB-127 `get_clipboard_xevent_timestamp()` freshness check completely. A compromised `qrexec_clipboard=1` qube (default for stubdom-GUI HVMs, Windows qubes, or any standalone qube self-enabling `rpc-clipboard=1` via `qubes.FeaturesRequest`) can stall its GUI vchan during `Ctrl+Shift+C`, wait for a newer copy from a trusted qube, and then release its vchan to overwrite or wipe the global clipboard and rewind `.metadata`/`.xevent` timestamps backwards (also writes `sent_size: 0`).
2. **LEAD `Q43-D-0004-03`** (`qubes-gui-daemon/gui-daemon/xside.c:1190`, **PARTIALLY KNOWN IN TRACKER, UNFIXED UPSTREAM** in `r43` and `r44`): Global `/run/qubes/appviewer.lock` is held across unbounded synchronous guest `qubes.ClipboardCopy` / `qubes.ClipboardPaste` RPCs in `run_clipboard_rpc()` (and across `real_write_message()`/`double_buffer_append()` `xmessage` stall in `is_special_keypress()`), deadlocking window mapping/resizing and clipboard across all other qubes. Copy-side stall and `xmessage` stall were previously noted in tracker `docs/audits/entry-points-2026-12-17.md` (`bug:low`); new compounding details are missing `O_CLOEXEC` on `inter_appviewer_lock_fd` (`xside.c:747`, so orphaned `qrexec-client` keeps the lock held even after `qubes-guid` is killed), unchecked `waitpid`/uninitialized `status` (`xside.c:1109,1171-1173`), and paste-direction uncleared clipboard on kill.

### Medium confidence (1)
1. **LEAD `Q43-D-0004-02`** (`qubes-gui-daemon/gui-daemon/xside.c:1140`, **NEW**, present in `r43` and `r44`): `run_clipboard_rpc(g, CLIPBOARD_COPY)` directly opens and truncates `/var/run/qubes/qubes-clipboard.bin` as `qrexec-client` stdout before `fetch_qubes_clipboard_using_qrexec()` clears or updates `.source` and `.metadata`. If a compromised `qrexec_clipboard=1` qube writes its payload and hangs `qubes.ClipboardCopy` and its `qubes-guid` exits via `SIGTERM` (`dummy_signal_handler` -> `_exit(0)`) or `SIGKILL`, `.bin` retains the attacker's payload while `.source` and `.metadata` still attribute it to the previously copied trusted qube, bypassing `qubes.ClipboardPaste` policy in `evaluate_clipboard_policy()`.

### Low confidence (0)
- None.

# Audit Summary: Q44-G-0008

- **Chunk**: `Q44-G-0008` (`tree: r44`, `class: G`, `qubes-gui-daemon/gui-daemon/xside.c:896-1765`, 870 lines)
- **Model run**: `ai-gateway/gemini/gemini-4-neon` (`reasoning: xhigh`)
- **Ledger gate**: `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0008 LEDGER.tsv` -> `OK Q44-G-0008 rows=17` (exit `0`)

## Function Verdict Counts

| Metric | Count |
|---|---:|
| Total functions | 17 |
| `clean` | 13 |
| `lead` | 4 |
| `unreachable` | 0 |
| `not-built` | 0 |

Lead functions in `LEDGER.tsv` (mapped to 3 distinct leads in `FINDINGS.md`): `run_clipboard_rpc`, `fetch_qubes_clipboard_using_qrexec`, `paste_qubes_clipboard_using_qrexec`, `handle_clipboard_data_image`.

## Leads Grouped by Confidence

### High Confidence (2)
1. **Q44-G-0008-01** (`qubes-gui-daemon/gui-daemon/xside.c:1258`, **new**, affects `r44` and `r43`): `fetch_qubes_clipboard_using_qrexec` omits the QSB-13/QSB-127 `get_clipboard_xevent_timestamp()` ordering check, letting a compromised `-Q` guest (reachable by any standalone/template VM via `qubes.FeaturesRequest` `rpc-clipboard=1`) or stubdom stall `read_data()` and overwrite a newer global clipboard while rewinding `.metadata`'s `xevent_timestamp`; also leaves stale `/var/run/qubes/qubes-clipboard.bin.image` data on disk on text copy (`r44`).
2. **Q44-G-0008-02** (`qubes-gui-daemon/gui-daemon/xside.c:1184`, **already in tracker** `entry-points-2026-12-17.md:81-112`, unfixed in `r44` and `r43`): `run_clipboard_rpc` blocks indefinitely in `waitpid(pid, &status, 0)` on untrusted VM `qubes.ClipboardCopy`/`qubes.ClipboardPaste` RPCs while global `/run/qubes/appviewer.lock` (`inter_appviewer_lock`) is held by `fetch_qubes_clipboard_using_qrexec` or `is_special_keypress` -> `paste_qubes_clipboard_using_qrexec`, freezing window SHM mapping (`qubes_xcb_send_xen_fd:3991`) and clipboard across all other qubes (plus inherited lock FD without `O_CLOEXEC` and uninitialized `status` on `waitpid` error).

### Medium Confidence (1)
3. **Q44-G-0008-03** (`qubes-gui-daemon/gui-daemon/xside.c:1517`, **new**, `r44`-only): `handle_clipboard_data_image` allocates `malloc(untrusted_data_sz)` (up to 32 MiB default, 64 MiB max) and blocks reading untrusted payload over vchan before checking `g->clipboard_requested`, allowing unsolicited per-qube physical RAM pinning and allocation churn in dom0/GuiVM with zero user interaction.

### Low Confidence (0)
- None.

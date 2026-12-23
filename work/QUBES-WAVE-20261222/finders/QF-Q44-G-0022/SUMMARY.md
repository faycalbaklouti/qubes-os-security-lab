# Audit Summary - Q44-G-0022

- **Chunk:** `Q44-G-0022`
- **Tree:** `r44` (compared against `r43`)
- **Class / Priority:** `G` / `G02 gui-daemon`
- **Target:** `qubes-gui-daemon/window-icon-updater/icon-receiver:1-449` (449 lines)
- **Model run:** `ai-gateway` / `gemini/gemini-4-neon` (`PI_REASONING_LEVEL=xhigh`)

## Function Ledger Counts (`LEDGER.tsv`)

- **Total functions audited:** `17`
- **clean:** `7` (`<module-top>`, `IconReceiver.__init__`, `IconReceiver.get_color`, `IconReceiver.handle_events`, `IconReceiver._convert_rgba_to_argb`, `IconReceiver.handle_clients`, `main`)
- **lead:** `10` (`IconReceiver._unpack_int32_array`, `IconReceiver.watch_window`, `IconReceiver.refresh_windows_mapping`, `IconReceiver.search_for_window`, `IconReceiver.handle_pending_events`, `IconReceiver.retrieve_icon_for_window`, `IconReceiver.set_icon_for_window`, `IconReceiver.cache_icon`, `IconReceiver.handle_client`, `main.handle_exception`)
- **unreachable:** `0`
- **not-built:** `0`

## Leads Grouped by Confidence (`FINDINGS.md`, 4 total)

### High confidence (2)
1. **`Q44-G-0022-01`** (`qubes-gui-daemon/window-icon-updater/icon-receiver:307`, `:324-333`, `:432-436`) — `2048x2048` icon exceeds Xorg's `BIG-REQUESTS` maximum request length (`4,194,303` 32-bit units), triggering `XCB_CONN_CLOSED_REQ_LEN_EXCEED` and permanent `sys.exit(1)` of the unsupervised XDG-autostarted `icon-receiver` for all qubes. **Duplicate of tracker phase1 F4 (`patches/qubes-gui-daemon.patch` patch 11/15), still unfixed in both `r44` and `r43`.**
2. **`Q44-G-0022-02`** (`qubes-gui-daemon/window-icon-updater/icon-receiver:274`, `:157-162`, `:238-245`, `:324-333`, `:386-391`) — Unchecked `ChangeProperty` (`is_checked=False`) and unchecked/discarded `watch_window()` (`ChangeWindowAttributesChecked` leaving destroyed reparented windows permanently stale in `remote2local_window_map`) let an untrusted qube inject `BadWindow` error packets into `icon-receiver`'s shared XCB event queue, where uncaught `xproto.WindowError` in `handle_pending_events()` aborts event draining and disconnects unrelated qubes' `handle_client` / `icon-sender` sessions (permanently stopping `icon-sender` after 5 fast retries). **New; also present in `r43`.**

### Medium confidence (1)
3. **`Q44-G-0022-03`** (`qubes-gui-daemon/window-icon-updater/icon-receiver:281`, `:248-260`, `:335-344`, `:397-404`) — Unbounded mutual recursion (`handle_pending_events()` -> `search_for_window()` -> `handle_pending_events()`) over a shared global 5-slot `icon_cache` (never purged on disconnect) lets any qube evict other qubes' cached icons, pin 80 MiB persistently, amplify every `CreateNotifyEvent` into 5 synchronous `refresh_windows_mapping()` X11 scans, and trigger `RecursionError` on ~495 queued `CreateNotifyEvent`s. **New; also present in `r43`.**

### Low confidence (1)
4. **`Q44-G-0022-04`** (`qubes-gui-daemon/window-icon-updater/icon-receiver:195`, `:142-155`, `:224-229`) — `_unpack_int32_array()` returns `list` (`[]`) on empty replies vs `tuple` (`struct.unpack`) on non-empty replies, raising uncaught `TypeError` (`tuple += list`) in `refresh_windows_mapping()` when `_NET_CLIENT_LIST` shrinks across 512 windows between the two `GetProperty` calls; additionally, `WindowError` on `name_queries[w].reply()` skips `remote_id_queries[w].reply()` without `discard_reply()`, leaking libxcb reply entries. **New; also present in `r43`.**

## Notes on `r43` vs `r44`
- `r44` includes the per-domain connection limit `MAX_CONNECTIONS_PER_DOMAIN = 2` (`QubesOS/qubes-gui-daemon#183` / `qubes-issues#11202`), which `r43` still lacks (previously reported in tracker `work/EXP-U5/finding-03/report.md`).
- All 4 leads above affect both `r44` and `r43`.

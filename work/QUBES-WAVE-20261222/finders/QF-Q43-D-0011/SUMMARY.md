# Audit Summary — Chunk Q43-D-0011

- **Chunk:** `Q43-D-0011` (`tree: r43`, `class: R43D`)
- **File:** `qubes-gui-daemon/window-icon-updater/icon-receiver:1-422`
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (thinking/reasoning: `xhigh`)
- **Ledger gate:** `python3 /srv/lanes/qubeswave/ledger_check.py Q43-D-0011 LEDGER.tsv` -> `OK Q43-D-0011 rows=17` (exit code `0`)

## Function Counts (`LEDGER.tsv`)
- **Total functions:** 17
- **clean:** 5 (`<module-top>`, `IconReceiver.__init__`, `IconReceiver.handle_events`, `IconReceiver._convert_rgba_to_argb`, `main`)
- **lead:** 12 (`IconReceiver.get_color`, `IconReceiver._unpack_int32_array`, `IconReceiver.watch_window`, `IconReceiver.refresh_windows_mapping`, `IconReceiver.search_for_window`, `IconReceiver.handle_pending_events`, `IconReceiver.retrieve_icon_for_window`, `IconReceiver.set_icon_for_window`, `IconReceiver.cache_icon`, `IconReceiver.handle_clients`, `IconReceiver.handle_client`, `main.handle_exception`)
- **unreachable:** 0
- **not-built:** 0

## Leads Grouped by Confidence (`FINDINGS.md`: 6 total)

### High confidence (4)
1. **`Q43-D-0011-01`** (`icon-receiver:313`): Single `2048x2048` icon exceeds X11 BIG-REQUESTS max request length (`4,194,313 > 4,194,303` 32-bit units) -> `libxcb` `XCB_CONN_CLOSED_REQ_LEN_EXCEED` -> `xcb.ConnectionException` -> `main.handle_exception` `sys.exit(1)` permanently terminates `icon-receiver` for all qubes. *(Known in local tracker PATCH 11/15; still unfixed in both `r43` and `r44`.)*
2. **`Q43-D-0011-02`** (`icon-receiver:337`): Missing per-qube connection limit on `r43` (`MAX_CONNECTIONS_PER_DOMAIN = 2` not backported from `r44` commit `7ca6dd713b5a`) lets a single qube open ~250 concurrent `qubes.WindowIconUpdater` connections buffering up to ~4 GiB in dom0/GuiVM. *(Known via `QubesOS/qubes-issues#11202` / tracker `U5-03`; fixed in `r44`, still unfixed in `r43`.)*
3. **`Q43-D-0011-03`** (`icon-receiver:313`): Unchecked `ChangeProperty` (`is_checked=False`) plus un-flushed/unchecked `watch_window()` stale window mappings let one qube inject `BadWindow` error packets into `libxcb`'s shared user-space event queue; unhandled `xcffib.xproto.WindowError` in `handle_pending_events()` aborts event draining and kills other qubes' `handle_client()` streams via `search_for_window()`, causing victim `icon-sender` daemons to exhaust `restart_tries = 5` and exit permanently. *(NEW; affects both `r43` and `r44`.)*
4. **`Q43-D-0011-04`** (`icon-receiver:269`): Mutual recursion `handle_pending_events()` -> `search_for_window()` -> `handle_pending_events()` on `CreateNotifyEvent` when global 5-slot `self.icon_cache` is populated lets one qube trigger `RecursionError` via ~500 queued window-creation events, amplify every `CreateNotifyEvent` into 5 synchronous `refresh_windows_mapping()` X11 scans, and evict other qubes' pending startup icons. *(NEW; affects both `r43` and `r44`.)*

### Medium confidence (2)
5. **`Q43-D-0011-05`** (`icon-receiver:184`): `_unpack_int32_array()` returns `list` (`[]`) when empty vs `tuple` when non-empty, raising uncaught `TypeError` (`tuple += list`) in `refresh_windows_mapping()` if `_NET_CLIENT_LIST` shrinks across 512 windows between split `GetProperty` calls; `refresh_windows_mapping()` and `watch_window()` also abandon `GetProperty` / `ChangeWindowAttributesChecked` cookies without `.reply()` / `.check()` / `.discard_reply()`, leaking pending reply/error entries in `libxcb`. *(NEW; affects both `r43` and `r44`.)*
6. **`Q43-D-0011-06`** (`icon-receiver:122`): Unthrottled sequential reconnects invoke synchronous `self.app.domains.refresh_cache(force=True)` + `vm.label.color` (`qubesd` IPC) and emit two `INFO` log lines per connection (bypassing even `r44`'s `MAX_CONNECTIONS_PER_DOMAIN = 2` and `self.refused`), while streaming `2048x2047` icons runs CPU/memory-heavy numpy tinting (~200 MiB transient allocation) synchronously on the single asyncio event loop. *(NEW; affects both `r43` and `r44`.)*

### Low confidence (0)
- None.

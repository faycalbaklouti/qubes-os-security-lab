# QUBES-VARIANT-SWEEP-4 Summary

Completed the targeted Phase 4 semantic (`qubesidx.py`) and syntactic (`rg`) variant sweep across all **8 net-new reproduced findings** from `<lanes>/QUBES-HARNESS-BATCH12/RESULTS.md` (skipping the 4 rows already marked `duplicate`), covering all **14 Qubes TCB repositories** in `<lanes>/qubeswave/trees/r44/` and **11 mirrored repositories** in `<lanes>/qubeswave/trees/r43/`.

## Top-Line Accounting
- **Parent findings swept:** `8/8` (8 `qubesidx.py` semantic queries + 26 code-to-code `similar` vector searches saved in `work/qubesidx_sweep.json`, plus targeted `rg` sweeps and line-by-line source verification across all 14 repos).
- **Confirmed `NEW-VARIANT`s (absent from `ALL-LEADS.tsv` [572 leads], `SWEEP-1` [`VAR-01`..`VAR-08`], `SWEEP-2` [`VAR-09`..`VAR-18`], `SWEEP-3` [`VAR-19`..`VAR-24`], `history.tsv` [635 entries], and `ref/tracker/`):** **`5`** (`VAR-25` through `VAR-29`).
- **Parents yielding `NEW-VARIANT`s:** `3/8` (`Q43-D-0004-02` -> 1 variant; `Q44-G-0107-03` -> 2 variants; `Q44-G-0050-02` -> 2 variants).
- **Remaining parents:** `4/8` `already-in-leads` (siblings already tracked in `ALL-LEADS.tsv` or `ref/tracker/`), `1/8` `no-unspotted-variant` (`Q43-D-0053-06`).
- **Read-only tree integrity:** Verified `git status --porcelain` clean across all 25 `r44`/`r43` trees.

## Confirmed `NEW-VARIANT`s (`VAR-25` – `VAR-29`)

| ID | Parent Lead | Repo & Location | Function | r44 / r43 | Confidence | Summary |
|---|---|---|---|---|---|---|
| `VAR-25` | `Q43-D-0004-02` | `qubes-gui-daemon/gui-daemon/xside.c:1430` | `handle_clipboard_data` / `handle_clipboard_data_image` | `yes` / `yes` (`r43:1345`) | `high` | On default Linux qube `MSG_CLIPBOARD_DATA` (`:1430`, `r43:1345`) and `r44` `MSG_CLIPBOARD_DATA_IMAGE` (`:1564`), `fwrite()`/`fclose()` errors jump to `goto error` without calling `clear_clipboard(&metadata)` before updating `.source`/`.metadata`, leaving partial/full attacker bytes attributed to the previous trusted VM's `.source` (`get_qubes_clipboard` does no size check); `r44` `fetch_qubes_clipboard_using_qrexec` (`:1271`) also omits truncating `qubes-clipboard.bin.image`. |
| `VAR-26` | `Q44-G-0107-03` | `qubes-core-admin/qubes/vm/dispvm.py:941` | `DispVM.on_property_set_template` | `yes` / `yes` (`r43:743`) | `high` | `DispVM.default_dispvm` defaults to `active_template`/`template`, yet `DispVM.on_property_set_template` updates storage only without firing `property-reset:default_dispvm` and `SystemInfoCache.vm_events` (`qubes/api/internal.py:41-66`) omits `property-set:template`/`active_template`, leaving `internal.GetSystemInfo` serving a stale `default_dispvm` for `@dispvm` policy evaluation. |
| `VAR-27` | `Q44-G-0107-03` | `qubes-core-admin/qubes/vm/templatevm.py:164` | `TemplateVM.on_property_set_child` | `yes` / `yes` (`r43:164`) | `high` | `TemplateVM.on_property_set_child` registers only `property-set:*` and omits `property-reset:*` for all 9 `default_with_template()` properties (including `management_dispvm`, `kernel`, `memory`, `maxmem`), so resetting any of them on a `TemplateVM` never notifies child AppVMs; `qubes/app.py` likewise omits set/reset propagation for global `management_dispvm`, `default_kernel`, `default_qrexec_timeout`, and `default_shutdown_timeout`. |
| `VAR-28` | `Q44-G-0050-02` | `qubes-core-qrexec/qrexec/tools/qrexec_policy_daemon.py:84` | `handle_client_connection` / `qrexec_policy_eval` / `handle_qrexec_connection` | `yes` / `yes` (`r43:84`) | `high` | All three socket handlers in `qrexec_policy_daemon.py` lack `except` blocks: `policy.sock` drops with `b""` (triggering `qrexec-daemon` `RESPONSE_MALFORMED` fallback fork/exec) on parse errors, `get_system_info()` `OSError`/`AssertionError`, or `policy_cache.get_policy()` errors; `qrexec_policy_eval` omits `except QubesMgmtException` around `get_system_info()` (`:246`), lacks `_extract_qrexec_parameters` error handling, and raises unhandled `KeyError` on `policy.EvalSimple` nonexistent-source `ask` rules. |
| `VAR-29` | `Q44-G-0050-02` | `qubes-core-qrexec/qrexec/server.py:54` | `SocketService._client_connected` / `call_socket_service_local` | `yes` / `yes` (`r43:54`) | `high` | `SocketService._client_connected` lacks `except`, calls unbounded `await reader.read()`, and uses bare `assert`/unguarded JSON parsing (dropping `policy.Ask`/`policy.Notify` sockets with `b""` on malformed input or handler errors); `call_socket_service_local` (`:99-115`) opens a Unix socket without ever calling `writer.close()`, leaking client FDs on error/cancellation or until GC. |

## Deliverables Written
- `<lanes>/QUBES-VARIANT-SWEEP-4/VARIANTS.md`
- `<lanes>/QUBES-VARIANT-SWEEP-4/NEW-VARIANTS.tsv`
- `<lanes>/QUBES-VARIANT-SWEEP-4/SUMMARY.md`
- `<lanes>/QUBES-VARIANT-SWEEP-4/STATUS` (`done: 8/8 swept, 5 new variants found`)

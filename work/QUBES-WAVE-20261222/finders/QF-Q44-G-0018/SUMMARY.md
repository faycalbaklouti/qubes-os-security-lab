# Audit Summary - Q44-G-0018

- **Chunk:** `Q44-G-0018` (`qubes-gui-daemon/pulse/pacat-simple-vchan.c:891-1402`, tree `r44`, class `G`)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`)
- **r43 comparison:** `trees/r43/qubes-gui-daemon/pulse/pacat-simple-vchan.c` is byte-for-byte identical to `trees/r44/qubes-gui-daemon/pulse/pacat-simple-vchan.c`.

## Function Verdict Counts (`LEDGER.tsv`)

- **Total functions:** `11`
- **clean:** `5` (`check_vchan_eof_timer`, `is_rec_allowed_from_qdb`, `connect_pa_daemon`, `cleanup_pidfile`, `usage`)
- **lead:** `6` (`control_socket_callback`, `setup_control`, `control_cleanup`, `vchan_play_async_connect`, `vchan_rec_async_connect`, `main`)
- **unreachable:** `0`
- **not-built:** `0`

## Leads Grouped by Confidence (`FINDINGS.md`)

The 6 `lead`-verdict functions consolidate into **3** cross-boundary (`guest -> dom0/AudioVM`) security leads, all unfixed in both `r44` and `r43` and all matching previously tracked issues/PRs:

### High Confidence (3)

1. **`LEAD Q44-G-0018-01`** (`pacat-simple-vchan.c:1125`, plus `:936-971, 1026, 1180`) - Blocking record vchan (`vchan_rec_async_connect`) and GLib event registration order (`setup_control`) let a slow or stalled guest starve `control_socket_callback` and keep receiving microphone audio after dom0 detaches the microphone. *Duplicate status:* already reported (`ADV:05`, `QubesOS/qubes-issues#11368`, open PR `QubesOS/qubes-gui-daemon#198`), still unfixed in `r44` and `r43`.
2. **`LEAD Q44-G-0018-02`** (`pacat-simple-vchan.c:1098`, plus `:1367-1374`) - Blocking playback vchan (`vchan_play_async_connect`) lets a guest trigger a shared-memory TOCTOU double-fetch between `libvchan_data_ready` and `libvchan_read` (`process_playback_data:215,242` and `main:1367-1374`) to wedge the single dom0 main loop indefinitely and block microphone detach even when `-n` (`--never-block`) is set. *Duplicate status:* addressed in revised open PR `QubesOS/qubes-gui-daemon#198` (`a6e4c06bc8`), still unfixed in `r44` and `r43`.
3. **`LEAD Q44-G-0018-03`** (`pacat-simple-vchan.c:1332`, plus `:965, 1037-1076, 1280, 1322, 1346, 1396`) - Guest-driven reconnect loop (`quit:` -> `goto main;`) leaves freed pointers and state flags unreset (heap UAF/double-free in `control_cleanup`/`setup_control`/stream termination, dangling `rec_stdio_event` bypassing PA-ready guard in `control_socket_callback:965`), double-closes the QubesDB watch FD on every disconnect, ignores `setup_control()` returning `1`, overwrites `u.ret = 1` with `0` via `PA_CONTEXT_TERMINATED` during `pa_context_disconnect()`, and leaks a `GMainLoop` on every reconnect. *Duplicate status:* already reported (`W2-5-03`, `ADV:31`, `QubesOS/qubes-issues#11330`, tracker patch `11330c`, `audit/phase1/gui-daemon.md` F7), still unfixed in `r44` and `r43`.

### Medium Confidence (0)

- None.

### Low Confidence (0)

- None. (Non-guest-triggerable / dom0-local defense-in-depth bugs are recorded in `CHECKLIST.md`: `-ENOENT` fail-open asymmetry with `mic.py` per `EXP-U5`, `watch_qdb` EOF spin at `:950-954`, `asprintf` OOM pointer clear typo at `:986,:993`, signed `-V` negative volume parse at `:1226`, and rapid attach/detach toggle bug in `connect_disconnect_rec_stream_locked:698`.)

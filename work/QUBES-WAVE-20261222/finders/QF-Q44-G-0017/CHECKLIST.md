# Bug-Class Sweep Checklist: Q44-G-0017 (`qubes-gui-daemon/pulse/pacat-simple-vchan.c:1-890`)

Scope: `qubes-gui-daemon/pulse/pacat-simple-vchan.c:1-890` (26 functions, tree `r44`, identical in `r43`).

## a. C memory and integer safety
- **Checked:** `pacat-simple-vchan.c:104-115` (`pacat_log` format args at all 92 call sites), `215-265` (`process_playback_data` length clamping, `pa_stream_begin_write`, `libvchan_read`, `space_in_vchan -= (int)buffer_length`), `356-407` (`send_rec_data` pointer arithmetic, `pa_stream_readable_size`, `pa_stream_peek`, `libvchan_write`), `528-538` (`stream_state_callback` `io_free`), `125-156` (`pulseaudio_reconnect` unref/free lifecycle), `847-890` (`create_pidfile` `pid_s[16]` bounds).
- **Findings:**
  - **Use-After-Free / Double-Free (LEAD-05):** `stream_state_callback` (`531`) calls `u->mainloop_api->io_free(u->play_stdio_event)` without setting `u->play_stdio_event = NULL`; across `quit: -> goto main;` (`1338-1396`), the dangling pointer is reused and passed to `io_free()` again if the next `play_stream` terminates before `PA_STREAM_READY`.
  - **Unsigned error-check bug:** `send_rec_data` (`368`) checks `pa_stream_readable_size(s) <= 0`; because the return type is unsigned `size_t`, the error sentinel `(size_t)-1` passes as `> 0`.
  - **NULL-stream assertions (`SIGABRT`):** `vchan_rec_callback` (`469, 482, 487, 509`), `send_rec_data` (`366`), `vchan_play_callback` (`435`), `stream_drain_complete` (`167`), and `playback_stream_drain_cb` (`295`) invoke libpulse APIs or `assert()` without guarding against `NULL` or superseded stream pointers (LEAD-04).
  - **Non-security minor issues:** `pacat_log` lacks `__attribute__((format(printf, 1, 2)))` and line `228` uses `%d`/`%llu` for `size_t`/`pa_usec_t` when `verbose > 1`; `process_playback_data` (`231-258`) does not align `buffer_length` to the 4-byte `PA_SAMPLE_S16LE` stereo frame size (guest sending 1-3 bytes causes `pa_stream_write` `PA_ERR_INVALID` -> `quit(u, 1)` self-DoS only); `create_pidfile` (`865-885`) bounds on `pid_s[16]` are safe (`1 <= ret <= 15`), though lines `875`/`883` pass Linux `errno` to `pa_strerror()`.
  - **Buffer overflow checks clean:** `pa_stream_begin_write` (`235`) guarantees `*nbytes <= input`, keeping `libvchan_read` (`242`) within allocated buffer and `space_in_vchan -= (int)buffer_length` (`264`) non-negative; `rec_buffer += bytes_to_discard` (`391`) is bounded by `rec_buffer_length > (size_t)vchan_buffer_space >= 0`.

## b. Shared memory and double-fetch
- **Checked:** `process_playback_data` (`215, 242`), `send_rec_data` (`380, 398`), `vchan_rec_callback` (`454-455, 494`), `playback_stream_drain_cb` (`333`), cross-checked with `qubes-core-vchan-xen/vchan/io.c:223-292`.
- **Findings:**
  - **Double-fetch TOCTOU blocking main loop (LEAD-01):** `vchan_play_async_connect` (`1098`) and `vchan_rec_async_connect` (`1125`) open both vchans in blocking mode (`blocking=true`). Because the guest owns the Xen vchan shared ring pages, it can roll back `prod`/`cons` between `libvchan_data_ready()` (`215`) and `libvchan_read()` (`242`), or between `libvchan_buffer_space()` (`380`) and `libvchan_write()` (`398`, even with `-n`), forcing `libvchan` into an indefinite blocking wait (`qubes-core-vchan-xen/vchan/io.c:236-254, 283-290`) that wedges the single-threaded main loop and blocks microphone detach.

## c. Path, filename and filesystem safety
- **Checked:** `create_pidfile` (`847-890`).
- **Findings:** Clean for cross-boundary security. `domid` comes from dom0/AudioVM `argv[1]` validated in `main()` (`1231-1240`, `0 <= domid < 0x7FF0`) into `/var/run/qubes/pacat.%d` (`O_RDWR | O_CREAT | O_CLOEXEC`, `0644`, `flock`). Minor local bug: omits `ftruncate(fd, 0)` before writing PID at line `882`.

## d. Protocol framing and escaping
- **Checked:** `vchan_rec_callback` (`453-514`), `pacat_log` (`104-115`), `stream_event_callback` (`643-653`).
- **Findings:** `vchan_rec_callback` parses fixed 4-byte `uint32_t cmd` values (`QUBES_PA_SOURCE_START_CMD`, `STOP`, `SINK_CORK`, `SINK_UNCORK`, ignoring unknown values); no string parsing or injection occurs. No guest-controlled string reaches `pacat_log` or QubesDB keys/values (`u->qdb_request_path` uses dom0-trusted `u->name`, values are fixed `"1"`/`"0"`).

## e. Command and option injection
- **Checked:** Entire chunk `1-890`.
- **Findings:** Clean. No `system()`, `popen()`, `exec*()`, or shell invocation exists in `pacat-simple-vchan.c`.

## f. Policy, authorization and state machine
- **Checked:** `vchan_rec_callback` (`460-485`), `send_rec_data` (`363-407`), `connect_disconnect_rec_stream_locked` (`661-717`), `context_state_callback` (`733-838`), `pulseaudio_reconnect` (`125-156`), `start_drain` (`190-206`), `playback_stream_drain_cb` (`293-344`), `stream_drain_complete` (`164-187`), and `qubesguidaemon/mic.py:248-283`.
- **Findings:**
  - **Mic-detach enforcement bypass (LEAD-01 & LEAD-02):** `pacat-simple-vchan` is the sole enforcement point for detaching microphone capture on QubesDB `/audio-input-config/<vm> = 0`. Blocking `libvchan_write`/`libvchan_read`, `pa_glib_mainloop` prepending vchan/PulseAudio watches (`565, 802`) ahead of `control_socket_event` (`1020`), AND the unbounded `while (libvchan_data_ready(u->rec_ctrl) >= 4)` loop (`454-514`) allow a compromised qube with mic attached to starve `control_socket_callback()` and keep PipeWire recording post-detach.
  - **Stale reconnect state (LEAD-04 & LEAD-05):** `pulseaudio_reconnect` (`125-156`) leaves `u->play_stdio_event`/`u->rec_stdio_event` active, leaves `u->draining`/`u->rec_stream_connect_in_progress` uncleared, and triggers drain callbacks with `u->play_stream == NULL`; `start_drain` (`190-206`) ignores `u->draining` and leaves `play_stdio_event` active, permitting overlapping drains.
  - **Local error-path state leak:** `connect_disconnect_rec_stream_locked` (`696-713`) leaves `u->rec_stream` non-NULL on `pa_stream_connect_record`/`pa_stream_disconnect` failure (local PulseAudio failure only, would hit `assert(!u->rec_stream)` at line `679` on next attach).

## g. Network and firewall
- **Checked:** Entire chunk `1-890`.
- **Findings:** Not applicable (local Xen vchan + local PulseAudio/PipeWire + local QubesDB only; no network sockets or firewall rules).

## h. Error paths and resource exhaustion
- **Checked:** All `pa_stream_cork`/`pa_context_drain` calls (`181, 337, 469, 482, 509, 573, 579`), all `quit()` calls (`147, 171, 569, 806` omit `return;`), `vchan_rec_callback` loop (`454-514`), `send_rec_data` (`375`).
- **Findings:**
  - **Unbounded `pa_operation` memory leak (LEAD-03):** `pa_stream_cork` (`337, 469, 482, 509, 573, 579`) and `pa_context_drain` (`181`) discard returned `pa_operation *` without `pa_operation_unref()`. Guest `UNCORK` floods leak dom0/AudioVM RAM without bound.
  - **QubesDB/`qubesd` watch & stderr log amplification (LEAD-02):** `vchan_rec_callback` (`454-514`) runs `qdb_write` (even when `u->rec_requested` is unchanged) and `pacat_log` on every 4-byte guest command without batching or rate limiting, waking dom0 `qubesd` (`mic.py:250`) and flooding stderr even when `rec_allowed == false`.
  - **Capture hole stall:** `send_rec_data` (`375`) returns on `!rec_buffer` without calling `pa_stream_drop(s)` when `rec_buffer_length > 0` (PulseAudio capture hole), which permanently stalls recording until reconnect (reliability bug).
  - **Missing `return` after `quit(u, 1)`:** Lines `147` (falls through to `pa_context_set_state_callback(NULL, ...)`), `171` (continues disconnect/unref/drain), `569` (falls through to `pa_stream_cork`), `806` (falls through to `connect_disconnect_rec_stream`).

## i. Historical QSB and duplicate check
- **Checked:** `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` (`advisories/`, `proofs/`, `patches/`, `work/`).
- **Findings:**
  - `ADV:05-HIGH-pacat-simple-vchan-mic-detach-eavesdropping` / `QubesOS/qubes-issues#11368` / open PR `QubesOS/qubes-gui-daemon#198`: matches LEAD-01 (unmerged in `r44` and `r43`).
  - `ADV:31-MEDIUM-dom0-pacat-vchan-proxy-qrexec-pciback-scsiback-and-libxl-qmp` (`11330c`) / open PR `QubesOS/qubes-gui-daemon#200`: matches LEAD-03, LEAD-04 (partial in PR #200, full in `11330c`), and LEAD-05 (in `11330c`, not submitted upstream); all unmerged in `r44` and `r43`.
  - **New finding (not in `history.tsv`, PR #198, PR #200, or `11330c`):** LEAD-02 — unbounded `while (libvchan_data_ready(u->rec_ctrl) >= 4)` loop in `vchan_rec_callback` (`454-514`) starving `control_socket_callback` (bypassing PR #198's non-blocking vchan fix) and amplifying 4-byte guest commands into synchronous dom0 `qdb_write` + `qubesd` watch wakeups (`mic.py:250-276`) and unthrottled stderr log writes.

# Security Audit Findings: Q44-G-0017 (`qubes-gui-daemon/pulse/pacat-simple-vchan.c:1-890`)

## LEAD Q44-G-0017-01 | qubes-gui-daemon/pulse/pacat-simple-vchan.c:398 | Blocking vchan I/O and event-loop priority let a qube block microphone detach and continue capturing audio

- **Trust boundary:** `guest -> dom0` (default `audiovm=dom0`) or `guest -> AudioVM` (`sys-audio`).
- **Call chain:** `qvm-start-daemon` launches `pacat-simple-vchan -l <domid> <vmname>` (`u->never_block = false`, `pacat-simple-vchan.c:1178, 1185-1228`) -> `vchan_rec_async_connect` (`1125`) and `vchan_play_async_connect` (`1098`) open `u->rec_ctrl` and `u->play_ctrl` with `blocking = true` -> `stream_read_callback` (`416`) / `vchan_rec_callback` (`516`) -> `send_rec_data` (`356-407`, line `398` `libvchan_write`) and `stream_write_callback` (`353`) / `vchan_play_callback` (`435`) -> `process_playback_data` (`208-274`, line `242` `libvchan_read`). Meanwhile `setup_control` (`1020`) registers `u->control_socket_event` before `connect_pa_daemon` (`1084`), `context_state_callback` (`802`), and `stream_state_callback` (`565`), placing it at the tail of `pa_glib_mainloop`'s I/O event list.
- **Attacker control and vulnerable code:** Once the microphone is attached, the guest controls read pacing on `rec_ctrl` (port 4714) and owns the Xen shared ring pages for both `rec_ctrl` and `play_ctrl` (port 4713).
  ```c
  // send_rec_data() lines 379-405
  if (u->never_block) {
      if ((vchan_buffer_space = libvchan_buffer_space(u->rec_ctrl)) < 0) { ... }
      ...
  }
  while (rec_buffer_length > 0) {
      /* can block if u->never_block is not set */
      if ((l=libvchan_write(u->rec_ctrl, rec_buffer + rec_buffer_index, rec_buffer_length)) < 0) { ... }
      rec_buffer_length -= l;
      rec_buffer_index += l;
  }
  ```
  ```c
  // process_playback_data() lines 215, 242
  if ((space_in_vchan = libvchan_data_ready(u->play_ctrl)) < 0) { ... }
  ...
  l = libvchan_read(u->play_ctrl, buffer, buffer_length);
  ```
  Stalling reads on `rec_ctrl` blocks `libvchan_write()` on the sole main-loop thread, preventing `control_socket_callback()` (`936-971`) from handling `/audio-input-config/<vm> = 0` on `qvm-device mic detach`. Reading slowly starves `control_socket_event` behind higher-priority `pipewire-pulse` and vchan events. Even with `-n` (`u->never_block = true`), both vchans remain blocking, so rolling back guest shared-ring indices between `libvchan_buffer_space()`/`libvchan_data_ready()` and `libvchan_write()`/`libvchan_read()` still wedges the main loop (`qubes-core-vchan-xen/vchan/io.c:236-254, 283-290`). PipeWire keeps recording into `rec_stream` while dom0 UI/CLI report the microphone detached, delivering post-detach audio to a slow reader or buffering up to ~23.8 s for delivery on reattach.
- **Preconditions and unverified assumptions:** Default Qubes OS configuration with `audiovm=dom0` (or `sys-audio`), requiring the user to have attached the microphone to the qube at least once during its uptime.
- **Decisive verification observation:** With microphone attached, stall or slow-read port 4714 (or roll back `play_ctrl` ring `prod` between ready check and read), detach the mic via `qvm-device mic detach`, inject distinct audio into dom0's source, and verify that `/audio-input/<vm>` remains `1` and post-detach audio is buffered/delivered instead of closing `rec_stream` within milliseconds.
- **Duplicate check:** Already reported in `ADV:05-HIGH-pacat-simple-vchan-mic-detach-eavesdropping`, `QubesOS/qubes-issues#11368`, and open PR `QubesOS/qubes-gui-daemon#198`. Still unmerged in `r44`.
- **`r43` status:** Identical (`diff -u` between `r43` and `r44` `pacat-simple-vchan.c` is empty).
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-gui-daemon/pulse/pacat-simple-vchan.c:send_rec_data` -> checked `qubes-gui-daemon/pulse/pacat-simple-vchan.c:process_playback_data` (same blocking TOCTOU), `qubes-gui-daemon/gui-daemon/xside.c:discard_vchan_data:1321-1326` (uses `read_data` loop with 1000 ms poll timeout).
  - `qubesidx.py query --tree r44 "libvchan_write blocking main loop event starvation"` -> checked `qubes-core-qubesdb/daemon/db-cmds.c:vchan_write_nonblock:145-155` (carries an explicit `FIXME` for the exact same `libvchan_buffer_space()` -> blocking `libvchan_write()` TOCTOU race), `qubes-core-qrexec/libqrexec/txrx-vchan.c:write_vchan_all:52-64`, and `qubes-gui-daemon/gui-common/txrx-vchan.c:wait_for_vchan_or_argfd_once:110-140`.
- **Confidence:** `high` — directly visible in source and previously demonstrated live on bare-metal Qubes OS 4.3.2.

---

## LEAD Q44-G-0017-02 | qubes-gui-daemon/pulse/pacat-simple-vchan.c:454 | Unbounded `vchan_rec_callback` command loop starves mic-detach handler and amplifies 4-byte commands into dom0 QubesDB/`qubesd` and stderr floods

- **Trust boundary:** `guest -> dom0` (`pacat-simple-vchan`, `qubesdb-daemon`, `qubesd`) or `guest -> AudioVM`.
- **Call chain:** Guest writes 4-byte command words to `u->rec_ctrl` (port 4714) -> `context_state_callback` (`802`) registers `vchan_rec_callback` (`438-517`) -> unbounded `while (libvchan_data_ready(u->rec_ctrl) >= (int)sizeof(cmd))` (`454-514`) -> for every `QUBES_PA_SOURCE_START_CMD`/`STOP_CMD` calls synchronous `qdb_write(u->qdb, u->qdb_request_path, "1"/"0", 1)` (`464, 477`) and `pacat_log(...)` (`468, 471, 481`) -> `qubesdb-daemon` pushes watch notifications to dom0 `qubesd` -> `qubes-gui-daemon/qubesguidaemon/mic.py:on_audio_input_request` (`250-283`) runs two synchronous `qdb.read()` calls (`272, 275`) before rate limiting (`278`).
- **Attacker control and vulnerable code:** Any unprivileged guest with audio enabled (no microphone permission required for Part B; microphone attached once for Part A) controls a continuous 4-byte command stream on `rec_ctrl`.
  ```c
  // vchan_rec_callback() lines 453-485
  uint32_t cmd;
  while (libvchan_data_ready(u->rec_ctrl) >= (int)sizeof(cmd)) {
      if (libvchan_read(u->rec_ctrl, (char*)&cmd, sizeof(cmd)) != sizeof(cmd)) {
          fprintf(stderr, "Failed to read from vchan\n");
          quit(u, 1);
          return;
      }
      switch (cmd) {
          case QUBES_PA_SOURCE_START_CMD:
              g_mutex_lock(&u->prop_mutex);
              u->rec_requested = 1;
              if (!qdb_write(u->qdb, u->qdb_request_path, "1", 1)) {
                  pacat_log("Failed to write QubesDB %s: %s", u->qdb_request_path, strerror(errno));
              }
              if (u->rec_allowed && !u->rec_stream_connect_in_progress) {
                  pacat_log("Recording start");
                  pa_stream_cork(u->rec_stream, 0, NULL, u);
              } else if (!u->rec_allowed)
                  pacat_log("Recording requested but not allowed");
              g_mutex_unlock(&u->prop_mutex);
              break;
  ```
  Two distinct security impacts result:
  1. **Main-loop / mic-detach starvation (bypasses PR #198):** Because `while (libvchan_data_ready(u->rec_ctrl) >= 4)` has no per-callback iteration cap, a compromised qube continuously refilling the guest->dom0 ring of `rec_ctrl` (even with unknown/no-op 4-byte commands hitting `default: break;`) traps `pacat-simple-vchan` inside `vchan_rec_callback` (and `pa_glib_mainloop` prepends `rec_stdio_event` ahead of `control_socket_event`). `control_socket_callback()` cannot run to process `qvm-device mic detach`, leaving `rec_stream` recording into PipeWire's capture buffer even when `play_ctrl` and `rec_ctrl` are non-blocking (PR #198).
  2. **Dom0 QubesDB/`qubesd` amplification and stderr log flood (no mic permission needed):** `QUBES_PA_SOURCE_START_CMD`/`STOP_CMD` write `/audio-input-request/<vm>` unconditionally even when `u->rec_requested` did not change, waking dom0 `qubesdb-daemon` and single-threaded `qubesd` (`mic.py:250-276`) and emitting an unthrottled timestamped `pacat_log` line for every 4-byte guest command (~15x log amplification per command).
- **Preconditions and unverified assumptions:** Default Qubes OS VM with `audiovm=dom0` (Part B needs no mic attachment; Part A requires mic attached once). Unverified assumption: exact `stderr` destination/rotation configured by `qvm-start-daemon` (whether file-backed in dom0 or journald-throttled) and whether a single vCPU guest outpaces `vchan_rec_callback` on no-op words continuously vs needing `qdb_write` per word to slow the host loop down.
- **Decisive verification observation:** From an unprivileged qube without mic attached, stream `QUBES_PA_SOURCE_START_CMD` over port 4714 and measure dom0 `qubesdb-daemon` / `qubesd` CPU usage, `on_audio_input_request` invocation rate, and `pacat-simple-vchan` stderr growth; separately, with PR #198 applied and mic attached, stream commands on `rec_ctrl` while running `qvm-device mic detach` and check whether `/audio-input/<vm>` stays `1`.
- **Duplicate check:** **New** — not in `history.tsv`, `ref/tracker/`, PR #198, `11330c`, or PR #200 (the 16 Dec PR #200 revision explicitly dropped command coalescing and noted unthrottled flood logging as "Not covered"; neither PR #198 nor PR #200 caps the `while` loop or deduplicates `qdb_write` on unchanged `u->rec_requested`).
- **`r43` status:** Identical (`pacat-simple-vchan.c` matches `r44` byte-for-byte; `r43` `mic.py` also watches `/audio-input-request/`).
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-gui-daemon/pulse/pacat-simple-vchan.c:vchan_rec_callback` -> checked `vchan_play_callback` (reads at most one `process_playback_data` chunk per callback, no `while`), `send_rec_data`, `process_playback_data`.
  - `qubesidx.py query --tree r44 "unbounded while libvchan_data_ready command loop leak"` -> checked `qubes-vmm-xen-stubdom-linux/helpers/vchan-socket-proxy.c:data_loop:294-407` (bounded by fixed buffer per `select` cycle), `qubes-gui-daemon/gui-daemon/xside.c:discard_vchan_data:1321-1326`.
- **Confidence:** `high` — the unbounded loop, redundant `qdb_write`, `mic.py` watch wakeups, and unthrottled `pacat_log` are directly confirmed in source (sustained PR #198 mic-detach bypass timing is `medium` pending live timing measurement).

---

## LEAD Q44-G-0017-03 | qubes-gui-daemon/pulse/pacat-simple-vchan.c:509 | Unref'd `pa_operation` leaks on guest cork/uncork commands cause unbounded dom0/AudioVM memory growth

- **Trust boundary:** `guest -> dom0` or `guest -> AudioVM`.
- **Call chain:** Guest sends 4-byte `QUBES_PA_SINK_UNCORK_CMD` (or `CORK`/`START`/`STOP`) over `u->rec_ctrl` (port 4714) -> `vchan_rec_callback` (`469, 482, 509`) and `playback_stream_drain_cb` (`337`), plus `stream_state_callback` (`573, 579`) and `stream_drain_complete` (`181` `pa_context_drain`).
- **Attacker control and vulnerable code:** Any unprivileged guest with default audio (no mic permission required) can repeatedly send `QUBES_PA_SINK_UNCORK_CMD` (`0x00020001`).
  ```c
  // vchan_rec_callback() lines 501-510
  case QUBES_PA_SINK_UNCORK_CMD:
      pacat_log("Stream uncork");
      u->pending_play_cork = false;
      u->play_corked = false;
      pa_stream_cork(u->play_stream, 0, NULL, u);
      break;
  ```
  ```c
  // playback_stream_drain_cb() line 337
  pa_stream_cork(u->play_stream, 1, NULL, u);
  ```
  `pa_stream_cork()` and `pa_context_drain()` return a newly referenced `pa_operation *` owned by the caller. Discarding the return value without `pa_operation_unref()` leaks one `pa_operation` object permanently in dom0/AudioVM RAM per command (and queues outbound PulseAudio IPC messages while the `while` loop drains), enabling cross-boundary memory exhaustion / OOM DoS in dom0 or `sys-audio`.
- **Preconditions and unverified assumptions:** Default Qubes OS VM with `audiovm=dom0` or `sys-audio`; no microphone attachment required.
- **Decisive verification observation:** Send a burst of `QUBES_PA_SINK_UNCORK_CMD` words from an unprivileged qube on port 4714 and observe monotonic RSS growth in dom0's `pacat-simple-vchan` that does not drop after the burst stops.
- **Duplicate check:** Already reported in `ADV:31-MEDIUM` (`11330c`) and open PR `QubesOS/qubes-gui-daemon#200` (unmerged in `r44`).
- **`r43` status:** Identical.
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-gui-daemon/pulse/pacat-simple-vchan.c:vchan_rec_callback` and grep for `pa_stream_*`/`pa_context_*` across `pacat-simple-vchan.c` confirmed all 7 unref'd `pa_operation` sites are in this file (`181, 337, 469, 482, 509, 573, 579`); no other repo in `r44` uses libpulse `pa_operation`.
  - `qubesidx.py query --tree r44 "unbounded while libvchan_data_ready command loop leak"` -> checked `qubes-core-vchan-xen/vchan/io.c`, `vchan-socket-proxy.c` (no PulseAudio ops).
- **Confidence:** `high` — directly visible in source and already proven live on Qubes OS 4.3.2 (+50-56 MB RSS per 500,000 commands).

---

## LEAD Q44-G-0017-04 | qubes-gui-daemon/pulse/pacat-simple-vchan.c:487 | Unchecked `NULL` streams and overlapping drain assertions let a guest trigger `SIGABRT` crashes in dom0/AudioVM

- **Trust boundary:** `guest -> dom0` or `guest -> AudioVM`.
- **Call chain:**
  1. Post-drain `NULL` stream: Guest closes `play_ctrl` -> `vchan_play_callback` (`430`) -> `start_drain` (`197`) -> `stream_drain_complete` (`179`: sets `u->play_stream = NULL` while `pa_context_drain` runs and `u->rec_stdio_event` remains active) -> guest sends `QUBES_PA_SINK_CORK_CMD` or `UNCORK_CMD` on `rec_ctrl` -> `vchan_rec_callback` (`487` `pa_stream_is_corked(NULL)` or `509` `pa_stream_cork(NULL, ...)`).
  2. Overlapping/repeated drain: Guest sends `QUBES_PA_SINK_CORK_CMD` -> `playback_stream_drain` (`284`) -> guest immediately closes `play_ctrl` (or re-triggers `vchan_play_callback` EOF because `play_stdio_event` is not removed at `430`) -> `start_drain` (`197`, ignores `u->draining`) -> `stream_drain_complete` sets `u->play_stream = NULL` -> pending `playback_stream_drain_cb` (`295`) or second `stream_drain_complete` (`167`) hits `assert(s == u->play_stream)`.
  3. PulseAudio reconnect window: `context_state_callback` (`824`) -> `pulseaudio_reconnect` (`129-143`, sets `u->play_stream = NULL` and `u->rec_stream = NULL` without freeing `play_stdio_event`/`rec_stdio_event` or clearing `rec_allowed`/`rec_stream_connect_in_progress`) -> guest triggers `vchan_rec_callback` (`469, 482, 487, 509, 516`) -> `send_rec_data` (`366` `assert(s)`) or `vchan_play_callback` (`435` `pa_stream_writable_size(NULL)`).
- **Attacker control and vulnerable code:** Guest controls timing of `play_ctrl` EOF and `rec_ctrl` commands.
  ```c
  // vchan_rec_callback() lines 486-492, 509
  case QUBES_PA_SINK_CORK_CMD:
      if (pa_stream_is_corked(u->play_stream)) { ... }
  ...
  case QUBES_PA_SINK_UNCORK_CMD:
      ...
      pa_stream_cork(u->play_stream, 0, NULL, u);
  ```
  ```c
  // start_drain() lines 192-197; playback_stream_drain_cb() line 295; send_rec_data() line 366
  if (!(o = pa_stream_drain(s, stream_drain_complete, u))) { ... }
  assert(s == u->play_stream);
  assert(s);
  ```
  Calling libpulse APIs with `NULL` stream or firing a drain callback after `u->play_stream = NULL` triggers `SIGABRT` (exit 134, core dump in dom0/AudioVM) instead of cleanly reconnecting via `goto main;`, permanently terminating audio for that qube (per-VM self-DoS plus dom0 core-dump noise).
- **Preconditions and unverified assumptions:** Default Qubes OS VM with audio enabled; paths 1 and 2 need only guest vchan control; path 3 additionally requires a local PulseAudio/PipeWire restart (`PA_ERR_CONNECTIONTERMINATED`).
- **Decisive verification observation:** Close `play_ctrl` from a guest and immediately send `QUBES_PA_SINK_CORK_CMD` or `UNCORK_CMD` on `rec_ctrl` (or send `CORK_CMD` immediately before `play_ctrl` EOF) and observe `pacat-simple-vchan` aborting with `SIGABRT` (`Assertion 's' failed` or `assert(s == u->play_stream)`).
- **Duplicate check:** Path 1 is already reported in `ADV:31-MEDIUM` (`11330c`) and open PR `QubesOS/qubes-gui-daemon#200`; paths 2 and 3 are covered in `11330c` (`ADV:31-MEDIUM`) but remain **unfixed in open PR #200** (and all three remain unmerged in `r44`).
- **`r43` status:** Identical.
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-gui-daemon/pulse/pacat-simple-vchan.c:pulseaudio_reconnect` -> checked `connect_pa_daemon`, `context_state_callback`, `stream_state_callback`, `connect_disconnect_rec_stream_locked` (lines `696-713` also omit unref/NULL of `u->rec_stream` on local connect/disconnect error).
  - `qubesidx.py query --tree r44 "io_free without NULL dangling pointer reconnect use after free"` -> checked `pacat-simple-vchan.c:control_cleanup` (`1060-1076`, in chunk Q44-G-0018).
- **Confidence:** `high` — path 1 is live-proven on Qubes OS 4.3.2; paths 2 and 3 follow directly from unconditional assertions in source.

---

## LEAD Q44-G-0017-05 | qubes-gui-daemon/pulse/pacat-simple-vchan.c:531 | Dangling `u->play_stdio_event` and leaked/duplicated I/O watches across reconnect cause heap Use-After-Free / Double-Free in dom0/AudioVM

- **Trust boundary:** `guest -> dom0` or `guest -> AudioVM`.
- **Call chain:** Guest closes `play_ctrl` (port 4713) -> `vchan_play_callback` (`430`) -> `start_drain` (`197`) -> `stream_drain_complete` (`177` `pa_stream_disconnect(s)`) -> `stream_state_callback` (`PA_STREAM_TERMINATED`, lines `528-532`) calls `u->mainloop_api->io_free(u->play_stdio_event)` without setting `u->play_stdio_event = NULL` -> `PA_CONTEXT_TERMINATED` (`819`) calls `quit(u, 0)` -> `main()` (`1389` `pa_glib_mainloop_free(m)`) -> `goto main;` (`1396`) reuses `struct userdata u` with dangling non-NULL `u->play_stdio_event` -> next iteration's `play_stream` entering `PA_STREAM_TERMINATED` before `PA_STREAM_READY` calls `io_free(u->play_stdio_event)` on freed memory (`531`). Similarly, `pulseaudio_reconnect` (`125-156`) does not free `u->play_stdio_event` or `u->rec_stdio_event`, so `context_state_callback` (`802`) and `stream_state_callback` (`565`) leak and duplicate both vchan I/O watches on reconnect.
- **Attacker control and vulnerable code:** Guest drives `quit(u, 0) -> goto main;` reconnect cycles at will by closing `play_ctrl` or `rec_ctrl` and reconnecting.
  ```c
  // stream_state_callback() lines 527-532
  case PA_STREAM_TERMINATED:
      if (u->play_stdio_event && u->play_stream == s) {
          pacat_log("play stream terminated");
          assert(u->mainloop_api);
          u->mainloop_api->io_free(u->play_stdio_event);
      }
  ```
  Because `u->play_stdio_event` is neither nulled at line `531` nor cleared in `main()`'s `quit:` block (`1338-1396`), it remains a dangling pointer into the freed `pa_glib_mainloop` across `goto main;`. Passing that stale pointer back to `io_free()` triggers a heap use-after-free / double-free inside dom0/AudioVM `pacat-simple-vchan`. (Additionally, `pulseaudio_reconnect` fails to reset `u->draining` and `u->rec_stream_connect_in_progress`, and lines `147`, `569`, `806` omit `return;` after `quit(u, 1)`.)
- **Preconditions and unverified assumptions:** Guest EOF alone leaves the dangling pointer on every reconnect; actually hitting `io_free()` on the dangling pointer also requires `play_stream` to enter `PA_STREAM_TERMINATED` before reaching `PA_STREAM_READY` on the subsequent iteration (e.g., PulseAudio stream termination or disconnect during setup).
- **Decisive verification observation:** Under ASan, close `play_ctrl` to force one `quit(u, 0) -> goto main;` cycle, then terminate the new `play_stream` during `PA_STREAM_CREATING` and observe ASan reporting heap-use-after-free / double-free inside `stream_state_callback` (`531`) `io_free(u->play_stdio_event)`.
- **Duplicate check:** Already reported in `ADV:31-MEDIUM` (`11330c-qubes-gui-daemon-pacat-vchan-main.patch`, ASan-verified), **not yet submitted upstream** (not in PR #198 or PR #200). Still present in `r44`.
- **`r43` status:** Identical.
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-gui-daemon/pulse/pacat-simple-vchan.c:stream_state_callback` -> checked `context_state_callback` (correctly sets `u->rec_stdio_event = NULL` at line `817` on `PA_CONTEXT_TERMINATED`, unlike line `531`, but still leaves `u->rec_stdio_event` dangling on `rec_ctrl` EOF and leaks/duplicates it on `pulseaudio_reconnect`).
  - `qubesidx.py query --tree r44 "io_free without NULL dangling pointer reconnect use after free"` -> checked `pacat-simple-vchan.c:control_cleanup` (`1060-1076`, in chunk Q44-G-0018, which has the same missing-NULL cleanup bug across `goto main;`), `qubes-core-qubesdb/daemon/buffer.c`, `qubes-core-qrexec/libqrexec/buffer.c` (clean).
- **Confidence:** `high` — code path directly verified and previously ASan-confirmed in `ADV:31-MEDIUM`.

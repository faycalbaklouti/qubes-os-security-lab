# Security Findings - Q44-G-0018

Chunk: `Q44-G-0018` (`qubes-gui-daemon/pulse/pacat-simple-vchan.c:891-1402`, tree `r44`).

## LEAD Q44-G-0018-01 | qubes-gui-daemon/pulse/pacat-simple-vchan.c:1125 | Blocking record vchan and event registration order let a guest starve microphone detach and keep capturing audio

- **Trust boundary:** `guest -> dom0` (or `guest -> AudioVM` when using a separate AudioVM).
- **Exact call chain:**
  1. `main()` (`pacat-simple-vchan.c:1180`) initializes `u.never_block = false` (default when `qvm-start-daemon` invokes `/usr/bin/pacat-simple-vchan -l <domid> <domname>` without `-n`).
  2. `main()` (`pacat-simple-vchan.c:1307, 1322`) registers `vchan_rec_async_connect()` and calls `setup_control(&u)` (`pacat-simple-vchan.c:1026`), which registers `u->control_socket_event` (`control_socket_callback`) on `pa_glib_mainloop` **before** PulseAudio connects.
  3. When the guest advertises vchan port 4714 in XenStore, `vchan_rec_async_connect()` (`pacat-simple-vchan.c:1125`) calls `libvchan_client_init_async_finish(u->rec_ctrl, true)`, opening the record vchan in **blocking** mode (`ctrl->xenvchan->blocking = 1` in `qubes-core-vchan-xen/vchan/init.c:242`).
  4. Once both vchans connect, `connect_pa_daemon()` (`pacat-simple-vchan.c:1084`) connects to PipeWire/PulseAudio, prepending the PipeWire socket ahead of `u->control_socket_event` in `pa_glib_mainloop`'s I/O event list.
  5. When the microphone is attached, `stream_read_callback()` (`pacat-simple-vchan.c:414`) -> `send_rec_data()` (`pacat-simple-vchan.c:398`) calls `libvchan_write(u->rec_ctrl, ...)`, which blocks inside `libvchan__wait_event()` (`qubes-core-vchan-xen/vchan/io.c:236-249`) when the guest stops or slows reads on port 4714.
  6. When the user runs `qvm-device mic detach` (or uses the Devices widget), `MicDeviceExtension.on_device_pre_detach_mic()` (`qubes-gui-daemon/qubesguidaemon/mic.py:194`) only writes `/audio-input-config/<vm> = "0"` in QubesDB and relies on `control_socket_callback()` (`pacat-simple-vchan.c:936-971`) to disconnect `u->rec_stream`.
- **Attacker-controlled inputs and vulnerable code:**
  - The untrusted guest owns the vchan server ring on port 4714 and controls its read rate (or can stall reading completely, or race `ring->...cons` in shared memory between `libvchan_buffer_space()` at `:380` and `libvchan_write()` at `:398` even if `-n` is passed).
  - Vulnerable code verbatim:
    ```c
    // pacat-simple-vchan.c:1125 (vchan_rec_async_connect)
        ret = libvchan_client_init_async_finish(u->rec_ctrl, true);

    // pacat-simple-vchan.c:1026-1031 (setup_control)
        u->control_socket_event = u->mainloop_api->io_new(u->mainloop_api,
                socket_fd, PA_IO_EVENT_INPUT, control_socket_callback, u);

    // pacat-simple-vchan.c:955-969 (control_socket_callback)
        new_rec_allowed = is_rec_allowed_from_qdb(u);
        if (new_rec_allowed >= 0) {
            g_mutex_lock(&u->prop_mutex);
            if (new_rec_allowed != u->rec_allowed) {
                u->rec_allowed = new_rec_allowed;
                if (u->rec_stdio_event && !u->rec_stream_connect_in_progress)
                    connect_disconnect_rec_stream_locked(u, false, new_rec_allowed);
                pacat_log("Setting audio-input to %s", u->rec_allowed ? "enabled" : "disabled");
            }
            g_mutex_unlock(&u->prop_mutex);
        }
    ```
  - **What goes wrong:** Because `u->rec_ctrl` is opened blocking and `send_rec_data()` runs on the single GLib/PulseAudio main loop (with PipeWire's socket dispatched ahead of `u->control_socket_event`), a compromised guest that reads port 4714 slowly or stops reading wedges or starves `control_socket_callback()`. Even though `qvm-device mic list` and the Devices widget immediately report the microphone detached, `pacat-simple-vchan` keeps `u->rec_stream` active in PipeWire, streaming live post-detach audio (slow reader) or buffering up to `maxlength` (~4 MiB / ~24 s) of detached-window audio for delivery if the microphone is later re-attached (stalled reader). Because `blocking = true` at `:1125`, even `-n` (`never_block`) remains bypassable via a shared-memory double-fetch race between `:380` and `:398`.
- **Preconditions under Qubes OS defaults:**
  - Default Qubes OS configuration (`audiovm = dom0`, `qvm-start-daemon` launches `pacat-simple-vchan -l <domid> <name>` without `-n`).
  - User attached `dom0:mic` to the compromised qube at least once during its uptime and later detached it.
  - No unverified assumptions: verified live in prior tracker proof (`ADV:05` / Trace 57) and confirmed still unfixed in `r44` source.
- **Decisive verification observation:**
  - Attach `dom0:mic` to a test qube whose vchan server on port 4714 reads slowly (below 176,400 B/s) or pauses reads, inject distinct marker PCM before and after `qvm-device mic detach <vm> dom0:mic`, and check (1) `/audio-input/<vm>` in dom0 QubesDB stays `"1"` while `/audio-input-config/<vm>` is `"0"` and `qvm-device mic list` shows detached, and (2) post-detach marker PCM frames arrive in the qube (or are buffered in PipeWire and delivered on re-attach). Post-fix (non-blocking vchan + non-blocking partial writes in `send_rec_data`), `/audio-input/<vm>` transitions to `"0"` within milliseconds and 0 bytes of post-detach audio reach the qube.
- **Duplicate check (`history.tsv` and `ref/tracker/`):**
  - **Already reported, still unfixed upstream in `r44`:** `ADV:05-HIGH-pacat-simple-vchan-mic-detach-eavesdropping` (`QubesOS/qubes-issues#11368`, open PR `QubesOS/qubes-gui-daemon#198`, revised commit `a6e4c06bc8`).
- **`r43` parity:**
  - **Identical:** `trees/r43/qubes-gui-daemon/pulse/pacat-simple-vchan.c` is byte-for-byte identical to `trees/r44/qubes-gui-daemon/pulse/pacat-simple-vchan.c` (`diff` empty).
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-gui-daemon/pulse/pacat-simple-vchan.c:vchan_rec_async_connect`: top hits were `vchan_play_async_connect` (`pacat-simple-vchan.c:1090-1115`, same bug -> LEAD Q44-G-0018-02), `libvchan_client_init_async_finish` (`qubes-core-vchan-xen/vchan/init.c:136-248`, library implementation supporting `blocking=false`), and `vchan_rec_callback`/`main` in the same file.
  - `qubesidx.py query --tree r44 "libvchan_client_init_async_finish blocking vchan_write starve mainloop"`: checked `qubes-core-qubesdb/daemon/db-cmds.c:write_vchan_or_client` (`:162-231`) — uses `vchan_write_nonblock()` and queues into `write_queue` on `EAGAIN`/`EWOULDBLOCK` (clean, non-blocking); checked `qubes-core-qrexec/libqrexec/vchan_timeout.c:58` — dedicated handshake-with-timeout helper (`qubes_wait_for_vchan_connection_with_timeout`), not a shared audio/control main loop.
- **Confidence:** `high` — direct root cause in `r44` source verified line-by-line against `libvchan_write` (`qubes-core-vchan-xen/vchan/io.c:225-256`) and already confirmed end-to-end on bare-metal Qubes OS 4.3.2 (`ADV:05`).

## LEAD Q44-G-0018-02 | qubes-gui-daemon/pulse/pacat-simple-vchan.c:1098 | Blocking playback vchan allows shared-memory double-fetch TOCTOU to wedge dom0 mainloop even with `-n`

- **Trust boundary:** `guest -> dom0` (or `guest -> AudioVM`).
- **Exact call chain:**
  1. `main()` (`pacat-simple-vchan.c:1300`) registers `vchan_play_async_connect()` on `u.play_watch_fd`.
  2. When the guest advertises vchan port 4713 in XenStore, `vchan_play_async_connect()` (`pacat-simple-vchan.c:1098`) calls `libvchan_client_init_async_finish(u->play_ctrl, true)`, setting `u->play_ctrl->xenvchan->blocking = 1` unconditionally (regardless of `-n` / `u.never_block`).
  3. During playback, `vchan_play_callback()` (`pacat-simple-vchan.c:435`) or `stream_write_callback()` (`pacat-simple-vchan.c:352`) calls `process_playback_data()` (`pacat-simple-vchan.c:208-274`).
  4. `process_playback_data()` first calls `space_in_vchan = libvchan_data_ready(u->play_ctrl)` (`:215`), then calls `libvchan_read(u->play_ctrl, buffer, buffer_length)` (`:242`). A similar two-step check-then-read occurs in `main()` teardown (`:1367-1370` for `play_ctrl` and `:1371-1374` for `rec_ctrl`).
  5. Inside `libvchan_read()` (`qubes-core-vchan-xen/vchan/io.c:280-289`), when `xenvchan->blocking` is true and `libxenvchan_data_ready(xenvchan) == 0` while `libxenvchan_is_open(xenvchan)` is true, it loops in `libvchan__wait_event(ctrl, false)` blocking on `poll(..., -1)`.
- **Attacker-controlled inputs and vulnerable code:**
  - The untrusted guest controls the shared vchan ring page (`ring->...prod` / `cons` and `srv_live`) mapped into dom0 `pacat-simple-vchan` via Xen grant tables.
  - Vulnerable code verbatim:
    ```c
    // pacat-simple-vchan.c:1098 (vchan_play_async_connect)
        ret = libvchan_client_init_async_finish(u->play_ctrl, true);

    // pacat-simple-vchan.c:1367-1374 (main quit: teardown)
        /* discard remaining data */
        if (libvchan_data_ready(u.play_ctrl)) {
            char buf[2048];
            libvchan_read(u.play_ctrl, buf, sizeof(buf));
        }
        if (libvchan_data_ready(u.rec_ctrl)) {
            char buf[2048];
            libvchan_read(u.rec_ctrl, buf, sizeof(buf));
        }
    ```
  - **What goes wrong:** Between `libvchan_data_ready(u->play_ctrl)` (`:215`) returning `> 0` and `libvchan_read(u->play_ctrl, ...)` (`:242`) re-reading the ring pointers in `qubes-core-vchan-xen/vchan/io.c:281`, a malicious guest can reset the shared-memory ring indices so `libxenvchan_data_ready() == 0` while keeping `srv_live == 1`. Because `vchan_play_async_connect()` initialized `u->play_ctrl` with `blocking = true`, `libvchan_read()` blocks indefinitely in `libvchan__wait_event()`, freezing the single GLib main loop. While frozen, `control_socket_callback()` cannot process `qvm-device mic detach` notifications, allowing PipeWire to continue capturing microphone audio into `u->rec_stream`'s buffer while dom0 reports the microphone detached — **even if `pacat-simple-vchan` is launched with `-n` (`--never-block`)** or if only `rec_ctrl` is made non-blocking. The same blocking TOCTOU also hangs `quit:` teardown at `:1367-1374`.
- **Preconditions under Qubes OS defaults:**
  - Default Qubes OS setup (`audiovm = dom0`, or separate AudioVM); affects both default `-b` and opt-in `-n` modes.
  - For microphone capture impact, the microphone must be attached when the guest triggers the playback ring TOCTOU.
  - Assumption not yet runtime-tested here (source review only): exact race window width between `:215` and `:242` (widened by `pa_stream_begin_write()` at `:235` running between the two shared-memory fetches, and repeatable on every playback callback).
- **Decisive verification observation:**
  - With a guest vchan server that flips the shared playback ring's producer index back to equal consumer between `libvchan_data_ready()` and `libvchan_read()` (while `pa_stream_begin_write()` runs or on repeated flips), observe that `pacat-simple-vchan` (even with `-n`) blocks inside `libvchan__wait_event()` / `poll()` and fails to process a `/audio-input-config/<vm> = "0"` QubesDB write until the guest sends a subsequent event. Post-fix (`libvchan_client_init_async_finish(..., false)`), `libvchan_read()` returns immediately without blocking the main loop and `control_socket_callback()` disconnects `rec_stream`.
- **Duplicate check (`history.tsv` and `ref/tracker/`):**
  - **Already covered by revised open PR, still unfixed upstream in `r44`:** Revised PR `QubesOS/qubes-gui-daemon#198` (`proofs/QubesOS__qubes-gui-daemon__198-revision/patches/0001-pulse-wait-for-record-vchan-space-in-the-main-loop.patch`, commit `a6e4c06bc8`) changes both `:1098` and `:1125` from `true` to `false` with the note "Open the playback vchan in non-blocking mode too, so that a playback read can't stall the main loop either." Still unmerged in `r44` and `r43`.
- **`r43` parity:**
  - **Identical:** `trees/r43/qubes-gui-daemon/pulse/pacat-simple-vchan.c` is byte-for-byte identical to `r44`.
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-gui-daemon/pulse/pacat-simple-vchan.c:vchan_play_async_connect` and `rg libvchan_client_init_async_finish`: only four call sites exist in `r44` (`pacat-simple-vchan.c:1098`, `pacat-simple-vchan.c:1125`, `qubes-core-vchan-xen/vchan/init.c:274` inside blocking `libvchan_client_init`, and `qubes-core-qrexec/libqrexec/vchan_timeout.c:58`).
  - `qubesidx.py query --tree r44 "libvchan_client_init_async_finish blocking vchan_write starve mainloop"`: `qubes-core-qubesdb/daemon/db-cmds.c:write_vchan_or_client` uses non-blocking vchan writes; no other shared-mainloop non-blocking daemon in `r44` initializes async client vchans with `blocking = true`.
- **Confidence:** `high` — directly proven from `pacat-simple-vchan.c:215-242, 1098, 1367-1374` and `qubes-core-vchan-xen/vchan/io.c:280-289` (`pa_stream_begin_write()` sits right between the two shared-memory fetches).

## LEAD Q44-G-0018-03 | qubes-gui-daemon/pulse/pacat-simple-vchan.c:1332 | Guest-driven reconnect loop (`quit:` -> `goto main;`) causes heap UAF/double-free, FD double-close, unchecked `setup_control` failure, error-code overwrite, and unbounded `GMainLoop` leak

- **Trust boundary:** `guest -> dom0` (or `guest -> AudioVM`).
- **Exact call chain:**
  1. An untrusted guest triggers `quit(u, 0)` on demand by closing its record vchan (`vchan_rec_callback()` at `:446-449`) or playback vchan (`check_vchan_eof_timer()` at `:899-902`, or `vchan_play_callback()` -> `start_drain()` -> `PA_CONTEXT_TERMINATED` at `:817`).
  2. Even when `quit(u, 1)` is triggered by a fatal error (e.g., short vchan read at `:253-256` or stream error at `:586`), `main()` `quit:` calls `pa_context_disconnect(u.context)` (`:1346`) without clearing `context_state_callback`, synchronously invoking `PA_CONTEXT_TERMINATED` (`:817`) which calls `quit(u, 0)` and overwrites `u.ret` from `1` back to `0`.
  3. `main()` `quit:` (`:1332-1398`) calls `control_cleanup(&u)` (`:1060-1076`), frees `time_event`, `u.play_ctrl_event`, `u.rec_ctrl_event`, closes vchans, calls `pa_glib_mainloop_free(m)` (freeing `u.play_stdio_event` and `u.rec_stdio_event`), skips `g_main_loop_unref(u.loop)`, and jumps back to `main:` (`:1249`) via `if (!u.ret) goto main;` (`:1396`) without resetting freed pointers or state flags in `struct userdata u`.
  4. On reconnect iteration 2:
     - `control_cleanup()` (`:1060-1076`) left `u.control_socket_event`, `u.qdb_config_path`, `u.qdb_status_path`, `u.qdb_request_path`, `u.watch_qdb`, `u.qdb`, and `u.control_socket_fd` non-NULL / unreset, and already double-closed `u.control_socket_fd` (`:1065` then `qdb_close(u->watch_qdb)` at `:1073`). Any failure before or inside `setup_control()` (`:973-1058`) double-frees those pointers and passes the dangling `u.control_socket_event` to `io_free()`.
     - `setup_control()` returns `1` on failure (`:1057`), which `main()` (`if (setup_control(&u) < 0)` at `:1322`) ignores, running with `u.qdb == NULL`.
     - `u.rec_stdio_event` remains non-NULL (dangling pointer from iteration 1's freed `m`) when iteration 2 enters `g_main_loop_run()`; if `/audio-input-config/<vm>` changes before `PA_CONTEXT_READY`, `control_socket_callback()` (`:965`) treats `u->rec_stdio_event != NULL` as proof that the PA context is ready and calls `connect_disconnect_rec_stream_locked()` on an unconnected `u->context` (or `pa_stream_disconnect(NULL)`).
     - `u.play_stdio_event` remains a dangling pointer from iteration 1's freed `m`; if `u.play_stream` terminates before `PA_STREAM_READY` on iteration 2, `stream_state_callback()` (`:528-532`) calls `u->mainloop_api->io_free(u->play_stdio_event)` -> heap use-after-free write on freed memory.
     - `u.rec_stream_connect_in_progress`, `u.draining`, `u.pending_play_cork`, and `u.play_corked` are never reset across `goto main;`, allowing a guest closing `rec_ctrl` mid-drain or mid-mic-transition to leave state permanently stuck on iteration 2.
     - `u.loop` (`g_main_loop_new` at `:1280`) is never unreffed, leaking a `GMainLoop` on every guest disconnect/reconnect cycle.
- **Attacker-controlled inputs and vulnerable code:**
  - The untrusted guest controls vchan server open/close cycles on ports 4713 and 4714, driving arbitrary iterations of `quit:` -> `goto main;` in dom0/AudioVM `pacat-simple-vchan`.
  - Vulnerable code verbatim:
    ```c
    // pacat-simple-vchan.c:1057 (setup_control fail path)
        return 1;
    }

    // pacat-simple-vchan.c:1060-1076 (control_cleanup)
    static void control_cleanup(struct userdata *u) {

        if (u->control_socket_event)
            u->mainloop_api->io_free(u->control_socket_event);
        if (u->control_socket_fd > 0)
            close(u->control_socket_fd);
        if (u->qdb_config_path)
            free(u->qdb_config_path);
        if (u->qdb_status_path)
            free(u->qdb_status_path);
        if (u->qdb_request_path)
            free(u->qdb_request_path);
        if (u->watch_qdb)
            qdb_close(u->watch_qdb);
        if (u->qdb)
            qdb_close(u->qdb);
    }

    // pacat-simple-vchan.c:1322-1398 (main)
        if (setup_control(&u) < 0) {
            pacat_log("control socket initialization failed");
            goto quit;
        }
        ...
    quit:
        if (u.control_socket_event) {
            control_cleanup(&u);
        }
        ...
        if (u.context) {
            pa_context_disconnect(u.context);
            pa_context_unref(u.context);
            u.context = NULL;
        }
        if (time_event) {
            assert(u.mainloop_api);
            u.mainloop_api->time_free(time_event);
        }
        if (u.play_ctrl_event) {
            assert(u.mainloop_api);
            u.mainloop_api->io_free(u.play_ctrl_event);
        }
        if (u.rec_ctrl_event) {
            assert(u.mainloop_api);
            u.mainloop_api->io_free(u.rec_ctrl_event);
        }
        ...
        if (m) {
            pa_signal_done();
            pa_glib_mainloop_free(m);
        }
        if (u.proplist)
            pa_proplist_free(u.proplist);
        g_mutex_clear(&u.prop_mutex);
        if (!u.ret)
            goto main;
    ```
  - **What goes wrong:** Every guest-initiated audio reconnect leaks a `GMainLoop`, double-closes the QubesDB watch FD (`EBADF`), and leaves freed pointers and dirty state flags across `goto main;`. Combined with a second-iteration init/QubesDB failure or early `PA_STREAM_TERMINATED` / QubesDB mic toggle before `PA_CONTEXT_READY`, this causes heap use-after-free, double-free, or `pa_assert` abort in dom0/AudioVM `pacat-simple-vchan`. (Note: each qube has its own `pacat-simple-vchan` process, so crashes only affect that qube's audio daemon unless heap corruption were further exploited; repeated reconnects slowly leak dom0/AudioVM heap memory.)
- **Preconditions under Qubes OS defaults:**
  - Default Qubes OS configuration with any running qube that has audio enabled (`pacat-simple-vchan` runs per qube in dom0 or AudioVM).
  - Guest alone triggers the `GMainLoop` leak, FD double-close, stale `u.rec_stdio_event`/`u.draining`/`u.rec_stream_connect_in_progress`, and error-code overwrite; heap UAF/double-free additionally requires a reconnect-time failure (`setup_control`/OOM) or `PA_STREAM_TERMINATED` during `PA_STREAM_CREATING` on iteration 2.
- **Decisive verification observation:**
  - Under ASan (`-fsanitize=address,undefined`) with real `libpulse-mainloop-glib`: (1) connect and close vchan port 4714 repeatedly and verify `strace` shows `close(fd) = 0` followed by `close(fd) = -1 EBADF` on every cycle and LeakSanitizer reports leaked `g_main_loop_new` allocations proportional to reconnect count; (2) fail `qdb_open()` on iteration 2 of `goto main;` and observe ASan `attempting double-free` in `setup_control()` `fail:` (`:1038`); (3) trigger `PA_STREAM_TERMINATED` before `PA_STREAM_READY` on iteration 2 and observe ASan `heap-use-after-free` write inside `io_free(u.play_stdio_event)`.
- **Duplicate check (`history.tsv` and `ref/tracker/`):**
  - **Already reported in tracker, still unfixed upstream in `r44`:** `W2-5-03` (`ADV:31-MEDIUM-dom0-pacat-vchan-proxy-qrexec-pciback-scsiback-and-libxl-qmp`, `QubesOS/qubes-issues#11330`, tracker patch `patches/verified/userspace-c/11330c-qubes-gui-daemon-pacat-vchan-main.patch`, and `audit/phase1/gui-daemon.md` F7). Still unfixed in `r44` and `r43`.
- **`r43` parity:**
  - **Identical:** `trees/r43/qubes-gui-daemon/pulse/pacat-simple-vchan.c` is byte-for-byte identical to `r44`.
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-gui-daemon/pulse/pacat-simple-vchan.c:control_cleanup` and `qubesidx.py query --tree r44 "cleanup frees pointers without resetting to NULL across reconnect goto loop"`: checked `qubes-gui-daemon/gui-daemon/xside.c:cleanup` (`:5202-5207`, called before `execv` in `restart_guid`, not a `goto` loop) and `qubes-core-qubesdb/daemon/db-daemon.c:disconnect_client` (`:133-158`, unlinks client before `free`).
  - `qubesidx.py query --tree r44 "qdb_watch_fd close double close qdb_close"` and `rg qdb_watch_fd`: only two callers exist in `r44` (`pacat-simple-vchan.c:1016` and `qubes-core-qubesdb/python/qubesdb.c:380`, where Python bindings do not close the returned fd separately).
  - `qubesidx.py query --tree r44 "setup returns 1 on error caller checks less than zero"`: checked `qubes-linux-utils/not-script/not-script.c:setup_loop` (`:60-113`, exits via `err()` on failure and returns valid fd on success — clean).
- **Confidence:** `high` — every pointer lifetime, double-close, return-code mismatch, and `PA_CONTEXT_TERMINATED` overwrite is directly visible in `pacat-simple-vchan.c:965, 973-1076, 1249-1398` and confirmed by prior ASan testing (`ADV:31`).

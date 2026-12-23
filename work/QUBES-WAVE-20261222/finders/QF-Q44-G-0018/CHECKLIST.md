# Bug-Class Audit Checklist - Q44-G-0018

Chunk: `Q44-G-0018` (`qubes-gui-daemon/pulse/pacat-simple-vchan.c:891-1402`, tree `r44`, 11 functions).

## a. C memory & integer safety

- **Heap UAF / double-free across `quit:` -> `goto main;` reconnect loop (`pacat-simple-vchan.c:1037-1055, 1060-1076, 1332-1398`):**
  - `control_cleanup()` (`:1060-1076`) frees `u->control_socket_event`, `u->qdb_config_path`, `u->qdb_status_path`, `u->qdb_request_path`, and closes `u->watch_qdb` and `u->qdb` without setting any pointer to `NULL` or `u->control_socket_fd = -1`.
  - `main()` `quit:` (`:1332-1398`) frees `time_event`, `u.play_ctrl_event`, `u.rec_ctrl_event`, `u.play_ctrl`, `u.rec_ctrl`, `m`, and `u.proplist` without resetting them (or `u.play_stdio_event` / `u.rec_stdio_event`) to `NULL`, then loops back to `main:` (`:1249`) when `u.ret == 0` (`:1396`).
  - On iteration 2, any failure before or inside `setup_control()` triggers double-free/UAF in `setup_control()` `fail:` (`:1037-1055`) or `quit:` (`:1333-1335`). Dangling `u.play_stdio_event` and `u.rec_stdio_event` also remain non-NULL into iteration 2 (`control_socket_callback:965`, `stream_state_callback:528-532`). **LEAD Q44-G-0018-03** (duplicate of `W2-5-03` / `ADV:31` / `#11330`, still unfixed in `r44`).
- **Indeterminate pointer on `asprintf` OOM (`pacat-simple-vchan.c:984-996`):**
  - On failed `asprintf(&u->qdb_status_path, ...)` (`:984`) and `asprintf(&u->qdb_request_path, ...)` (`:991`), lines `:986` and `:993` mistakenly set `u->qdb_config_path = NULL` instead of NULLing the failed target pointer (`u->qdb_status_path` / `u->qdb_request_path`), which glibc leaves indeterminate on failure before `fail:` calls `free()`. Non-security local OOM defect.
- **Integer parsing & signedness (`pacat-simple-vchan.c:1207-1245`):**
  - `-t` (`:1209-1219`): `strtoul(optarg, &endptr, 0)` checked against `UINT32_MAX` and `errno` before narrowing to `uint32_t custom_bufattr.tlength`. Empty string `""` parses as `0` (trusted CLI only).
  - `-V` (`:1221-1231`): `u.volume` is signed `long` (`pacat-simple-vchan.h:29`). `strtoul(optarg, &endptr, 0)` accepts negative strings such as `"-1"`, which wrap to `ULONG_MAX` and convert to `-1` in `long u.volume`, bypassing `if (u.volume > 150)` (`:1227`) and computing a negative volume cast to `uint32_t` in `context_state_callback:759`. Trusted dom0/AudioVM CLI only (non-security reliability bug).
  - `domid` (`:1239-1246`): `strtol(domid_str, &endptr, 10)` checked for `[0, 0x7FF0)`, `ERANGE`, `errno`, and `*endptr`. Clean.
  - `check_vchan_eof_timer` (`:906`) and `main` (`:1292`): `(pa_usec_t) 5 * 1000 * PA_USEC_PER_MSEC` = `5000000` (no overflow).
- **Format strings (`pacat-simple-vchan.c:891-1402`):**
  - All `pacat_log()`, `fprintf()`, `asprintf()`, `err()`, and `errx()` calls use static string-literal format strings (`:900, 920, 926, 928, 952, 967, 979, 984-999, 1006, 1011, 1029, 1081, 1085, 1151-1160, 1211, 1215, 1226, 1230, 1242-1246, 1281, 1285, 1295, 1302, 1309, 1316, 1323`). Clean.
- **Partial read/write & uninitialized data leaked across domains:**
  - Chunk `Q44-G-0018` writes no audio or control frames to vchan directly; `main()` `:1367-1374` reads into stack `char buf[2048]` solely to discard incoming bytes (no outgoing leak). `struct userdata u` is zero-initialized once at `:1180`. Clean for cross-domain info leak.

## b. Shared memory & double-fetch

- **Playback vchan shared-memory TOCTOU (`pacat-simple-vchan.c:1098`, interacting with `:215,:242` and `:1367-1374`):**
  - `vchan_play_async_connect()` (`:1098`) calls `libvchan_client_init_async_finish(u->play_ctrl, true)` (blocking mode).
  - Both `process_playback_data()` (`:215` `libvchan_data_ready` -> `:242` `libvchan_read`) and `main()` teardown (`:1367` -> `:1369`) read guest-owned shared ring pointers twice. A compromised guest can advertise data ready and then reset `prod == cons` before `libvchan_read()` checks `libxenvchan_data_ready()` (`qubes-core-vchan-xen/vchan/io.c:280-289`), causing `libvchan_read()` to block indefinitely in `libvchan__wait_event()` inside the single GLib main loop. This blocks `control_socket_callback()` and prevents microphone detach even when `-n` (`--never-block`) is set. **LEAD Q44-G-0018-02** (addressed in revised PR `qubes-gui-daemon#198`, still unfixed in `r44`).
- **Record vchan blocking mode and shared-memory TOCTOU (`pacat-simple-vchan.c:1125`, interacting with `:380,:398` and `:1371-1374`):**
  - `vchan_rec_async_connect()` (`:1125`) calls `libvchan_client_init_async_finish(u->rec_ctrl, true)` (blocking mode).
  - Under Qubes defaults (`u.never_block == false`, `:1180`), a guest stalling or throttling reads on port 4714 blocks `send_rec_data()` in `libvchan_write()`, starving `control_socket_callback()`. Even with `-n` (`u.never_block == true`), a guest can shrink `ring->...cons` in shared memory between `libvchan_buffer_space()` (`:380`) and `libvchan_write()` (`:398`), still blocking indefinitely in `libvchan__wait_event()`. **LEAD Q44-G-0018-01** (duplicate of `ADV:05` / `#11368` / PR `#198`, still unfixed in `r44`).
- **`check_vchan_eof_timer` (`:899`):**
  - Calls `libvchan_is_open(u->play_ctrl)` which reads `ring->srv_live` in guest shared memory and checks Xen `xc_evtchn_status`. A guest setting `srv_live = 0` only disconnects its own audio daemon cleanly (`quit(u, 0)`). Clean.

## c. Path, filename & filesystem safety

- **Pidfile (`pacat-simple-vchan.c:1144-1147, 1248, 1258, 1264, 1399`):**
  - `create_pidfile()` (outside chunk at `:847-890`) constructs `/var/run/qubes/pacat.<domid>` from validated integer `u.domid` in `[0, 0x7FF0)` (`:1241`). `cleanup_pidfile()` (`:1144-1147`) unlinks and closes it before process exit. `/var/run/qubes` is dom0/AudioVM-owned; untrusted guests have no filesystem access.
  - Note: `setgid`/`setuid` error exits (`:1269, 1273`) skip `cleanup_pidfile()`, and `cleanup_pidfile()` omits `free(pidfile_path)` right before `exit()`/`return` (harmless).
- **QubesDB paths (`pacat-simple-vchan.c:984-1002`):**
  - `/audio-input/%s`, `/audio-input-request/%s`, `/audio-input-config/%s` use `u->name` from CLI `argv[optind + 1]` (`qvm-start-daemon` passes validated Qubes VM names, max 31 chars, total path <= 51 < `QDB_MAX_PATH` 64). No guest control over `u->name`. Clean.

## d. Protocol framing & escaping

- **QubesDB protocol (`pacat-simple-vchan.c:910-971, 973-1058`):**
  - `is_rec_allowed_from_qdb()` (`:910-934`) reads `/audio-input-config/<vm>` via `qdb_read(u->qdb, u->qdb_config_path, NULL)` and compares strictly against `"0"` and `"1"`. Passing `value_len = NULL` means embedded NULs would be ignored by `strcmp`, but only dom0/AudioVM writes this key (not untrusted guests).
  - `control_socket_callback()` (`:950-954`) consumes one watch event per `PA_IO_EVENT_INPUT` callback via `qdb_read_watch(u->watch_qdb)` and ignores `watch_path` because only one path is watched.
- **Vchan protocol:**
  - Chunk `Q44-G-0018` only performs async XenStore/vchan handshake (`:1098, 1125`), liveness check (`:899`), and teardown discard (`:1367-1374`); audio PCM and 4-byte command parsing are in chunk `Q44-G-0017`. Clean for framing/escaping in this chunk.

## e. Command & option injection (Shell/C/Python)

- No `system()`, `popen()`, `exec*()`, shell invocation, or environment-variable lookup in `pacat-simple-vchan.c:891-1402`.
- CLI options parsed with POSIX-strict `getopt(argc, argv, "+lnbvt:V:h")` (`:1184`) stopping option parsing at the first non-option argument; invoked only by dom0/AudioVM `qvm-start-daemon`.
- `pacat-simple-vchan` is NOT setuid/setgid (`rpm_spec/gui-daemon.spec.in:188` installs plain `/usr/bin/pacat-simple-vchan`); `setgid(getgid())` / `setuid(getuid())` at `:1267-1274` are defensive privilege drops. Clean.

## f. Policy, authorization & state machine

- **Microphone detach enforcement starved by blocking vchan and GLib event priority (`pacat-simple-vchan.c:936-971, 1026-1031, 1098, 1125, 1180`):**
  - `pacat-simple-vchan` is the sole runtime enforcement point for `qvm-device mic detach` (`qubesguidaemon/mic.py:194` only writes `/audio-input-config/<vm> = "0"`).
  - Blocking vchan writes (`:1125`, `u.never_block = false` by default) and blocking vchan reads (`:1098`) wedge the single main loop; additionally, registering `u->control_socket_event` in `setup_control()` (`:1026`) before `pa_context_connect()` (`:1084`) places `pipewire-pulse` ahead of the QubesDB watch in `pa_glib_mainloop`'s prepended `io_events` list. **LEAD Q44-G-0018-01** & **LEAD Q44-G-0018-02**.
- **Stale state across guest-triggered `goto main;` reconnect (`pacat-simple-vchan.c:965, 1313, 1332-1398`):**
  - `u.rec_stdio_event` (dangling pointer) bypasses the PA-ready guard at `control_socket_callback:965` on reconnect iteration 2 before `PA_CONTEXT_READY`; `u.rec_stream_connect_in_progress`, `u.draining`, `u.pending_play_cork`, `u.play_corked`, and `u.rec_requested` (until `PA_CONTEXT_READY`) are not reset across `goto main;`. **LEAD Q44-G-0018-03**.
- **Fail-open on missing `/audio-input-config/<vm>` (`-ENOENT`) (`pacat-simple-vchan.c:910-934, 955-970`):**
  - `is_rec_allowed_from_qdb()` returns `-ENOENT` when the key is deleted, and `control_socket_callback()` (`if (new_rec_allowed >= 0)`) ignores it, leaving `u->rec_allowed == 1` while `qubesguidaemon/mic.py:115-119` treats a missing key as detached (`EXP-U5`). In both `r44` and `r43` snapshots inspected, `qubes-core-admin/qubes/vm/mix/net.py` no longer calls `create_qdb_entries()` on `netvm` change (only `qubesvm.py:1705` at VM start calls it), and untrusted guests cannot delete dom0's QubesDB entry; noted as a defense-in-depth / dom0-triggered reliability bug (should treat `-ENOENT` as `0`).
- **Async attach/detach rapid-toggle state machine bug (`pacat-simple-vchan.c:965` -> `:684-717` in Q44-G-0017):**
  - When `control_socket_callback()` defers a flip because `u->rec_stream_connect_in_progress == true`, `stream_state_callback()` calls `connect_disconnect_rec_stream(u, true, arrived_state)`, and `connect_disconnect_rec_stream_locked()` (`:698`) branches on `if (new_rec_allowed)` (the arrived state) instead of `if (u->rec_allowed)` (the desired state), hitting `assert(!u->rec_stream)` or `pa_stream_disconnect(NULL)` on rapid dom0 attach/detach toggles (non-guest-triggerable; already noted in `ADV:05:229`).
- **AudioVM `untrusted_qdb` trust boundary:**
  - `pacat-simple-vchan` reads its own domain's local QubesDB (`qdb_open(NULL)`). Trusting an untrusted AudioVM's `untrusted_qdb` when switching `audiovm` back to dom0 resides in `qubesguidaemon/mic.py` (`ADV:23`), not in `pacat-simple-vchan.c`.

## g. Network & firewall

- Not applicable: `pacat-simple-vchan` has no network sockets, netfilter/nftables rules, routing, DNS, or proxy logic (only Xen vchan, local UNIX sockets to QubesDB and PulseAudio/PipeWire, and XenStore). Checked and clean.

## h. Error paths & resource exhaustion

- **Unchecked `setup_control()` failure (`pacat-simple-vchan.c:1057, 1322`):** `setup_control()` returns `1` on error while `main()` checks `if (setup_control(&u) < 0)`, silently running the main loop with `u.qdb == NULL`. **LEAD Q44-G-0018-03**.
- **Error exit overwritten to reconnect loop (`pacat-simple-vchan.c:1346` -> `:817`):** `pa_context_disconnect(u.context)` in `quit:` runs with `context_state_callback` still registered; `PA_CONTEXT_TERMINATED` synchronously calls `quit(u, 0)`, overwriting `u.ret = 1` with `0` and turning fatal errors into a `goto main;` restart loop. **LEAD Q44-G-0018-03**.
- **Unbounded `GMainLoop` leak across guest reconnects (`pacat-simple-vchan.c:1280, 1384-1398`):** `g_main_loop_new(NULL, FALSE)` is called on every `goto main;` iteration and never released with `g_main_loop_unref(u.loop)`; a guest repeatedly connecting and closing port 4714 leaks dom0/AudioVM memory indefinitely. **LEAD Q44-G-0018-03**.
- **FD double-close on every guest disconnect (`pacat-simple-vchan.c:1016, 1033, 1064-1065, 1072-1073`):** `control_cleanup()` calls `close(u->control_socket_fd)` on the fd owned by `u->watch_qdb`, then `qdb_close(u->watch_qdb)` closes the same fd again. **LEAD Q44-G-0018-03**.
- **QubesDB watch EOF spin (`pacat-simple-vchan.c:947-954`):** If local `qubesdb-daemon` closes the watch UNIX socket, `qdb_read_watch()` returns `NULL` (`EPIPE`) without closing/removing `u->control_socket_event`, causing `control_socket_callback()` to spin at 100% CPU logging `"Failed to read the qdb watch"`. Local dom0/AudioVM daemon failure only (not guest-triggerable; non-security reliability bug).
- **Spurious `pa_signal_done()` (`pacat-simple-vchan.c:1385`):** `pa_signal_done()` is called in `quit:` without `pa_signal_init()` ever being called (safe no-op in libpulse when uninitialized).
- **XenStore watch spam during async connect (`pacat-simple-vchan.c:1098, 1125`):** A guest writing empty values to its own `data/vchan/.../event-channel` XenStore key causes `vchan_*_async_connect` to return `1` repeatedly (bounded by XenStore quota, CPU in that guest's own audio daemon only, no memory leak or cross-qube impact).

## i. Historical QSB & duplicate check

- Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - **No historical QSB** directly covers `pacat-simple-vchan.c` (`QSB-001`..`QSB-132` in `qubes-gui-daemon` cover `xside.c` borders/clipboard/Xen, not `pulse/pacat-simple-vchan.c`).
  - **`ADV:05-HIGH-pacat-simple-vchan-mic-detach-eavesdropping`** (`QubesOS/qubes-issues#11368`, open PR `QubesOS/qubes-gui-daemon#198`, revised commit `a6e4c06bc8`): covers **LEAD Q44-G-0018-01** (blocking record vchan + mainloop dispatch order starving `control_socket_callback`) and **LEAD Q44-G-0018-02** (blocking playback vchan at `:1098` changed to `false` in PR `#198` revision). **Still UNFIXED in `r44` and `r43` trees.**
  - **`ADV:31-MEDIUM-dom0-pacat-vchan-proxy-qrexec-pciback-scsiback-and-libxl-qmp`** / **`W2-5-03`** / **`QubesOS/qubes-issues#11330`** / **`patches/verified/userspace-c/11330c-qubes-gui-daemon-pacat-vchan-main.patch`** / **`audit/phase1/gui-daemon.md` F7**: covers **LEAD Q44-G-0018-03** (`quit:` -> `goto main;` dangling pointers, UAF/double-free, `control_cleanup` double-close, `setup_control` return `1` vs `< 0`, `PA_CONTEXT_TERMINATED` overwriting `u.ret = 1`, missing `g_main_loop_unref`). **Still UNFIXED in `r44` and `r43` trees.**
  - **`work/EXP-U5/finding-01/report.md`**: covers `is_rec_allowed_from_qdb()` / `control_socket_callback()` ignoring `-ENOENT` on `/audio-input-config/<vm>` deletion; the `netvm`-change trigger in `qubes-core-admin/qubes/vm/mix/net.py` is already patched in both `r44` and `r43`, while `mic.py` (`domain-qdb-create`) and `pacat-simple-vchan.c` (`-ENOENT`) remain unchanged.
  - **`ADV:23-MEDIUM-gui-daemon-frame-extents-mapnotify-mic`**: covers `mic.py` trusting AudioVM `untrusted_qdb` on `audiovm` switch (in `mic.py`, outside this chunk).
  - **Tree comparison:** `diff -u trees/r43/qubes-gui-daemon/pulse/pacat-simple-vchan.c trees/r44/qubes-gui-daemon/pulse/pacat-simple-vchan.c` is empty (0 bytes; identical across `r44` and `r43`).

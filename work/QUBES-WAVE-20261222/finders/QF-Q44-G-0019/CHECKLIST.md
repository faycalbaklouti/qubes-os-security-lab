# Bug-Class Checklist: Q44-G-0019

Scope audited (`r44`, identical to `r43` verified via `diff -u` and `r43-delta.tsv`):
- `qubes-gui-daemon/pulse/pacat-simple-vchan.h:1-59` (`<header-defs>`)
- `qubes-gui-daemon/pulse/qubes-vchan-sink.h:1-30` (`<header-defs>`)

## a. C memory and integer safety
- Checked `pacat-simple-vchan.h:10-57` and `qubes-vchan-sink.h:22-30` plus all references in `pacat-simple-vchan.c:1-1402`.
- No executable code, inline functions, buffer declarations, or parameterized macros exist in either header.
- `struct userdata` (`pacat-simple-vchan.h:13-55`) is internal dom0/AudioVM process state zero-initialized with `memset(&u, 0, sizeof(u))` (`pacat-simple-vchan.c:1178`) and never written to vchan or any cross-domain IPC, so struct padding cannot leak across trust boundaries.
- `void pacat_log(const char *fmt, ...)` (`pacat-simple-vchan.h:57`) lacks `__attribute__((format(printf, 1, 2)))`, preventing `-Wformat` from flagging the `size_t`/`%d` and `pa_usec_t`/`%llu` mismatch at `pacat-simple-vchan.c:228` (under `-v` / `verbose > 1`). Verified all 92 `pacat_log` call sites in `pacat-simple-vchan.c` pass compile-time string literals as `fmt`, so there is no format-string vulnerability.
- `PA_VOLUME_UNTOUCHED` (`-1`, `pacat-simple-vchan.h:11`) and `long volume` (`pacat-simple-vchan.h:29`) are only populated from dom0/AudioVM CLI `-V` (`pacat-simple-vchan.c:1209-1222`); `-V` is not exposed to guests. (Accepting negative values through `strtoul` into signed `long` in `pacat-simple-vchan.c:1214-1217` is a dom0/AudioVM CLI argument check outside this chunk and outside the cross-boundary threat model.)
- All 6 macros in `qubes-vchan-sink.h:22-30` are positive 32-bit integer constants (`4713`, `4714`, `0x00010001`, `0x00010000`, `0x00020000`, `0x00020001`) with no signedness, overflow, or truncation issues when compared against `uint32_t cmd` in `pacat-simple-vchan.c:453-511`.
- Result: clean (no cross-boundary security defects in chunk).

## b. Shared memory and double-fetch
- Checked `struct userdata` fields (`play_ctrl`, `rec_ctrl`, `qdb`, `watch_qdb`, `pacat-simple-vchan.h:19-20,38-39`) and vchan port definitions (`qubes-vchan-sink.h:22-23`).
- Neither header defines shared-memory ring structures, grant-table layouts, or pointer/length accessors. All vchan shared-memory I/O goes through `libvchan` APIs in `pacat-simple-vchan.c`.
- Result: clean.

## c. Path, filename, and filesystem safety
- Checked `PACAT_PIDFILE_PATH_TPL "/var/run/qubes/pacat.%d"` (`pacat-simple-vchan.h:10`) and its sole caller `create_pidfile()` (`pacat-simple-vchan.c:847-889`).
- `domid` is parsed in `pacat-simple-vchan.c:1232-1244` with `strtol(..., 10)` and range-checked (`0 <= l_domid < 0x7FF0`, no trailing characters), so `%d` cannot inject path separators or traversal components.
- `/run/qubes` (`/var/run/qubes`) has permissions `2770 root:qubes` (`qubes-core-admin/linux/system-config/tmpfiles-qubes.conf:1`) in dom0/AudioVM and is unreachable by untrusted guests.
- `qdb_config_path`, `qdb_status_path`, `qdb_request_path` (`pacat-simple-vchan.h:40-42`) are pointers to heap strings built from dom0/AudioVM `u->name` in `pacat-simple-vchan.c:983-1002`, not guest-controlled paths.
- Result: clean.

## d. Protocol framing and escaping
- Checked `qubes-vchan-sink.h:22-30` and its consumer `vchan_rec_callback()` (`pacat-simple-vchan.c:453-511`).
- Control messages are fixed-width 4-byte `uint32_t` constants (`QUBES_PA_SOURCE_START_CMD`, `QUBES_PA_SOURCE_STOP_CMD`, `QUBES_PA_SINK_CORK_CMD`, `QUBES_PA_SINK_UNCORK_CMD`) with no variable-length fields, delimiters, or escaping.
- Unknown 32-bit values fall through to `default: break;` (`pacat-simple-vchan.c:510-511`).
- Verified vchan port assignments across `r44`: `QUBES_PA_SINK_VCHAN_PORT` (4713) and `QUBES_PA_SOURCE_VCHAN_PORT` (4714) do not collide with QubesDB (`111`, `qubes-core-qubesdb/daemon/qubesdb_internal.h:25`), qrexec (`512` and `513..768` for `MAX_FDS=256`, `qubes-core-qrexec/libqrexec/qrexec.h:34,48` and `daemon/qrexec-daemon.c:89,96`), or `qubes-guid` (`6000`, `qubes-gui-daemon/gui-daemon/xside.c:5356`).
- Result: clean.

## e. Command and option injection (Shell/C/Python)
- Checked both C header files (`pacat-simple-vchan.h:1-59`, `qubes-vchan-sink.h:1-30`).
- Neither header invokes shells, external commands, `system()`/`popen()`, or environment-variable lookups.
- Result: clean.

## f. Policy, authorization, and state machine
- Checked mic authorization state fields in `struct userdata` (`pacat-simple-vchan.h:38-47`: `qdb`, `watch_qdb`, `qdb_config_path`, `qdb_status_path`, `qdb_request_path`, `rec_stream_connect_in_progress`, `rec_allowed`, `rec_requested`) and playback cork state fields (`pacat-simple-vchan.h:49-51`: `pending_play_cork`, `draining`, `play_corked`).
- The header only declares the storage fields and default-state comments (`qubes-vchan-sink.h:25,28`); state-machine logic lives in `pacat-simple-vchan.c` (outside chunk `Q44-G-0019`), where previously identified mic-detach and cork-handling defects are already tracked (`ADV:05-HIGH-pacat-simple-vchan-mic-detach-eavesdropping` / `QubesOS/qubes-gui-daemon#198`, `ADV:31-MEDIUM-...` / `QubesOS/qubes-gui-daemon#200`).
- Result: clean.

## g. Network and firewall
- Neither header touches networking, sockets across VMs, `nftables`/`iptables`, routing, DNS, or proxy configuration; communication is strictly local Xen vchan and local dom0/AudioVM QubesDB/PulseAudio.
- Result: clean (not applicable to these headers).

## h. Error paths and resource exhaustion
- Checked all fields and macros in both headers (`pacat-simple-vchan.h:1-59`, `qubes-vchan-sink.h:1-30`).
- Neither header contains error-handling code, allocations, locks, or loops. (Header guard is present in `pacat-simple-vchan.h:1-2,59`; `qubes-vchan-sink.h` lacks an `#ifndef` guard, which is stylistic only since it defines identical constant macros and is included once at `pacat-simple-vchan.c:69`.)
- Result: clean.

## i. Historical QSB and duplicate check
- Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` for `pacat-simple-vchan.h`, `qubes-vchan-sink.h`, `pacat`, `vchan-sink`, `pulse`, and `gui-daemon`.
- No QSBs target either header file.
- Prior audit items touching `pacat-simple-vchan` (`ADV:05-HIGH-pacat-simple-vchan-mic-detach-eavesdropping` / `QubesOS/qubes-gui-daemon#198` and `ADV:31-MEDIUM-dom0-pacat-vchan-proxy-qrexec-pciback-scsiback-and-libxl-qmp` / `QubesOS/qubes-gui-daemon#200`) address behavioral bugs in `pacat-simple-vchan.c` (their patches only add `rec_buffer_offset` and `reconnect_time_event` fields to `struct userdata` in `pacat-simple-vchan.h`).
- Cross-repo index check (`qubesidx.py query` and `qubesidx.py similar` on both headers, plus tree-wide `rg` over `r44`): neither header is included outside `qubes-gui-daemon/pulse/pacat-simple-vchan.c`, and both files are byte-for-byte identical in `r43` and `r44`.
- Result: clean (no new or duplicate security defects in chunk `Q44-G-0019`).

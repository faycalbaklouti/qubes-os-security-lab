# Whole-Chunk Bug-Class Checklist — Q44-G-0005

Chunk scope:
- `qubes-gui-daemon/gui-common/double-buffer.c:1-119` (5 functions)
- `qubes-gui-daemon/gui-common/error.c:1-95` (1 function)
- `qubes-gui-daemon/gui-common/txrx-vchan.c:1-140` (7 functions)
- Headers & build checked: `include/double-buffer.h`, `include/error.h`, `include/txrx.h`, `gui-common/Makefile`, `gui-daemon/Makefile` (all three `.c` files are compiled into `/usr/bin/qubes-guid` with `-O2 -Wall -Wextra -Werror -pie -fPIC -fno-strict-aliasing -fno-strict-overflow -fno-delete-null-pointer-checks`).

## a. C memory & integer safety
- **Checked `double-buffer.c:35-43` (`double_buffer_init`)**: Allocates fixed `BUFFER_SIZE_MIN` (8192). Does not free an existing `buffer` or reset `data_offset`/`data_count`, which caused an ASan OOB read in the stubdom QEMU copy on reconnect (`QubesOS/qubes-issues#11326`), but `qubes-guid` calls `double_buffer_init()` exactly once at `xside.c:5355` and restarts via `execv()` (`xside.c:5212`), so no leak or OOB occurs here.
- **Checked `double-buffer.c:50-84` (`double_buffer_append`)**:
  - Line 54: `(unsigned)size > BUFFER_SIZE_MAX` (`10000000`) catches negative `size` (wraps to `>= 0x80000000U`) and sizes `> 10,000,000`.
  - Lines 60–63: With invariants `0 <= data_offset`, `0 <= data_count`, `data_offset + data_count <= buffer_size <= 10,000,000` and `0 <= size <= 10,000,000`, `size + data_offset + data_count <= 20,000,000` and `newsize = data_count + size + 8192 <= 20,008,192` — no signed 32-bit `int` overflow.
  - Line 54–58 (**LEAD `Q44-G-0005-02`**): `BUFFER_SIZE_MAX` (`10,000,000`) is below R4.4's `DEFAULT_CLIPBOARD_IMAGE_BUFFER_SIZE` (`33,554,432`, 32 MiB) and `MAX_CLIPBOARD_IMAGE_BUFFER_SIZE` (`67,108,864`, 64 MiB), terminating the victim qube's `qubes-guid` when pasting a >10 MB clipboard image (`xside.c:1891`). Already reported in open PR `QubesOS/qubes-gui-daemon#190`.
  - Line 82: `memcpy(buffer + data_offset + data_count, buf, size)` is invoked with `buf == NULL, size == 0` on every `wait_for_vchan_or_argfd_once()` (`txrx-vchan.c:113` -> `write_data(vchan, NULL, 0)`). This is C99/C11 undefined behavior (UBSan `nonnull-attribute` hit noted in tracker PR `#197`), mitigated at runtime by `-fno-delete-null-pointer-checks` and glibc `memcpy` length-0 no-op; no cross-boundary impact.
  - Lines 77, 108: `free(buffer)` does not zero keystrokes/clipboard data before freeing; no info-leak bug in `double-buffer.c` exposes freed heap memory, so hardening-only.
- **Checked `double-buffer.c:86-119` (`double_buffer_datacount`, `double_buffer_data`, `double_buffer_substract`)**:
  - Line 98: `if (count > data_count)` omits `count < 0`. If a negative `count` were ever passed, `data_count -= count` would grow `data_count` and `data_offset += count` would underflow `buffer + data_offset` before `buffer`. Verified in `qubes-core-vchan-xen/vchan/io.c:461` and disassembly of `libxenvchan_buffer_space` (`libxenvchan.so.4.17.0` `0x32d0-0x3319`) that Xen vchan computes unsigned `(1 << order) - (prod - cons)` and clamps values `> (1 << order)` (`10 <= order <= 20`) to `0`, so `count` is always in `[0, 1048576]` under Qubes OS defaults. Hardening gap only.
- **Checked `error.c:30-95` (`dummy_handler`)**:
  - `buf[256]` and `request[256]` are bounded by `sizeof(...)` in `XGetErrorText`, `XGetErrorDatabaseText`, `snprintf`, and `strncpy(..., sizeof(buf) - 1)` with explicit `buf[sizeof(buf) - 1] = '\0'` (`error.c:49-50`).
  - Verified via `libX11.so.6.4.0` disassembly (`XInitExtension` `0x2d060-0x2d157`) that every `_XExtension` linked into `dpy->ext_procs` with `codes.major_opcode >= 128` has non-NULL `ext->name` (failed `strdup` frees `ext` before insertion).
  - All `fprintf` calls use compile-time constant format strings (`error.c:38,55,65,68,74,78,82,89,91`). Line 60 `snprintf` is a harmless dead store overwritten by line 61. Lines 89, 91 print `unsigned long` (`ev->serial`, `dpy->request`) with `%ld` (minor signed/unsigned mismatch, no memory safety issue).
- **Checked `txrx-vchan.c:56-108` (`write_data_exact`, `write_data`, `real_write_message`, `read_data`)**:
  - `write_data_exact` (`txrx-vchan.c:56-69`): `written += ret` cannot overflow because `size <= BUFFER_SIZE_MAX (10,000,000)` and `libvchan_write` returns at most `size - written`; `ret <= 0` exits via `handle_vchan_error`.
  - `read_data` (`txrx-vchan.c:94-108`): All callers in `xside.c` (`discard_vchan_data`, `handle_clipboard_data`, `handle_clipboard_data_image`, `handle_mfndump`, `handle_window_dump_body_grant_refs`, and 14 `read_struct` sites) validate `0 <= size <= MAX_CLIPBOARD_IMAGE_BUFFER_SIZE (67,108,864)` matching destination buffer size before calling `read_data`, so no integer overflow or buffer overflow occurs in `read_data`.
  - `wait_for_vchan_or_argfd_once` (`txrx-vchan.c:127-130`) + `read_data` (`txrx-vchan.c:100`): `libvchan_close(vchan)` frees `vchan` before calling `vchan_at_eof()` (`restart_guid()`). If `vchan_at_eof == NULL` (not reachable in `xside.c` since `vchan_register_at_eof(restart_guid)` runs at `xside.c:5413` before the first vchan I/O at line 5415), `exit(0)` would trigger `atexit(vchan_close)` (`xside.c:5361`) causing a double-free. If `execv("/usr/bin/qubes-guid", restart_argv)` fails inside `restart_guid()` (`xside.c:5212`), `wait_for_vchan_or_argfd_once` returns `-1` with `vchan` already freed, and `read_data` / `main` ignore `-1` and dereference freed `vchan` (UAF). Not guest-triggerable under defaults (requires dom0 `execv` failure).
  - Uninitialized struct padding: `txrx-vchan.c` and `double-buffer.c` transmit only caller-provided `[buf, buf + size)` bytes and never expose uninitialized buffer bytes. (Note outside chunk: `xside.c:2840-2845` leaves `map_info.transient_for` uninitialized before `write_message`; outside `Q44-G-0005` scope.)

## b. Shared memory & double-fetch
- **Checked `txrx-vchan.c:71-85` (`write_data`) + `txrx-vchan.c:56-69` (`write_data_exact`) (**LEAD `Q44-G-0005-01`**)**:
  - `qubes-guid` connects to the guest's vchan server via `libvchan_client_init(ghandles.domid, 6000)` (`xside.c:5356`), which sets `ctrl->xenvchan->blocking = 1` (`qubes-core-vchan-xen/vchan/init.c:270,241`) and never calls `libvchan_set_blocking(vchan, false)`.
  - The untrusted guest owns and maps the shared `struct vchan_interface *ring` page read-write (`ring->left.{cons,prod}`).
  - `write_data()` performs a TOCTOU double-fetch: first reading `ring->left.{cons,prod}` via `libvchan_buffer_space(vchan)` (`txrx-vchan.c:77`) to choose `count`, then calling blocking `write_data_exact()` -> `libvchan_write()` (`txrx-vchan.c:82,62`), which re-reads `ring->left.{cons,prod}` (`qubes-core-vchan-xen/vchan/io.c:234` and `libxenvchan_write`).
  - If the guest modifies `ring->left.{cons,prod}` between the two fetches so free space drops to `0` while keeping `ring->srv_live == 1` and withholding evtchn signals, `libvchan_write()` blocks indefinitely in `libvchan__wait_event(ctrl, false)` (or `libxenvchan_wait()` bypassing `@releaseDomain` if flipped between `io.c:234` and `io.c:242` or in a GuiVM without `death_xs`).
  - When triggered from `xside.c:is_special_keypress` (`1842-1917`, `Ctrl+Shift+V` paste) — where `real_write_message()` sends `hdr` first via `write_data()` (`txrx-vchan.c:89`), notifying the guest right before the second `write_data()` (`txrx-vchan.c:90`) — `qubes-guid` blocks permanently while holding global `flock("/run/qubes/appviewer.lock", LOCK_EX)`, deadlocking window mapping (`xside.c:3991`) and clipboard operations across all other qubes and dom0 clipboard utilities.
- **Checked `txrx-vchan.c:94-108` (`read_data`)**:
  - Double-fetch between `libvchan_data_ready(vchan)` (`txrx-vchan.c:99`) and blocking `libvchan_read()` (`txrx-vchan.c:101`) on `ring->right.{cons,prod}` can similarly block `libvchan_read()` on that guest's own `qubes-guid`, and a partial message stalls `read_data()` indefinitely without polling `xfd`. Checked all 19 `read_data`/`read_struct` call sites in `xside.c`: none hold `inter_appviewer_lock` or any X11 grab, and on stock `r44` `restack_windows()` is only invoked in `handle_map()` (`xside.c:3887`), not in `process_xevent()`. Impact stays confined to the attacking qube's own `qubes-guid` (single-VM self-DoS; partial-message X-event starvation was also noted as an obstacle to future X-event restacking in tracker `FINDINGS-EXP-U50-FACTS`).

## c. Path, filename & filesystem safety
- **Checked all three files**: None of `double-buffer.c`, `error.c`, or `txrx-vchan.c` open, create, stat, chmod, unlink, or manipulate filesystem paths directly.
- `double-buffer.c:56-57,67-68` invokes fixed absolute path `/usr/bin/xmessage` via `system()` with compile-time literal arguments (no untrusted path components). Verified in tracker log `guid-paste-target-rev190-stopread.log` that `/usr/bin/xmessage` is not installed in default Qubes dom0 (`No such file or directory`).

## d. Protocol framing & escaping
- **Checked `txrx-vchan.c:71-108` (`write_data`, `real_write_message`, `read_data`) and `include/txrx.h`**:
  - Transport layer operates on raw byte buffers (`char *buf, int size`) with no string escaping or delimiter parsing.
  - Note consequence of **LEAD `Q44-G-0005-02`**: in `xside.c:1889-1891`, `real_write_message()` sends the 20-byte `MSG_CLIPBOARD_DATA_IMAGE` header + `msg_clipboard_image` via `write_data()` before `write_data(g->vchan, data, len)` hits `double-buffer.c:54` and calls `exit(1)`, leaving a truncated frame on the victim qube's vchan before EOF.
  - `error.c:30-95` prints X server error strings (from local `XErrorDB` and `ext->name`) to `stderr` only; no control-character/terminal-escape impact across a trust boundary (`stderr` goes to `/var/log/qubes/guid.<vmname>.log`).

## e. Command & option injection (Shell/C/Python)
- **Checked `double-buffer.c:56-57,67-68`**: Both `system()` calls pass completely constant string literals (`"/usr/bin/xmessage -button OK:2 '...'"`) with no interpolated guest data, arguments, or filenames. `qubes-guid` runs with dom0 user's own trusted environment (and drops setuid/setgid privileges at `xside.c:5363-5370` before vchan I/O). No command or option injection.
- **Checked `error.c` and `txrx-vchan.c`**: No `system()`, `popen()`, `exec*()`, or shell invocations.

## f. Policy, authorization & state machine
- **Checked `txrx-vchan.c:33-43,110-140`**:
  - `double_buffered` (`txrx-vchan.c:39`) is initialized to `1` and never modified anywhere in `qubes-gui-daemon`.
  - `vchan_is_closed` (`txrx-vchan.c:34`) is a dead global variable (never read or written).
  - `wait_for_vchan_or_argfd_once()` (`txrx-vchan.c:113`) flushes queued data via `write_data(vchan, NULL, 0)` before checking `!libvchan_is_open(vchan)` (`txrx-vchan.c:125`), so if queued data exists and `libvchan_buffer_space() > 0` at EOF, `write_data_exact` -> `handle_vchan_error` calls `exit(0)` directly instead of invoking `vchan_at_eof` (`restart_guid`). Affects only the disconnecting VM's reconnect behavior (not cross-boundary security).
  - `error.c:dummy_handler` always returns `0`; ignoring X11 errors without exiting is controlled by `xside.c:x11_error_handler` (where `MAKE_X11_ERRORS_FATAL` is undefined).

## g. Network & firewall
- Not applicable: `qubes-gui-daemon/gui-common` handles Xen vchan IPC and X11 error formatting only, with no network sockets, firewall rules, or DNS/proxy logic.

## h. Error paths & resource exhaustion
- **Global lock starvation (**LEAD `Q44-G-0005-01`**)**: Blocking `libvchan_write()` in `write_data()` -> `write_data_exact()` while `xside.c:is_special_keypress` holds `flock("/run/qubes/appviewer.lock", LOCK_EX)` permanently stalls all other qubes' `qubes-guid` window SHM attachments (`xside.c:3991`) and clipboard operations. Note also: if `/usr/bin/xmessage` is manually installed in dom0/GuiVM, `double-buffer.c:56,67` `system("/usr/bin/xmessage ...")` called from `is_special_keypress()` would block `/run/qubes/appviewer.lock` until the dialog is dismissed (not default since `xmessage` is absent in default dom0).
- **Per-VM memory cap (`double-buffer.c:34,54,63`)**: `double_buffer_append()` caps queued data at `BUFFER_SIZE_MAX = 10,000,000` bytes (10 MB) per `qubes-guid` process and exits on overflow (reclaiming memory and releasing any held `flock`), preventing unbounded heap growth from a stalled guest.
- **Unbounded log output (`error.c:dummy_handler` + `xside.c:5319-5345`)**: `dummy_handler()` writes ~6 lines to `stderr` per X11 error with no rate limit, and `xside.c` redirects `stderr` directly to `/var/log/qubes/guid.<vmname>.log` in dom0. Because `qubes-guid` has many other unthrottled `fprintf(stderr, ...)` paths reachable directly over vchan without X11 errors (e.g., `xside.c:1390` `"received clipboard data when not requested\n"`), unbounded `guid.<vmname>.log` disk growth is an architectural logging issue in `xside.c` rather than a defect specific to `error.c`.
- **Error-path UAF (`txrx-vchan.c:127-130`, `txrx-vchan.c:100`)**: `wait_for_vchan_or_argfd_once()` frees `vchan` via `libvchan_close(vchan)` before calling `vchan_at_eof()`; if `restart_guid()`'s `execv()` fails in dom0, returning `-1` leads to UAF in `read_data()` / `main()`. Not guest-triggerable under defaults.
- **Checked `wait_for_vchan_or_argfd_once:134-138` (`libvchan_wait`)**: Verified against `qubes-core-vchan-xen/vchan/io.c:171-214,320-407` that `libvchan_wait()` passes `once = true` to `libvchan__wait_event()` when `fds[0].revents` is set on `epoll_fd`, so a spurious `@releaseDomain` watch wakeup for another domain returns `0` immediately without blocking.

## i. Historical QSB & duplicate check
Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` for `qubes-gui-daemon`, `gui-common`, `double-buffer.c`, `txrx-vchan.c`, `error.c`, `dummy_handler`, `appviewer.lock`, `BUFFER_SIZE_MAX`, `libvchan_buffer_space`, and `write_data_exact`:
- **QSB-010 (2014)**: Fixed vchan `io.c` issues (distinct).
- **QSB-011 / QSB-013 / QSB-127**: Clipboard truncation and stale-clipboard injection in `xside.c` (distinct).
- **QSB-026 / QSB-034 / QSB-072 / QSB-073 / QSB-128 / QSB-132**: Window border / `override_redirect` / ICCCM issues in `xside.c` (distinct).
- **`QubesOS/qubes-gui-daemon#190` (open PR, unmerged in `r44`)**: Exact match for **LEAD `Q44-G-0005-02`** (`BUFFER_SIZE_MAX = 10,000,000` < 32/64 MiB clipboard image limit in `double-buffer.c:34,54`). Recorded as already reported.
- **`QubesOS/qubes-gui-daemon#197` (closed/withdrawn PR)**: Proposed non-blocking `libvchan_write` in `txrx-vchan.c:write_data()` solely as a `[perf:low]` optimization to avoid spurious event-channel interrupts; was withdrawn without identifying the TOCTOU blocking deadlock on `/run/qubes/appviewer.lock` (**LEAD `Q44-G-0005-01`** is new).
- **`FINDINGS-ENTRY-POINTS-20261217` L1**: Covered `/run/qubes/appviewer.lock` starvation ONLY via `qrexec_clipboard` (`run_clipboard_rpc()` in `xside.c`, requiring standalone/Windows qubes); did not cover `txrx-vchan.c:write_data()` or default Linux AppVMs (**LEAD `Q44-G-0005-01`** is new).
- **`UPSTREAM-DELTA-REVIEW-20261214-ver` (`qubes-core-vchan-xen#48` comment)**: Covered `qubes-core-vchan-xen/vchan/io.c` blocking-wrapper TOCTOU bypassing `@releaseDomain` after `qvm-kill`; did not cover `qubes-gui-daemon/gui-common/txrx-vchan.c:write_data()` blocking on a live guest while holding global `/run/qubes/appviewer.lock` (**LEAD `Q44-G-0005-01`** is new).
- **`QubesOS/qubes-issues#11326` (self-closed) / `RETRACTED-00b`**: Covered `double_buffer_init()` reconnect OOB read in `qubes-gui-agent-xen-hvm-stubdom` (confirmed not triggered in `qubes-guid`, which calls `double_buffer_init()` once).
- **`FINDINGS-EXP-U50-FACTS` (`QubesOS/qubes-issues#6768`)**: Noted in passing that `read_data()` waits on vchan only (`txrx-vchan.c:94-100`), starving X events if a guest sends a partial message.

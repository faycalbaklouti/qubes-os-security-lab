# Bug-Class Sweep Checklist: Q44-S-0004

Chunk: `Q44-S-0004` (`r44`, class `S`, 101 lines, 1 function)
Target file: `qubes-gui-daemon/screen-layout-handler/watch-screen-layout-changes.c:1-101` (byte-identical in `r43` per `r43-delta.tsv` and direct diff)
Supporting context checked: `qubes-gui-daemon/screen-layout-handler/Makefile`, `qubes-gui-daemon/screen-layout-handler/qubes-screen-layout-watches.desktop`, `qubes-gui-daemon/Makefile`, `qubes-gui-daemon/rpm_spec/gui-daemon.spec.in`, `qubes-gui-daemon/gui-daemon/xside.c` (`XSendEvent` sites at lines 3001, 3150, 3726, 3734), `qubes-core-qrexec/daemon/qrexec-client.c`, `/srv/lanes/qubeswave/history.tsv`, `/srv/lanes/qubeswave/ref/tracker/`, and `qubesidx.py`.

## a. C memory & integer safety
- **Checked:**
  - `watch-screen-layout-changes.c:15-27`: `argc < 2` check guarantees `argv[1]` is non-NULL and `&argv[1]` is NULL-terminated before `execvp()`. `argv[0]` at line 25 would only be NULL if a local caller invoked `execve` with `argc == 0` (prevented by Linux >= 5.18 and impossible via XDG autostart; glibc handles NULL in `%s`).
  - `watch-screen-layout-changes.c:20-21,45,78`: `xrr_event_base` and `xrr_error_base` are zero-initialized and populated by `XRRQueryExtension()`. `xrr_event_base + RRScreenChangeNotify` (`RRScreenChangeNotify == 0`) cannot overflow or truncate.
  - `watch-screen-layout-changes.c:25,33,37,41,46,64,83,88,91`: all `fprintf`/`err`/`errx`/`warn` calls use literal format strings; no format-string surface.
  - `watch-screen-layout-changes.c:55-60`: `fd_set in_fds` is zeroed via `FD_ZERO`, and both `sigfd` and `x11_fd` are checked via `assert(fd >= 0 && fd < FD_SETSIZE)` before `FD_SET`. Note: using `assert()` rather than an explicit runtime `if` check would elide bounds checks if built with `-DNDEBUG` (Qubes RPM `%{?set_build_flags}` does not set `-DNDEBUG`, and this daemon opens only 2 FDs, typically 3 and 4).
  - No heap allocations (`malloc`/`free`), no buffer copies, no pointer arithmetic, and no uninitialized stack structs transmitted across trust boundaries.
- **Found:** Clean (no memory or integer safety security defects).

## b. Shared memory & double-fetch
- **Checked:**
  - `watch-screen-layout-changes.c:1-101`: no vchan, Xen grant tables/rings, X11 MIT-SHM, QubesDB, or XenStore usage. Communicates solely with the local dom0/GuiVM X11 server via `XOpenDisplay(NULL)` (`watch-screen-layout-changes.c:39`).
- **Found:** Clean (no shared memory or double-fetch surface).

## c. Path, filename & filesystem safety
- **Checked:**
  - `watch-screen-layout-changes.c:1-101`: performs no direct filesystem `open`/`stat`/`unlink`/temp-file operations.
  - `watch-screen-layout-changes.c:87`: `execvp(argv[1], &argv[1])` resolves `qvm-start-gui` (from `qubes-screen-layout-watches.desktop:5`) through the dom0/GuiVM desktop session's `PATH`.
  - `qubes-gui-daemon/Makefile:79-80` and `rpm_spec/gui-daemon.spec.in:178,181`: installed as ordinary unprivileged binary `/usr/libexec/qubes/watch-screen-layout-changes` (`root:root`, `0755`, NOT setuid/setgid) and `/etc/xdg/autostart/qubes-screen-layout-watches.desktop` (`0644`).
- **Found:** Clean (no guest-controlled path, filename, or filesystem surface).

## d. Protocol framing & escaping
- **Checked:**
  - `watch-screen-layout-changes.c:39-80`: X11 wire protocol is parsed by `libX11`/`libXrandr` over the trusted local dom0/GuiVM X server socket. Events are drained via `while (XPending(d))` -> `XNextEvent(d, &ev)` -> `XRRUpdateConfiguration(&ev)`, checking `ev.type == xrr_event_base + RRScreenChangeNotify` (line 78).
  - `watch-screen-layout-changes.c:78`: `ev.xany.send_event` is not checked, so a local dom0/GuiVM X11 client calling `XSendEvent` to `root_win` could synthesize the event. Verified across all of `qubes-gui-daemon` (`gui-daemon/xside.c:3001,3150,3726,3734`) that `qubes-guid` only ever calls `XSendEvent` with `ClientMessage` and has no `XRR*` calls outside `watch-screen-layout-changes.c`; untrusted qubes have no direct access to dom0's X server and cannot inject `RRScreenChangeNotify`.
  - No escaping, regex, glob, XML, or desktop-file generation occurs here.
- **Found:** Clean (no untrusted protocol framing or injection surface).

## e. Command & option injection (Shell/C/Python)
- **Checked:**
  - `watch-screen-layout-changes.c:84-88`: invokes `execvp(argv[1], &argv[1])` directly without a shell (no `system()`, `popen()`, word splitting, or globbing).
  - `qubes-screen-layout-watches.desktop:5`: fixed invocation `Exec=/usr/libexec/qubes/watch-screen-layout-changes qvm-start-gui --notify-monitor-layout --all`.
  - No untrusted qube controls `argv` or environment variables (`DISPLAY`, `XAUTHORITY`, `PATH`, `LD_*`).
- **Found:** Clean (no command, option, or environment injection across any trust boundary).

## f. Policy, authorization & state machine
- **Checked:**
  - `watch-screen-layout-changes.c:15-101` and `rpm_spec/gui-daemon.spec.in:171,181`: runs as the unprivileged dom0/GuiVM desktop user; no privilege boundary escalation (not setuid/setgid).
  - Performs no qrexec policy evaluation, `qubesd` admin authorization, or DispVM/qube state tracking.
  - Event loop (`watch-screen-layout-changes.c:52-98`) cleanly exits on `SIGTERM` via `signalfd` (`lines 67-70, 99-100`).
- **Found:** Clean (no policy, authorization, or cross-boundary state-machine defect).

## g. Network & firewall
- **Checked:**
  - `watch-screen-layout-changes.c:1-101`: no sockets/networking/firewall/conntrack/DNS/proxy code. `XOpenDisplay(NULL)` connects to local dom0/GuiVM display only.
- **Found:** Clean (no network or firewall surface).

## h. Error paths & resource exhaustion
- **Checked:**
  - `watch-screen-layout-changes.c:35`: `sigfd` uses `SFD_CLOEXEC`, preventing leak across `execvp`.
  - `watch-screen-layout-changes.c:86`: child closes `x11_fd` before `execvp`, preventing X11 socket FD leak to child.
  - `watch-screen-layout-changes.c:73-80`: `while (XPending(d))` coalesces all queued RandR events in a single `select()` wakeup into one `fork()`.
  - `watch-screen-layout-changes.c:90-92`: `fork()` failure logs `warn("fork")` and continues the loop instead of terminating.
  - **Dom0-local reliability bugs noted (NOT cross-boundary security defects; no untrusted trigger):**
    1. **Inherited `SIGCHLD = SIG_IGN` and blocked `SIGTERM` across `fork`/`execvp` (`watch-screen-layout-changes.c:29-33,84-88`):** the child branch (`case 0:`) calls `execvp(argv[1], &argv[1])` without resetting `SIGCHLD` to `SIG_DFL` and without unblocking `SIGTERM`. On Linux both survive `execve(2)`: `qvm-start-gui --notify-monitor-layout --all` and its descendants (`xrandr`, `qrexec-client`) ignore `SIGTERM`, and kernel auto-reaping under `SIGCHLD = SIG_IGN` causes `waitpid()` to fail with `ECHILD` (which CPython's `subprocess.Popen._try_wait` maps to return code `0`, masking child failures).
    2. **Unhandled `EINTR` in `select()` (`watch-screen-layout-changes.c:62-65`):** if any unblocked signal interrupts `select()`, it treats `errno == EINTR` as fatal, closes the display, and exits (`err(1, "select")`), stopping monitor-layout notifications for the rest of the desktop session.
    3. **Minor code/build hygiene (dom0-local):** `err(1, "exec")` at line 88 calls `exit(1)` rather than `_exit(1)` in the `fork()` child on exec failure; `select(FD_SETSIZE, ...)` at line 62 passes `1024` instead of `(sigfd > x11_fd ? sigfd : x11_fd) + 1`; no rate/concurrency limit on `fork()` across separate `select()` wakeups (only triggered by trusted local RandR changes); `signal(SIGCHLD, SIG_IGN)` return value at line 29 is unchecked; `screen-layout-handler/Makefile` omits `-Wall -Wextra -Werror` and top-level `qubes-gui-daemon/Makefile:clean` does not clean `screen-layout-handler/`.
- **Found:** Clean for cross-boundary security; 2 clear dom0-local reliability bugs documented above.

## i. Historical QSB & duplicate check
- **Checked:**
  - `/srv/lanes/qubeswave/history.tsv`: searched all `qubes-gui-daemon` QSBs (`QSB-001`, `010`, `011`, `013`, `026`, `034`, `039`, `072`, `073`, `127`, `128`, `132`), advisories, audits, and open/merged PRs (`#190`–`#201`, `#11316`, `#11326`), plus keyword searches for `screen-layout`, `monitor-layout`, `watch-screen`, `randr`, `xrandr`. None involve `watch-screen-layout-changes.c` or `screen-layout-handler/`.
  - `/srv/lanes/qubeswave/ref/tracker/`: prior phase-1 audit (`audit/phase1/gui-daemon.md:135`) already recorded the same non-security observation (`watch-screen-layout-changes.c`: blocked `SIGTERM` and ignored `SIGCHLD` at lines 29-32 inherited by the exec'd helper at line 87) under "Checked and sound, plus notes that are not findings".
  - `qubesidx.py similar` and `qubesidx.py query` on `r44`: checked related signal/fork/exec functions (`qubes-core-qrexec/daemon/qrexec-daemon.c:1287-1304,1627-1630`, `qubes-core-qrexec/libqrexec/exec.c:249-300`); no unpatched cross-boundary sibling variants traced from this chunk.
- **Found:** Clean (no missed QSB variants or open cross-boundary security findings).

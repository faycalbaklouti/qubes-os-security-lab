No leads

## Why Each Bug-Class Sweep Came Back Clean

`qubes-gui-daemon/screen-layout-handler/watch-screen-layout-changes.c:1-101` (identical in `r43` and `r44`) is a 101-line unprivileged dom0/GuiVM desktop helper installed at `/usr/libexec/qubes/watch-screen-layout-changes` and launched by `/etc/xdg/autostart/qubes-screen-layout-watches.desktop` with static arguments (`qvm-start-gui --notify-monitor-layout --all`). It connects solely to the local dom0/GuiVM X11 server (`XOpenDisplay(NULL)`), listens for `RRScreenChangeNotify` on `DefaultRootWindow(d)` and `SIGTERM` on `signalfd`, and spawns its fixed command on screen-layout changes. Untrusted qubes (AppVMs, DispVMs, TemplateVMs, stub domains, NetVMs, USBVMs under default policy, or peer qubes) cannot supply `argv`, environment variables, signals, or XRandR events to it (`qubes-guid` in `gui-daemon/xside.c` has no `XRR*` calls and only sends `ClientMessage` in its four `XSendEvent` calls at lines 3001, 3150, 3726, and 3734).

- **a. C memory & integer safety:** Clean. `argc < 2` is checked (line 24), all format strings are literals, `xrr_event_base + RRScreenChangeNotify` cannot overflow, `fd_set` bounds are asserted `< FD_SETSIZE` (lines 56-57) in a 2-FD process, and there is no heap allocation, buffer copy, or cross-domain data serialization.
- **b. Shared memory & double-fetch:** Clean. No vchan, Xen grants, MIT-SHM, QubesDB, or XenStore access.
- **c. Path, filename & filesystem safety:** Clean. No direct file operations; binary is non-setuid (`0755`, `root:root`) and `execvp` uses only the trusted dom0/GuiVM session `PATH` and static `.desktop` `argv`.
- **d. Protocol framing & escaping:** Clean. Only trusted local Xorg events are read via `libX11`/`libXrandr`; guests cannot inject `RRScreenChangeNotify` into dom0's X server.
- **e. Command & option injection:** Clean. Uses `execvp(argv[1], &argv[1])` directly without a shell and with static arguments from the root-owned autostart `.desktop` entry.
- **f. Policy, authorization & state machine:** Clean. No privilege elevation, qrexec policy evaluation, or cross-qube authorization logic.
- **g. Network & firewall:** Clean. No network or firewall code.
- **h. Error paths & resource exhaustion:** Clean for cross-boundary security (`sigfd` uses `SFD_CLOEXEC`, child closes `x11_fd` before `execvp`, `XPending` coalesces bursts, `fork` errors are non-fatal). Two dom0-local functional/reliability bugs (no untrusted trigger, therefore not security leads) were confirmed:
  1. `watch-screen-layout-changes.c:29-33,84-88` leaves `SIGCHLD` set to `SIG_IGN` and `SIGTERM` blocked across `fork()`/`execvp()`, so `qvm-start-gui --notify-monitor-layout --all` and its subprocesses ignore `SIGTERM` and have child exit statuses masked (`ECHILD` -> `0` in CPython `subprocess.Popen._try_wait`).
  2. `watch-screen-layout-changes.c:62-65` treats `select()` returning `-1` with `errno == EINTR` as fatal (`err(1, "select")`), terminating the watcher on an interrupting signal instead of retrying.
- **i. Historical QSB & duplicate check:** Clean. No historical QSB, advisory, or PR in `history.tsv` covers `watch-screen-layout-changes.c`; the inherited `SIGCHLD`/`SIGTERM` note matches the existing non-finding entry in `ref/tracker/audit/phase1/gui-daemon.md:135`.

# Security Audit Findings — Q43-D-0008

Chunk: `Q43-D-0008` | tree `r43` | `qubes-gui-daemon/gui-daemon/xside.c:4462-5157`

## LEAD Q43-D-0008-01 | qubes-gui-daemon/gui-daemon/xside.c:4886 | Guest-triggered vchan EOF leaves `ghandles.vchan` dangling, causing double-free / use-after-free via `atexit(vchan_close)` and `restart_guid()`

### Trust boundary & call chain
- **Boundary:** `guest -> GuiVM/dom0` (compromised AppVM/DispVM/TemplateVM or stubdom GUI agent attacking its dom0/GuiVM `qubes-guid` process).
- **Call chain:**
  1. `main()` (`qubes-gui-daemon/gui-daemon/xside.c:5067, 5072`) initializes `ghandles.vchan = libvchan_client_init(ghandles.domid, 6000)` and registers `atexit(vchan_close)`.
  2. `main()` (`xside.c:5124`) registers `vchan_register_at_eof(restart_guid)`.
  3. During normal execution, either the main loop (`xside.c:5151, 5153`) or any partial-message read in `read_data()` (`gui-common/txrx-vchan.c:100`, reached from `get_protocol_version` `xside.c:4199`, `handle_message` `xside.c:4030`, or any `read_struct`/`read_data` call) invokes `wait_for_vchan_or_argfd_once(ghandles.vchan, ...)`.
  4. The untrusted guest closes vchan port 6000 (EOF).
  5. `wait_for_vchan_or_argfd_once()` (`gui-common/txrx-vchan.c:125-133`) sees `!libvchan_is_open(vchan)`, immediately calls `libvchan_close(vchan)` (`txrx-vchan.c:127`) — freeing `ctrl` (`ghandles.vchan`) and its `xenvchan`/`xc_handle` (`qubes-core-vchan-xen/vchan/io.c:204-227`) without clearing `ghandles.vchan` — and then calls `vchan_at_eof()`, which is `restart_guid()` (`xside.c:4921`).
  6. **Path A (X11 error during `cleanup()` -> `atexit(vchan_close)` double-free):** `restart_guid()` calls `cleanup()` (`xside.c:4922`), which calls `XCloseDisplay(ghandles.display)` (`xside.c:4915`). `XCloseDisplay()` flushes pending X11 requests synchronously. Because `MAKE_X11_ERRORS_FATAL` is defined (`xside.h:61`), any non-ignored X11 error (or X11 IO error) invokes `x11_error_handler()` (`xside.c:250, 276`) or `x11_io_error_handler()` (`xside.c:285, 290`), calling `exit(1)`. `exit(1)` executes `atexit` handlers in LIFO order (`print_backtrace` -> `unset_alive_flag` -> `vchan_close`), calling `libvchan_close(ghandles.vchan)` (`xside.c:4888`) on the already-freed `libvchan_t *` pointer.
  7. **Path B (`execv` failure -> return into `wait_for_vchan_or_argfd_once` -> UAF + double-free):** If `execv("/usr/bin/qubes-guid", restart_argv)` (`xside.c:4923`) fails (for example `ENOENT`/`ETXTBSY`/`ENOMEM` during a package update or under memory/FD pressure), `restart_guid()` logs `perror("execv")` (`4924`) and returns (`4925`) instead of calling `_exit(1)`. Control returns to `wait_for_vchan_or_argfd_once()` (`txrx-vchan.c:130`, returning `-1`) and then:
     - if entered from `read_data()` (`txrx-vchan.c:100`), the `while (!libvchan_data_ready(vchan))` loop immediately dereferences the freed `vchan` (`vchan->xenvchan`), then calls `libvchan_read(vchan, ...)` -> `handle_vchan_error` -> `exit()` -> `atexit(vchan_close)` -> second `libvchan_close(ghandles.vchan)`;
     - if entered from `main()` (`xside.c:5151, 5153`), the next loop iteration calls `XPending(ghandles.display)` on the closed `Display *` (`xside.c:5138`) and `libvchan_data_ready(ghandles.vchan)` on the freed `libvchan_t *` (`xside.c:5142`).
  8. **Path C (no `vchan_at_eof` callback):** In any caller of `wait_for_vchan_or_argfd_once()` that registers `atexit(vchan_close)` before `vchan_register_at_eof()`, `txrx-vchan.c:127` calls `libvchan_close(vchan)` and line `132` calls `exit(0)`, which again invokes `atexit(vchan_close)` on the freed pointer. (In `xside.c`, `vchan_register_at_eof(restart_guid)` at `5124` runs before `get_protocol_version` at `5126`, so Path C is prevented in normal `xside.c` execution, leaving Paths A and B.)

### Vulnerable code (verbatim)
`qubes-gui-daemon/gui-daemon/xside.c:4886-4889, 4913-4925, 5067-5072, 5124`:
```c
static void vchan_close()
{
    libvchan_close(ghandles.vchan);
}
```
```c
static void cleanup() {
    XFree(ghandles.hostname.value);
    XCloseDisplay(ghandles.display);
    unset_alive_flag();
    close(ghandles.inter_appviewer_lock_fd);
}

static char** restart_argv;
static void restart_guid() {
    cleanup();
    execv("/usr/bin/qubes-guid", restart_argv);
    perror("execv");
}
```
```c
    ghandles.vchan = libvchan_client_init(ghandles.domid, 6000);
    if (!ghandles.vchan) {
        fprintf(stderr, "Failed to connect to gui-agent\n");
        exit(1);
    }
    atexit(vchan_close);
```
```c
    vchan_register_at_eof(restart_guid);
```

`qubes-gui-daemon/gui-common/txrx-vchan.c:125-133`:
```c
    if (!libvchan_is_open(vchan)) {
        fprintf(stderr, "libvchan_is_eof\n");
        libvchan_close(vchan);
        if (vchan_at_eof != NULL) {
            vchan_at_eof();
            return -1;
        } else
            exit(0);
    }
```

### Attacker control & impact
- **What the attacker controls:** The guest controls when vchan port 6000 hits EOF (disconnecting after queuing a GUI message that induces a pending non-ignored X11 error — e.g., an invalid X11 operation flushed by `XCloseDisplay` — or disconnecting right after sending a partial message header/payload so `read_data()` is inside `wait_for_vchan_or_argfd_once()`).
- **What goes wrong:** `ghandles.vchan` is freed inside `libvchan_close()` (`txrx-vchan.c:127`) while still stored in the global `ghandles.vchan` and registered for `atexit(vchan_close)`. Inside `libvchan_close()` (`qubes-core-vchan-xen/vchan/io.c:207-226`), the second call reads `ctrl->xenvchan`, `ctrl->xs`, `ctrl->xc_handle` from freed heap memory (potentially reallocated by Xlib during `XCloseDisplay()`), passes stale pointers to `libxenvchan_close()`, `xs_close()`, `xc_interface_close()`, and calls `free(ctrl)` twice. On Path B (`execv` failure), `qubes-guid` continues running with freed `ghandles.vchan` and closed `ghandles.display`.
- **Preconditions under Qubes OS defaults:** Default `qubes-guid` runs per VM in dom0/GuiVM with `MAKE_X11_ERRORS_FATAL` enabled (`xside.h:61`). Path A requires a pending non-ignored X11 error or X11 IO error to be flushed during `XCloseDisplay()` right after guest vchan EOF (unverified whether a guest message can reliably leave an unflushed fatal X11 error queued right before EOF without hitting `x11_error_handler` earlier). Path B requires `execv("/usr/bin/qubes-guid", ...)` to fail (e.g., temporary binary absence/upgrade or resource exhaustion).
- **Recommended fix direction:** Null `ghandles.vchan` when closing (e.g., have `vchan_close()` check `if (ghandles.vchan)` and clear it, and have `wait_for_vchan_or_argfd_once` either let `vchan_at_eof` close `ghandles.vchan` or clear the caller's pointer), and call `_exit(1)` after `perror("execv")` in `restart_guid()`.

### Decisive verification observation
- Under an ASan/UBSan build of `qubes-guid` (or a source-bound harness linking `xside.c`, `txrx-vchan.c`, and real `libvchan_close`), trigger vchan EOF while either (a) `XCloseDisplay()` invokes `x11_error_handler` -> `exit(1)`, or (b) `execv` returns `-1` (`ENOENT`). Observe ASan `heap-use-after-free` / `attempting double-free` in `libvchan_close` via `vchan_close` (`xside.c:4888`) and/or `libvchan_data_ready` (`txrx-vchan.c:99`).

### Duplicate, r44, and cross-repo variant checks
- **Duplicate check (`history.tsv` and `ref/tracker/`):**
  - `audit/phase1/gui-daemon.md:134` mentioned "`restart_guid()` returns after a failed `execv` (5112-5113)" in passing under "Trusted input only", without filing an issue/PR and without identifying the `txrx-vchan.c:127` -> `atexit(vchan_close)` double-free / `libvchan_t` UAF on guest EOF.
  - Not in `history.tsv`, not in any QSB, advisory, or open/closed PR/issue. **New lead** (partially noted as a 1-line side note for `execv` return only in phase-1 notes).
- **`r44` tree check:** **Present verbatim in `r44`** (`qubes-gui-daemon/gui-daemon/xside.c:5175-5178, 5202-5214, 5361, 5413` and `gui-common/txrx-vchan.c:125-133`).
- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r43:qubes-gui-daemon/gui-daemon/xside.c:vchan_close -k 10`: checked `qubes-core-vchan-xen/vchan/io.c:libvchan_close` (204-227; does not guard `ctrl == NULL` in `r43`, fixed in tracker patch `11327b`), `qubes-core-qrexec/daemon/qrexec-daemon.c:handle_vchan_error` (182-186), `qrexec-agent.c:handle_vchan_error` (365-369), `qrexec-fork-server.c:handle_vchan_error` (63-67) — none register `atexit(vchan_close)`.
  - `qubesidx.py similar r43:qubes-gui-daemon/gui-daemon/xside.c:restart_guid -k 10`: checked `qubes-core-qrexec/daemon/qrexec-daemon.c:handle_agent_restart` (1601-1671) — cleanly sets `vchan = NULL;` immediately after `libvchan_close(vchan);` at line `1610-1611` and reconnects in-process without `atexit(vchan_close)` or `execv`. Clean.
  - `qubesidx.py query --tree all "atexit libvchan_close double free vchan eof callback restart execv" -k 12`: checked all `atexit()` registrations across `r43` (`xside.c:5072,5083,5097`, `qrexec-daemon.c:432,1305`, `vm-file-editor.c:141`). Only `qubes-gui-daemon` registers `atexit(vchan_close)` alongside `txrx-vchan.c`'s `libvchan_close(vchan)`.

### Confidence
- **Medium** — the double-free/UAF mechanism in `vchan_close()` / `txrx-vchan.c` / `restart_guid()` is 100% deterministic in source code on both Path A (`XCloseDisplay` -> X11 error -> `exit(1)`) and Path B (`execv` failure), and is reachable from a guest vchan EOF, though practical triggerability under Qubes OS defaults depends on inducing either an unflushed non-ignored X11 error during `XCloseDisplay()` or an `execv` failure.

---

## LEAD Q43-D-0008-02 | qubes-gui-daemon/gui-daemon/xside.c:5067 | Setuid-root `qubes-guid` performs guest-facing `libvchan_client_init()` under `EUID == 0`, and unthrottled `restart_guid()` lets an untrusted guest repeatedly re-enter the `EUID == 0` startup path and fork dom0 helpers

### Trust boundary & call chain
- **Boundary:** `guest -> dom0/GuiVM` (untrusted AppVM/DispVM/TemplateVM or stubdom attacking dom0 or `sys-gui` through repeated vchan port 6000 disconnect/reconnect cycles and guest-writable XenStore/vchan handshake data).
- **Call chain:**
  1. `/usr/bin/qubes-guid` is packaged setuid-root (`%attr(4750,root,qubes)` in `rpm_spec/gui-daemon.spec.in:173`, `chmod 4750` in `debian/qubes-gui-daemon.postinst:10`).
  2. In `main()` (`xside.c:4941-5081`), `qubes-guid` executes as `EUID == 0` through `parse_config()` (`4945`), `parse_cmdline()` (`4947`), `get_boot_lock()` (`4948`), `shm.id` `open`/`mmap` (`4985-4995`), log file `rename`/`open` without `O_NOFOLLOW` (`5033-5040`), `mkghandles()` (`5063`: `XOpenDisplay`, `parse_cmdline_prop`, `load_png`), and **`ghandles.vchan = libvchan_client_init(ghandles.domid, 6000)` (`5067`)**.
  3. Only *after* `libvchan_client_init()` returns does `main()` drop privileges via `setgid(getgid())` and `setuid(getuid())` (`xside.c:5074-5081`).
  4. Inside `libvchan_client_init()` (`qubes-core-vchan-xen/vchan/init.c:248-282`), `qubes-guid` parses guest-writable XenStore nodes `/local/domain/<domid>/data/vchan/<local_domid>/6000/{ring-ref,event-channel}` and runs `libxenvchan_client_init()` (opening/mapping guest grant refs and binding guest event channels) while **`EUID == 0`**.
  5. At `xside.c:5124`, `main()` registers `vchan_register_at_eof(restart_guid)`. Whenever the untrusted guest closes vchan port 6000, `wait_for_vchan_or_argfd_once()` (`gui-common/txrx-vchan.c:129`) invokes `restart_guid()` (`xside.c:4921`), which calls `execv("/usr/bin/qubes-guid", restart_argv)` (`xside.c:4923`) with zero delay or backoff.
  6. Because `/usr/bin/qubes-guid` is setuid-root, every guest-triggered `execv()` re-elevates `EUID` back to `0` (`root`), re-executes the entire privileged initialization (`parse_config`, `get_boot_lock`, `mmap`, `mkghandles`, `libvchan_client_init` as `EUID == 0`), drops root, and then runs `system("/usr/bin/qubesdb-write -d <vmname> /qubes-keyboard \"`/usr/bin/setxkbmap -print`\"")` (`xside.c:5110-5115`) — spawning `/bin/sh`, `setxkbmap`, and `qubesdb-write` in dom0 on every cycle.

### Vulnerable code (verbatim)
`qubes-gui-daemon/gui-daemon/xside.c:4921-4925, 5063-5081, 5108-5124`:
```c
static char** restart_argv;
static void restart_guid() {
    cleanup();
    execv("/usr/bin/qubes-guid", restart_argv);
    perror("execv");
}
```
```c
    mkghandles(&ghandles);
    XSetErrorHandler(x11_error_handler);
    default_x11_io_error_handler = XSetIOErrorHandler(x11_io_error_handler);
    double_buffer_init();
    ghandles.vchan = libvchan_client_init(ghandles.domid, 6000);
    if (!ghandles.vchan) {
        fprintf(stderr, "Failed to connect to gui-agent\n");
        exit(1);
    }
    atexit(vchan_close);
    /* drop root privileges */
    if (setgid(getgid()) < 0) {
        perror("setgid()");
        exit(1);
    }
    if (setuid(getuid()) < 0) {
        perror("setuid()");
        exit(1);
    }
```
```c
    if (access(QUBES_RELEASE, F_OK) != -1) {
        /* cast return value to unsigned, so (unsigned)-1 > sizeof(cmd_tmp) */
        if ((unsigned)snprintf(cmd_tmp, sizeof(cmd_tmp), "/usr/bin/qubesdb-write -d %s "
                 "/qubes-keyboard \"`/usr/bin/setxkbmap -print`\"",
                 ghandles.vmname) < sizeof(cmd_tmp)) {
            /* intentionally ignore return value - don't fail gui-daemon if only
             * keyboard layout fails */
            ignore_result(system(cmd_tmp));
        }
        ghandles.in_dom0 = true;
    } else if (errno != ENOENT) {
        perror("cannot determine if " QUBES_RELEASE " exists");
        exit(1);
    } else {
        ghandles.in_dom0 = false;
    }
    vchan_register_at_eof(restart_guid);
```

### Attacker control & impact
- **What the attacker controls:** Any untrusted guest with a GUI daemon can repeatedly create and tear down vchan server port 6000 (and control its XenStore `ring-ref`/`event-channel` values read during `libvchan_client_init`).
- **What goes wrong:**
  1. **Guest-facing code under `EUID == 0`:** `libvchan_client_init()` parses guest-controlled XenStore values and maps guest grants while `EUID == 0` (the setuid bit is only needed because `/dev/xen/*` and `/var/log/qubes` permissions historically required root; once descriptors are acquired, running `libvchan_client_init` and Xlib/libpng/libconfig as root unnecessarily expands the privileged attack surface in dom0 and `sys-gui`).
  2. **Unthrottled guest-driven dom0 process/X11/QubesDB churn (cross-boundary resource exhaustion):** Because `restart_guid()` has no rate limiting or backoff, a compromised guest in a tight loop of open-vchan -> immediately close-vchan forces dom0/GuiVM to continuously `execv` setuid-root `qubes-guid`, open and close Xorg connections (allocating `XC_num_glyphs` cursors and parsing PNG icons), run `libvchan_client_init` under `EUID == 0`, and spawn `/bin/sh` + `/usr/bin/setxkbmap` + `/usr/bin/qubesdb-write` per iteration — consuming dom0 CPU, PID churn, Xorg server time, and QubesDB traffic affecting other qubes' responsiveness.
- **Preconditions under Qubes OS defaults:** Active by default for every GUI-enabled qube in Qubes OS 4.3 (and `r44`). No special configuration or user interaction required. Note: no standalone memory-corruption primitive inside `libvchan_client_init` is claimed here (it is a privilege-boundary / hardening + cross-boundary DoS lead).

### Decisive verification observation
- From a test qube, rapidly cycle a vchan server on port 6000 (accept/close in a loop) while monitoring dom0/GuiVM process creation (`execsnoop`/auditd), `qubes-guid` PID/EUID transitions, Xorg CPU, and `setxkbmap`/`qubesdb-write` invocations. Observe unbounded per-second setuid-root `qubes-guid` `execv` + `sh`/`setxkbmap`/`qubesdb-write` forks driven solely by the guest, and confirm `libvchan_client_init()` executes with `EUID == 0`.

### Duplicate, r44, and cross-repo variant checks
- **Duplicate check (`history.tsv` and `ref/tracker/`):**
  - **Partially reported:** Tracker advisory `27-LOW-LOCAL-qubes-guid-setuid-heap-overflow.md` already documented the local pre-privilege-drop `EUID == 0` surface in `main()` (`parse_config`, log rotation without `O_NOFOLLOW`, `mkghandles`, `libvchan_client_init`) and recommended dropping root earlier. Tracker advisory `18-MEDIUM-qubesdb-dom0-stack-aslr-leak.md` cited `restart_guid()` -> `qubesdb-write` as a guest-triggered way to force fresh QubesDB frames.
  - **New aspect:** Neither advisory/issue evaluated the **unthrottled guest-driven setuid-root `execv` + `sh`/`setxkbmap`/`qubesdb-write` fork/Xorg CPU storm** in `restart_guid()` (`xside.c:4921-4925`), and no upstream issue/PR exists for either throttling `restart_guid()` or narrowing the `EUID == 0` window.
- **`r44` tree check:** **Present verbatim in `r44`** (`qubes-gui-daemon/gui-daemon/xside.c:5210-5214, 5352-5413`).
- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py query --tree all "setuid setgid drop root privileges before connecting vchan open file" -k 12` and grep across `r43`:
    - `qubes-core-qrexec/daemon/qrexec-daemon.c:395-422`: also calls `libvchan_client_init()` *and* `handle_agent_hello()` before `setgid`/`setuid` (`415-422`), though `qrexec-daemon` is not setuid-root (it is started by `qubesd` / `qrexec` service) and `handle_agent_restart()` (`1601-1671`) reconnects in-process after privileges are already dropped (no setuid `execv`).
    - `qubes-gui-daemon/pulse/pacat-simple-vchan.c:1255-1274`: calls `libvchan_client_init_async()` before `setgid`/`setuid` (not setuid-root; `%files -n qubes-audio-daemon` installs `pacat-simple-vchan` without setuid).
    - `qubes-core-agent-linux/qubes-rpc/qfile-unpacker.c:25-47`: calls `setgid` + `initgroups` + `setfsuid` properly before unpacking.

### Confidence
- **Medium** — the unthrottled guest-driven `restart_guid()` -> setuid-root `execv` + `system("qubesdb-write ... setxkbmap ...")` loop and `EUID == 0` `libvchan_client_init()` are directly visible in source under Qubes OS defaults, though the security impact is cross-boundary DoS / defense-in-depth hardening rather than direct code execution (and the local `EUID == 0` startup window overlaps with existing tracker advisory 27).

# Security Audit Findings: Chunk `Q44-G-0013`

## LEAD Q44-G-0013-01 | qubes-gui-daemon/gui-daemon/xside.c:5175 | Guest-triggerable Use-After-Free and multi-object Double-Free of `ghandles.vchan` via `cleanup()` -> `XCloseDisplay()` -> `x11_error_handler()` -> `atexit(vchan_close)` on vchan EOF (and UAF on failed `execv` in `restart_guid()`)

- **Trust boundary**: `guest -> dom0` and `guest -> GuiVM` (any compromised AppVM, DispVM, TemplateVM, or HVM stubdomain attacking its `dom0` or `GuiVM` `qubes-guid` daemon over vchan port 6000).
- **Call chain**:
  1. `qubes-gui-daemon/gui-daemon/xside.c:5353` (`main`): registers `XSetErrorHandler(x11_error_handler)` where `x11_error_handler()` (`xside.c:250-280`) calls `exit(1)` (`xside.c:277`) under `#define MAKE_X11_ERRORS_FATAL` (`qubes-gui-daemon/gui-daemon/xside.h:61`) on any non-allowlisted X11 error.
  2. `qubes-gui-daemon/gui-daemon/xside.c:5356,5361` (`main`): initializes `ghandles.vchan = libvchan_client_init(ghandles.domid, 6000)` and registers `atexit(vchan_close)`.
  3. `qubes-gui-daemon/gui-daemon/xside.c:5413` (`main`): registers `vchan_register_at_eof(restart_guid)`.
  4. `qubes-gui-daemon/gui-daemon/xside.c:5430-5433` (`main`) -> `handle_message()` (`xside.c:4323`) -> `handle_create()` (`xside.c:3266-3288`) -> `mkwindow()` (`xside.c:372-379`): guest sends `MSG_CREATE` with `width = 0` or `height = 0` (`override_redirect = 0`), which passes `VERIFY((int) untrusted_crt.width >= 0 && (int) untrusted_crt.height >= 0)` (`xside.c:3268-3269`, using `>= 0` instead of `> 0`) and queues an illegal `XCreateWindow(..., 0, 0, ...)` without syncing, producing a pending X11 `BadValue` error on opcode `X_CreateWindow` (not in `x11_error_handler`'s ignore list).
  5. Guest closes its vchan server (or sends a truncated second message header such as `MSG_WMNAME` + EOF so `read_data()` at `gui-common/txrx-vchan.c:100` calls `wait_for_vchan_or_argfd_once(vchan, -1, 1000)` without polling X11, or directly reaches `main()` `xside.c:5440,5442` -> `wait_for_vchan_or_argfd_once(ghandles.vchan, xfd, ...)`).
  6. `qubes-gui-daemon/gui-common/txrx-vchan.c:125-130` (`wait_for_vchan_or_argfd_once`): checks `!libvchan_is_open(vchan)` BEFORE returning X11 events, calls `libvchan_close(vchan)` (`txrx-vchan.c:127`) -> `qubes-core-vchan-xen/vchan/io.c:409-436` (which frees `ctrl->xenvchan`, `ctrl->xs`, `ctrl->death_xs`, `ctrl->xc_handle`, and `free(ctrl)` WITHOUT clearing `ctrl`'s fields or `ghandles.vchan`), and then calls `vchan_at_eof()` = `restart_guid()` (`xside.c:5210`).
  7. `qubes-gui-daemon/gui-daemon/xside.c:5210-5214` (`restart_guid`) -> `cleanup()` (`xside.c:5202-5207`): calls `XFree(ghandles.hostname.value)` (`xside.c:5203`) and `XCloseDisplay(ghandles.display)` (`xside.c:5204`).
  8. `libX11` `XCloseDisplay()` unconditionally calls `XSync(dpy, 1)` (verified in system `libX11.so.6` disassembly at `<XCloseDisplay@@Base>+0x7b`), which receives the `BadValue` error and invokes `_XError()` -> `(*_XErrorFunction)()` (`_XError` does NOT check `XlibDisplayClosing`) -> `x11_error_handler()` (`xside.c:250`) -> `dummy_handler()` (`gui-common/error.c:30-93`, invoking `XGetErrorText` and `XGetErrorDatabaseText`) -> `exit(1)` (`xside.c:277`).
  9. `exit(1)` runs `atexit` handlers in LIFO order: `print_backtrace()` (`xside.c:4410`, calling `backtrace_symbols()`/`malloc()` when `log_level > 1`), `unset_alive_flag()` (`xside.c:4392`), and **`vchan_close()` (`xside.c:5175-5178`)**, which calls `libvchan_close(ghandles.vchan)` a second time on the already-freed `libvchan_t *`.
  10. Secondary path in the same functions: if `execv("/usr/bin/qubes-guid", restart_argv)` fails (`xside.c:5212`), `restart_guid()` logs `perror("execv")` and returns instead of calling `_exit(1)`. `wait_for_vchan_or_argfd_once()` returns `-1` (`txrx-vchan.c:130`), which `main()` (`xside.c:5440,5442`) and `read_data()` (`txrx-vchan.c:100`) ignore, immediately causing Use-After-Free on closed `ghandles.display` (`XPending`) and freed `ghandles.vchan` (`libvchan_data_ready` / `libvchan_read`) followed by the same `atexit(vchan_close)` double-free on exit.
- **Attacker control and vulnerable code**:
  An untrusted guest controls all vchan port 6000 messages (`MSG_CREATE` dimensions, subsequent partial headers) and the exact timing of vchan EOF. Vulnerable code in `qubes-gui-daemon/gui-daemon/xside.c:5175-5214`, `5361`, `5413`, `5440-5442`:
  ```c
  static void vchan_close()
  {
      libvchan_close(ghandles.vchan);
  }
  ...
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
  ...
      atexit(vchan_close);
  ...
      vchan_register_at_eof(restart_guid);
  ...
          if (ghandles.ebuf_max_delay > 0) {
              wait_for_vchan_or_argfd_once(ghandles.vchan, xfd, ghandles.ebuf_next_timeout);
          } else {
              wait_for_vchan_or_argfd_once(ghandles.vchan, xfd, VCHAN_DEFAULT_POLL_DURATION);
          }
  ```
  And in `qubes-gui-daemon/gui-common/txrx-vchan.c:125-133`:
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
  Because `txrx-vchan.c:127` frees `ghandles.vchan` (`free(ctrl)` in `qubes-core-vchan-xen/vchan/io.c:435`) without nulling `ghandles.vchan`, and `vchan_close()` unconditionally passes `ghandles.vchan` to `libvchan_close()`, the second call dereferences freed heap memory (`ctrl->xenvchan`, `ctrl->xs`, `ctrl->death_xs`, `ctrl->xc_handle`), invokes `libxenvchan_close()`, `close(ctrl->epoll_fd)`, `xs_close()`, `xc_interface_close()`, and `free(ctrl)` a second time — with heap allocations (`XGetErrorText`/`XGetErrorDatabaseText` in `dummy_handler`, and `backtrace_symbols` in `print_backtrace` when `log_level > 1`) occurring directly between the first `free(ctrl)` and the second `libvchan_close(ghandles.vchan)`.
- **Preconditions under Qubes OS defaults & unverified assumptions**:
  - Active under default Qubes OS R4.3.2 and R4.4 settings for every GUI-enabled qube (`MAKE_X11_ERRORS_FATAL` is compiled in by default at `xside.h:61`).
  - Between `handle_create()` (`xside.c:5431`) and the next `handle_message()` / `wait_for_vchan_or_argfd_once()`, `XPending(ghandles.display)` runs once (`xside.c:5426`), which flushes the request to Xorg and performs a single non-blocking read. If Xorg already processed `CreateWindow` and returned the 32-byte `BadValue` error packet before that single non-blocking read, `x11_error_handler()` exits before EOF (no double-free on that attempt). Whenever Xorg has not yet replied during that single non-blocking read, execution enters `wait_for_vchan_or_argfd_once()` (either via a partial second message in `read_data()` with `fd = -1`, or after `do/while` exits), hits `!libvchan_is_open(vchan)` first, frees `ghandles.vchan`, and triggers the UAF/double-free inside `XCloseDisplay()`. Exact race win rate and whether heap reuse yields controlled pointer corruption versus immediate glibc tcache/ASan abort have not been tested dynamically in this source-only pass.
- **Decisive observation for verification**:
  Run `qubes-guid` built with AddressSanitizer (`-fsanitize=address`) against a real X server and a test guest vchan peer that sends `MSG_CREATE(width=0, height=0, override_redirect=0)` followed immediately by a partial `MSG_WMNAME` header (12 bytes, no body) and vchan close. Observe `libvchan_is_eof`, followed by `ErrorHandler: BadValue` / `Major opcode: 1 (X_CreateWindow)` during `XCloseDisplay()`, followed by an AddressSanitizer `heap-use-after-free` / `attempting double-free` report in `libvchan_close` called from `vchan_close` (via `exit` <- `x11_error_handler` <- `_XError` <- `XSync` <- `XCloseDisplay` <- `cleanup` <- `restart_guid`), previously freed at `wait_for_vchan_or_argfd_once` (`txrx-vchan.c:127`). Under stock glibc without ASan, observe `SIGABRT` (`free(): double free detected in tcache 2` or crash inside `libxenvchan_close`/`xc_interface_close`). After fixing (setting `ghandles.vchan = NULL` and guarding `if (ghandles.vchan)` in `vchan_close()`, installing a non-exiting X11 error handler or avoiding fatal `exit()` in `cleanup()`, calling `_exit(1)` if `execv()` fails in `restart_guid()`, and rejecting `width == 0 || height == 0` in `handle_create()`), observe clean exit with zero ASan findings.
- **Duplicate check**:
  **New.** Not present in `/srv/lanes/qubeswave/history.tsv` or `/srv/lanes/qubeswave/ref/tracker/`. Prior note `ref/tracker/audit/phase1/gui-daemon.md:135` only listed `restart_guid() returns after a failed execv` as a one-line "Trusted input only" note and missed both the dangling `ghandles.vchan` / `atexit(vchan_close)` double-free and the guest-triggerable `XCloseDisplay()` -> `XSync()` -> `x11_error_handler()` -> `exit(1)` path. Prior fuzzing (`ref/tracker/work/EXP-U22/covered-clean.md:11`) explicitly stubbed out `guid_real_main`, `restart_guid`, and `vchan_close`.
- **Presence in `r43`**:
  **Yes — identical vulnerable code in `r43`**: `qubes-gui-daemon/gui-daemon/xside.c:4886-4889` (`vchan_close`), `4913-4918` (`cleanup`), `4921-4925` (`restart_guid`), `5072` (`atexit(vchan_close)`), `5124` (`vchan_register_at_eof(restart_guid)`), `3014` (`handle_create` `VERIFY >= 0`), `250` (`x11_error_handler`), and `qubes-gui-daemon/gui-common/txrx-vchan.c:125-133`.
- **Cross-repo variant check**:
  - `qubesidx.py similar r44:qubes-gui-daemon/gui-daemon/xside.c:vchan_close` and `qubesidx.py query "atexit libvchan_close vchan_at_eof close display"`:
    - `qubes-core-qrexec/daemon/qrexec-daemon.c:1602-1603, 1648-1649, 1808-1809` — **clean**: sets `vchan = NULL;` after every `libvchan_close(vchan)`, checks `if (vchan)` before closing at exit, and does not register `atexit` for vchan.
    - `qubes-core-qubesdb/daemon/db-daemon.c:316-320, 709-712` and `db-cmds.c:249-252` — **clean**: sets `d->vchan = NULL;` after every `libvchan_close(d->vchan)` and checks `if (d->vchan)`.
    - `qubes-gui-daemon/pulse/pacat-simple-vchan.c:1379-1385` — **clean for double-close**: closes `u.play_ctrl` and `u.rec_ctrl` once before `goto main` with no `atexit` handler.
    - `qubes-gui-daemon/gui-common/txrx-vchan.c:125-133` — **co-root cause**: frees `vchan` before invoking `vchan_at_eof()` (and in its `else exit(0)` branch would also double-free if any caller registered `atexit(vchan_close)` without registering `vchan_at_eof`).
- **Confidence**: **high** — every step of the code path, including `XCloseDisplay()` -> `XSync(dpy, 1)` -> `_XError()` -> `x11_error_handler()` -> `exit(1)` -> `atexit(vchan_close)` -> `libvchan_close()` on freed `libvchan_t`, is directly confirmed in `r44`/`r43` source and system `libX11.so.6` disassembly, with a default-config guest trigger (`MSG_CREATE` `0x0` + vchan EOF).

---

## LEAD Q44-G-0013-02 | qubes-gui-daemon/gui-daemon/xside.c:5420 | Guest vchan flood starves `reload_requested` (`SIGHUP` screen-layout reload) outside `do/while(busy)`, leaving `root_width`/`root_height` stale after monitor expansion and bypassing `force_on_screen` clamping on the added display

- **Trust boundary**: `guest -> dom0` and `guest -> GuiVM` (any compromised GUI-enabled qube attacking its `dom0` or `GuiVM` `qubes-guid`).
- **Call chain**:
  1. `qubes-gui-daemon/screen-layout-handler/qubes-screen-layout-watches.desktop:5` -> `watch-screen-layout-changes` runs `qvm-start-gui --notify-monitor-layout --all` on XRandR layout changes, sending `SIGHUP` to `qubes-guid`.
  2. `qubes-gui-daemon/gui-daemon/xside.c:5385` -> `sighup_signal_handler()` (`xside.c:4405-4408`): sets `ghandles.reload_requested = 1`.
  3. `qubes-gui-daemon/gui-daemon/xside.c:5418-5444` (`main`): checks `if (ghandles.reload_requested)` ONLY outside `do { ... } while (busy);`.
  4. Untrusted guest creates an unmapped window (or docked window) and streams minimal no-op messages (`MSG_SHMIMAGE` at `xside.c:3232` returning immediately when `!vm_window->is_mapped && !vm_window->is_docked`, or `MSG_UNMAP` at `xside.c:3906` returning immediately when `vm_window->is_docked`), keeping `libvchan_data_ready(ghandles.vchan) >= (int)sizeof(struct msg_hdr)` true on every iteration (`busy = 1`).
  5. While `do { ... } while (busy);` never exits, `reload(&ghandles)` (`xside.c:801-811`) never executes. `process_xevent_propertynotify()` (`xside.c:2880-2883`) still updates `work_x/work_y/work_width/work_height` via `update_work_area(g)`, but `g->root_width` and `g->root_height` are ONLY updated in `reload()` (`xside.c:808-809`) and stay frozen at the old smaller display dimensions.
  6. `handle_create()` (`xside.c:3299-3302`) / `handle_configure_from_vm()` (`xside.c:2467-2471`) -> `force_on_screen()` (`xside.c:2187-2199`): checks `if (x >= g->root_width || y >= g->root_height || ...)` and returns `0` (treating the window as entirely off-screen and skipping work-area/panel/edge clamping) for any `override_redirect` window placed on the newly expanded monitor (`x >= old_root_width` or `y >= old_root_height`).
- **Attacker control and vulnerable code**:
  The guest controls the continuous vchan message stream (`libvchan_data_ready`) and the `(x, y, width, height, override_redirect)` coordinates of its windows. Vulnerable code in `qubes-gui-daemon/gui-daemon/xside.c:5418-5444`:
  ```c
      for (;;) {
          int busy;
          if (ghandles.reload_requested) {
              fprintf(stderr, "reloading X server parameters...\n");
              reload(&ghandles);
              ghandles.reload_requested = 0;
          }
          do {
              busy = 0;
              if (XPending(ghandles.display)) {
                  process_xevent(&ghandles);
                  busy = 1;
              }
              if (libvchan_data_ready(ghandles.vchan) >= (int)sizeof(struct msg_hdr)) {
                  handle_message(&ghandles);
                  busy = 1;
              }
              if (ghandles.ebuf_max_delay > 0) {
                  ebuf_release_xevents(&ghandles);
              }
          } while (busy);
          if (ghandles.ebuf_max_delay > 0) {
              wait_for_vchan_or_argfd_once(ghandles.vchan, xfd, ghandles.ebuf_next_timeout);
          } else {
              wait_for_vchan_or_argfd_once(ghandles.vchan, xfd, VCHAN_DEFAULT_POLL_DURATION);
          }
      }
  ```
  Additionally, starving the exit from `do/while (busy)` also prevents `wait_for_vchan_or_argfd_once()` from running `write_data(vchan, NULL, 0)` (`txrx-vchan.c:113`) to drain queued outbound `double_buffer` data, and clearing `ghandles.reload_requested = 0` AFTER `reload(&ghandles)` (`xside.c:5422-5423`) can drop a concurrent `SIGHUP`.
- **Preconditions under Qubes OS defaults & unverified assumptions**:
  - Active under Qubes OS defaults, but requires a display-expansion layout change (e.g., attaching/enabling a second monitor or increasing screen resolution) while the compromised qube is actively streaming vchan messages to keep the ring non-empty.
  - Note: `validate_override_redirect()` (`xside.c:2298-2302`) still enforces the 90% area limit using `work_width * work_height` (updated by `PropertyNotify`), and `do_shm_update()` still draws the 2px colored border; what is bypassed is `force_on_screen()` clamping on the newly added monitor region (`x >= old_root_width` or `y >= old_root_height`), allowing an `override_redirect` popup to overlap the dom0 panel (`work_y`) or push edges of its colored border off the new monitor edge.
- **Decisive observation for verification**:
  Start `qubes-guid` on a display of width `W` (e.g., `1280x720`), have a test guest keep the vchan ring continuously populated with no-op `MSG_SHMIMAGE` frames for an unmapped window, expand the virtual screen to `2560x720` (sending `SIGHUP` to `qubes-guid`), and have the guest create and map an `override_redirect` window at `x = 1280, y = 0` (overlapping a top panel at `work_y > 0`) or `x = 2500` (partially past the right edge). Observe that `reloading X server parameters...` is never logged, `force_on_screen` logs `root window 1280 720 ... is entirely off-screen` and returns `0`, and the window stays unclamped at `y = 0` / off the right edge. After moving the `if (ghandles.reload_requested)` check inside the loop (clearing `reload_requested = 0` before `reload()`) and bounding consecutive vchan messages per iteration, observe immediate reload and clamping.
- **Duplicate check**:
  **New.** Not present in `/srv/lanes/qubeswave/history.tsv` or `/srv/lanes/qubeswave/ref/tracker/`.
- **Presence in `r43`**:
  **Yes — identical code in `r43`**: `qubes-gui-daemon/gui-daemon/xside.c:5131-5155`.
- **Cross-repo variant check**:
  - `qubesidx.py similar r44:qubes-gui-daemon/gui-daemon/xside.c:main` and `qubesidx.py query "reload_requested SIGHUP event loop starvation busy"`:
    - `qubes-core-qrexec/daemon/qrexec-daemon.c:1799-1800` (`main`): uses `while (libvchan_data_ready(vchan)) handle_message_from_agent();` before checking `terminate_requested`/`child_exited`/client sockets (similar unbounded drain pattern on guest vchan traffic, though outside chunk `Q44-G-0013`).
    - `qubes-core-agent-linux/qubesagent/firewall.py:363-384` (`FirewallWorker.main`): checks `self.reload_requested` on every single watch iteration (not vulnerable to inner-loop starvation; driven by trusted dom0 QubesDB writes).
- **Confidence**: **medium** — the `reload_requested` starvation and resulting stale `root_width`/`root_height` -> `force_on_screen` bypass are directly verified in code, while practical impact requires a live display expansion during continuous guest vchan saturation and only affects panel/edge clamping on the newly added area.

---

## LEAD Q44-G-0013-03 | qubes-gui-daemon/gui-daemon/xside.c:5210 | Unthrottled guest-triggered `restart_guid()` re-exec loop drives repeated setuid-root `qubes-guid` startup, dom0 `system()` process forks (`setxkbmap`/`qubesdb-write`), Xorg/XenStore churn, and unrotated dom0 log growth

- **Trust boundary**: `guest -> dom0` and `guest -> GuiVM` (any compromised GUI-enabled qube closing and reopening vchan port 6000 in a loop).
- **Call chain**:
  1. `qubes-gui-daemon/gui-daemon/xside.c:5413` (`main`): registers `vchan_register_at_eof(restart_guid)`.
  2. `qubes-gui-daemon/gui-common/txrx-vchan.c:125-129` (`wait_for_vchan_or_argfd_once`): on guest vchan EOF (reachable immediately during `get_protocol_version()` at `xside.c:5415` or in the main loop at `xside.c:5440,5442`), invokes `restart_guid()`.
  3. `qubes-gui-daemon/gui-daemon/xside.c:5210-5214` (`restart_guid`): calls `cleanup()` and immediately calls `execv("/usr/bin/qubes-guid", restart_argv)` with zero delay, backoff, or retry cap.
  4. Because `/usr/bin/qubes-guid` is `%attr(4750,root,qubes)` (`rpm_spec/gui-daemon.spec.in:173`), every re-exec re-acquires `EUID == 0`, re-parses `/etc/qubes/guid.conf`, re-opens/mmaps `/var/run/qubes/shm.id.<display>`, reconnects to Xorg (loading PNG icon and creating 77 cursors in `mkghandles()`), reconnects vchan over XenStore/privcmd/gntdev while `EUID == 0` (`xside.c:5356`), appends startup/EOF output to unrotated `/var/log/qubes/guid.<vmname>.log` (log rotation at `xside.c:5304` is skipped under `-f`), and in dom0 executes `system("/usr/bin/qubesdb-write -d <vmname> /qubes-keyboard \"`/usr/bin/setxkbmap -print`\"")` (`xside.c:5399-5405`), spawning 3 dom0 processes (`/bin/sh`, `setxkbmap`, `qubesdb-write`) plus an extra Xorg connection and QubesDB daemon write on every cycle.
- **Attacker control and vulnerable code**:
  An untrusted guest controls vchan port 6000 creation and closure timing. Vulnerable code in `qubes-gui-daemon/gui-daemon/xside.c:5210-5214` and `5397-5406`:
  ```c
  static char** restart_argv;
  static void restart_guid() {
      cleanup();
      execv("/usr/bin/qubes-guid", restart_argv);
      perror("execv");
  }
  ...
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
      }
  ```
- **Preconditions under Qubes OS defaults & unverified assumptions**:
  - Active under Qubes OS defaults for any GUI-enabled qube.
  - Execution is serialized per qube (`execv` replaces the process and `system()` waits for its children), so this is not a fork bomb; actual dom0 CPU, Xorg/XenStore/QubesDB latency, and `/var/log/qubes` growth rate under a tight loop have not been measured dynamically in this source-only audit.
- **Decisive observation for verification**:
  Run a test guest that opens vchan port 6000, waits for `qubes-guid` connection, and immediately closes port 6000 in a tight loop for 10 seconds while monitoring dom0 process creation (`qubes-guid`, `sh`, `setxkbmap`, `qubesdb-write`), Xorg/xenstored/qubesdb CPU usage, and `/var/log/qubes/guid.<vm>.log` growth. Observe unthrottled repeated re-execs and log growth; after adding restart rate-limiting/backoff, observe bounded restart frequency.
- **Duplicate check**:
  **Partially overlapping / hardening gap.** Not filed as a standalone issue in `/srv/lanes/qubeswave/history.tsv` or `/srv/lanes/qubeswave/ref/tracker/`, though `ADV:18-MEDIUM-qubesdb-dom0-stack-aslr-leak` (`verification/adversarial-review/third-pass/h09-stubdom-vchan-qdb-result.json`) explicitly used guest-triggered `restart_guid()` -> `qubesdb-write /qubes-keyboard` as its repeatable trigger mechanism, and `ADV:27-LOW-LOCAL-qubes-guid-setuid-heap-overflow` noted that `libvchan_client_init()` runs before privilege drop.
- **Presence in `r43`**:
  **Yes — identical code in `r43`**: `qubes-gui-daemon/gui-daemon/xside.c:4921-4925`, `5108-5117`.
- **Cross-repo variant check**:
  - `qubesidx.py similar r44:qubes-gui-daemon/gui-daemon/xside.c:restart_guid` and `qubesidx.py query "vchan EOF restart execv reconnect loop rate limit"`:
    - `qubes-core-qrexec/daemon/qrexec-daemon.c:1594-1664` (`handle_agent_restart`): reconnects in-process without `execv` or `system()` shell spawns (still unthrottled on immediate disconnect, though much lighter weight).
    - `qubes-gui-daemon/pulse/pacat-simple-vchan.c:1396-1397` (`goto main`): reconnects in-process on vchan EOF without `execv` or `system()` (previously reviewed in `ADV:31`).
- **Confidence**: **low** — unthrottled setuid re-exec + `system()` fork churn + unrotated log growth is verified in code, but because each cycle is synchronous/serialized and a compromised guest can already consume single-core CPU and grow `/var/log/qubes/guid.<vm>.log` via normal `MSG_CREATE`/`MSG_DESTROY` logging (`log_level=1`), standalone persistent cross-qube DoS impact is low/hardening-grade rather than high-severity.

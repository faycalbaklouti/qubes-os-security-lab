# Bug-Class Sweep Checklist: Chunk `Q44-G-0013`

Target: `qubes-gui-daemon/gui-daemon/xside.c:5174-5446` (`r44`, 273 lines, 5 functions: `vchan_close`, `get_boot_lock`, `cleanup`, `restart_guid`, `main`).

## a. C memory & integer safety
- **Checked `vchan_close()` (`xside.c:5175-5178`), `cleanup()` (`xside.c:5202-5207`), `restart_guid()` (`xside.c:5210-5214`), `main()` (`xside.c:5353-5361, 5413, 5440-5442`), `wait_for_vchan_or_argfd_once()` (`gui-common/txrx-vchan.c:110-140`), and `libvchan_close()` (`qubes-core-vchan-xen/vchan/io.c:409-436`)**:
  - **FOUND (LEAD Q44-G-0013-01)**: `main()` registers `atexit(vchan_close)` (`xside.c:5361`) and `vchan_register_at_eof(restart_guid)` (`xside.c:5413`). On guest vchan EOF, `txrx-vchan.c:127` calls `libvchan_close(vchan)` which frees `ctrl` and its sub-objects without nulling `ghandles.vchan`, then invokes `restart_guid()` -> `cleanup()` -> `XCloseDisplay(ghandles.display)` (`xside.c:5204`). `XCloseDisplay()` calls `XSync(dpy, 1)`, which dispatches any pending guest-triggered X11 error (such as `BadValue` from `MSG_CREATE` with `width=0`/`height=0` passing `xside.c:3268` into `XCreateWindow` at `xside.c:372`) to `x11_error_handler()` (`xside.c:250-280`), which calls `exit(1)` under `MAKE_X11_ERRORS_FATAL` (`xside.h:61`). `exit(1)` runs `atexit(vchan_close)` -> `libvchan_close(ghandles.vchan)` on the already-freed `libvchan_t`, causing UAF and multi-object double-free. Additionally, if `execv()` fails in `restart_guid()` (`xside.c:5212-5213`), `restart_guid()` returns instead of calling `_exit(1)`, `main()` (`xside.c:5440-5442`) and `read_data()` (`txrx-vchan.c:100`) ignore `-1`, and subsequent iterations dereference closed `ghandles.display` and freed `ghandles.vchan` before hitting the same double-free on exit.
- **Checked `restart_argv` allocation and copy (`xside.c:5290-5302`)**:
  - `parse_cmdline()` requires `-d` and `-N` (`argc >= 3`) and `optstring` begins with `'+'` (no permutation). `malloc((argc+2) * sizeof(char*))` followed by `restart_argv[0] = argv[0]; restart_argv[1] = f; memcpy(restart_argv + 2, argv + 1, argc * sizeof(char *));` copies `argv[1..argc]` including trailing `NULL` exactly into slots `2..argc+1`. No overflow (local `argc` bounded by kernel `ARG_MAX`).
- **Checked stack buffers and `snprintf` bounds in `main()` (`xside.c:5221-5226, 5271-5273, 5322-5325, 5399-5402`)**:
  - `shmid_filename[SHMID_FILENAME_LEN]` (`42` bytes) checks `(unsigned)snprintf(...) >= SHMID_FILENAME_LEN` and aborts (`5271-5273`).
  - `dbg_log[256]` and `dbg_log_old[256]` format `/var/log/qubes/guid.%s.log(.old)` with `ghandles.vmname` (`char vmname[32]`, max 31 chars, validated by `qubes_pure_is_valid_qube_name`), max length 60 bytes < 256.
  - `cmd_tmp[256]` checks `(unsigned)snprintf(...) < sizeof(cmd_tmp)` (`5399-5401`).
  - `guid_fs_flag()` (`xside.c:4383-4389`) formats `/run/qubes/guid-%s.%d` into `static char buf[256]` with literal `"booting"`/`"running"` and validated `domid < 0x7FF0` (max ~30 bytes).
- **Checked signedness in `main()` event loop (`xside.c:5430`)**:
  - `libvchan_data_ready(ghandles.vchan) >= (int)sizeof(struct msg_hdr)`: negative return values compare `< 12` (false) and fall through to `wait_for_vchan_or_argfd_once()`. Clean.
- **Checked `send_xconf()` (`xside.c:5416`, defined `4433-4449`)**:
  - `struct msg_xconf` (`qubes-gui-protocol.h:273-278`) has four `uint32_t` fields (`w`, `h`, `depth`, `mem`), 16 bytes with zero padding; all 4 fields initialized. No uninitialized stack leak.

## b. Shared memory & double-fetch
- **Checked `/var/run/qubes/shm.id.<display>` open and `mmap` (`xside.c:5260-5288`) and `shmoverride.c:540-590`**:
  - Opened with `O_RDWR | O_NOCTTY | O_NOFOLLOW | O_CLOEXEC` and mapped with `MAP_SHARED_VALIDATE` for `SHM_ARGS_SIZE` (page-aligned, matched by `ftruncate(idfd, SHM_ARGS_SIZE)` in `shmoverride.c:571`).
  - `shm_args` is shared between `qubes-guid` and Xorg (`shmoverride.so`) in dom0/GuiVM, serialized by `inter_appviewer_lock` (`xside.c:3991-4039`), never directly writable by an untrusted guest. Clean.
- **Checked vchan ring reads (`xside.c:5430-5433`, `txrx-vchan.c:94-108`)**:
  - `main()` dispatches to `handle_message()`, which reads into stack `untrusted_hdr` once; no double-fetch in chunk `Q44-G-0013`.

## c. Path, filename & filesystem safety
- **Checked `get_boot_lock()` (`xside.c:5180-5200`)**:
  - Path `/run/qubes/guid-booting.<domid>` uses validated `domid` (`1 <= domid < 0x7FF0`) and `open(..., O_WRONLY | O_CREAT | O_NOFOLLOW | O_CLOEXEC, 0600)`.
  - Minor local hygiene issues (no cross-qube boundary break): runs while `EUID == 0` before privilege drop (local `%qubes` setuid surface already tracked in ADV 27); `unlink()` on failed `flock()` (`5190`) and classic `flock`+`unlink` inode race (`5194-5197`) only affect concurrent starts for the same `domid`.
- **Checked log file rotation & open (`xside.c:5322-5337`)**:
  - `ghandles.vmname` is strictly validated by `qubes_pure_is_valid_qube_name()` (`qubes-linux-utils/qrexec-lib/qube-name.c:5-68`: `[a-zA-Z][a-zA-Z0-9_.-]{0,30}`, no `/`, cannot begin with `.` or `-`).
  - `rename(dbg_log, dbg_log_old)` and `open(dbg_log, O_WRONLY | O_CREAT | O_TRUNC, 0640)` run while `EUID == 0` without `O_NOFOLLOW`: local-only (not guest-controlled), already documented in ADV 27 (`27-LOW-LOCAL-qubes-guid-setuid-heap-overflow.md`).
- **Checked `chdir("/run/qubes")` (`xside.c:5343-5346`) and `access(QUBES_RELEASE, F_OK)` (`xside.c:5397`)**:
  - Fixed absolute paths; checks errors properly (`errno != ENOENT` exits at `5407-5409`).
- **Checked `DISPLAY` -> `shmid_filename` (`xside.c:5261-5281`)**:
  - Local environment variable only; parsed with `%d` (no `/` possible), opened with `O_NOFOLLOW | O_NOCTTY | O_CLOEXEC`.

## d. Protocol framing & escaping
- **Checked `main()` vchan framing (`xside.c:5415-5416, 5430-5433`)**:
  - Waits for `libvchan_data_ready(ghandles.vchan) >= (int)sizeof(struct msg_hdr)` before calling `handle_message()`. Partial headers (`1..11` bytes) fall through to `wait_for_vchan_or_argfd_once()`, which clears the Xen event channel via `libvchan_wait()` and sleeps cleanly in `poll()` without CPU spin.
- **Checked `system(cmd_tmp)` quoting (`xside.c:5399-5405`)**:
  - `ghandles.vmname` is restricted to `[a-zA-Z][a-zA-Z0-9_.-]{0,30}` by `qubes_pure_is_valid_qube_name()` (`xside.c:4807`); cannot contain shell metacharacters or start with `-`. `/usr/bin/setxkbmap -print` reads dom0's own X server keymap, which an untrusted guest cannot control. Clean for command injection.

## e. Command & option injection (Shell/C/Python)
- **Checked `execv("/usr/bin/qubes-guid", restart_argv)` (`xside.c:5212`)**:
  - Hardcoded absolute executable path; `restart_argv` is preserved from local dom0/GuiVM `argv` (with `"-f"` inserted at index 1 so `parse_cmdline()` clears `g->kill_on_connect = 0` at `xside.c:4911` on restart). No guest control over argv or executable path.
- **Checked `system(cmd_tmp)` (`xside.c:5399-5405`)**:
  - Hardcoded paths `/usr/bin/qubesdb-write` and `/usr/bin/setxkbmap`; `ghandles.vmname` strictly validated (`[a-zA-Z][a-zA-Z0-9_.-]*`). Runs after `setgid`/`setuid` privilege drop (`5363-5370`). Clean for injection (note: repeated execution on guest-triggered restart is covered under section h / LEAD Q44-G-0013-03).

## f. Policy, authorization & state machine
- **Checked privilege drop (`xside.c:5362-5370`)**:
  - `/usr/bin/qubes-guid` is installed `%attr(4750,root,qubes)` (`rpm_spec/gui-daemon.spec.in:173`, `debian/qubes-gui-daemon.postinst:9-10`). `setgid(getgid())` and `setuid(getuid())` succeed or exit at `5363-5370`. Broad pre-drop `EUID == 0` attack surface (`parse_config`, log open, `mkghandles`, `libvchan_client_init`) is already documented in ADV 27 (`ref/tracker/advisories/02-outside-threat-model-worth-fixing/27-LOW-LOCAL-qubes-guid-setuid-heap-overflow.md`).
- **Checked `kill_on_connect` across restarts (`xside.c:5290-5302, 5388-5390, 4906-4912`)**:
  - `restart_argv` prepends `-f` (`nofork = 1`), and `parse_cmdline()` clears `g->kill_on_connect = 0` whenever `g->nofork` is set, preventing guest-triggered restarts from re-sending `SIGUSR1` to a potentially recycled PID. Clean.
- **Checked `main()` event loop and `reload_requested` state machine (`xside.c:5418-5444`)**:
  - **FOUND (LEAD Q44-G-0013-02)**: `if (ghandles.reload_requested)` (`5420-5424`) is checked ONLY outside the `do { ... } while (busy);` loop (`5425-5438`). An untrusted guest can stream zero-cost valid vchan messages (`MSG_SHMIMAGE` on an unmapped window at `xside.c:3232` or `MSG_UNMAP` on a docked window at `xside.c:3906`) to keep `busy == 1` indefinitely, starving `reload(&ghandles)` (`xside.c:801-811`) after a `SIGHUP` monitor-layout change. Because `process_xevent_propertynotify()` (`xside.c:2880-2883`) updates only `work_area` and never `root_width`/`root_height`, expanding the display leaves `root_width`/`root_height` stale, causing `force_on_screen()` (`xside.c:2187-2199`) to treat `override_redirect` windows on the newly added monitor (`x >= old_root_width` or `y >= old_root_height`) as off-screen and skip work-area/panel/border clamping. Also starves `wait_for_vchan_or_argfd_once()` (`write_data(vchan, NULL, 0)` outbound double-buffer flush), and clears `reload_requested = 0` after `reload()` (minor lost-SIGHUP race).
- **Checked `ghandles.ebuf_next_timeout` (`xside.c:5435-5441`)**:
  - `ebuf_release_xevents()` runs unconditionally inside `do/while` whenever `ebuf_max_delay > 0` before `wait_for_vchan_or_argfd_once()`, guaranteeing `ebuf_next_timeout` is initialized and positive (`<= 5000`). Clean.

## g. Network & firewall
- Not applicable to chunk `Q44-G-0013`: `qubes-guid` has no network sockets, netfilter/nftables rules, routing, DNS, or firewall logic (communicates exclusively via Xen vchan, local X11 Unix socket, and local dom0 files/QubesDB).

## h. Error paths & resource exhaustion
- **Checked `restart_guid()` (`xside.c:5210-5214`) + `main()` (`xside.c:5397-5405`)**:
  - **FOUND (LEAD Q44-G-0013-01, secondary path)**: `restart_guid()` calls `perror("execv")` and returns on `execv()` failure instead of `_exit(1)`, causing caller UAF on closed `ghandles.display` and freed `ghandles.vchan`.
  - **FOUND (LEAD Q44-G-0013-03, low confidence)**: `restart_guid()` has no rate limit, backoff, or retry cap. An untrusted guest can rapidly close and reopen vchan port 6000 to force continuous setuid-root `execv("/usr/bin/qubes-guid", ...)` restarts in dom0/GuiVM, each re-running `libconfig`, full X11 init (`77` cursors + `load_png`), XenStore/grant/evtchn connect while `EUID == 0`, appending to `/var/log/qubes/guid.<vmname>.log` (no rotation under `-f`), and executing `system("/usr/bin/qubesdb-write -d <vmname> /qubes-keyboard \"`/usr/bin/setxkbmap -print`\"")` (3 child processes + X11 connect + QubesDB write per cycle). Rated low confidence because execution is serialized (no fork bomb) and guests can already generate single-core CPU and `guid.<vm>.log` growth via normal `MSG_CREATE`/`MSG_DESTROY` traffic.
- **Checked FD hygiene in `main()` (`xside.c:5243-5256, 5274, 5306-5341`)**:
  - `f` from `open(shmid_filename, ... | O_CLOEXEC)` (`5274`) is never `close(f)`'d after `mmap()` (1-FD leak per process; closed on `execv` via `O_CLOEXEC`, not guest-amplifiable).
  - `pipe_notify[1]` (`5243`) is closed at `5380` before `system()` (`5404`) and `vchan_register_at_eof()` (`5413`).
  - Minor local edge case at `5306-5317`: if stdin (fd 0) were closed before invoking `qubes-guid`, `open("/dev/null", O_RDONLY | O_CLOEXEC)` returns `0`, `dup2(0, 0)` is a no-op, and `close(fd)` closes fd 0 (unlike `if (logfd > 2) close(logfd)` at `5339`). Not guest-triggerable.

## i. Historical QSB & duplicate check
- **Checked `/srv/lanes/qubeswave/history.tsv` (53 `gui-daemon`/`xside`/`qubes-guid` matches) and `/srv/lanes/qubeswave/ref/tracker/`**:
  - Historical QSBs (`QSB-010`, `QSB-011`, `QSB-013`, `QSB-026`, `QSB-034`, `QSB-072`, `QSB-073`, `QSB-127`, `QSB-128`, `QSB-132`) cover clipboard truncation/timing, override-redirect border/frame bypasses, and XSA/vchan bugs — none cover `vchan_close`/`cleanup`/`restart_guid` double-free or `reload_requested` event-loop starvation.
  - `ADV:27-LOW-LOCAL-qubes-guid-setuid-heap-overflow` (`qubes-issues#11330`, `qubes-gui-daemon#191`) already documents the broad pre-privilege-drop `EUID == 0` surface in `main()` (`parse_config`, `rename`/`open` log without `O_NOFOLLOW`, `mkghandles`, `libvchan_client_init`); not re-filed as a duplicate lead.
  - `ADV:18-MEDIUM-qubesdb-dom0-stack-aslr-leak` (`h09-stubdom-vchan-qdb-result.json`) used guest-triggered `restart_guid` -> `qubesdb-write /qubes-keyboard` as a trigger for the QubesDB stack-leak bug, without filing a separate rate-limit/DoS issue on `restart_guid`.
  - `audit/phase1/gui-daemon.md:135` had a one-line "Trusted input only" note that `restart_guid()` returns after a failed `execv`, but missed the `libvchan_close` dangling pointer, `atexit(vchan_close)` double-free, and guest-triggerable `XCloseDisplay` -> `XSync` -> `x11_error_handler` -> `exit(1)` path.
  - `work/EXP-U22/covered-clean.md:11` explicitly noted that its libFuzzer campaign stubbed out `guid_real_main`, `restart_guid`, `vchan_close`, and `sighup_signal_handler`, explaining why `Q44-G-0013-01` and `Q44-G-0013-02` were not reached by fuzzing.

# Bug-Class Sweep Checklist: Chunk Q43-D-0019

Target: `qubes-core-qrexec/daemon/qrexec-daemon.c:1697-1821` (tree `r43`, class `R43D`, function `main` at lines 1698-1819).

## a. C memory & integer safety
- **Checked `qrexec-daemon.c:1772-1783` (`fds[]` stack array bounds & `nfds`):** `struct pollfd fds[MAX_CLIENTS + 2]` (`MAX_CLIENTS == MAX_FDS == 256`). `nfds` starts at `0`, adds `fds[0]` (vchan fd) and optionally `fds[1]` (Unix server socket) plus at most `max_client_fd + 1` entries (`i = 0 .. max_client_fd`). `max_client_fd` starts at `-1` (`qrexec-daemon.c:112`) and is only updated in `handle_new_client()` (`qrexec-daemon.c:520-534`) after rejecting `fd >= MAX_CLIENTS` (`exit(1)`), while `do_accept()` (`libqrexec/unix-server.c:63-74`) exits on `fd == -1`. Therefore `max_client_fd <= MAX_CLIENTS - 1`, `assert(max_client_fd < MAX_CLIENTS)` at `1776` always holds, and `nfds` never exceeds `MAX_CLIENTS + 2` (max index `MAX_CLIENTS + 1`). No stack buffer overflow.
- **Checked `qrexec-daemon.c:1775` (signedness in `libvchan_buffer_space` comparison):** `libvchan_buffer_space(vchan)` returns `int` in `[0, 1 << write.order]` (verified via `qubes-core-vchan-xen/vchan/io.c:243-247` and `libxenvchan_buffer_space` disassembly: unsigned `(1 << order) - (prod - cons)` clamped to `0` if `> (1 << order)`). Comparing against `(int)sizeof(struct msg_header)` (`8`) has no signedness or truncation bug.
- **Checked `qrexec-daemon.c:1806` (`while (libvchan_data_ready(vchan))` return value):** `libxenvchan_data_ready` returns `0` if unsigned `(prod - cons) > (1 << order)`, otherwise `prod - cons` in `[0, 1 << order]`, so it cannot return a negative value that would spin due to C truthiness.
- **Checked `qrexec-daemon.c:1700, 1779, 1809` (loop indices & shadowing):** `int i` at `1700` iterates `0 <= i <= max_client_fd` (`<= 255`); `size_t i = 2; i < nfds` at `1809` shadows `i` safely and skips cleanly when `nfds == 1`. No integer overflow or underflow.
- **Checked `qrexec-daemon.c:1721-1728, 1747` (`strdup`, `atoi`):** Both `strdup(optarg)` calls check `== NULL` and exit via `err(1, "strdup()")`. Repeated `--socket-dir` or `-p` leaks previous pointer, dom0 argv only (no security impact). `atoi(argv[optind])` feeds `init(remote_domain_id, opt_direct)`, which rejects `xid <= 0` (`qrexec-daemon.c:299-302`); argv originates from trusted `qubesd`.
- **Checked `qrexec-daemon.c:1815-1818` (`libvchan_close` / use-after-free):** `vchan` is non-NULL throughout the loop (`init()` exits if `!vchan` at `406-409`; `handle_agent_restart()` sets `vchan = NULL` only on error return `-1`, after which `main()` immediately returns `1` at `1797`). Clean.
- **Result:** Clean for memory corruption / integer overflow in `main()`.

## b. Shared memory & double-fetch
- **Checked `qrexec-daemon.c:1775, 1785, 1793, 1806` (guest-owned vchan shared ring page):** The guest owns the shared vchan ring page (`ring->left`, `ring->right`, `srv_live`) and event channel.
  - At `1775`: `libvchan_buffer_space(vchan) > (int)sizeof(struct msg_header)` checks only `> 8` bytes free, whereas `handle_message_from_client()` (`1811` -> `668-683`) sends up to `sizeof(struct msg_header) + MAX_QREXEC_CMD_LEN` via blocking `libvchan_send()` and processes all ready clients `fds[2..nfds-1]` without re-checking buffer space. A guest can manipulate `left.cons` between `1775` and `1811` to force blocking `libvchan_send()`, wedging its own `qrexec-daemon`.
  - At `1806-1807`: `while (libvchan_data_ready(vchan)) handle_message_from_agent();` repeatedly reads guest-writable `ring->right.prod`. A guest advancing `right.prod` continuously keeps `main()` trapped in this loop indefinitely (**LEAD Q43-D-0019-02**), and writing a partial header/payload (< `hdr.len` bytes) causes `handle_message_from_agent()` to block indefinitely inside blocking `libvchan_recv()`.
  - At `1774, 1785, 1793`: guest-controlled Xen event channel readiness on `fds[0]` (`libvchan_fd_for_select(vchan)`) combined with `srv_live = 0` and shared-memory ring draining allows deterministic `SIGCHLD` suppression across Linux `ppoll(2)` (**LEAD Q43-D-0019-01**).
- **Result:** 2 leads found (Q43-D-0019-01, Q43-D-0019-02).

## c. Path, filename & filesystem safety
- **Checked `qrexec-daemon.c:1704-1712` (`/dev/null` fd 0 setup):** Opens `/dev/null` with `O_RDONLY|O_NOCTTY`, calls `dup2(null_fd, 0)`, then unconditionally calls `close(null_fd)`. Minor local bug: if invoked with fd 0 closed, `null_fd == 0`, so `close(0)` closes stdin immediately and `setup_logging()` at `1714` (`libqrexec/log.c:83-87`) aborts with exit code 125. Not guest-triggerable (dom0 `qubesd` launches `qrexec-daemon` via `runuser` with standard FDs open); fails closed.
- **Checked `qrexec-daemon.c:1721-1728, 1748` (`socket_dir`, `policy_program`, `remote_domain_name`):** Passed solely from dom0 argv (`qubes-core-admin/qubes/vm/qubesvm.py:2163-2199`). No guest-controlled path handling in `main()`.
- **Result:** Clean for cross-boundary filesystem security (minor non-security local bug at `1705-1711` noted).

## d. Protocol framing & escaping
- **Checked `qrexec-daemon.c:1806-1812` (framing dispatch):** `main()` delegates agent framing to `handle_message_from_agent()` (`1454-1595`) and client framing to `handle_message_from_client()` (`748-773`). However, `main()` invokes `handle_message_from_agent()` whenever `libvchan_data_ready(vchan) != 0` without checking whether a full `struct msg_header` is buffered (unlike `qubes-core-qubesdb/daemon/db-cmds.c:712-732`), allowing a partial guest message to block the daemon event loop inside `libvchan_recv()` (noted under **LEAD Q43-D-0019-02**).
- **Result:** Partial-frame blocking noted under Q43-D-0019-02; no escaping/injection defects in `main()`.

## e. Command & option injection (Shell/C/Python)
- **Checked `qrexec-daemon.c:1716-1750` (`getopt_long` & `default_user`):** `qubesvm.py:2163-2180` passes `"--"` before positional args `xid`, `name`, `default_user`, preventing option injection. `default_user` (`1749-1750`) can come from `boot-mode.default-user.<mode>` (`qubesvm.py:2355-2360`), which TemplateVMs/StandaloneVMs (not AppVMs, `qubes/ext/core_features.py:37`) can advertise via `qubes.FeaturesRequest` (pre-filtered to safe ASCII characters at the RPC entry point) and is only sent back to that same guest over vchan (`qrexec-daemon.c:660-675`). No shell or command execution occurs in `main()`.
- **Result:** Clean.

## f. Policy, authorization & state machine
- **Checked `qrexec-daemon.c:1753-1756, 1769-1770, 1785, 1793-1801` (`SIGCHLD` masking, `ppoll_vchan`, `reap_children`, `handle_agent_restart`):**
  - `main()` blocks `SIGCHLD` permanently (`1753-1756`) and relies solely on `ppoll_vchan()` (`1785`) unblocking `SIGCHLD` to set `child_exited = 1`, gating `reap_children()` behind `if (child_exited)` (`1769-1770`).
  - On Linux, `ppoll(2)` returns `ret > 0` without delivering pending blocked signals whenever any polled FD (`fds[0]`, the guest-controlled Xen event channel) is already ready (`POLLIN`).
  - When `!libvchan_is_open(vchan)` (`1793`), `main()` calls `handle_agent_restart(remote_domain_id)` (`1795`) and `continue;`s (`1800`) without calling `reap_children()`, while `handle_agent_restart()` (`1628-1632`) wipes all 256 `policy_pending[i].pid` slots and reconnects with `SIGCHLD` still blocked. This allows any untrusted qube (even with all qrexec policies set to `deny`) to leak 256 unreaped dom0 zombies per reconnect cycle without bound (**LEAD Q43-D-0019-01**).
- **Checked `qrexec-daemon.c:1755` -> forked children inheriting blocked `SIGCHLD`:** Because `main()` blocks `SIGCHLD` at `1755` and neither `handle_execute_service()` (`1296-1310`) nor `libqrexec/exec.c` unblocks it before `exec()`, forked dom0 RPC handlers and fallback `qrexec-policy-exec` inherit `SIGCHLD` blocked (unlike `qrexec-agent.c:170,571`). Checked dom0 `qubes-rpc` handlers in `r43`: none found depending on `SIGCHLD` signal delivery (`waitpid` works while blocked). Functional hygiene issue only, no demonstrated security impact.
- **Checked `qrexec-daemon.c:1803-1812` (FD close / reuse ordering across `fds[]`):** `handle_new_client()` (`1804`) runs *before* `handle_message_from_agent()` (`1807`), so any newly accepted FD cannot collide with existing open FDs in `fds[2..nfds-1]`. `handle_message_from_agent()` may close an existing client FD via `MSG_CONNECTION_TERMINATED -> release_vchan_port -> terminate_client`, setting `clients[fd].state = CLIENT_INVALID`, and never opens a new FD in the parent process. When `1809-1812` then calls `handle_message_from_client(fds[i].fd)`, `case CLIENT_INVALID:` (`765-766`) returns cleanly without touching the closed FD. Verified clean against FD reuse / use-after-close.
- **Result:** 1 high-confidence lead (Q43-D-0019-01); FD ordering verified clean.

## g. Network & firewall
- **Checked `qrexec-daemon.c:1697-1821`:** Not applicable; `qrexec-daemon` operates over Xen vchan and local dom0 `AF_UNIX` sockets (`/var/run/qubes/qrexec.<domid>`), with no IP/nftables/conntrack/routing rules.
- **Result:** Clean (N/A).

## h. Error paths & resource exhaustion
- **Checked `qrexec-daemon.c:1753-1813` (dom0 process/PID/task exhaustion):** Unbounded dom0 zombie process accumulation inside `qubesd.service` cgroup (no `TasksMax=` override in `qubes-core-admin/linux/systemd/qubesd.service`) and dom0 `qubes`-group user `RLIMIT_NPROC` via `SIGCHLD` starvation + `handle_agent_restart()` (**LEAD Q43-D-0019-01**). Once exhausted, `qubesd` cannot fork and every other running qube's `qrexec-daemon` exits permanently on `fork() == -1 -> exit(1)` (`1297-1299`).
- **Checked `qrexec-daemon.c:1806-1807` (CPU / event-loop starvation):** Unbounded `while (libvchan_data_ready(vchan)) handle_message_from_agent();` spins at 100% of one dom0 CPU core and starves `terminate_requested` (`SIGTERM`), `reap_children()`, `libvchan_is_open()`, and all local client connections (**LEAD Q43-D-0019-02**).
- **Checked `qrexec-daemon.c:1786-1791, 1795-1798, 1815-1818` (exit paths):** `ppoll_vchan` error (`errno != EINTR`) returns `1` (OS closes FDs; `atexit(unlink_qrexec_socket)` cleans sockets); `handle_agent_restart() < 0` returns `1` (sockets already unlinked, `unlink_or_exit` tolerates `ENOENT`, `vchan` already closed); `terminate_requested` closes `vchan` and returns `0`. Clean.
- **Result:** 2 leads found (Q43-D-0019-01, Q43-D-0019-02).

## i. Historical QSB & duplicate check
- **Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`** for `qrexec-daemon`, `qubes-core-qrexec`, `QSB-038`, `QSB-089`, `reap_children`, `handle_agent_restart`, `SIGCHLD`, `ppoll_vchan`, `zombie`, `TasksMax`, `RLIMIT_NPROC`:
  - `QSB-038` (2018): qube name handling / policy bypass in `qrexec-daemon.c`, fixed and outside `main()`.
  - `QSB-089` (2023): off-by-one zero-length `MSG_TRIGGER_SERVICE3` allocation in `sanitize_message_from_agent()`/`handle_message_from_agent()`, fixed (`<= sizeof(struct trigger_service_params3)` at `1354`) and outside `main()`.
  - `ADV:16-LOW`, `ADV:31-MEDIUM`, `QubesOS/qubes-issues#11331`, `#11399`, `QubesOS/qubes-core-qrexec#256`: `policy_pending[256]` OOB log read at `603-615` and `reap_children()` skipping `!WIFEXITED` children at `822-823` (outside `main()`).
  - `ADV:25-LOW` (`25-LOW-qvm-template-u2f-and-defense-in-depth.md:199`): briefly noted that `handle_agent_restart()` (`1620-1625`) clears `policy_pending` without killing still-running policy children (for `SOCKET<fd>` ident reuse after restart). Did **not** identify `main()`'s `SIGCHLD` starvation via Linux `ppoll(2)` ready-FD signal suppression or unbounded zombie / `qubesd.service` `TasksMax` exhaustion, nor `main()`'s unbounded `libvchan_data_ready()` loop.
  - `QubesOS/qubes-issues#11377` / `#261`: >4 KiB control vchan payload (`681, 1501, 1546`), distinct.
  - `QubesOS/qubes-core-qrexec#259`: `qrexec-agent` 1-second idle wakeup, distinct.
- **Result:** Both Q43-D-0019-01 and Q43-D-0019-02 are new (with Q43-D-0019-01 partially intersecting ADV:25-LOW's note on `handle_agent_restart()`).

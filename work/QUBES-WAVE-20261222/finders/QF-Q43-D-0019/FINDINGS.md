# Security Findings: Chunk Q43-D-0019

## LEAD Q43-D-0019-01 | qubes-core-qrexec/daemon/qrexec-daemon.c:1753 | Guest-controlled SIGCHLD starvation in main() enables unbounded dom0 zombie accumulation and qubesd.service task exhaustion

- **Trust boundary:** `guest -> dom0` (any untrusted AppVM, DispVM, TemplateVM, NetVM, USBVM, or qrexec-enabled stubdomain attacking dom0's `qrexec-daemon`, the shared `qubesd.service` cgroup / dom0 user `RLIMIT_NPROC`, and every other qube's `qrexec-daemon`).
- **Call chain:**
  - `qubes-core-admin/qubes/vm/qubesvm.py:2139-2199` (`start_daemon` -> `runuser -u <qubes-user> -- /usr/sbin/qrexec-daemon ...`, spawned inside `qubesd.service`, whose unit file `qubes-core-admin/linux/systemd/qubesd.service` sets no `TasksMax=` override and inherits systemd's `DefaultTasksMax`, typically 15% of `threads-max`).
  - `qubes-core-qrexec/daemon/qrexec-daemon.c:1753-1756` (`main`): blocks `SIGCHLD` permanently in the daemon's signal mask.
  - `qubes-core-qrexec/daemon/qrexec-daemon.c:1769-1770` (`main`): calls `reap_children()` only when `child_exited != 0` (`child_exited` is set solely by `signal_handler(SIGCHLD)` at `783-785`, and `1770` is the only call to `reap_children()` in the parent daemon).
  - `qubes-core-qrexec/daemon/qrexec-daemon.c:1774, 1785` (`main`) -> `qubes-core-qrexec/libqrexec/txrx-vchan.c:32-49` (`ppoll_vchan`): polls `fds[0] = libvchan_fd_for_select(vchan)` via Linux `ppoll(fds, nfds, ..., &selectmask)` with an empty `selectmask` intended to unblock `SIGCHLD`.
  - `qubes-core-qrexec/daemon/qrexec-daemon.c:1806-1807` (`main`) -> `handle_message_from_agent()` (`1454-1595`) -> `handle_execute_service()` (`1280-1317`): forks up to `MAX_CLIENTS` (256) children per batch *before* policy evaluation (`connect_daemon_socket` runs inside the child at `1205`), so even denied calls fork and exit immediately as zombies.
  - `qubes-core-qrexec/daemon/qrexec-daemon.c:1793-1801` (`main`) -> `handle_agent_restart()` (`1601-1671`): when `!libvchan_is_open(vchan)`, clears all 256 `policy_pending[i].pid` entries (`1628-1632`) without reaping or terminating children, reconnects via `libvchan_client_init()` (which uses `poll(2)`, keeping `SIGCHLD` blocked), and `continue;`s the main loop with `child_exited == 0`.
- **Attacker-controlled inputs and vulnerable code:**
  The untrusted guest acts as the vchan server for port 512 (`VCHAN_BASE_PORT`) and controls the shared vchan ring page (`ring->right`, `ring->srv_live`), its XenStore subtree `/local/domain/<domid>/data/vchan/0/512`, and the interdomain Xen event channel (`fds[0]`).

  ```c
  // qubes-core-qrexec/daemon/qrexec-daemon.c:1753-1808
      sigemptyset(&selectmask);
      sigaddset(&selectmask, SIGCHLD);
      sigprocmask(SIG_BLOCK, &selectmask, NULL);
      sigemptyset(&selectmask);
  ...
      while (!terminate_requested) {
          struct timespec timeout = { 1, 0 };
          int ret;

          if (child_exited)
              reap_children();

          size_t nfds = 0;
          struct pollfd fds[MAX_CLIENTS + 2];
          fds[nfds++] = (struct pollfd) { libvchan_fd_for_select(vchan), POLLIN | POLLHUP, 0 };
  ...
          ret = ppoll_vchan(vchan, fds, nfds, &timeout, &selectmask);
          if (ret < 0) {
              if (errno == EINTR)
                  continue;
              PERROR("ppoll");
              return 1;
          }

          if (!libvchan_is_open(vchan)) {
              LOG(WARNING, "qrexec-agent has disconnected");
              if (handle_agent_restart(remote_domain_id) < 0) {
                  LOG(ERROR, "Failed to reconnect to qrexec-agent, terminating");
                  return 1;
              }
              /* rdset may be outdated at this point, calculate it again. */
              continue;
          }

          if (nfds > 1 && fds[1].revents)
              handle_new_client();

          while (libvchan_data_ready(vchan))
              handle_message_from_agent();
  ```

  What goes wrong:
  1. On Linux, `ppoll(2)` (`do_sys_poll` + `restore_user_sigmask`) polls FDs first; if any FD in `fds[]` is already ready (`POLLIN`), `ppoll()` returns `ret > 0` immediately and restores the caller's blocked signal mask (`SIGCHLD` blocked) *before* returning to userspace, so pending `SIGCHLD` is never delivered and `child_exited` remains `0`. (Confirmed directly on Linux 6.8: across 5 consecutive rounds of 10 exiting children with a ready FD on `ppoll(..., &zero, &empty)`, `ppoll` returned `ret=1`, `got_sigchld=0` every round, leaving 50/50 unreaped zombies.)
  2. The guest can deterministically guarantee `fds[0]` (`libvchan_fd_for_select(vchan)`) is `POLLIN` on *every* `ppoll_vchan()` call across reconnect cycles:
     - When opening a new control vchan server, the guest pre-populates `MSG_HELLO` followed by up to 256 valid `MSG_TRIGGER_SERVICE3` requests (for any service name, even one denied by policy) into the ring and triggers an event-channel notification once dom0 binds (`cli_live == 1`). Because `MSG_HELLO` is already buffered in the ring, `handle_agent_hello()` (`libxenvchan_recv`) reads it without calling `libxenvchan_wait()`, leaving `fds[0]` readable when `main()` enters `ppoll_vchan()`. That `ppoll_vchan()` returns `1` without delivering `SIGCHLD`, drains the evtchn, and enters `while (libvchan_data_ready(vchan))` to fork 256 children.
     - As soon as the guest observes `ring->right.cons` advance past `MSG_HELLO` (while dom0 is executing forks #2..#256), the guest removes its XenStore entry, sets `srv_live = 0`, and sends an event-channel notification. Because all remaining messages are already in the ring, `libxenvchan_recv()` finishes all 256 messages without checking `srv_live` or calling `libxenvchan_wait()`, leaving `fds[0]` readable again before `main()` loops back to `ppoll_vchan()`.
     - The next `ppoll_vchan()` returns `1` without delivering `SIGCHLD`, `!libvchan_is_open(vchan)` invokes `handle_agent_restart()`, which clears all 256 `policy_pending[i].pid` entries without reaping (`1628-1632`) and reconnects to the guest's fresh vchan server. `main()` hits `continue;` (`1800`) with `child_exited == 0` and repeats.
  3. Each cycle leaks up to 256 unreaped zombie processes in dom0 with no upper bound. Unreaped zombies remain charged to `qubesd.service`'s cgroup `pids.current` (`TasksMax`), dom0 `qubes`-group user `RLIMIT_NPROC`, and global `pid_max` / non-swappable dom0 kernel slab memory. Once `qubesd.service`'s `TasksMax` (or dom0 user `RLIMIT_NPROC`) is exhausted, `qubesd` fails to fork (`EAGAIN`, breaking VM start/stop/management) and *other* running qubes' `qrexec-daemon` processes hit `fork() == -1 -> exit(1)` (`1297-1299`), permanently killing qrexec for innocent qubes (`sys-net`, `sys-firewall`, `vault`, etc.) until they are restarted. (Note: if the attacking guest instead triggers an allowed dom0 service such as `qubes.GetDate` or `qubes.NotifyTools` — allowed by default for `@anyvm dom0 allow` in `90-default.policy` — and withholds the data vchan so `run_qrexec_to_dom0` blocks for 5s, `handle_agent_restart()` also leaks unbounded concurrent live children.)
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Preconditions: Any compromised guest with root/control over its own control vchan (port 512) and its own XenStore subtree `/local/domain/<domid>/data/vchan/0/512`. Works under default Qubes OS 4.3/4.4 settings, with zero user interaction and even if *every* qrexec policy for that qube is `deny`.
  - Unverified assumptions: Exact stock dom0 `DefaultTasksMax` limit and confirmation that `runuser` leaves `qrexec-daemon` inside `qubesd.service`'s cgroup on live Qubes 4.3.2 (even if moved to `user.slice`, all `qrexec-daemon` processes still share the dom0 `user` UID `RLIMIT_NPROC` and `user.slice` `TasksMax`); live Xen `/dev/xen/evtchn` `POLLIN` timing during `handle_agent_restart()`. Also note that if the attacker overshoots `TasksMax` and causes its *own* `qrexec-daemon`'s `fork()` to return `-1`, its own daemon exits and PID 1 reaps its zombies, though any innocent qube's `qrexec-daemon` that hit `fork() == -1` in the meantime remains permanently dead and the attacker knows the exact zombie count it spawned to hold right below the cap.
- **Decisive observation for a verification test (describe only):**
  Start a throwaway qube whose control vchan peer repeatedly queues batches of denied `MSG_TRIGGER_SERVICE3` requests with an already-pending event-channel notification before `ppoll_vchan()`, disconnects with `srv_live = 0` + notify while dom0 drains the batch, and immediately re-publishes port 512. In dom0, monitor `ps -o pid,ppid,stat,comm --ppid <qrexec-daemon-pid>` and `/sys/fs/cgroup/.../pids.current` across 3+ reconnect cycles: before the fix (unconditional `reap_children()` + reaping/limiting across restarts), zombie child count under `qrexec-daemon` grows monotonically past `MAX_CLIENTS` (e.g., > 256, > 512, > 768) without ever being reaped while `qrexec-daemon` stays alive; after the fix (calling `reap_children()` unconditionally on each loop iteration and inside `handle_agent_restart()`), zombie count returns to 0 on every cycle.
- **Duplicate check:**
  - Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
    - `ADV:25-LOW` (`25-LOW-qvm-template-u2f-and-defense-in-depth.md:199`) noted that `handle_agent_restart()` (`1620-1625`) clears `policy_pending` without killing still-running policy children (regarding `SOCKET<fd>` ident reuse after restart).
    - `ADV:16-LOW`, `ADV:31-MEDIUM`, `QubesOS/qubes-issues#11399`, and `QubesOS/qubes-core-qrexec#256` cover `reap_children()` leaking `policy_pending` slots for signal-killed children (`822-823`).
    - Neither reported `main()`'s `SIGCHLD` starvation via Linux `ppoll(2)` ready-FD signal suppression (`1753-1756, 1769-1770, 1785`) or the resulting unbounded dom0 zombie accumulation and `qubesd.service` task exhaustion. **New** (distinct root cause in `main()`, compounding `ADV:25-LOW`'s observation in `handle_agent_restart()`).
- **Other tree (`r44`):** **Yes — identical.** `r44` `qubes-core-qrexec/daemon/qrexec-daemon.c:1690-1814` (`main`) and `1594-1664` (`handle_agent_restart`) are byte-for-byte identical to `r43`.
- **Cross-repo variant check:**
  Ran `qubesidx.py similar r43:qubes-core-qrexec/daemon/qrexec-daemon.c:main` and `qubesidx.py query 'SIGCHLD blocked ppoll_vchan child_exited reap_children event loop'`. Checked hits:
  - `qubes-core-qrexec/agent/qrexec-agent.c:1050-1145` (`main`, similar rank 2, query rank 7): uses the exact same `SIGCHLD`-blocked + `ppoll_vchan` + `if (child_exited) reap_children()` pattern; however, `qrexec-agent` runs inside the lower-trust guest with dom0 as its vchan peer (not a higher-trust victim against an untrusted guest) and has no agent-restart slot wipe.
  - `qubes-core-qrexec/libqrexec/process_io.c:142-305` (`qrexec_process_io`): uses the same `SIGCHLD`-blocked + `ppoll(..., &pollmask)` + `if (*sigchld)` pattern (`142-144, 209, 299-302`), so a peer keeping `fds[FD_VCHAN]` ready can delay reaping the single `local_pid` of one RPC invocation, but each process manages at most 1 child (no unbounded zombie accumulation).
  - `qubes-core-qubesdb/daemon/db-daemon.c:541` (`qubesdb-daemon`): does not fork per-request children or rely on `SIGCHLD` gating.
  - `qubes-gui-daemon/gui-daemon/xside.c:4927-5157` (`main`, similar rank 12): does not block `SIGCHLD` or fork per-request children in a `ppoll` loop.
  - `qubes-app-linux-split-gpg/src/multiplex.c:47-76` (query rank 11-12): reaps directly in `sigchld_handler` without `SIGCHLD`-blocked `ppoll_vchan`.
- **Confidence:** `high` — every step of the code path is verified in both `r43` and `r44` source, `libxenvchan.so` disassembly (`libxenvchan_recv` skips `libxenvchan_wait` and `libxenvchan_is_open` when ring bytes are ready), `qubesd.service`, and a local Linux 6.8 `ppoll(2)` check confirming `got_sigchld=0` and 50/50 unreaped zombies across 5 rounds with a ready FD.

---

## LEAD Q43-D-0019-02 | qubes-core-qrexec/daemon/qrexec-daemon.c:1806 | Unbounded libvchan_data_ready() drain loop in main() starves SIGTERM, reap_children(), and local clients

- **Trust boundary:** `guest -> dom0` (compromised guest controlling its control vchan ring page attacking its dom0 `qrexec-daemon` and any dom0 or peer `qrexec-client` connecting to `/var/run/qubes/qrexec.<domid>`).
- **Call chain:**
  - `qubes-core-qrexec/daemon/qrexec-daemon.c:1806-1807` (`main`) -> `handle_message_from_agent()` (`1454-1595`) -> `handle_connection_terminated()` (`1320-1339`) -> `release_vchan_port()` (`549-557`).
  - Connecting dom0/peer clients enter `qubes-core-qrexec/daemon/qrexec-daemon-common.c:266-273` (`connect_unix_socket`) -> `handle_daemon_handshake()` (`66-102`) -> `read_all()` (no timeout).
- **Attacker-controlled inputs and vulnerable code:**
  The guest owns the control vchan shared ring page (`ring->right.prod` and ring data bytes) polled by `libvchan_data_ready(vchan)`.

  ```c
  // qubes-core-qrexec/daemon/qrexec-daemon.c:1803-1812
          if (nfds > 1 && fds[1].revents)
              handle_new_client();

          while (libvchan_data_ready(vchan))
              handle_message_from_agent();

          for (size_t i = 2; i < nfds; i++) {
              if (fds[i].revents)
                  handle_message_from_client(fds[i].fd);
          }
  ```

  What goes wrong:
  1. `while (libvchan_data_ready(vchan))` has no per-iteration message cap and never checks `terminate_requested`, `child_exited`, or `libvchan_is_open(vchan)`. A guest continuously feeding valid 16-byte `MSG_CONNECTION_TERMINATED` messages (with a valid port in `[VCHAN_BASE_DATA_PORT, VCHAN_BASE_DATA_PORT + MAX_CLIENTS)` and a non-matching `connect_domain`) produces zero response traffic (so the dom0->guest ring never fills) and traps `main()` inside lines `1806-1807` indefinitely.
  2. While trapped in `1806-1807`, `qrexec-daemon`: (a) pegs 100% of one dom0 CPU core continuously; (b) never returns to `while (!terminate_requested)` (`1765`), ignoring `SIGTERM` indefinitely; (c) never reaches `reap_children()` (`1769-1770`), leaving up to 256 exited `policy_pending` children unreaped; and (d) completely starves `handle_new_client()` (`1804`) and `handle_message_from_client()` (`1811`), causing any dom0 (`qubesd` `run_service`, `qvm-run`, `qrexec-client`) or peer `qrexec_execute_vm` connecting to `/var/run/qubes/qrexec.<vm>` to block indefinitely in `handle_daemon_handshake()` (`read_all()` has no timeout, and `qrexec-client -w` only applies later to data-vchan setup).
  3. Similarly, because `1806` invokes `handle_message_from_agent()` whenever `libvchan_data_ready(vchan) != 0` without verifying that a complete `struct msg_header` and payload are buffered (unlike `qubes-core-qubesdb/daemon/db-cmds.c:712-732`), writing a partial message (e.g., 1 byte) causes `handle_message_from_agent()` to block indefinitely inside blocking `libvchan_recv()` (`1458`), starving `reap_children()` and all local clients until the guest completes the frame or disconnects.
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Preconditions: Any compromised guest controlling its control vchan (port 512) under default Qubes OS 4.3/4.4.
  - Scope caveats: Each guest has its own `qrexec-daemon`, and `qubesd` tears down VMs by destroying the Xen domain rather than sending `SIGTERM` to `qrexec-daemon`; furthermore, a compromised guest can already hang callers targeting it at the data-vchan/RPC layer. The dom0-level impacts are 100% single-core dom0 CPU spin, unresponsiveness to `SIGTERM`, inability to reap children, and hanging `qrexec-client` callers before `-w` timeout takes effect.
- **Decisive observation for a verification test (describe only):**
  In a throwaway qube (or `libvchan-socket` daemon test harness), continuously stream valid 16-byte `MSG_CONNECTION_TERMINATED` messages over the control vchan while sending `SIGTERM` to `qrexec-daemon` and attempting a local `connect()` + `MSG_HELLO` read on `/var/run/qubes/qrexec.<domid>`. Before the fix (bounding messages per loop iteration and checking `terminate_requested`), `qrexec-daemon` stays alive after `SIGTERM`, consumes ~100% CPU, and never sends `MSG_HELLO` to the connecting local client; after the fix, `qrexec-daemon` exits cleanly on `SIGTERM` and services local clients between bounded batches.
- **Duplicate check:**
  - Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`: not previously reported (distinct from `qubes-core-qrexec#259` idle wakeup, `#261` >4 KiB payload, and `#256` `policy_pending` OOB/signal leak). **New**.
- **Other tree (`r44`):** **Yes — identical.** `r44` `qubes-core-qrexec/daemon/qrexec-daemon.c:1799-1800` has the exact same unbounded `while (libvchan_data_ready(vchan)) handle_message_from_agent();` loop.
- **Cross-repo variant check:**
  Ran `qubesidx.py query 'while libvchan_data_ready handle message from agent unbounded loop'` and `qubesidx.py similar r43:qubes-core-qrexec/daemon/qrexec-daemon.c:main`. Checked hits:
  - `qubes-core-qubesdb/daemon/db-daemon.c:541-560` (Linux) and `283-294` (Windows) (via `db-cmds.c:707-786`, query rank 10): dom0 `qubesdb-daemon` has an unbounded `while (libvchan_data_ready(d->vchan))` loop with no per-iteration cap (sibling starvation variant in dom0, though `handle_vchan_data()` avoids partial-message blocking by checking `libvchan_data_ready` >= header/payload length and returning `2` to break).
  - `qubes-vmm-xen-stubdom-linux/helpers/vchan-socket-proxy.c:286-291` (`discard_buffers`, query rank 20): dom0 helper runs an unbounded `while (libxenvchan_data_ready(ctrl))` loop reading from an untrusted stubdomain during disconnect (sibling variant; `XV-SW02/VARIANTS.md` previously noted its `exit(1)` path on blocking read). `data_loop` at `370` is bounded by `outsiz < BUFSIZE`.
  - `qubes-core-qrexec/agent/qrexec-agent.c:1135-1136` (`main`, similar rank 2): identical `while (libvchan_data_ready(ctrl_vchan)) handle_server_cmd();`, but runs inside the guest reading from trusted dom0 (reverse trust direction).
  - `qubes-gui-daemon/gui-daemon/xside.c:1321-1326` (`discard_vchan_data`, query rank 8): bounded by `size` argument (`while (size > 0)`), not unbounded.
- **Confidence:** `medium` — the unbounded loop, `SIGTERM` unresponsiveness, `reap_children()` starvation, partial-frame blocking, and timeout-less `handle_daemon_handshake` hang are directly confirmed in source, rated `medium` because `qubesd` normally relies on Xen domain destruction rather than `SIGTERM` and a compromised guest can already stall RPC callers directed at it.

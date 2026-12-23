# Security Audit Findings: Q44-G-0032

## LEAD Q44-G-0032-01 | qubes-core-qrexec/daemon/qrexec-daemon.c:1799 | Unbounded vchan drain loop enables dom0 CPU/event-loop starvation, log disk exhaustion, and partial-header blocking

- **Trust boundary & call chain:**
  `guest -> dom0` (compromised AppVM, DispVM, or TemplateVM attacking its dom0 `qrexec-daemon` process and shared dom0 resources: CPU, `/` disk space, and peer/dom0 callers connecting to `/var/run/qubes/qrexec.<vm>`).
  Call chain:
  1. `qubes-core-admin/qubes/vm/qubesvm.py:2587-2631` (`QubesVM.start_qrexec_daemon`) launches `/usr/sbin/qrexec-daemon` in dom0 via `runuser` without `-D`, so `init()` (`qubes-core-qrexec/daemon/qrexec-daemon.c:368-383`) opens `/var/log/qubes/qrexec.<vm>.log` (`O_WRONLY | O_CREAT | O_TRUNC`) and redirects `stdout`/`stderr` to it.
  2. `qubes-core-qrexec/daemon/qrexec-daemon.c:1746-1749` (`main`) blocks `SIGCHLD` in the process signal mask; `SIGCHLD` is only unblocked atomically inside `ppoll_vchan()` (`qrexec-daemon.c:1778` -> `libqrexec/txrx-vchan.c:32-49`).
  3. `qubes-core-qrexec/daemon/qrexec-daemon.c:1799-1800` (`main`) loops `while (libvchan_data_ready(vchan)) handle_message_from_agent();` with no per-iteration limit, no `terminate_requested` check, and no `>= (int)sizeof(struct msg_header)` check.
  4. `handle_message_from_agent()` (`qrexec-daemon.c:1446-1587`) calls blocking `libvchan_recv(vchan, &untrusted_hdr, sizeof(untrusted_hdr))` (`qubes-core-vchan-xen/vchan/io.c:301-318` -> `libvchan__wait_event()` at `io.c:187-218`), then dispatches `MSG_CONNECTION_TERMINATED` (`1317-1336`, silent no-op for non-matching `connect_domain`) or `MSG_TRIGGER_SERVICE3`/`4` (`1487-1580`, which logs via `LOG(ERROR, ...)` -> `libqrexec/log.c:55-73` `fprintf`/`fflush`, sends `MSG_SERVICE_REFUSED`, and returns without exiting on invalid `request_id` or empty `service_name`).

- **Attacker control, vulnerable code, and failure modes:**
  Any compromised guest owns the server end of its control vchan (`VCHAN_BASE_PORT`, 4096-byte rings) and writes arbitrary bytes into the guest->dom0 ring while controlling how fast it drains the dom0->guest ring.

  Vulnerable code (`qubes-core-qrexec/daemon/qrexec-daemon.c:1758-1806`):
  ```c
      while (!terminate_requested) {
          struct timespec timeout = { 1, 0 };
          int ret;

          if (child_exited)
              reap_children();
          ...
          if (nfds > 1 && fds[1].revents)
              handle_new_client();

          while (libvchan_data_ready(vchan))
              handle_message_from_agent();

          for (size_t i = 2; i < nfds; i++) {
              if (fds[i].revents)
                  handle_message_from_client(fds[i].fd);
          }
      }
  ```

  Three distinct availability / resource-exhaustion effects follow from lines `1799-1800`:
  1. **Unbounded event-loop starvation & 100% dom0 CPU spin:** By continuously writing valid 16-byte `MSG_CONNECTION_TERMINATED` frames (`connect_port = VCHAN_BASE_DATA_PORT`, non-matching `connect_domain`), the guest keeps `libvchan_data_ready(vchan) > 0` continuously. `handle_connection_terminated()` performs zero syscalls and never exits, so `main()` never leaves lines `1799-1800`: the dom0 `qrexec-daemon` spins at 100% CPU, ignores `SIGTERM` (`terminate_requested` is only checked at `1758`), leaves `SIGCHLD` blocked so `reap_children()` never runs (leaving exited policy children as zombies up to 256 slots), and stops servicing `/var/run/qubes/qrexec.<vm>` (stalling dom0 clients or any honest peer qube's `qrexec_execute_vm()` child in `handle_daemon_handshake()`, which has no timeout at `qrexec-daemon-common.c:72-109`).
  2. **Unthrottled dom0 root-filesystem disk exhaustion (`/var/log/qubes/qrexec.<vm>.log`):** By continuously sending valid-length `MSG_TRIGGER_SERVICE3` or `MSG_TRIGGER_SERVICE4` frames with an invalid `request_id` byte (e.g., byte `0x01`) or empty `service_name` while draining the 40-byte `MSG_SERVICE_REFUSED` replies, the guest drives `handle_message_from_agent()` inside the uncapped `while` loop to call `LOG(ERROR, ...)` (`validate_request_id()` at `1422` or `validate_service_name()` at `1433`) and `return` without exiting. Each ~41-byte guest frame appends ~140 bytes (with `fflush()`) to `/var/log/qubes/qrexec.<vm>.log` on dom0's root filesystem (`/`), with no rate limiting and no file-size cap (and no `logrotate` size limit in `qubes-core-qrexec` or `qubes-core-admin`). Filling dom0 `/` persistently denies service to `qubesd` and all other qubes even after the offending qube shuts down.
  3. **Partial-header blocking ignoring `SIGTERM`:** Because line `1799` tests `libvchan_data_ready(vchan)` (truthy for any `>= 1` byte) instead of `>= (int)sizeof(struct msg_header)`, writing 1..7 bytes causes `handle_message_from_agent()` to enter blocking `libvchan_recv(vchan, &untrusted_hdr, 8)`. Inside `qubes-core-vchan-xen/vchan/io.c:309-316`, `libvchan_recv()` waits in `libvchan__wait_event(ctrl, false)` (`io.c:195-196`), which loops unconditionally on `errno == EINTR`, ignoring `SIGTERM` until `SIGKILL` or Xen domain destruction (`@releaseDomain`).

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Preconditions: Any default running qube (AppVM, DispVM, or TemplateVM) with root/compromised `qrexec-agent` access to its own control vchan (`VCHAN_BASE_PORT`). Zero special qrexec policy rules and zero user interaction are required.
  - Caveats / unverified assumptions:
    - Under Qubes OS's QSB policy, pure availability / dom0 log-disk-fill issues are treated as non-QSB (marmarek closed `qubes-vmm-xen#230` for a `xenconsoled` log cap; see `ADV:60-MEDIUM`).
    - Exact log write throughput, dom0 `/` free-space exhaustion time, and whether a deployed dom0 has an external `/etc/logrotate.d/` rule for `/var/log/qubes/qrexec.*.log` (none exists in the `r44` `qubes-core-qrexec` or `qubes-core-admin` source trees) were determined from source only and not measured on a live Qubes dom0.
    - For the log-flood path, bounding `while (libvchan_data_ready(vchan))` alone only restores event-loop fairness; preventing dom0 disk fill additionally requires rate-limiting or capping `/var/log/qubes/qrexec.<vm>.log` (in `init()` / `handle_message_from_agent()` / `libqrexec/log.c`, outside lines `1690-1814`).
    - For the partial-header hang, dom0 `qubesd` normally tears down `qrexec-daemon` by destroying the Xen domain (triggering `@releaseDomain` on `death_xs`) rather than sending `SIGTERM`, so the `SIGTERM`-ignore effect surfaces primarily on explicit daemon termination or when combined with the known `vchan/io.c` PR #48 death-watch TOCTOU.

- **Decisive verification observation (description only):**
  1. Against a real `qrexec-daemon` (connected over vchan or `libvchan-socket` with stderr redirected to a log file as in `init()`): feed a continuous stream of 16-byte `MSG_CONNECTION_TERMINATED` frames (`connect_port = 513`, `connect_domain = -1`), send `SIGTERM` to `qrexec-daemon`, and attempt a local `AF_UNIX` client connection; observe before a fix that `qrexec-daemon` stays at ~100% CPU, does not exit on `SIGTERM`, leaves exited child processes unreaped, and never answers the client handshake until the stream stops, whereas after adding a per-iteration cap and `terminate_requested` check it exits cleanly on `SIGTERM` and services clients.
  2. Feed a sustained burst of valid-length `MSG_TRIGGER_SERVICE3` frames with an invalid `request_id` byte while draining `MSG_SERVICE_REFUSED`; observe `/var/log/qubes/qrexec.<vm>.log` growing without bound at megabytes per second while `qrexec-daemon` stays alive.
  3. Write a single byte (`1 < sizeof(struct msg_header)`) to the control vchan and send `SIGTERM`; observe `qrexec-daemon` stays blocked inside `libvchan_recv()` and fails to exit until `SIGKILL` or vchan disconnect.

- **Duplicate check (`history.tsv` and `ref/tracker/`):**
  **New** for `qrexec-daemon.c:1799-1800`. Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - `QSB-038`, `QSB-087`, `QSB-089`: unrelated (qube-name validation, incoming service log injection, service-request length corruption).
  - `ADV:16`, `ADV:25`, `ADV:31`, `h01-qrexec-c`, `qubes-issues#11331`, `#11377`, `#11399`: cover >4 KiB control-ring exit (`L1`), `handle_agent_restart()` stale children (`L2`), `policy_pending[256]` OOB log read (`L3`), `reap_children()` signal-killed slot leak (`L4`), `cmd->cmdline` NULL deref (`L4`), and `fd >= MAX_CLIENTS` / vchan-port exhaustion (`L10d`), none of which cover the unbounded `while (libvchan_data_ready(vchan))` loop, dom0 `qrexec.<vm>.log` disk exhaustion, or partial-header blocking at `1799-1800`.
  - `ADV:60-MEDIUM` (`xenconsoled` unbounded dom0 console logs) and `ADV:61-MEDIUM` (QEMU stubdom GUI log flood) cover the same dom0 disk-fill bug class in different components, not `qrexec-daemon`.
  - `ref/tracker/docs/audits/upstream-delta-2026-12-14.md` covers the `qubes-core-vchan-xen` PR #48 blocking TOCTOU in `vchan/io.c`, not `qrexec-daemon.c:1799-1800`.

- **`r43` comparison:**
  **Present and byte-identical in `r43`.** `main()` in `/srv/lanes/qubeswave/trees/r43/qubes-core-qrexec/daemon/qrexec-daemon.c:1698-1819` is identical to `r44:1691-1812`, with the same `while (libvchan_data_ready(vchan)) handle_message_from_agent();` at `r43:1806-1807`.

- **Cross-repo variant check (`qubesidx.py similar` and `qubesidx.py query`):**
  Ran `qubesidx.py similar -k 10 r44:qubes-core-qrexec/daemon/qrexec-daemon.c:main` and `qubesidx.py query --tree r44 -k 10 'libvchan_data_ready while loop event starvation SIGCHLD'`, plus direct inspection of matching vchan event loops:
  - `qubes-core-qrexec/agent/qrexec-agent.c:1137-1138` (`main`): identical `while (libvchan_data_ready(ctrl_vchan)) handle_server_cmd();` pattern, but in the `dom0 -> guest` direction (trusted dom0 peer, not untrusted guest -> dom0).
  - `qubes-core-qubesdb/daemon/db-daemon.c:541-557` (`mainloop`): similar unbounded `while (libvchan_data_ready(d->vchan))` loop in a dom0 daemon that can starve clients and `SIGTERM` under continuous guest traffic; unlike `qrexec-daemon.c:1799`, it checks `if (handle_ret == 2) break;` to avoid blocking on partial frames.
  - `qubes-gui-daemon/pulse/pacat-simple-vchan.c:454` (`vchan_rec_callback`): checks `while (libvchan_data_ready(u->rec_ctrl) >= (int)sizeof(cmd))` (avoids partial-header blocking, though still uncapped per callback; already noted in `ref/tracker/work/COUNCIL/RESUBMIT-gui-daemon-w2b-200`).
  - `qubes-vmm-xen-stubdom-linux/helpers/vchan-socket-proxy.c:286` (`discard_buffers`) and `:370` (`data_loop`): `data_loop` bounds reads with `&& outsiz < BUFSIZE`, while `discard_buffers` has an unbounded `while (libxenvchan_data_ready(ctrl))` loop (stubdom/dom0 helper).
  - `qubes-gui-daemon/gui-common/txrx-vchan.c:94-140` (`read_data`, `wait_for_vchan_or_argfd_once`): bounded by caller-requested `size` in `read_data()`, with 1000 ms poll timeout in `wait_for_vchan_or_argfd_once()`.

- **Confidence:** `medium`
  The unbounded drain loop, lack of `terminate_requested` / header-size checks, unthrottled dom0 error logging, and `EINTR`-ignoring `libvchan_recv()` wait are directly verified in the `r44` and `r43` source trees. Rated `medium` rather than `high` because Qubes OS classifies availability/log-cap DoS as non-QSB, the dom0 disk-fill vector also depends on missing log throttling/caps outside this chunk (`init()`, `handle_message_from_agent()`, `libqrexec/log.c`), and the live dom0 disk-fill throughput was not measured here.

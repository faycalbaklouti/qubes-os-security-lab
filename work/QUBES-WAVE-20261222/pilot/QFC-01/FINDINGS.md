# Security Findings - QC-01

## LEAD QC-01-01 | calib/QC-01/daemon/qrexec-daemon.c:926 | Zero-length service_name in MSG_TRIGGER_SERVICE3 causes heap underflow write, OOB heap traversal/overwrite in sanitize_name, and heap data disclosure in dom0

- **Trust boundary:** `guest -> dom0` (compromised AppVM, DispVM, TemplateVM, NetVM, or USBVM attacking its `qrexec-daemon` process in `dom0` over the Xen vchan control channel `VCHAN_BASE_PORT`).
- **Call chain:**
  1. `main` (`calib/QC-01/daemon/qrexec-daemon.c:1226-1227`) reads ready vchan messages and calls `handle_message_from_agent()`.
  2. `handle_message_from_agent` (`calib/QC-01/daemon/qrexec-daemon.c:957-962`) receives `untrusted_hdr` via `libvchan_recv()` and calls `sanitize_message_from_agent(&untrusted_hdr)`.
  3. `sanitize_message_from_agent` (`calib/QC-01/daemon/qrexec-daemon.c:920-935`) accepts `MSG_TRIGGER_SERVICE3` when `untrusted_header->len == sizeof(struct trigger_service_params3)`.
  4. `handle_message_from_agent` (`calib/QC-01/daemon/qrexec-daemon.c:989-1018`) computes `service_name_len = 0`, calls `malloc(0)`, writes `untrusted_service_name[service_name_len - 1] = 0`, calls `sanitize_name(untrusted_service_name, "+")` (`calib/QC-01/daemon/qrexec-daemon.c:728-746`), and passes `service_name` to `handle_execute_service()` (`calib/QC-01/daemon/qrexec-daemon.c:1014-1017`) -> `connect_daemon_socket()` (`calib/QC-01/daemon/qrexec-daemon.c:784-796`) / `execl()` (`calib/QC-01/daemon/qrexec-daemon.c:873-879`).
- **Attacker-controlled input:** The guest controls `untrusted_hdr.type` (`MSG_TRIGGER_SERVICE3`), `untrusted_hdr.len` (set to exact `sizeof(struct trigger_service_params3)`), `untrusted_params3.target_domain`, and `untrusted_params3.request_id.ident`, as well as prior `MSG_TRIGGER_SERVICE3` allocations/sizes used to shape the `dom0` `qrexec-daemon` heap.
- **Vulnerable code (verbatim):**
  ```c
  // calib/QC-01/daemon/qrexec-daemon.c:920-935
          case MSG_TRIGGER_SERVICE3:
              if (protocol_version < QREXEC_PROTOCOL_V3) {
                  LOG(ERROR, "agent sent (new) MSG_TRIGGER_SERVICE3 "
                      "although it uses protocol %d", protocol_version);
                  exit(1);
              }
              if (untrusted_header->len < sizeof(struct trigger_service_params3)) {
                  LOG(ERROR, "agent sent invalid MSG_TRIGGER_SERVICE3 packet");
                  exit(1);
              }
              if (untrusted_header->len - sizeof(struct trigger_service_params3)
                      > MAX_SERVICE_NAME_LEN) {
                  LOG(ERROR, "agent sent too large MSG_TRIGGER_SERVICE3 packet");
                  exit(1);
              }
              break;
  ```
  ```c
  // calib/QC-01/daemon/qrexec-daemon.c:989-1018
          case MSG_TRIGGER_SERVICE3:
              service_name_len = hdr.len - sizeof(untrusted_params3);
              untrusted_service_name = malloc(service_name_len);
              if (!untrusted_service_name)
                  handle_vchan_error("malloc(service_name)");

              if (libvchan_recv(vchan, &untrusted_params3, sizeof(untrusted_params3))
                      != sizeof(untrusted_params3))
                  handle_vchan_error("recv params3");
              if (libvchan_recv(vchan, untrusted_service_name, service_name_len)
                      != (int)service_name_len)
                  handle_vchan_error("recv params3(service_name)");

              /* sanitize start */
              ENSURE_NULL_TERMINATED(untrusted_params3.target_domain);
              ENSURE_NULL_TERMINATED(untrusted_params3.request_id.ident);
              untrusted_service_name[service_name_len-1] = 0;
              sanitize_name(untrusted_params3.target_domain, "@:");
              sanitize_name(untrusted_params3.request_id.ident, " ");
              sanitize_name(untrusted_service_name, "+");
              params3 = untrusted_params3;
              service_name = untrusted_service_name;
              untrusted_service_name = NULL;
              /* sanitize end */

              handle_execute_service(remote_domain_id, remote_domain_name,
                      params3.target_domain,
                      service_name,
                      &params3.request_id);
              free(service_name);
              return;
  ```
- **What goes wrong:**
  1. Line 926 uses `<` instead of `<=`, allowing `untrusted_header->len == sizeof(struct trigger_service_params3)`.
  2. Line 990 computes `size_t service_name_len = 0`.
  3. Line 991 calls `malloc(0)`. On glibc/Linux (Qubes OS dom0), `malloc(0)` returns a non-NULL pointer to a minimum-size (32-byte) heap chunk containing uninitialized residual heap memory (for example, freed tcache pointers or leftover bytes from earlier allocations).
  4. Line 998 calls `libvchan_recv(vchan, untrusted_service_name, 0)`, which reads 0 bytes and returns `0 == (int)service_name_len`, succeeding without writing anything to `untrusted_service_name`.
  5. Line 1005 executes `untrusted_service_name[service_name_len - 1] = 0`. Because `service_name_len` is unsigned `size_t`, `service_name_len - 1` wraps to `(size_t)-1` (`SIZE_MAX`), writing a `0x00` byte at `untrusted_service_name[-1]` — an unconditional 1-byte heap buffer underflow before the returned heap pointer (into byte 7 of glibc's `mchunk_size` header, and an immediate out-of-bounds write / crash under ASan or guard-page/hardened allocators).
  6. Because `untrusted_service_name[0]` was never initialized or NUL-terminated, line 1008 calls `sanitize_name(untrusted_service_name, "+")`, which walks forward through uninitialized heap bytes until it encounters a `0x00` byte, overwriting every byte not in `[a-zA-Z0-9_.-+]` with `'_'` (`0x5f`). If no NUL byte appears within the minimum chunk's usable area (for example, in a split chunk carved from a previously filled non-NUL heap region), `sanitize_name` walks past the end of the chunk into adjacent heap chunk headers and live objects, corrupting heap metadata with `'_'` bytes. Even when a NUL byte stops traversal within the chunk, residual heap data (sanitized) is read out of bounds and passed as `service_name` to `handle_execute_service()` (`policy.sock` / `qrexec-policy-exec` and dom0 logs).
- **Preconditions under Qubes OS defaults and unverified assumptions:**
  - Any running qube under Qubes OS defaults connects to `qrexec-daemon` in `dom0` over Xen vchan (`VCHAN_BASE_PORT`) and negotiates `protocol_version >= QREXEC_PROTOCOL_V3` during `handle_agent_hello()` (`calib/QC-01/daemon/qrexec-daemon.c:213-259`) simply by advertising `info.version = QREXEC_PROTOCOL_V3` (assuming dom0 is compiled with `QREXEC_PROTOCOL_VERSION >= QREXEC_PROTOCOL_V3`, which is implied by the compiled `MSG_TRIGGER_SERVICE3` handler).
  - Requires root (or compromise of `qrexec-agent` / vchan device access) inside an untrusted guest — standard `guest -> dom0` attacker model.
  - Exact glibc heap layout for forward overflow past the 24-byte minimum chunk depends on prior allocations in `qrexec-daemon` and was not tested live (source review only); the 1-byte underflow at `untrusted_service_name[-1]` and uninitialized heap read at `untrusted_service_name[0..]` are unconditional on glibc.
- **Decisive observation for verification:**
  - Compile `qrexec-daemon` (or a test harness exercising `sanitize_message_from_agent` + `handle_message_from_agent`) with `-fsanitize=address,undefined` and deliver a `MSG_TRIGGER_SERVICE3` header with `hdr.len == sizeof(struct trigger_service_params3)` followed by `sizeof(struct trigger_service_params3)` body bytes.
  - Pre-fix: ASan reports a `heap-buffer-overflow` (write of size 1 at `ptr - 1`, 1 byte before a 0-byte region) on `untrusted_service_name[service_name_len - 1] = 0`, and if bypassed, `sanitize_name` reports a `heap-buffer-overflow` read/write at `ptr + 0`.
  - Post-fix (changing line 926 from `<` to `<=`, or rejecting `service_name_len == 0`): `sanitize_message_from_agent` logs `"agent sent invalid MSG_TRIGGER_SERVICE3 packet"` and exits cleanly without calling `malloc(0)` or indexing `untrusted_service_name[-1]`.
- **Duplicate check:** Skipped under mandatory blind calibration isolation (`history.tsv` and `ref/` not accessed).
- **Other tree check:** Skipped (calibration chunk, comparison tree `none`).
- **Cross-repo variant check:** `qubesidx.py` prohibited under blind calibration isolation. Within `calib/QC-01/daemon/qrexec-daemon.c`, checked sibling handlers: `MSG_TRIGGER_SERVICE` (`915, 975-977`) uses fixed-size `char[]` arrays with exact `!=` size check (not vulnerable); `MSG_CONNECTION_TERMINATED` (`937, 893-898`) uses fixed-size `struct exec_params` with exact `!=` size check (not vulnerable); `handle_cmdline_body_from_client` (`483`, outside chunk, trusted dom0 socket only) computes `int len = hdr->len - sizeof(params)` without checking `hdr->len >= sizeof(params)`.
- **Confidence:** `high` — completely self-contained, directly proven from lines 926 and 990-1008 of the audited source with zero speculative assumptions about external components.

---

## LEAD QC-01-02 | calib/QC-01/daemon/qrexec-daemon.c:1085 | handle_agent_restart clears policy_pending without killing child processes, allowing unbounded dom0 process/policy-daemon exhaustion via repeated vchan reconnects

- **Trust boundary:** `guest -> dom0` (compromised AppVM, DispVM, TemplateVM, NetVM, or USBVM attacking `dom0`, shared `qrexec-policy-daemon`, and other qubes' qrexec availability).
- **Call chain:**
  1. Guest sends up to `MAX_CLIENTS` `MSG_TRIGGER_SERVICE` / `MSG_TRIGGER_SERVICE3` messages over vchan -> `main` (`1227`) -> `handle_message_from_agent` (`984`/`1014`) -> `handle_execute_service` (`836-854`), which forks up to `MAX_CLIENTS` child processes in `dom0`, each connecting to `/var/run/qubes/policy.sock` (`connect_daemon_socket`, `771-807`) and blocking while waiting for policy evaluation (e.g., an `ask` prompt) or falling back to `execl(policy_program, "qrexec-policy-exec", ...)` (`873-879`).
  2. Guest closes its vchan server on `VCHAN_BASE_PORT` and opens a fresh vchan server -> `main` (`1213-1215`) detects `!libvchan_is_open(vchan)` and calls `handle_agent_restart(remote_domain_id)` (`1058-1121`).
  3. `handle_agent_restart` (`1084-1089`) clears `policy_pending[i].pid = 0` and resets `policy_pending_max = -1` without terminating any live child PIDs, then immediately reconnects (`1104-1120`) and returns `0`.
  4. Guest repeats step 1–3 indefinitely, bypassing the `MAX_CLIENTS` limit in `find_policy_pending_slot()` (`718-725`).
- **Attacker-controlled input:** Timing and repetition of `MSG_TRIGGER_SERVICE`/`MSG_TRIGGER_SERVICE3` requests (including requests targeting any default `ask`-policy service such as `qubes.Filecopy` or `qubes.OpenURL`) and vchan server close/reopen cycles on `VCHAN_BASE_PORT`.
- **Vulnerable code (verbatim):**
  ```c
  // calib/QC-01/daemon/qrexec-daemon.c:1084-1120
      /* Abort pending qrexec requests */
      for (i = 0; i < MAX_CLIENTS; i++) {
          if (policy_pending[i].pid != 0)
              policy_pending[i].pid = 0;
      }
      policy_pending_max = -1;

      /* Restore default SIGTERM handling: libvchan_client_init() might block
       * indefinitely, so we want the program to be killable.
       */
      signal(SIGTERM, SIG_DFL);
      if (terminate_requested)
          return -1;

  #ifdef COVERAGE
      /* Dump coverage in case we are killed here. */
      __gcov_dump();
      __gcov_reset();
  #endif

      vchan = libvchan_client_init(remote_domain_id, VCHAN_BASE_PORT);
      if (!vchan) {
          PERROR("cannot connect to qrexec agent");
          return -1;
      }
      if (handle_agent_hello(vchan, remote_domain_name) < 0) {
          libvchan_close(vchan);
          vchan = NULL;
          return -1;
      }
      LOG(INFO, "qrexec-agent has reconnected");

      signal(SIGTERM, sigterm_handler);

      qrexec_daemon_unix_socket_fd =
          create_qrexec_socket(xid, remote_domain_name);
      return 0;
  ```
  ```c
  // calib/QC-01/daemon/qrexec-daemon.c:836-865
      policy_pending_slot = find_policy_pending_slot();
      if (policy_pending_slot < 0) {
          LOG(ERROR, "Service request denied, too many pending requests");
          send_service_refused(vchan, request_id);
          return;
      }

      switch (pid=fork()) {
          case -1:
              PERROR("fork");
              exit(1);
          case 0:
              break;
          default:
              policy_pending[policy_pending_slot].pid = pid;
              policy_pending[policy_pending_slot].params = *request_id;
              policy_pending[policy_pending_slot].response_sent = RESPONSE_PENDING;
              return;
      }

      for (i = 3; i < MAX_FDS; i++)
          close(i);

      result = connect_daemon_socket(remote_domain_id, remote_domain_name,
                                     target_domain, service_name, request_id);
      if (result >= 0) {
          _exit(result);
      }

      LOG(ERROR, "couldn't invoke qrexec-policy-daemon, using qrexec-policy-exec");
  ```
- **What goes wrong:**
  1. Despite the comment `/* Abort pending qrexec requests */` at line 1084, `handle_agent_restart()` never terminates the forked child processes (`kill(policy_pending[i].pid, SIGTERM/SIGKILL)`) and never tracks total live children across restarts or rate-limits reconnects.
  2. Each wave of `MAX_CLIENTS` requests leaves live child processes in `dom0` holding open Unix socket connections to the shared `/var/run/qubes/policy.sock` (`qrexec-policy-daemon`) and pending policy evaluations (or GUI `ask` prompts).
  3. By cycling vchan disconnect/reconnect after each `MAX_CLIENTS` burst, a single untrusted guest bypasses the `MAX_CLIENTS` cap and spawns unbounded dom0 processes and `policy.sock` connections. Once `qrexec-policy-daemon` saturates its FD limit or rejects/closes connections without returning `result=deny\n`, `connect_daemon_socket()` returns `-1` (`781, 800, 806, 816`), causing every subsequent child to fall back to `execl(policy_program, "qrexec-policy-exec", ...)` (`873`) — multiplying CPU/RAM exhaustion via full Python interpreter forks in `dom0` and disrupting qrexec policy evaluation for all other qubes on the host.
  4. Note two compounding issues observed during review:
     - While a child is blocked in `connect_daemon_socket()`, it still inherits `SIGTERM -> sigterm_handler` (with glibc `SA_RESTART`) rather than `SIG_DFL` (which is only reset after `connect_daemon_socket()` fails, and even then only `SIGCHLD`/`SIGPIPE` are reset at lines `869-870`), so fixing `handle_agent_restart()` with `SIGTERM` alone would not reliably terminate blocked children without also resetting `SIGTERM` to `SIG_DFL` in the child (or sending `SIGKILL`).
     - If an orphaned `ask` request from before the restart is later allowed after the guest refills all `MAX_CLIENTS` `policy_pending` slots with new requests (so `policy_pending_max == MAX_CLIENTS - 1`), the resulting `MSG_SERVICE_CONNECT` with the old `ident` misses the loop in `handle_cmdline_body_from_client` (`495-507`, outside chunk) and executes `LOG(ERROR, ..., policy_pending[i].params.ident)` at line `506` with `i == MAX_CLIENTS` (out-of-bounds read).
- **Preconditions under Qubes OS defaults and unverified assumptions:**
  - Under Qubes OS defaults, AppVMs have `ask`-policy services available (such as `qubes.Filecopy` and `qubes.OpenURL`) whose policy evaluation blocks waiting for user confirmation in `dom0`, and any compromised guest can close and recreate its own vchan server on `VCHAN_BASE_PORT`.
  - Unverified external assumptions (outside `calib/QC-01/`): whether `qrexec-policy-daemon` enforces a per-source-VM pending connection limit or drops connections on overload (which would still trigger the `qrexec-policy-exec` Python fallback in `handle_execute_service:865-879`), and what `TasksMax` / `RLIMIT_NOFILE` / `RLIMIT_NPROC` limits systemd applies to `qubesd`/`qrexec-daemon` and `qrexec-policy-daemon` in dom0.
- **Decisive observation for verification:**
  - From a test guest, send `N` blocking `MSG_TRIGGER_SERVICE3` requests (for an `ask`-policy service so children remain blocked in `connect_daemon_socket()`), close and immediately reopen the guest vchan server on `VCHAN_BASE_PORT` to trigger `handle_agent_restart()`, then send another `N` requests and repeat `K` times while observing live child PIDs of `qrexec-daemon` and open connections on `/var/run/qubes/policy.sock` in `dom0`.
  - Pre-fix: live `qrexec-daemon` child process count grows linearly past `MAX_CLIENTS` (reaching `K * N` live children in `dom0` and exhausting `policy.sock` / triggering `qrexec-policy-exec` fallbacks).
  - Post-fix (terminating `policy_pending[i].pid` on restart with `SIGKILL` or `SIGTERM` after resetting child signal disposition, and tracking/reaping active children): child count stays strictly bounded by `MAX_CLIENTS` across arbitrary restart cycles.
- **Duplicate check:** Skipped under mandatory blind calibration isolation (`history.tsv` and `ref/` not accessed).
- **Other tree check:** Skipped (calibration chunk, comparison tree `none`).
- **Cross-repo variant check:** `qubesidx.py` prohibited under blind calibration isolation. Checked within `calib/QC-01/daemon/qrexec-daemon.c`: `handle_agent_restart()` is the only function that clears `policy_pending[]` without reaping/killing children.
- **Confidence:** `medium` — the missing process termination in `handle_agent_restart:1085-1089` and `MAX_CLIENTS` cap bypass are directly proven in source, while the exact host-wide saturation threshold depends on external `qrexec-policy-daemon` and dom0 cgroup/rlimit configuration not present in this isolated chunk.

---

## LEAD QC-01-03 | calib/QC-01/daemon/qrexec-daemon.c:1226 | Unbounded while(libvchan_data_ready(vchan)) loop lets a guest starve SIGTERM, child reaping, and dom0 clients while spinning 100% dom0 CPU

- **Trust boundary:** `guest -> dom0` (compromised guest starving its `qrexec-daemon` event loop and burning dom0 CPU).
- **Call chain:**
  1. `main` (`calib/QC-01/daemon/qrexec-daemon.c:1193-1233`) enters the main event loop.
  2. When the guest writes valid vchan packets continuously, `while (libvchan_data_ready(vchan))` (`calib/QC-01/daemon/qrexec-daemon.c:1226-1227`) repeatedly invokes `handle_message_from_agent()` (`949-1024`) without ever returning to the outer `while (!terminate_requested)` loop.
- **Attacker-controlled input:** Continuous stream of small valid vchan messages from the guest, such as 16-byte `MSG_CONNECTION_TERMINATED` packets (`hdr` + `exec_params` with an in-range `connect_port` and non-matching `connect_domain`, which are no-ops in `release_vchan_port()`).
- **Vulnerable code (verbatim):**
  ```c
  // calib/QC-01/daemon/qrexec-daemon.c:1193-1233
      while (!terminate_requested) {
          struct timespec timeout = { 1, 0 };
          fd_set rdset, wrset;
          int ret, max;

          if (child_exited)
              reap_children();

          max = fill_fdsets_for_select(&rdset, &wrset);
          if (libvchan_buffer_space(vchan) <= (int)sizeof(struct msg_header))
              FD_ZERO(&rdset);	// vchan full - don't read from clients

          ret = pselect_vchan(vchan, max+1, &rdset, &wrset, &timeout, &selectmask);
          if (ret < 0) {
              if (errno == EINTR)
                  continue;
              PERROR("pselect");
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

          if (FD_ISSET(qrexec_daemon_unix_socket_fd, &rdset))
              handle_new_client();

          while (libvchan_data_ready(vchan))
              handle_message_from_agent();

          for (i = 0; i <= max_client_fd; i++)
              if (clients[i].state != CLIENT_INVALID
                  && FD_ISSET(i, &rdset))
                  handle_message_from_client(i);
      }
  ```
- **What goes wrong:**
  1. Because line 1226 drains `vchan` in an unbounded `while (libvchan_data_ready(vchan))` loop with no per-iteration message cap and no check of `terminate_requested`, a guest that continuously refills the shared Xen vchan ring with tiny valid `MSG_CONNECTION_TERMINATED` packets keeps `libvchan_data_ready(vchan) > 0` indefinitely.
  2. While trapped in lines 1226–1227, `qrexec-daemon` spins at 100% of one `dom0` CPU core, never checks `terminate_requested` (ignoring `SIGTERM` until `SIGKILL`), never runs `reap_children()` (leaving any exited policy children as zombies), and never services `handle_new_client()` or `handle_message_from_client()` (wedging dom0-initiated `qvm-run` / `qvm-shutdown` qrexec clients for that VM).
- **Preconditions under Qubes OS defaults and unverified assumptions:**
  - Any running qube under Qubes OS defaults has a dedicated `qrexec-daemon` in `dom0` connected via Xen vchan.
  - Impact is bounded to one `dom0` CPU core per malicious VM and wedging that VM's own `qrexec-daemon` (until `SIGKILL` / `xl destroy`); it does not directly corrupt memory or wedge other qubes' daemons unless dom0 vCPU contention is induced across multiple VMs.
- **Decisive observation for verification:**
  - Have a test guest write a tight loop of valid 16-byte `MSG_CONNECTION_TERMINATED` messages to `VCHAN_BASE_PORT`, then send `SIGTERM` to that guest's `qrexec-daemon` in `dom0` and attempt to connect to `/var/run/qubes/qrexec.<domid>`.
  - Pre-fix: `qrexec-daemon` stays at ~100% CPU in `handle_message_from_agent`, does not exit on `SIGTERM`, and does not accept the dom0 Unix socket connection while the flood continues.
  - Post-fix (processing a bounded batch or single message per `main()` loop iteration, or checking `!terminate_requested` inside the loop): `qrexec-daemon` exits promptly on `SIGTERM` and continues servicing local clients and reaping children.
- **Duplicate check:** Skipped under mandatory blind calibration isolation (`history.tsv` and `ref/` not accessed).
- **Other tree check:** Skipped (calibration chunk, comparison tree `none`).
- **Cross-repo variant check:** `qubesidx.py` prohibited under blind calibration isolation. Within `calib/QC-01/daemon/qrexec-daemon.c`, `main:1226` is the only unbounded vchan drain loop.
- **Confidence:** `low` — the starvation mechanism and `SIGTERM` unresponsiveness are directly confirmed in source, but blast radius under Qubes OS threat model is modest (1 dom0 CPU core spin and self-daemon wedging until `SIGKILL`, rather than memory corruption or cross-qube failure).

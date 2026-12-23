# Findings: Chunk Q44-G-0030

Chunk: `qubes-core-qrexec/daemon/qrexec-daemon.c:1-879` (`r44`, 23 functions).

## LEAD Q44-G-0030-01 | qubes-core-qrexec/daemon/qrexec-daemon.c:241 | Blocking handle_agent_hello() and unbounded init() wait loop bypass QREXEC_STARTUP_TIMEOUT and wedge dom0 qubesd VM startup

- **Trust boundary & call chain:**
  `guest (AppVM / DispVM / TemplateVM / NetVM / USBVM / HVM stubdom) -> dom0 (qrexec-daemon & qubesd)`
  1. `qubes-core-admin/qubes/vm/qubesvm.py:1548` `QubesVM.start()` acquires `async with self.startup_lock:` and resumes the guest (`qubesvm.py:1711`), then calls `await self.start_qrexec_daemon()` (`qubesvm.py:1719-1720`).
  2. `qubes-core-admin/qubes/vm/qubesvm.py:2623-2636` sets `QREXEC_STARTUP_TIMEOUT = str(self.qrexec_timeout)` (default 60 s) and awaits `self.start_daemon(...)` -> `await p.communicate()` (`qubesvm.py:2580-2581`) with no Python-side timeout.
  3. `qubes-core-qrexec/daemon/qrexec-daemon.c:1744` `main()` -> `init()` (`289-457`).
  4. Parent in `init()` (`314-352`) forks the daemon child and enters an unbounded `for (;;)` loop polling `pipes[0]` every 1000 ms with no overall deadline.
  5. Child in `init()` (`395-401`) enforces `startup_timeout` only inside `qubes_wait_for_vchan_connection_with_timeout(vchan, wait_fd, false, startup_timeout)`, then calls `handle_agent_hello(vchan, remote_domain_name)` (`410`) **before** writing the completion byte to `pipes[1]` (`453`).
  6. `handle_agent_hello()` (`235-284`) calls blocking `libvchan_recv()` (`241, 251`) and `libvchan_send()` (`273, 278`) -> `qubes-core-vchan-xen/vchan/io.c:301-318` `libvchan_recv()` -> `libvchan__wait_event()` (`poll(..., -1)`), which blocks indefinitely while the guest domain remains alive.

- **Attacker control, vulnerable code, and failure mode:**
  Once the guest starts (`libvirt_domain.resume()`), the compromised guest controls when it publishes XenStore vchan server entries (`ring-ref` and `event-channel`) for port `512` (`VCHAN_BASE_PORT`) and whether it sends the 12-byte `MSG_HELLO` (or fills the shared ring so `libvchan_send` blocks).

  ```c
  // daemon/qrexec-daemon.c:325-332 (parent wait loop in init)
                  struct pollfd fds[1] = {{ .fd = pipes[0], .events = POLLIN | POLLHUP, .revents = 0 }};
                  for (;;) {
                      int res = poll(fds, 1, 1000);
                      if (res < 0)
                          err(1, "poll()");
                      if (res) { ... }
                      if (!opt_quiet)
                          fprintf(stderr, ".");
                  }

  // daemon/qrexec-daemon.c:395-413 (child startup in init)
          vchan = libvchan_client_init_async(xid, VCHAN_BASE_PORT, &wait_fd);
          if (vchan != NULL && qubes_wait_for_vchan_connection_with_timeout(
                      vchan, wait_fd, false, startup_timeout) < 0) {
              if (!opt_direct && write(pipes[1], "\1", 1)) {}
              LOG(ERROR, "qrexec connection timeout");
              exit(3);
          }
      } ...
      protocol_version = handle_agent_hello(vchan, remote_domain_name);

  // daemon/qrexec-daemon.c:241-254 (handle_agent_hello)
      if (libvchan_recv(ctrl, &hdr, sizeof(hdr)) != sizeof(hdr)) {
          LOG(ERROR, "Failed to read agent HELLO hdr");
          return -1;
      }
      if (hdr.type != MSG_HELLO || hdr.len != sizeof(info)) { ... }
      if (libvchan_recv(ctrl, &info, sizeof(info)) != sizeof(info)) {
          LOG(ERROR, "Failed to read agent HELLO body");
          return -1;
      }
  ```

  When the guest opens the port-512 vchan server and withholds `MSG_HELLO` (or sends partial bytes / blocks writes), `qubes_wait_for_vchan_connection_with_timeout()` returns `0` immediately, defeating `startup_timeout`. The child `qrexec-daemon` blocks forever in `libvchan_recv()`, the parent `qrexec-daemon` blocks forever in `poll(fds, 1, 1000)`, and `qubesd`'s `QubesVM.start()` remains hung indefinitely inside `await self.start_qrexec_daemon()` while holding `self.startup_lock` and leaving the VM in `Transient` state. Any caller waiting on `admin.vm.Start` (such as `qvm-start`, `qvm-run`, `qubes-vm@.service`, `qrexec_execute_vm(autostart=True)`, DispVM preload, or startup of dependent qubes waiting on a compromised NetVM/ProxyVM/USBVM) hangs indefinitely instead of timing out after `qrexec_timeout` and killing the VM (`qubesvm.py:1735`). If `vm.debug` is enabled (`-q` omitted), the parent also writes `'.'` every second into `qubesd`'s `stderr=subprocess.PIPE` buffer without bound.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Triggerable under Qubes OS defaults by any compromised guest whose `qrexec` feature is enabled (all standard Linux VMs and HVM stubdoms with `stubdom-qrexec`) whenever that VM is started (at boot, via `qvm-start`, via autostart on RPC, or as a dependency such as a NetVM).
  - Manual `qvm-kill` can cancel `self.startup_task` (`qubesvm.py:2117` -> `cancel_start()`) and destroy the domain (which triggers `@releaseDomain` in `libvchan__watch_peer_death`), but without manual intervention `qrexec_timeout` never fires.
  - Runtime behavior not yet live-tested (source review only).

- **Decisive observation for verification:**
  Start a test VM with `qrexec_timeout=10` whose guest opens a vchan server on port 512 (`VCHAN_BASE_PORT`) without writing `MSG_HELLO`. Before the fix, `qvm-start` and `qubesd`'s `QubesVM.start()` remain blocked well past 10 seconds (e.g., >30 s) with the `qrexec-daemon` child blocked in `libvchan_recv` and the parent in `poll`, and `startup_lock` held. After enforcing the remaining `startup_timeout` deadline across `handle_agent_hello()` and/or in `init()`'s parent loop, `qrexec-daemon` exits with code 3 within `qrexec_timeout` seconds and `qubesd` tears down the VM cleanly.

- **Duplicate check:**
  New. No matches in `/srv/lanes/qubeswave/history.tsv` or `/srv/lanes/qubeswave/ref/tracker/`.

- **Presence in `r43`:**
  Present identically in `/srv/lanes/qubeswave/trees/r43/qubes-core-qrexec/daemon/qrexec-daemon.c` (lines 1-879 have zero diff between `r43` and `r44`).

- **Cross-repo variant check (`qubesidx.py similar` and `qubesidx.py query`):**
  - `qubesidx.py similar r44:qubes-core-qrexec/daemon/qrexec-daemon.c:handle_agent_hello` and `qubesidx.py query "blocking libvchan_recv MSG_HELLO handshake without timeout during startup"` returned:
    1. `qubes-core-qrexec/daemon/qrexec-daemon-common.c:handle_agent_handshake` (317-364) - **VARIANT CONFIRMED:** called by `run_qrexec_to_dom0()` (`qrexec-daemon-common.c:568,582`) immediately after `qubes_wait_for_vchan_connection_with_timeout(..., 5)` using blocking `read_vchan_all`/`write_vchan_all` with no timeout, letting a guest bypass the 5 s timeout on dom0 service calls.
    2. `qubes-core-qrexec/agent/qrexec-agent-data.c:handle_handshake` (91-136) - **VARIANT CONFIRMED:** called by `handle_new_process_common()` (`236`) and `handle_data_client()` (`378`) immediately after `qubes_wait_for_vchan_connection_with_timeout(..., 120)` using blocking `libvchan_send`/`libvchan_recv` with no timeout.
    3. `qubes-gui-daemon/gui-daemon/xside.c:get_protocol_version` (4452-4489) - **CHECKED:** called at `xside.c:5415` using blocking `read_struct(g->vchan, untrusted_version)` after startup daemonization (also uses `system(message)` for version mismatch dialogs).
    4. `qubes-core-qrexec/daemon/qrexec-daemon.c:handle_client_hello` (717-745) and `qrexec-daemon-common.c:handle_daemon_handshake` (68-107) - dom0-to-dom0 Unix socket only (not guest-facing).

- **Confidence:** `high` - every step from `qubesvm.py:start()` through `start_daemon()`, `init()`, `handle_agent_hello()`, and `libvchan_recv()` is directly verified in source with zero intermediate timeout mechanisms.

---

## LEAD Q44-G-0030-02 | qubes-core-qrexec/daemon/qrexec-daemon.c:612 | Unmatched MSG_SERVICE_CONNECT logs policy_pending[policy_pending_max + 1].params.ident, reading out of bounds at policy_pending[256]

- **Trust boundary & call chain:**
  `guest (any AppVM / DispVM / TemplateVM) -> dom0 (qrexec-daemon)`
  1. `qrexec-daemon.c:1799-1804` `main()` -> `handle_message_from_client()` (`748-772`) -> `handle_cmdline_message_from_client()` (`692-715`) -> `handle_cmdline_body_from_client()` (`560-690`).
  2. Triggered when a forked policy handler child (`handle_execute_service_child()` -> `run_qrexec_to_dom0()` / `qrexec_execute_vm()` -> `send_service_connect()`) sends `MSG_SERVICE_CONNECT` whose `ident` no longer matches any `RESPONSE_PENDING` entry in `policy_pending[0..policy_pending_max]` (for instance, a pre-restart policy child surviving `handle_agent_restart()` lines `1620-1624`, which zeroes `policy_pending[]` without killing running children, followed by the guest filling all 256 `policy_pending` slots so `policy_pending_max == 255`).

- **Attacker control, vulnerable code, and failure mode:**
  The guest controls when it disconnects/reconnects port 512 (`handle_agent_restart`) and how many concurrent `MSG_TRIGGER_SERVICE*` requests occupy `policy_pending[0..255]`.

  ```c
  // daemon/qrexec-daemon.c:603-615
          for (i = 0; i <= policy_pending_max; i++) {
              if (policy_pending[i].pid &&
                      policy_pending[i].response_sent == RESPONSE_PENDING &&
                      strncmp(policy_pending[i].params.ident, buf, len) == 0) {
                  break;
              }
          }
          if (i > policy_pending_max) {
              LOG(ERROR, "Connection with ident %s not requested or already handled",
                      policy_pending[i].params.ident);
              goto terminate;
          }
          policy_pending[i].response_sent = RESPONSE_ALLOW;
  ```

  When the loop fails to match, `i` equals `policy_pending_max + 1`. Line `612` logs `policy_pending[i].params.ident` instead of `buf`. When `policy_pending_max < 255`, this reads and logs a stale/unrelated `policy_pending` slot. When `policy_pending_max == MAX_CLIENTS - 1` (`255`), `i == 256 == MAX_CLIENTS`, performing an out-of-bounds read past `policy_pending[256]` into adjacent `.bss` globals (`used_vchan_ports[256]` and `vchan_port_notify_client[256]`, initialized to `-1` = `0xff` bytes). Because `%s` scans until a NUL byte, `LOG()` reads across non-NUL `.bss` memory into dom0's log file or aborts under UBSan/ASan/bounds-checked builds.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Reaching `i > policy_pending_max` with stale slot logging requires an unmatched `MSG_SERVICE_CONNECT` (e.g., an in-flight policy child completing after `handle_agent_restart()`).
  - Reaching the out-of-bounds index `256` additionally requires `policy_pending_max == 255` simultaneously; prior tracker testing (`ref/tracker/work/SPLIT/body-11331.final.md`) noted that using 256 `ask` prompts hits dom0's `xen_gntalloc` limit (~30), whereas 256 non-`ask` concurrent pending calls (e.g., slow target autostart or rapid queued policy requests) were not yet live-tested here.

- **Decisive observation for verification:**
  Build `qrexec-daemon` with UBSan/ASan, populate `policy_pending[0..255]` (`policy_pending_max == 255`), and send an unmatched `MSG_SERVICE_CONNECT` with ident `TESTID`. Before the fix, UBSan reports `index 256 out of bounds for type 'struct _policy_pending[256]'` at `qrexec-daemon.c:612` (and stock builds log stale/adjacent `.bss` bytes instead of `TESTID`). After the fix (logging `buf`), UBSan passes cleanly and the log shows `TESTID`.

- **Duplicate check:**
  **Already reported** in `QubesOS/qubes-issues#11331` and fix submitted in `QubesOS/qubes-core-qrexec#256` (documented in `/srv/lanes/qubeswave/ref/tracker/work/SPLIT/` and `RESUBMIT-CODE-core-qrexec-w2/context-copies/context/pr-256-head.diff`), but still unmerged in both `r44` and `r43`.

- **Presence in `r43`:**
  Present identically in `/srv/lanes/qubeswave/trees/r43/qubes-core-qrexec/daemon/qrexec-daemon.c:612`.

- **Cross-repo variant check (`qubesidx.py similar` and `qubesidx.py query`):**
  - `qubesidx.py similar r44:qubes-core-qrexec/daemon/qrexec-daemon.c:handle_cmdline_body_from_client` checked `handle_cmdline_message_from_client`, `qrexec-agent-data.c:handle_data_client`, `qrexec-agent.c:handle_server_cmd`, `handle_server_exec_request_init`, `handle_server_exec_request_do`, `qrexec-daemon.c:handle_message_from_agent`, `handle_connection_terminated`: none log a post-loop out-of-bounds array element.
  - `qubesidx.py query "for loop array index out of bounds logged after not found"` returned `qubes-gui-daemon/common/list.c:list_lookup`, `qubes-linux-utils/gptfixer/gpt.c:foreach_loop_helper_check`, `qubes-app-linux-split-gpg/src/gpg-list-options.c:find_option`, `qubes-gui-daemon/gui-daemon/xside.c:bad_length`, `qubes-core-admin/qubes/app.py:Qubes.get_label`, `qubes-linux-utils/not-script/not-script.c:setup_loop`: none exhibit this pattern.

- **Confidence:** `high` - unconditional array OOB index `policy_pending[256]` directly visible in source and confirmed by prior UBSan evidence in `ref/tracker/`.

---

## LEAD Q44-G-0030-03 | qubes-core-qrexec/daemon/qrexec-daemon.c:822 | reap_children() skips signal-terminated policy children, leaking policy_pending slots and omitting MSG_SERVICE_REFUSED

- **Trust boundary & call chain:**
  `guest -> dom0 (qrexec-daemon)`
  1. Guest sends `MSG_TRIGGER_SERVICE*` -> `handle_message_from_agent()` (`1448-1589`) -> `handle_execute_service()` (`1279-1314`), allocating a `policy_pending[i]` slot (`find_policy_pending_slot`) and forking `handle_execute_service_child()`.
  2. When the child terminates, `SIGCHLD` invokes `signal_handler()` (`780-793`), setting `child_exited = 1`.
  3. `main()` (`1762-1763`) calls `reap_children()` (`813-848`).

- **Attacker control, vulnerable code, and failure mode:**
  A guest triggers policy handler forks; if any forked handler terminates due to a signal (`WIFSIGNALED`, e.g., `SIGABRT` from `abort()` in `parse_policy_response`/`connect_daemon_socket`/`qrexec-daemon-common.c`, `SIGSEGV`, or `SIGKILL` from OOM killer), `waitpid(-1, &status, WNOHANG)` reaps the process so it will never appear again, yet `reap_children()` skips all cleanup:

  ```c
  // daemon/qrexec-daemon.c:819-845
      while ((pid=waitpid(-1, &status, WNOHANG)) > 0) {
          for (i = 0; i <= policy_pending_max; i++) {
              if (policy_pending[i].pid == pid) {
                  if (!WIFEXITED(status))
                      continue;
                  status = WEXITSTATUS(status);
                  ...
                  policy_pending[i].pid = 0;
                  while (policy_pending_max > 0 &&
                          policy_pending[policy_pending_max].pid == 0)
                      policy_pending_max--;
                  break;
              }
          }
      }
  ```

  Because `SA_NOCLDSTOP` is set (`438`) and `WUNTRACED`/`WCONTINUED` are not passed to `waitpid`, `!WIFEXITED(status)` only fires for `WIFSIGNALED(status)`. Skipping cleanup permanently leaks `policy_pending[i]` (reducing the 256-slot table, keeping `policy_pending_max` elevated, and risking a stale-PID collision if the OS reuses `pid` for a later policy child) and fails to send `MSG_SERVICE_REFUSED` to the caller. Additionally, line `840` checks `policy_pending_max > 0` rather than `>= 0`, leaving `policy_pending_max` at `0` when all slots empty.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Requires a forked `handle_execute_service_child` process to die from a signal (OOM kill, `abort()` on OOM/allocation failure, or external kill). Whether a guest can deterministically trigger `abort()` inside `handle_execute_service_child` under normal dom0 memory conditions is not established here; the leak itself is unconditional whenever `WIFSIGNALED` occurs.

- **Decisive observation for verification:**
  Trigger a pending qrexec call from a guest, send `SIGKILL` to the forked child of that VM's `qrexec-daemon` in dom0, and observe whether the guest receives `MSG_SERVICE_REFUSED` and whether `policy_pending[i].pid` is cleared. Before the fix, the guest hangs without `MSG_SERVICE_REFUSED` and the slot remains occupied; after handling `WIFSIGNALED(status)`, `MSG_SERVICE_REFUSED` is sent and the slot is freed.

- **Duplicate check:**
  **Already reported** in the split issue from `QubesOS/qubes-issues#11331` and fix submitted in `QubesOS/qubes-core-qrexec#256` (documented in `/srv/lanes/qubeswave/ref/tracker/work/SPLIT/new-signal.md` and `pr-256-head.diff`), still unmerged in `r44` and `r43`.

- **Presence in `r43`:**
  Present identically in `/srv/lanes/qubeswave/trees/r43/qubes-core-qrexec/daemon/qrexec-daemon.c:822`.

- **Cross-repo variant check (`qubesidx.py similar` and `qubesidx.py query`):**
  - `qubesidx.py similar r44:qubes-core-qrexec/daemon/qrexec-daemon.c:reap_children` and `qubesidx.py query "waitpid WNOHANG WIFEXITED continue signal killed child leak"` returned:
    1. `qubes-core-qrexec/agent/qrexec-agent.c:reap_children` (808-836) - **CHECKED (clean):** does not filter on `WIFEXITED`, always calls `release_connection(id)`.
    2. `qubes-core-qrexec/daemon/qrexec-daemon.c:connect_daemon_socket` (1150-1156, outside this chunk) - **SIBLING CONFIRMED:** `do { waitpid(pid, &status, 0); } while (!WIFEXITED(status));` loops into `ECHILD` on signal-killed `qrexec-policy-exec` (also addressed in PR `#256`).
    3. `qrexec-agent.c:sigchld_handler`, `qrexec-agent-data.c:sigchld_handler`, `qrexec-daemon-common.c:sigchld_handler`, `qubes-app-linux-split-gpg/src/multiplex.c:sigchld_handler` - flag setters only.

- **Confidence:** `high` - unconditional state leak on `WIFSIGNALED` directly proven by source lines `819-824` and confirmed in `ref/tracker/`.

---

## LEAD Q44-G-0030-04 | qubes-core-qrexec/daemon/qrexec-daemon.c:479 | allocate_vchan_port() shares 128 parity-scoped ports across all peer qubes with no per-source quota, enabling cross-qube qrexec DoS on shared service VMs

- **Trust boundary & call chain:**
  `peer qube (compromised TemplateVM or AppVM) -> target qube's dom0 qrexec-daemon -> other unrelated peer qubes calling the same target`
  1. Compromised peer qube `A` initiates allowed qrexec calls to shared target qube `V` (for example, any TemplateVM calling `qubes.UpdatesProxy` on `sys-net` or `sys-whonix` under `qubes-core-admin/qubes-rpc-policy/90-default.policy:74,78`, or an AppVM calling `qubes.Gpg2` on `vault`).
  2. `A`'s `qrexec-daemon` forks `handle_execute_service_child()` (`1269`) -> `qrexec_execute_vm(..., wait_connection_end=false, ...)` (`qrexec-daemon-common.c:110-217`), which connects to `V`'s `qrexec-daemon` socket, negotiates a vchan port, sends `MSG_SERVICE_CONNECT` back to `A`, and immediately exits (freeing `A`'s own `policy_pending` slot).
  3. Inside `V`'s dom0 `qrexec-daemon`, `handle_cmdline_body_from_client()` (`634`) calls `allocate_vchan_port(params->connect_domain)` (`479-516`).

- **Attacker control, vulnerable code, and failure mode:**
  `A` controls how many concurrent allowed connections it opens to `V` and how long it keeps them open (e.g., holding the TCP/socket stream open, or publishing a minimal 1-page vchan server and withholding `MSG_HELLO` in `V`'s `qrexec-agent-data.c:handle_handshake()`, so `V`'s `qrexec-agent` never sends `MSG_CONNECTION_TERMINATED`).

  ```c
  // daemon/qrexec-daemon.c:499-516
      int i, step;
      if (connect_domain == 0) {
          i = 0;
          step = 1;
      } else {
          i = connect_domain > remote_domain_id ? 1 : 0;
          step = 2;
      }

      for (; i < MAX_CLIENTS; i += step) {
          if (used_vchan_ports[i] == VCHAN_PORT_UNUSED) {
              used_vchan_ports[i] = connect_domain;
              return VCHAN_BASE_DATA_PORT+i;
          }
      }
      return 0;
  ```

  Because `MAX_CLIENTS` is `256` and `step` is `2` for all non-dom0 callers, every peer qube with `connect_domain > remote_domain_id` competes for the same **128** odd ports (`used_vchan_ports[1,3,...,255]`) with no per-source-domain cap. Shared system service VMs (`sys-net`, `sys-whonix`, `sys-firewall`) start at boot with the lowest Xen domain IDs, so virtually all later-started TemplateVMs and AppVMs share the exact same 128-slot odd-parity pool. By holding 128 connections open to `V`, a single compromised peer `A` exhausts all 128 odd ports in `V`'s dom0 `qrexec-daemon`, causing `allocate_vchan_port()` to return `0` (`"Failed to allocate new vchan port, too many clients?"` at line `636`) and denying all qrexec calls to `V` from every other unrelated qube `B` with `domid_B > domid_V` (e.g., blocking updates for all other TemplateVMs on `sys-net`/`sys-whonix`, or blocking `qubes.Gpg2` for all other AppVMs on `vault`). Moreover, if two compromised qubes straddle `domid_V` (one `< domid_V`, one `> domid_V`), both parities (all 256 ports) are exhausted, blocking even `dom0` (`connect_domain == 0`) from opening qrexec connections to `V`.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Requires attacker qube `A` to have a qrexec `allow` policy rule to a shared target qube `V` that other victim qubes also call. Under Qubes OS defaults (`90-default.policy:74,78`), this holds for `@type:TemplateVM` -> `sys-net` / `sys-whonix` (`qubes.UpdatesProxy`); in common user setups it also holds for split-GPG (`qubes.Gpg2` -> `vault`), `qubes.SshAgent`, and `qubes.ConnectTCP`.
  - Default guest `xen_gntalloc` limit (1024 pages) does not block a compromised guest because root inside `A` can use minimal 1-page vchan rings (`128` pages total) or increase its own `gntalloc` limit; `V`'s `qrexec-agent` (`MAX_FDS = 256`) accommodates all 128 connections before `V`'s dom0 daemon runs out of odd ports.
  - Runtime behavior not yet live-tested (source review only).

- **Decisive observation for verification:**
  With a shared target VM `V` (low domid) and two peer VMs `A` and `B` (`domid_A, domid_B > domid_V`) both allowed to call a service on `V`, open 128 concurrent connections from `A` to `V` and hold them open, then attempt one call from `B` to `V`. Before the fix, `V`'s dom0 `qrexec-daemon` logs `"Failed to allocate new vchan port, too many clients?"` and refuses `B`'s call; after enforcing a per-source-domain quota (or expanding/isolating per-peer port allocation), `B`'s call succeeds despite `A` hitting its quota.

- **Duplicate check:**
  New. No matches for `allocate_vchan_port` or `used_vchan_ports` cross-qube port exhaustion in `/srv/lanes/qubeswave/history.tsv` or `/srv/lanes/qubeswave/ref/tracker/`.

- **Presence in `r43`:**
  Present identically in `/srv/lanes/qubeswave/trees/r43/qubes-core-qrexec/daemon/qrexec-daemon.c:479-516`.

- **Cross-repo variant check (`qubesidx.py similar` and `qubesidx.py query`):**
  - `qubesidx.py similar r44:qubes-core-qrexec/daemon/qrexec-daemon.c:allocate_vchan_port` and `qubesidx.py query "allocate_vchan_port used_vchan_ports MAX_CLIENTS per source domain"` returned:
    1. `qubes-core-qrexec/agent/qrexec-agent.c:register_vchan_connection` (527-542) - **VARIANT CONFIRMED:** `connection_info[MAX_FDS=256]` is also a single global table with no per-source-domain cap (if a target receives 256 connections across both parities, `register_vchan_connection` drops tracking and stops emitting `MSG_CONNECTION_TERMINATED`).
    2. `qubes-core-qrexec/daemon/qrexec-daemon.c:release_vchan_port` (549-558) - companion cleanup helper; clean.
    3. `qubes-core-qubesdb/daemon/db-daemon.c:init_vchan` (707-752) and `qubes-vmm-xen-stubdom-linux/helpers/vchan-socket-proxy.c:connect_vchan` (226-277) - single-port per-VM vchans; not applicable.

- **Confidence:** `medium` - the 128-slot shared parity pool with zero per-source quota is directly proven in source, while impact requires an `allow` rule from the attacker qube to a shared target qube (present by default for TemplateVM -> `sys-net`/`sys-whonix` `qubes.UpdatesProxy`, and in common opt-in split-GPG/SSH setups).

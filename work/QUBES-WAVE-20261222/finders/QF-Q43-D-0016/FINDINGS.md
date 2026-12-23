# Findings: Chunk Q43-D-0016 (`qubes-core-qrexec/daemon/qrexec-daemon-common.c:1-583`)

## LEAD Q43-D-0016-01 | qubes-core-qrexec/daemon/qrexec-daemon-common.c:530 | Pre-handshake dom0 RPC execution without child cleanup on vchan/handshake error bypasses `qrexec-daemon` `MAX_CLIENTS` (256) concurrency cap

- **Trust boundary**: `guest -> dom0` (any compromised AppVM, DispVM, or TemplateVM attacking dom0; also chains into `sys-net` / dom0 `gntalloc` via default-allowed `qubes.GetDate`).
- **Exact call chain**:
  1. Untrusted guest sends `MSG_TRIGGER_SERVICE` / `MSG_TRIGGER_SERVICE3` / `MSG_TRIGGER_SERVICE4` over its control vchan to dom0 `qrexec-daemon` (`qubes-core-qrexec/daemon/qrexec-daemon.c:1430-1595`).
  2. `handle_execute_service()` (`qubes-core-qrexec/daemon/qrexec-daemon.c:1281-1318`) allocates one of `MAX_CLIENTS` (`256`) slots in `policy_pending[]` (`:1293`) and forks `handle_execute_service_child()` (`:1299`).
  3. `handle_execute_service_child()` (`qubes-core-qrexec/daemon/qrexec-daemon.c:1182-1260`) gets `RESPONSE_ALLOW` from `qrexec-policy-daemon` for a default-allowed dom0 executable service (`qubes.GetDate`, `qubes.SyncAppMenus`, `qubes.GetRandomizedTime`, `qubes.FeaturesRequest`, `qubes.NotifyTools`, `qubes.NotifyUpdates` in `qubes-core-admin/qubes-rpc-policy/90-default.policy:25-64`), detects `target_refers_to_dom0(target) == true` (`:1236`), and calls `run_qrexec_to_dom0()` (`:1254`).
  4. `run_qrexec_to_dom0()` (`qubes-core-qrexec/daemon/qrexec-daemon-common.c:493-556`) calls `negotiate_connection_params(s, 0, MSG_SERVICE_CONNECT, ...)` (`:511`), which marks `policy_pending[i].response_sent = RESPONSE_ALLOW`, allocates a vchan port, and notifies the guest via `MSG_SERVICE_CONNECT`.
  5. `run_qrexec_to_dom0()` then immediately calls `prepare_local_fds(command, &stdin_buffer)` (`:530` -> `execute_parsed_qubes_rpc_command()` -> `do_fork_exec()` in `qubes-core-qrexec/libqrexec/exec.c:250-303`), **forking and executing the dom0 RPC service (`local_pid`) before connecting to or handshaking on the data vchan**.
  6. `run_qrexec_to_dom0()` then attempts to connect to the guest's data vchan (`libvchan_client_init_async` at `:533` and `qubes_wait_for_vchan_connection_with_timeout` at `:538`) and invokes `handshake_and_go(&params, command)` (`:555` -> `:558-583`), which calls `handle_agent_handshake()` (`:566`).
  7. On failure at `:534-536`, `:538-542`, `:562-565`, or `:566-568`, execution skips `select_loop()` -> `qrexec_process_io()` (which is the only path that calls `waitpid(local_pid, &status, 0)` at `qubes-core-qrexec/libqrexec/process_io.c:364`) and returns `QREXEC_EXIT_PROBLEM` immediately.
  8. `handle_execute_service_child()` immediately calls `daemon__exit(QREXEC_EXIT_PROBLEM)` (`qubes-core-qrexec/daemon/qrexec-daemon.c:1254`). `qrexec-daemon` reaps the child in `reap_children()` (`:820-845`) and immediately frees `policy_pending[i].pid = 0`, while the guest releases `used_vchan_ports` via `MSG_CONNECTION_TERMINATED`. The spawned dom0 RPC service child `local_pid` is reparented to PID 1 and continues running untracked.

- **Attacker-controlled inputs and vulnerable code**:
  The untrusted guest controls (a) the rate and target service of `MSG_TRIGGER_SERVICE*` requests (within default `allow` rules to `dom0`), (b) its own XenStore node `/local/domain/<domid>/data/vchan/0/<port>/event-channel` used by `libvchan_client_init_async_finish()` (`qubes-core-vchan-xen/vchan/init.c:190-217`), (c) the data vchan `MSG_HELLO` header/version and disconnect timing read by `handle_agent_handshake()`, and (d) `MSG_CONNECTION_TERMINATED` to recycle its vchan ports.

  Vulnerable code in `qubes-core-qrexec/daemon/qrexec-daemon-common.c:520-583`:
  ```c
      struct buffer stdin_buffer;
      buffer_init(&stdin_buffer);
      struct qrexec_parsed_command *command =
          parse_qubes_rpc_command(remote_cmdline, false);
      if (command == NULL) {
          prepare_ret = -2;
      } else if (!wait_for_session_maybe(command)) {
          LOG(ERROR, "Cannot load service configuration, or forking process failed");
          prepare_ret = -2;
      } else {
          prepare_ret = prepare_local_fds(command, &stdin_buffer);
      }
      int wait_fd;
      data_vchan = libvchan_client_init_async(data_domain, data_port, &wait_fd);
      if (!data_vchan) {
          LOG(ERROR, "Cannot create data vchan connection");
          return QREXEC_EXIT_PROBLEM;
      }
      if (qubes_wait_for_vchan_connection_with_timeout(
                  data_vchan, wait_fd, false, connection_timeout) < 0) {
          LOG(ERROR, "qrexec connection timeout");
          libvchan_close(data_vchan);
          return QREXEC_EXIT_PROBLEM;
      }

      struct handshake_params params = {
          .data_vchan = data_vchan,
          .stdin_buffer = &stdin_buffer,
          .remote_send_first = true, // this is a service call _to_ dom0
          .prepare_ret = prepare_ret,
          .exit_with_code = exit_with_code,
          .replace_chars_stdout = false, // stdout is _from_ dom0
          .replace_chars_stderr = false, // stderr is _from_ dom0
          .prefix_data = prefix_data,
      };
      return handshake_and_go(&params, command);
  }

  int handshake_and_go(struct handshake_params *params,
                       const struct qrexec_parsed_command *cmd)
  {
      int rc = QREXEC_EXIT_PROBLEM;
      if (params->data_vchan == NULL || !libvchan_is_open(params->data_vchan)) {
          LOG(ERROR, "Failed to open data vchan connection");
          goto cleanup;
      }
      int data_protocol_version = handle_agent_handshake(params->data_vchan,
                                                         params->remote_send_first);
      if (data_protocol_version >= 0) {
          if (params->prepare_ret != 0) {
              rc = params->prepare_ret == -1 ? QREXEC_EXIT_SERVICE_NOT_FOUND : rc;
              handle_failed_exec(params->data_vchan, params->remote_send_first, rc);
          } else {
              assert((cmd != NULL) == params->remote_send_first);
              params->data_protocol_version = data_protocol_version;
              rc = select_loop(params, cmd);
          }
      }
  cleanup:
      if (params->data_vchan != NULL)
          libvchan_close(params->data_vchan);
      params->data_vchan = NULL;
      return rc;
  }
  ```

- **What goes wrong**:
  Normally, `qrexec-daemon` caps each qube at `MAX_CLIENTS` (`256`) concurrent dom0 RPC executions because `qrexec_process_io()` blocks in `waitpid(local_pid, &status, 0)` (`libqrexec/process_io.c:364`) before `handle_execute_service_child()` exits and frees its `policy_pending` slot. Because `run_qrexec_to_dom0()` forks and execs `local_pid` *before* connecting and handshaking on `data_vchan`, and neither `run_qrexec_to_dom0()` nor `handshake_and_go()` kills or waits for `local_pid` on vchan/handshake error, a compromised guest can trigger an immediate `< 1 ms` failure via either:
  1. Writing a non-empty bogus `event-channel` key in its own XenStore (`/local/domain/<domid>/data/vchan/0/<port>/event-channel` without a valid `ring-ref`), making `libvchan_client_init_async_finish()` fail immediately at `run_qrexec_to_dom0:538-541` without even allocating a vchan ring; or
  2. Opening a normal data vchan server on `data_port` and immediately sending an invalid `MSG_HELLO` (e.g., `hdr.type != MSG_HELLO` or `info.version < 2`) or closing the vchan, making `handshake_and_go:562-568` jump straight to `cleanup:` and skip `select_loop()`.

  The `policy_pending` slot is freed in milliseconds while the spawned dom0 RPC process continues executing orphaned under PID 1, allowing the guest to spawn far more than 256 concurrent dom0 processes without upper bound. Under default policy (`90-default.policy`), multiple executable dom0 services do substantial work without being stopped by immediate stdin EOF:
  - `qubes.GetDate` (`qubes-core-admin/qubes-rpc/qubes.GetDate:31-48`, `allow` for non-`@tag:anon-vm` `@anyvm -> dom0`): Python 3 process (~30 MB RSS) that ignores stdin (`stdin=subprocess.DEVNULL`), queries `qubesd`, and spawns `qrexec-client -d <clockvm>` (allocating 33 dom0 grant pages per call and waiting up to 10s for `sys-net`, or indefinitely if the attacker is `sys-net` itself), enabling both dom0 OOM/PID exhaustion and cross-qube dom0 `gntalloc` / `sys-net` qrexec exhaustion.
  - `qubes.SyncAppMenus` (`qubes-desktop-linux-common/qubesappmenus/qubes.SyncAppMenus` -> `receive.py:421-425`, `allow` for all `@anyvm -> dom0`): spawns `/bin/sh` -> `runuser` -> `python3 /usr/bin/qvm-sync-appmenus`; even on immediate stdin EOF, for an `AppVM` it still queries `qubesd` and runs `process_appmenus_templates()` and `appmenusext.appmenus_update(vm)`.
  - `qubes.GetRandomizedTime` (`qubes-core-admin/qubes-rpc/qubes.GetRandomizedTime`, `allow` for all `@anyvm -> dom0` including `@tag:anon-vm`): ignores stdin and sequentially executes `/bin/bash`, three `shuf --random-source=/dev/random` subprocesses, and `date` before writing to stdout.

  Notice that the VM-side equivalent `handle_new_process_common()` (`qubes-core-qrexec/agent/qrexec-agent-data.c:225-261`) avoids this bug by completing `libvchan_client_init_async()`, `qubes_wait_for_vchan_connection_with_timeout()`, and `handle_handshake()` *before* calling `execute_parsed_qubes_rpc_command()`.

- **Preconditions under Qubes OS defaults & unverified assumptions**:
  - Preconditions: none beyond compromising any default AppVM/DispVM/TemplateVM that can speak raw control/data vchan protocol (root inside the guest to replace/bypass `qrexec-agent` or open raw vchan/XenStore). Default `90-default.policy` grants `allow` to `dom0` for `qubes.GetDate`, `qubes.SyncAppMenus`, and `qubes.GetRandomizedTime` with no user prompt.
  - Unverified assumptions: exact sustained orphan process count achievable before `qrexec-policy-daemon` latency throttles dispatch rate (for `qubes.GetDate` with a slow or stalled `clockvm`, or once `sys-net` / `qubesd` / `gntalloc` saturates, each orphaned process lives 10s+ so even modest dispatch rates exceed `MAX_CLIENTS = 256` rapidly; exact numbers need live verification).

- **Decisive observation for a verification test**:
  1. In a test harness (or isolated Qubes test environment) using `qrexec-daemon` / `run_qrexec_to_dom0` with a mock dom0 executable service that sleeps (e.g., 5 seconds, ignoring stdin EOF) and writes its PID to a file: trigger > 256 requests from the guest where the guest sends an invalid `MSG_HELLO` (or causes `qubes_wait_for_vchan_connection_with_timeout` to fail immediately) and sends `MSG_CONNECTION_TERMINATED`.
  2. Before fix: observe `qrexec-daemon` accepting > 256 requests without `MSG_SERVICE_REFUSED` ("too many pending requests"), `handle_execute_service_child` exiting immediately (`QREXEC_EXIT_PROBLEM`), and > 256 simultaneous live dom0 service processes orphaned to PID 1 (PPID = 1).
  3. After fix (moving `wait_for_session_maybe` + `prepare_local_fds` after `handle_agent_handshake`, matching `agent/qrexec-agent-data.c:225-261`, and/or terminating and reaping `local_pid` on all error exits): observe 0 dom0 service processes spawned on failed vchan connect/handshake, and live concurrent dom0 service processes strictly capped at `<= MAX_CLIENTS` (`256`).

- **Duplicate check**:
  - Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` (`ADV:16`, `ADV:25`, `ADV:31`, `ADV:61`, `h01-qrexec-c-result.json`).
  - **New** — not previously reported or fixed. Distinct from `ADV:25` (`qrexec-daemon.c:1620-1625`, `handle_agent_restart` clearing `policy_pending` on agent reconnect), `ADV:16`/`ADV:31` (`r44`-only `cmd->cmdline` NULL deref and `policy_pending[256]` OOB log read), and `ADV:61` (compromised `sys-net` stalling `qubes.GetDate`).

- **Presence in `r44`**:
  - **Yes** — `r44/qubes-core-qrexec/daemon/qrexec-daemon-common.c:526-591` has the exact same vulnerable code (`prepare_local_fds` called at `r44:538` before `libvchan_client_init_async` at `r44:541` and `handshake_and_go` at `r44:563`, with no cleanup or `waitpid(local_pid)` on early returns at `r44:544`, `r44:550`, or `r44:590`).

- **Cross-repo variant check**:
  - Ran `qubesidx.py similar -k 10` on `r43:qubes-core-qrexec/daemon/qrexec-daemon-common.c:run_qrexec_to_dom0` and `handshake_and_go`, plus `qubesidx.py query --tree r43 -k 12 "fork exec child service before vchan connection handshake without waitpid cleanup on error"`.
  - Checked hits:
    - `qubes-core-qrexec/daemon/qrexec-client.c:382-425`: **sibling variant** (dom0-initiated `qrexec-client -l local_cmdline -d <vm>` calls `prepare_local_fds()` at `:389` before `libvchan_server_init()`/`:408` timeout/`handshake_and_go()`/`:423`, leaving `local_pid` orphaned without `waitpid` if the remote VM rejects/times out/fails handshake; lower impact because `-l` is dom0-initiated).
    - `qubes-core-qrexec/agent/qrexec-agent-data.c:202-316` (`handle_new_process_common`): **clean** (connects vchan and completes `handle_handshake()` at `:225-238` before calling `execute_parsed_qubes_rpc_command()` at `:254`).
    - `qubes-core-qrexec/agent/qrexec-agent-data.c:344-409` (`handle_data_client`): **intra-VM only** (receives already-forked local `pid` from `qrexec-client-vm -l` inside the calling VM and calls `exit(1)` at `:366,371,376` without waiting on `pid`, affecting only the calling VM itself).
    - `qubes-core-qrexec/daemon/qrexec-daemon.c:1182-1318` (`handle_execute_service_child`, `handle_execute_service`): caller whose `policy_pending[MAX_CLIENTS]` cap is bypassed by this bug.
    - `qubes-core-qrexec/daemon/qrexec-daemon-common.c:109-228` (`qrexec_execute_vm`): clean (does not fork a local dom0 service process).
    - `qubes-core-qrexec/agent/qrexec-agent.c:655-712` (`handle_server_exec_request_do`): clean (spawns `handle_new_process` which performs handshake before exec).

- **Confidence**: `high`
  - Every step of the call chain, default policy (`90-default.policy`), XenStore fast-fail (`vchan/init.c:190-217`), invalid `MSG_HELLO` fast-fail (`qrexec-daemon-common.c:330-332,566-582`), `qrexec_process_io` reaping skip (`process_io.c:364`), `reap_children` slot reuse (`qrexec-daemon.c:820-845`), and stdin-ignoring dom0 service behavior (`qubes.GetDate`, `qubes.GetRandomizedTime`, `qubes.SyncAppMenus`) was directly verified in source. The only non-high caveat is operational severity under Qubes' threat model (cross-boundary dom0 resource exhaustion / DoS rather than code execution; still explicitly within the audit's security-impact criteria as cross-boundary persistent/system-wide DoS affecting dom0 and other qubes).

# Security Findings: Chunk Q43-D-0030

## LEAD Q43-D-0030-01 | qubes-core-qrexec/qubes-rpc-dom0/policy.RegisterArgument:99 | Unvalidated QREXEC_SERVICE_ARGUMENT written to 60-registered-arguments.policy breaks all dom0 qrexec policy loading (duplicate of #11378 / PR #262)

- **Trust boundary:** `guest (or USBVM) -> dom0` (any backend qube granted a wildcard `policy.RegisterArgument * <backend> @anyvm allow target=dom0` rule).
- **Exact call chain:**
  1. Untrusted backend qube sends `MSG_TRIGGER_SERVICE3` with `service_name = "policy.RegisterArgument+foo+bar"` (or `"policy.RegisterArgument+"` / `"policy.RegisterArgument"`).
  2. `daemon/qrexec-daemon.c:1440-1448` (`validate_service_name`) runs `sanitize_name(untrusted_service_name, "+")`, which permits multiple `+` characters in `service_name`.
  3. `daemon/qrexec-daemon.c:1203-1255` (`handle_execute_service_child`) evaluates policy via `qrexec-policy-daemon`; if an admin rule matches `policy.RegisterArgument *`, the request is allowed to `dom0` and calls `run_qrexec_to_dom0()` (`daemon/qrexec-daemon-common.c:498`).
  4. `libqrexec/exec.c:135,154-156` (`exec_qubes_rpc2`) splits on the first `+` (`strchr(argv[1], '+')`) and sets `QREXEC_SERVICE_ARGUMENT` to `p + 1` (e.g., `"foo+bar"` or `""`).
  5. `qubes-core-qrexec/qubes-rpc-dom0/policy.RegisterArgument:99,137-147` reads `rpcname = os.environ['QREXEC_SERVICE_ARGUMENT']` and writes it verbatim into `/etc/qubes/policy.d/60-registered-arguments.policy`.
  6. `qrexec/policy/utils.py:100-104,117-118` (`PolicyCache.get_policy` / `PolicyWatcher.process_IN_MODIFY`) marks the policy cache outdated and re-parses `/etc/qubes/policy.d/` on the next qrexec request. `qrexec/policy/parser.py:165-174` (`validate_service_and_argument`) rejects `+` in service names and `parser.py:1499-1503` (`Rule.from_line`) rejects empty service names (`wrong number of fields`), raising `PolicySyntaxError`.
  7. `qrexec/tools/qrexec_policy_exec.py:397-399` catches `PolicySyntaxError` and returns `result=deny` while `PolicyCache.outdated` stays `True`, causing dom0 to deny every qrexec call from every qube until an administrator repairs `/etc/qubes/policy.d/60-registered-arguments.policy`.
- **Attacker control and vulnerable code:**
  The attacker controls `QREXEC_SERVICE_ARGUMENT` (any characters in `[A-Za-z0-9_.-+]` or empty string) and `stdin` (`argument`). `policy.RegisterArgument` validates `argument` (lines 104-125) but performs no validation on `rpcname` or the formatted policy rule before appending:
  ```python
  # qubes-core-qrexec/qubes-rpc-dom0/policy.RegisterArgument:97-99
      backend = os.environ['QREXEC_REMOTE_DOMAIN']
      frontend = os.environ['QREXEC_REQUESTED_TARGET']
      rpcname = os.environ['QREXEC_SERVICE_ARGUMENT']
  ...
  # qubes-core-qrexec/qubes-rpc-dom0/policy.RegisterArgument:137-147
          with open(str(POLICY_FILE), 'a') as file:
              rule = POLICY_RULE.format(
                  service=rpcname,
                  argument=argument,
                  frontend=frontend,
                  backend=backend)
              logging.warning('%s: %s → %s %s argument allowed',
                  rpcname, frontend, backend, argument)
              logging.debug('%s: %s → %s %s adding rule %r',
                  rpcname, frontend, backend, rule)
              file.write(rule)
  ```
- **Preconditions and unverified assumptions:**
  - Not reachable under Qubes OS defaults (`qubes-core-admin/qubes-rpc-policy/90-default.policy:14-15` denies `policy.RegisterArgument *`), and not reachable under the documented single-service U2F/CTAP rule (`policy.RegisterArgument +u2f.Authenticate sys-usb @anyvm allow,target=dom0`), which pins `QREXEC_SERVICE_ARGUMENT` to `u2f.Authenticate`.
  - Requires a custom/admin wildcard policy rule matching `policy.RegisterArgument *` (or legacy wildcard rule) targeting `dom0`.
  - No unverified assumptions: already reproduced live on Qubes OS 4.3.2 in tracker proofs.
- **Decisive observation for verification:**
  With a policy allowing `policy.RegisterArgument * <backend> @anyvm allow target=dom0`, invoking `policy.RegisterArgument+test.Service+x` from `<backend>` with an existing `<frontend>` target and valid stdin argument exits 0, appends `test.Service+x +<arg> <frontend> <backend> allow` to `/etc/qubes/policy.d/60-registered-arguments.policy`, and causes subsequent unrelated qrexec calls (such as `qubes.GetDate`) to fail with `Request refused` while `qrexec-policy-daemon` logs `error loading policy: .../60-registered-arguments.policy:...: service 'test.Service+x' contains invalid characters: ('+',)`.
- **Duplicate check:**
  **Already reported (open, unmerged)** in `history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`: filed as `QubesOS/qubes-issues#11378` and fix PR `QubesOS/qubes-core-qrexec#262` (also referenced in `ADV:16-LOW-qrexec-policy-and-daemon-robustness`, `proofs/QubesOS__qubes-issues__11378-one-service-rule/README.md`, and `proofs/QubesOS__qubes-core-qrexec__262-v3/README.md`).
- **Comparison with `r44`:**
  **Present identically in `r44`** (`qubes-core-qrexec/qubes-rpc-dom0/policy.RegisterArgument:99,137-147` in `trees/r44` still lacks `Rule.from_line()` / `rpcname` validation).
- **Cross-repo variant check:**
  - `qubesidx.py similar r43:qubes-core-qrexec/qubes-rpc-dom0/policy.RegisterArgument:main` checked:
    - `r43:qubes-core-qrexec/qrexec/policy/admin.py:PolicyAdmin.handle_request` (clean: `_common_replace` runs `self._validate(path, data_string)` via `ValidateParser` before atomic `rename()`).
    - `r43:qubes-core-qrexec/qrexec/tools/qubes_policy_admin.py:main` (clean: delegates to `PolicyAdmin`).
    - `r43:qubes-core-qrexec/qrexec/tools/qubes_policy_editor.py:main` (clean: dom0 CLI tool, validates before save).
    - `r43:qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:modify_qrexec_policy` (clean: dom0-only extension managing legacy `/etc/qubes-rpc/policy/<service>` with `NamedTemporaryFile` + `os.rename`, not exposed to untrusted guest arguments).
  - `qubesidx.py query --tree all "append policy rule file without validation syntax error or unbounded growth"` checked:
    - `r43`/`r44` `policy.RegisterArgument:main` (both vulnerable), `qubesusbproxy/core3ext.py:modify_qrexec_policy` (dom0-only), `qrexec/policy/parser.py:AbstractPolicy.handle_rule` / `load_policy_file` (parser itself), `qrexec/policy/parser_compat.py:Compat40Parser.execute` (reader), `qrexec/tools/qubes_policy_editor.py:manage_policy` (dom0 CLI). No other dom0 RPC service appends unvalidated guest-controlled fields directly to `/etc/qubes/policy.d/`.
- **Confidence:** `high` — direct code inspection confirms the missing validation in both `r43` and `r44`, and tracker proofs (`QubesOS__qubes-issues__11378-one-service-rule`) already observed the live `PolicySyntaxError` system-wide denial on Qubes OS 4.3.2.

---

## LEAD Q43-D-0030-02 | qubes-core-qrexec/qubes-rpc-dom0/policy.RegisterArgument:130 | Unbounded policy-file and log-file appends in policy.RegisterArgument allow dom0 disk, RAM, and qrexec-policy-daemon DoS under the official U2F single-service rule

- **Trust boundary:** `USBVM (or any authorized backend qube) -> dom0` (specifically `sys-usb` when the user enables the official Qubes Global Config option *"Enable registering new keys with the U2F Proxy service"*, which installs `policy.RegisterArgument +u2f.Authenticate sys-usb @anyvm allow,target=dom0`).
- **Exact call chain:**
  1. Compromised `sys-usb` repeatedly calls `policy.RegisterArgument+u2f.Authenticate` targeting any existing non-dom0 VM (including itself or any AppVM; `AllowResolution.execute` at `qrexec/policy/parser.py:787` checks `request.source == self.target` where `self.target` is `"dom0"`, so any `@anyvm` `requested_target` passes).
  2. `daemon/qrexec-daemon.c:1255` -> `daemon/qrexec-daemon-common.c:498` (`run_qrexec_to_dom0`) -> `libqrexec/exec.c:130` executes `/etc/qubes-rpc/policy.RegisterArgument` in dom0.
  3. On rejected calls (empty, oversized, invalid, or duplicate stdin), `policy.RegisterArgument:108-118` invokes `die()` (`lines 72-74`) before even parsing `FilePolicy()`, appending an unbounded number of `ERROR` log lines to `/var/log/qubes/policy-register.log` (`lines 92-95`, `level=logging.WARNING`, no logrotate configuration exists in `r43`).
  4. On accepted calls with distinct arguments, `policy.RegisterArgument:130-147` acquires `_lock()`, parses every policy file via `FilePolicy()`, scans every rule linearly (`O(N)` per call, `O(N^2)` cumulative across `N` registrations), logs to `/var/log/qubes/policy-register.log`, and appends a permanent rule line via non-atomic `open(str(POLICY_FILE), 'a')` + `file.write(rule)` into `/etc/qubes/policy.d/60-registered-arguments.policy` with no rule-count limit or rate limit.
  5. Every append triggers `pyinotify` `IN_MODIFY` (`qrexec/policy/utils.py:48-55,117-118`), forcing root-run `qrexec-policy-daemon` to re-parse the entire growing `60-registered-arguments.policy` and retain all `N` `Rule` objects persistently in dom0 RAM (and across reboots).
  6. Because `60-registered-arguments.policy` sorts ahead of `80-*` and `90-default.policy`, every subsequent qrexec call from every qube on the system (`qubes.Filecopy`, `qubes.OpenURL`, `qubes.StartApp`, `qubes.ClipboardPaste`, `qubes.WindowIconUpdater`, `qubes.UpdatesProxy`, `admin.*`) must linearly traverse all `N` attacker-appended rules during policy evaluation.
  7. Additionally, because `policy.RegisterArgument:137-147` appends in place instead of writing a temporary file and atomically renaming (as `PolicyAdmin._common_replace` does at `qrexec/policy/admin.py:242-251`), and `PolicyCache.get_policy()` (`qrexec/policy/utils.py:100-104`) does not hold `flock(POLICYPATH)`, a short write on `ENOSPC` (or interrupted multi-page write in `r44`) leaves a truncated line in `60-registered-arguments.policy` that triggers permanent `PolicySyntaxError` denying all qrexec calls system-wide.
- **Attacker control and vulnerable code:**
  The attacker controls the invocation rate and distinct argument payloads (up to 64 bytes per rule in `r43`, raised to **65,000 bytes per rule in `r44`**). Neither the policy file nor the log file is bounded, rotated, or updated atomically:
  ```python
  # qubes-core-qrexec/qubes-rpc-dom0/policy.RegisterArgument:92-95
      logging.basicConfig(
          level=logging.WARNING,
          filename='/var/log/qubes/policy-register.log',
          format='%(asctime)s %(message)s')
  ...
  # qubes-core-qrexec/qubes-rpc-dom0/policy.RegisterArgument:130-147
      with _lock():
          # check if the argument isn't registered already
          policy = FilePolicy()
          for rule in policy.rules:
              if rule.service == rpcname and rule.argument == "+" + argument:
                  die('%s: %s → %s %s argument failed: argument already registered',
                      rpcname, frontend, backend, argument)
          with open(str(POLICY_FILE), 'a') as file:
              rule = POLICY_RULE.format(
                  service=rpcname,
                  argument=argument,
                  frontend=frontend,
                  backend=backend)
              logging.warning('%s: %s → %s %s argument allowed',
                  rpcname, frontend, backend, argument)
              logging.debug('%s: %s → %s %s adding rule %r',
                  rpcname, frontend, backend, rule)
              file.write(rule)
  ```
- **Preconditions and unverified assumptions:**
  - Opt-in configuration: disabled under Qubes OS defaults (`90-default.policy:14-15`), enabled whenever a user enables U2F/CTAP key registration (`policy.RegisterArgument +u2f.Authenticate sys-usb @anyvm allow,target=dom0` via Qubes Global Config — the same supported configuration covered by `QSB-099`).
  - Unverified assumptions: exact call throughput and dom0 RSS / policy-evaluation latency curve at large `N` (e.g., 50k-100k rules in `r43` vs 10k 65 KB rules = ~650 MB policy + ~650 MB log in `r44`), and whether any Fedora/dom0 package outside `trees/r43` configures logrotate for `/var/log/qubes/policy-register.log` (no logrotate file exists in `trees/r43`).
- **Decisive observation for verification:**
  Under only the documented single-service rule `policy.RegisterArgument +u2f.Authenticate sys-usb @anyvm allow,target=dom0`, measure (a) unbounded growth of `/etc/qubes/policy.d/60-registered-arguments.policy` and `/var/log/qubes/policy-register.log`, (b) `qrexec-policy-daemon` RSS and reload/evaluation latency for an unrelated qube's `qubes.GetDate` call after registering `N` unique 64-byte (in `r43`) or 65,000-byte (in `r44`) arguments, and (c) that hitting `ENOSPC` mid-append leaves a truncated line causing `PolicySyntaxError` on subsequent policy loads.
- **Duplicate check:**
  **New.** Neither `history.tsv` nor `/srv/lanes/qubeswave/ref/tracker/` (`QSB-099`, `ADV:16`, `QubesOS/qubes-issues#11378`, `QubesOS/qubes-core-qrexec#262`, `AUDIT:exp-u44-2026-12-14`) reports unbounded policy/log growth, persistent `qrexec-policy-daemon` RAM/latency degradation, or non-atomic append truncation in `policy.RegisterArgument`.
- **Comparison with `r44`:**
  **Present and significantly worse in `r44`:** `trees/r44/qubes-core-qrexec/qubes-rpc-dom0/policy.RegisterArgument:67` raises `MAX_ARGUMENT_LEN` from `64` to `65000` (a ~1000x per-call disk and RAM amplification, ~130 KB written across policy + log per accepted registration), with the same missing count/size limits, missing log rotation, and non-atomic `'a'` append.
- **Cross-repo variant check:**
  - Checked via `qubesidx.py similar` and `qubesidx.py query` (same hit set as `LEAD Q43-D-0030-01`). `qrexec/policy/admin.py:PolicyAdmin._common_replace` uses atomic temp-file + `rename()` and is restricted to trusted policy-admin domains (`90-admin-policy-default.policy`), whereas `policy.RegisterArgument` is uniquely designed to be callable by an untrusted backend qube (`sys-usb`).
- **Confidence:** `medium` — the missing bounds, `O(N^2)` policy parsing, `IN_MODIFY` reload into `qrexec-policy-daemon`, non-atomic append, and unrotated log writes are verified directly in source, but it requires the opt-in U2F registration policy and the exact practical OOM/latency threshold in `r43` (64-byte arguments) vs `r44` (65,000-byte arguments) has not been measured live.

---

## LEAD Q43-D-0030-03 | qubes-core-qrexec/qubes-rpc-dom0/qubes.WaitForSession:30 | Unbounded sleep-polling loop with path-only socket check in dom0 qubes.WaitForSession lets any untrusted qube accumulate unbounded dom0 processes and fork storms under defaults

- **Trust boundary:** `guest -> dom0` (any unprivileged AppVM, DispVM, NetVM, or USBVM under completely default Qubes OS 4.3.2 policies).
- **Exact call chain:**
  1. Default dom0 policy `qubes-gui-daemon/common/90-default-gui-daemon.policy:14` grants every qube access to `qubes.WindowIconUpdater`:
     `qubes.WindowIconUpdater *   @anyvm dom0 allow`
  2. Default dom0 RPC config `qubes-gui-daemon/window-icon-updater/qubes.WindowIconUpdater.config:1` sets `wait-for-session=1`.
  3. The untrusted qube ensures `/run/qubes/guid-running.<domid>` is absent in dom0:
     - **Path A (zero action):** Any headless qube (`guivm=""` or `features['gui']=0`), any qube with a separate GuiVM (`guivm != dom0`), or any qube during startup before `qubes-gui-agent` handshakes has no `/run/qubes/guid-running.<domid>` in dom0.
     - **Path B (any normal default GUI AppVM with `guivm=dom0`):** Sending an unknown GUI message type over its GUI vchan hits `qubes-gui-daemon/gui-daemon/xside.c:4120` (`errx(1, "got unknown msg type ...")`), which calls `exit(1)` and triggers `atexit(unset_alive_flag)` (`xside.c:4134-4137, 5083`), unlinking `/run/qubes/guid-running.<domid>` and terminating `qubes-guid` permanently (`qvm_start_daemon.py:890-1040` only launches `qubes-guid` on domain-start / connection-established / preload-reset, never restarting it on exit).
  4. The guest sends `MSG_TRIGGER_SERVICE3` for `qubes.WindowIconUpdater` targeting `dom0`. `daemon/qrexec-daemon.c:1280-1319` (`handle_execute_service`) allocates a `policy_pending` slot (`MAX_CLIENTS = MAX_FDS = 256`, `libqrexec/qrexec.h:34`) and forks `handle_execute_service_child()`.
  5. `daemon/qrexec-daemon.c:1255` calls `run_qrexec_to_dom0()` (`daemon/qrexec-daemon-common.c:493-556`):
     - Lines 511-519 (`negotiate_connection_params`) connect to `qrexec-daemon`'s Unix socket, allocate a vchan data port (`used_vchan_ports`), and send `MSG_SERVICE_CONNECT` (with `connect_port`) back to the guest.
     - Line 526 calls `wait_for_session_maybe(command)` **before** opening `data_vchan` (line 533).
     - `wait_for_session_maybe()` (`daemon/qrexec-daemon-common.c:372-414`) reads `/etc/qubes/rpc-config/qubes.WindowIconUpdater` via `load_service_config_v2()` (`libqrexec/exec.c:453-490`), sees `wait-for-session=1`, forks `exec_wait_for_session(cmd->source_domain)` (`libqrexec/exec.c:931-949`), which execs `/etc/qubes-rpc/qubes.WaitForSession` with `QREXEC_REMOTE_DOMAIN=<source_domain>`, and blocks indefinitely in `waitpid(local_pid, &status, 0)` (line 407; `local_pid == 0` waits on the child in the same process group).
  6. Inside `qubes-core-qrexec/qubes-rpc-dom0/qubes.WaitForSession:30-41`, `/run/qubes/guid-running.<domid>` does not exist while `/run/qubes/qrexec.<domid>` exists, so the script loops forever, spawning `sleep 0.5` every 500 ms with no timeout, no GUI-enabled check, and no caller/parent cancellation check.
  7. **Bypassing `MAX_CLIENTS = 256` to accumulate unbounded dom0 processes:**
     - After triggering a batch of ~250 `qubes.WindowIconUpdater` calls, the guest sends `MSG_CONNECTION_TERMINATED` (`daemon/qrexec-daemon.c:1321-1339`) for each `connect_port` (`connect_domain = 0`), freeing `used_vchan_ports[]` and closing `clients[fd]` (`release_vchan_port` -> `terminate_client`, `qrexec-daemon.c:544-565`) without interrupting the blocked `handle_execute_service_child` or `qubes.WaitForSession` processes.
     - The guest then closes and immediately re-opens its control vchan (`VCHAN_BASE_PORT`), triggering `handle_agent_restart()` (`daemon/qrexec-daemon.c:1590-1665`), which zeroes all `policy_pending[i].pid = 0` **without killing running children** (`lines 1628-1632`), unlinks `/var/run/qubes/qrexec.<domid>` (`line 1594`), reconnects within a few milliseconds, and recreates `/var/run/qubes/qrexec.<domid>` at the **same path** (`line 1661`).
     - Because `qubes.WaitForSession:35` checks only path existence (`[ -e "$qrexec_id_sock" ]`) once per 0.5 s rather than holding an open descriptor/inode or checking parent/call liveness, nearly all sleeping `qubes.WaitForSession` processes wake up after socket recreation and continue looping indefinitely while `policy_pending[]` is reset to 0/256.
     - Repeating the cycle accumulates unbounded `handle_execute_service_child` + `bash /etc/qubes-rpc/qubes.WaitForSession` + `sleep 0.5` processes in dom0. Because `qubes-core-admin/qubes/vm/qubesvm.py:2129-2153` starts all VMs' `qrexec-daemon` processes via `runuser` directly under `qubesd.service` (which has no per-VM cgroup), exhausting `qubesd.service`'s `TasksMax`, dom0 user `RLIMIT_NPROC`, or dom0 CPU wedges `qubesd` and all other qubes' `qrexec-daemon` instances host-wide.
- **Attacker control and vulnerable code:**
  The untrusted guest controls `qubes.WindowIconUpdater` invocation frequency, the absence of `/run/qubes/guid-running.<domid>` (either via headless/non-dom0-GuiVM config or exiting its own `qubes-guid`), `MSG_CONNECTION_TERMINATED` port release, and control-vchan reconnect timing.
  ```bash
  # qubes-core-qrexec/qubes-rpc-dom0/qubes.WaitForSession:12-41
  qrexec_name_sock="/var/run/qubes/qrexec.$QREXEC_REMOTE_DOMAIN"

  if ! [ -L "$qrexec_name_sock" ]; then
      echo "$0: $qrexec_name_sock not found, domain might be dead" >&2
      exit 1
  fi

  qrexec_id_sock=$(readlink -e "$qrexec_name_sock")

  if [ -z "$qrexec_id_sock" ]; then
      echo "$0: readlink failed for $qrexec_name_sock" >&2
      exit 1
  fi

  # Watch for /var/run/qubes/guid-running.ID

  guid_running=${qrexec_id_sock/qrexec./guid-running.}

  while true; do
      if [ -f "$guid_running" ]; then
          break
      fi

      if ! [ -e "$qrexec_id_sock" ]; then
          echo "$0: $qrexec_id_sock not found, domain might be dead" >&2
          exit 1
      fi

      sleep 0.5
  done
  ```
- **Preconditions and unverified assumptions:**
  - **Default Qubes OS 4.3.2 configuration** (`qubes.WindowIconUpdater * @anyvm dom0 allow` and `wait-for-session=1` are shipped enabled by default). Any compromised guest qube suffices.
  - Even without the `handle_agent_restart()` bypass (single batch), one qube holds ~250 persistent `qrexec-daemon` child + ~250 persistent `bash qubes.WaitForSession` processes in dom0 generating ~500 `sleep 0.5` forks/sec for the entire VM lifetime.
  - Unverified assumptions: exact `TasksMax` value applied to `qubesd.service` on stock Fedora 41 dom0 (systemd default is 15% of `pid_max`, typically ~4,915 tasks) and exact empirical survival percentage of `qubes.WaitForSession` across a millisecond `handle_agent_restart()` reconnect on live Xen vchan.
- **Decisive observation for verification:**
  On a stock Qubes OS 4.3.2 dom0 with one throwaway guest qube whose `/run/qubes/guid-running.<domid>` is absent (either a headless qube with `guivm=""` or an AppVM after its `qubes-guid` exits on an unknown GUI message), trigger `K` concurrent `qubes.WindowIconUpdater` calls to `dom0` (e.g., `K=20`), confirm `K` persistent `bash /etc/qubes-rpc/qubes.WaitForSession` processes and `K` `qrexec-daemon` children remain alive indefinitely spawning `sleep 0.5` twice per second even after the guest closes the request; then release vchan ports via `MSG_CONNECTION_TERMINATED`, rapidly reconnect the guest's control vchan (`< 100 ms`), trigger another `K` calls, and observe the live `qubes.WaitForSession` process count in dom0 grow monotonically past `K` (and past `MAX_CLIENTS = 256` across cycles) inside `qubesd.service`'s cgroup.
- **Duplicate check:**
  **New.** Searched `history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`: prior work (`ADV:25`, `QubesOS/qubes-issues#11331`, `qubes-core-qrexec#256`) documented `handle_agent_restart()` not killing `policy_pending` children only in the context of ident reuse and the `policy_pending[256]` OOB log read. No prior QSB, advisory, issue, or PR covers `qubes-rpc-dom0/qubes.WaitForSession`'s unbounded `while true; sleep 0.5` polling loop, default reachability via `qubes.WindowIconUpdater`, or survival across `handle_agent_restart()` causing unbounded dom0 process/PID/CPU exhaustion.
- **Comparison with `r44`:**
  **Fixed / removed in `r44`:** `qubes-core-qrexec/qubes-rpc-dom0/qubes.WaitForSession` was deleted in `r44` and replaced by `qubes-core-qrexec/qubes-rpc-base/qubes.WaitForSession`, which detects `in_dom0="true"` (`command -v qrexec-client`) and runs `systemctl --user --wait is-system-running` once instead of polling `/run/qubes/guid-running.<domid>` in a `while true; sleep 0.5` loop. (Thus this bug is specific to `r43` / Qubes OS 4.3.x.)
- **Cross-repo variant check:**
  - `qubesidx.py similar r43:qubes-core-qrexec/qubes-rpc-dom0/qubes.WaitForSession:<script-main>` and `qubesidx.py query --tree all "infinite loop sleep polling without timeout wait for session dom0"` checked:
    - `r43:qubes-core-agent-linux/qubes-rpc/qubes.WaitForSession:<script-main>` (lines 2-13) and `r44:qubes-core-qrexec/qubes-rpc-base/qubes.WaitForSession:wait_self_session` (lines 5-24): Both contain `while ! [ -e "/var/run/qubes/qrexec-server.$user.sock" ]; do sleep 0.1; done` without a timeout, **but** in `r44` that loop is explicitly skipped in dom0 (`if ! test "$in_dom0" = "true"`), and in `r43` `qubes-core-agent-linux` only ships inside guest VMs (bounded per target VM by `agent/qrexec-agent.c:78` `requests_waiting_for_session[MAX_FDS]`, and only triggers if `/qubes-gui-enabled` is `True` while `qrexec-server.$user.sock` never appears in the target VM).
    - `r44:qubes-app-linux-input-proxy/qubes-rpc/qubes-input-trigger:wait_for_gui_session` (lines 23-69): Runs inside `sys-usb` waiting for its own `/run/qubes/gui-agent.status` via `pyinotify` (or `time.sleep(1)` fallback); not guest -> dom0.
    - `r43:qubes-core-qrexec/daemon/qrexec-daemon-common.c:wait_for_session_maybe` (lines 372-414): Caller in dom0 that blocks synchronously in `waitpid(local_pid, &status, 0)` with no timeout, compounding `qubes.WaitForSession`'s infinite loop.
- **Confidence:** `high` — every step of the default-policy call chain (`90-default-gui-daemon.policy:14` -> `qubes.WindowIconUpdater.config:1` -> `qrexec-daemon.c` -> `qrexec-daemon-common.c:526,372-414` -> `libqrexec/exec.c:931` -> `qubes.WaitForSession:30-41`), `guid-running.<domid>` removal (`xside.c:4120,5083` + `qvm_start_daemon.py`), `MAX_CLIENTS` bypass via `MSG_CONNECTION_TERMINATED` + `handle_agent_restart()`, and shared `qubesd.service` cgroup placement (`qubesvm.py:2140-2148`) is directly verified in the `r43` source tree.

# Findings: Q44-G-0049

## LEAD Q44-G-0049-01 | qubes-core-qrexec/qrexec/tools/qrexec_policy_daemon.py:207 | Missing read timeout and concurrency cap in policy.EvalGUI/policy.EvalSimple allows silent FD exhaustion in dom0

- **Trust boundary & call chain:**
  `GuiVM (sys-gui / sys-gui-vnc / sys-gui-gpu) -> dom0` (or any untrusted VM granted `policy.EvalSimple` / `policy.EvalGUI` -> `dom0`).
  Call chain:
  1. Untrusted GuiVM invokes `policy.EvalGUI+qubes.ClipboardPaste+text` targeting `@adminvm` via `MSG_TRIGGER_SERVICE3` / `MSG_TRIGGER_SERVICE4`.
  2. `qubes-core-qrexec/daemon/qrexec-daemon.c:1202-1259` (`handle_execute_service_child`) receives `allow` from `policy.sock` and calls `run_qrexec_to_dom0()` (`daemon/qrexec-daemon-common.c:499-564`).
  3. `qubes-core-qrexec/libqrexec/exec.c:807-829` (`find_qrexec_service`) connects to `/etc/qubes-rpc/policy.EvalGUI`, buffers the header (`policy.EvalGUI+qubes.ClipboardPaste+text <remote_domain> keyword adminvm\0`), and `select_loop()` forwards the guest's data vchan stream into the Unix socket with no idle/execution timeout.
  4. `qubes-core-qrexec/qrexec/tools/qrexec_policy_daemon.py:277-309` (`handle_qrexec_connection`) reads the dom0-injected header in `_extract_qrexec_parameters()` (`158-177`) and calls `qrexec_policy_eval()` (`181-273`).
  5. `qrexec_policy_daemon.py:207` calls `await read_all_up_to_limit(reader, 96)` (`142-155`).

- **Attacker control, vulnerable code, and what goes wrong:**
  Once the data vchan connects, the calling VM controls the stdin byte stream and EOF timing sent to `/etc/qubes-rpc/policy.EvalGUI` (or `policy.EvalSimple`).

  Vulnerable code (`qubes-core-qrexec/qrexec/tools/qrexec_policy_daemon.py:142-155, 207`):
  ```python
  async def read_all_up_to_limit(
      stream: asyncio.StreamReader, limit: int
  ) -> bytes:
      """
      Read up to ``limit`` bytes.  Retries on partial reads.
      """
      untrusted_data = []
      while limit > 0:
          untrusted_data_just_read = await stream.read(limit)
          if not untrusted_data_just_read:
              break
          limit -= len(untrusted_data_just_read)
          untrusted_data.append(untrusted_data_just_read)
      return b"".join(untrusted_data)
  ```
  ```python
      untrusted_data = await read_all_up_to_limit(reader, 96)
  ```
  `read_all_up_to_limit()` has no read timeout (`asyncio.wait_for` is absent), and neither `handle_qrexec_connection()` nor `start_serving()` (`333-353`) enforces any per-domain or global cap on concurrent open connections. A compromised GuiVM can send fewer than 96 bytes (including 0 bytes) and keep stdin open without EOF; each call silently parks an `asyncio.Task` and a Unix socket FD inside dom0's `qrexec-policy-daemon` indefinitely with no user-visible prompt.

  A single GuiVM normally holds up to `MAX_CLIENTS = 256` slots in its `qrexec-daemon` (`daemon/qrexec-daemon.c:96, 850-859`). However, because `daemon/qrexec-daemon.c:1318-1335` (`handle_connection_terminated` -> `release_vchan_port`) frees `used_vchan_ports` on a guest `MSG_CONNECTION_TERMINATED` without closing the already-mapped data vchan in the forked child, and `daemon/qrexec-daemon.c:1621-1625` (`handle_agent_restart`) zeroes `policy_pending[i].pid = 0` without killing running child processes, a single compromised GuiVM can repeatedly cycle batches of ~250 parked connections to accumulate >1,024 open socket FDs in `qrexec-policy-daemon`. Because `systemd/qubes-qrexec-policy-daemon.service` sets no `LimitNOFILE=` (defaulting to soft `RLIMIT_NOFILE = 1024`), `qrexec-policy-daemon` hits `EMFILE` across all three Unix servers (`policy.sock`, `policy.EvalSimple`, and `policy.EvalGUI`): `accept()` backs off with `EMFILE` and `get_system_info()` (`246` and `qrexec_policy_exec.py:372`) raises unhandled `OSError(EMFILE)`. This silently breaks dom0's own `policy.EvalSimple` clipboard evaluation (which has no fallback in `qubes-gui-daemon/gui-daemon/xside.c:1648-1676`) and degrades or stalls `policy.sock` evaluation for all other qubes on the system (including dom0-managed qubes outside `sys-gui`), persisting until the GuiVM is shut down or `qrexec-policy-daemon` is restarted.

- **Preconditions and unverified assumptions:**
  - Requires an opt-in GuiVM (`sys-gui`, `sys-gui-vnc`, or `sys-gui-gpu`) granted `policy.EvalGUI+qubes.ClipboardPaste`, or a custom policy granting a domU access to `policy.EvalSimple` / `policy.EvalGUI`. Not reachable by an ordinary AppVM under default dom0-GUI policies (no default policy permits domUs to call `policy.Eval*`).
  - Unverified live assumptions: (1) `qubes-qrexec-policy-daemon.service` inherits systemd's default soft `RLIMIT_NOFILE = 1024` in live dom0 and Python does not raise it; (2) for single-VM escalation beyond 256 FDs, the compromised GuiVM can keep existing Xen grant rings/event channels open in memory while overwriting the xenstore `data/vchan/0/<port>` entries for subsequent `libvchan_server_init` batches after sending `MSG_CONNECTION_TERMINATED` and reconnecting its control vchan; (3) the live behavior of `qrexec-daemon` `connect()` when `policy.sock` stops calling `accept()` (listen-backlog stall vs `qrexec-policy-exec` fallback).

- **Decisive verification observation:**
  Start `qrexec-policy-daemon` (or observe live dom0 `qrexec-policy-daemon` with its actual `/proc/<pid>/limits` soft `Max open files`), open connections to `/etc/qubes-rpc/policy.EvalGUI` sending a valid header followed by 0 payload bytes and keeping the write end open, and verify that (a) each connection's FD and asyncio task remain open indefinitely past any reasonable RPC timeout (e.g., >60s), and (b) once the daemon's open FD count reaches its soft `RLIMIT_NOFILE`, a subsequent legitimate `policy.EvalSimple` request from dom0 fails (`EMFILE` / empty response) and a subsequent `policy.sock` request fails or triggers `qrexec-policy-exec` fallback.

- **Duplicate check:**
  New. Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`: `ADV:25-LOW` notes `daemon/qrexec-daemon.c:1620-1625` (`handle_agent_restart` clearing `policy_pending` without killing policy children) only in the context of `SOCKET<fd>` ident reuse; `ADV:20-MEDIUM-OPTIN` cites `qrexec_policy_daemon.py:247-260` only as contrast for `AgentAskResolution`. Neither `read_all_up_to_limit` missing a timeout nor `qrexec-policy-daemon` FD exhaustion via `policy.EvalGUI`/`policy.EvalSimple` has been reported.

- **Comparison with `r43`:**
  Identical. `diff -u /srv/lanes/qubeswave/trees/r43/qubes-core-qrexec/qrexec/tools/qrexec_policy_daemon.py /srv/lanes/qubeswave/trees/r44/qubes-core-qrexec/qrexec/tools/qrexec_policy_daemon.py` produced zero differences.

- **Cross-repo variant check (`qubesidx.py`):**
  Ran `qubesidx.py similar r44:qubes-core-qrexec/qrexec/tools/qrexec_policy_daemon.py:read_all_up_to_limit -k 10`, `similar ...:qrexec_policy_eval -k 10`, and `query --tree r44 -k 10 "asyncio start_unix_server read stream without timeout unbounded connections"`. Checked hits:
  - `qubes-gui-daemon/window-icon-updater/icon-receiver:346-377` (`IconReceiver.handle_clients` / `handle_client`): explicitly mitigates this exact pattern by enforcing `MAX_CONNECTIONS_PER_DOMAIN` per source domain before accepting further work, confirming the missing guard in `qrexec_policy_daemon.py`.
  - `qubes-core-admin/qubes/api/__init__.py:415-445, 613-674` (`QubesDaemonProtocol.data_received` / `create_servers`): sibling pattern in `qubesd` — caps buffered bytes at `buffer_size` without a read timeout or per-domain connection cap while waiting for `eof_received()`.
  - `qubes-core-qrexec/qrexec/server.py:54-77` (`SocketService._client_connected`): sibling pattern — awaits `reader.read()` with no length cap, timeout, or per-domain limit (used by `qrexec-policy-agent` for dom0 `policy.Ask`/`policy.Notify`).
  - `qubes-app-linux-split-gpg2/splitgpg2/__init__.py:651-658` (`GpgServer.read_one_line_from_client`): not a multi-tenant daemon variant (runs one process per qrexec call).

- **Confidence:**
  `medium` — the missing timeout in `read_all_up_to_limit()`/`qrexec_policy_eval()` and absence of any connection cap are directly verified in source (`r43` and `r44`), and the silent indefinite FD/task hold is deterministic, but reaching this path requires an opt-in GuiVM (or custom `policy.Eval*` policy) and single-VM escalation past `MAX_CLIENTS=256` to `EMFILE` depends on live `RLIMIT_NOFILE` and `libxenvchan` port reuse not yet verified on a running Qubes host.

---

## LEAD Q44-G-0049-02 | qubes-core-qrexec/qrexec/tools/qrexec_policy_daemon.py:129 | Unbounded concurrent pending ask requests on policy.sock allow untrusted AppVMs to exhaust qrexec-policy-daemon file descriptors

- **Trust boundary & call chain:**
  `guest (AppVM / DispVM / TemplateVM) -> dom0` under default Qubes OS policies.
  Call chain:
  1. Compromised AppVM sends concurrent `MSG_TRIGGER_SERVICE` / `MSG_TRIGGER_SERVICE3` requests for any default `ask` service (e.g., `qubes.Filecopy`, `qubes.OpenURL`, `qubes.OpenInVM`, `qubes.StartApp`, or `qubes.GetImageRGBA` in `qubes-core-admin/qubes-rpc-policy/90-default.policy:29-59`).
  2. `qubes-core-qrexec/daemon/qrexec-daemon.c:1202-1205, 1052-1095` (`handle_execute_service_child` -> `connect_daemon_socket`) connects to `/var/run/qubes/policy.sock` and writes the sanitized request.
  3. `qubes-core-qrexec/qrexec/tools/qrexec_policy_daemon.py:84-139` (`handle_client_connection`) accepts the connection (FD #1 in `qrexec-policy-daemon`) and awaits `handle_request(**args, log=log, policy_cache=policy_cache)` (`129-131`).
  4. `qubes-core-qrexec/qrexec/tools/qrexec_policy_exec.py:394-395` -> `AgentAskResolution.execute()` (`62-126`) -> `qubes-core-qrexec/qrexec/server.py:99-114` (`call_socket_service_local`) opens a second Unix socket (FD #2 in `qrexec-policy-daemon`) to `/etc/qubes-rpc/policy.Ask` and awaits `reader.read()` until user action in `qrexec-policy-agent`.

- **Attacker control, vulnerable code, and what goes wrong:**
  Any untrusted AppVM can control the rate and concurrency of `ask`-policy qrexec requests directed to `qrexec-policy-daemon` via its own `qrexec-daemon`.

  Vulnerable code (`qubes-core-qrexec/qrexec/tools/qrexec_policy_daemon.py:129-139`):
  ```python
          result = await handle_request(
              **args, log=log, policy_cache=policy_cache
          )

          writer.write(
              result.encode("ascii", "strict") if result else b"result=deny\n"
          )
          await writer.drain()

      finally:
          writer.close()
  ```
  `handle_client_connection()` imposes no per-source or global concurrency limit, no request timeout, and does not monitor `reader` for peer disconnect while awaiting `handle_request()`. Each pending `ask` request holds two open FDs inside `qrexec-policy-daemon` (the accepted `policy.sock` connection plus the `policy.Ask` client socket in `call_socket_service_local`, which also relies on GC rather than explicit `writer.close()`).

  Under default policies, one compromised AppVM reaches `256 * 2 = 512` open FDs within `qrexec-daemon`'s `MAX_CLIENTS = 256` cap. Two compromised AppVMs (`2 * 512 = 1,024` FDs), or a single compromised AppVM invoking `daemon/qrexec-daemon.c:1621-1625` (`handle_agent_restart` clearing `policy_pending` without killing still-waiting policy children), exceed systemd's default soft `RLIMIT_NOFILE = 1024` in `qrexec-policy-daemon`. Once `EMFILE` is hit, `policy_server`, `eval_server`, and `gui_eval_server` fail `accept()` and `get_system_info()` raises unhandled `OSError(EMFILE)` (neither `qrexec_policy_exec.py:372` nor `qrexec_policy_daemon.py:246` catches `OSError`). That breaks dom0 clipboard policy evaluation (`policy.EvalSimple`, which has no fallback) and forces `policy.sock` callers into listen-backlog stalls or slow `qrexec-policy-exec` fallbacks (which also drop `requested_source` for `RemoteVM`s in `qrexec-daemon.c:1123-1129`). Furthermore, because `handle_client_connection` does not cancel `handle_request` when the calling `qrexec-daemon` child disconnects, orphaned requests keep both FDs pinned even if the requesting VM shuts down until the user dismisses the queued prompts.

- **Preconditions and unverified assumptions:**
  - Reachable under default Qubes OS policies (`90-default.policy` permits `@anyvm @anyvm ask` on `qubes.Filecopy`, `qubes.OpenURL`, `qubes.OpenInVM`, `qubes.StartApp`, and `qubes.GetImageRGBA`).
  - Requires either two compromised AppVMs (512 FDs each) or one compromised AppVM leveraging `qrexec-daemon.c:handle_agent_restart()` to bypass the per-VM `MAX_CLIENTS = 256` pending-slot cap.
  - Note: flooding 256-512+ concurrent `ask` requests simultaneously opens 256-512+ GTK confirmation windows in `qrexec-policy-agent` (`qrexec_policy_agent.py:591-614`, which also lacks a concurrency cap), so the attack is visually noisy and may saturate X11/GTK in dom0 before or alongside `EMFILE` in `qrexec-policy-daemon`.
  - Unverified live assumptions: live `RLIMIT_NOFILE` soft limit of `qubes-qrexec-policy-daemon.service` on Qubes OS 4.3/4.4 dom0 (1024 default assumed since no `LimitNOFILE=` is configured in `systemd/qubes-qrexec-policy-daemon.service`), and whether `qrexec-policy-agent` / Xorg remains alive past 512 concurrent dialogs so `policy.Ask` sockets remain open long enough to hit `EMFILE`.

- **Decisive verification observation:**
  With a stub/slow `policy.Ask` responder (or unconfirmed prompts in `qrexec-policy-agent`), open concurrent `ask`-policy requests to `policy.sock` exceeding half of `qrexec-policy-daemon`'s soft `RLIMIT_NOFILE` (e.g., >512 concurrent requests at `RLIMIT_NOFILE=1024`), and observe that `qrexec-policy-daemon` logs `OSError: [Errno 24] Too many open files` (`EMFILE`), refuses or drops new `policy.EvalSimple` requests with empty response, and retains open `policy.sock` + `policy.Ask` FDs even after the requesting `policy.sock` client closes its connection.

- **Duplicate check:**
  New for `qrexec_policy_daemon.py`. Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`: `ADV:25-LOW` reports the companion `daemon/qrexec-daemon.c:1620-1625` `handle_agent_restart` child-orphan bug (for `SOCKET<fd>` ident reuse), and `ADV:90`/`ADV:91` concern popup focus-stealing in `qrexec-policy-agent`. Missing per-source concurrency limits, FD exhaustion (`EMFILE`), and missing peer-disconnect cancellation in `qrexec_policy_daemon.py:handle_client_connection` have not been reported.

- **Comparison with `r43`:**
  Identical. `trees/r43/qubes-core-qrexec/qrexec/tools/qrexec_policy_daemon.py` has zero diff against `r44`.

- **Cross-repo variant check (`qubesidx.py`):**
  Ran `qubesidx.py similar r44:qubes-core-qrexec/qrexec/tools/qrexec_policy_daemon.py:handle_client_connection -k 10` and `query --tree r44 -k 10 "asyncio start_unix_server read stream without timeout unbounded connections"`. Checked hits:
  - `qubes-gui-daemon/window-icon-updater/icon-receiver:346-377` (`IconReceiver.handle_client`): enforces `MAX_CONNECTIONS_PER_DOMAIN` per source VM — shows the established Qubes mitigation missing here.
  - `qubes-core-qrexec/qrexec/server.py:54-77, 99-114` (`SocketService._client_connected`, `call_socket_service_local`): companion downstream path (`qrexec-policy-agent`) also lacks per-source concurrency caps and `call_socket_service_local` omits explicit `writer.close()`.
  - `qubes-core-admin/qubes/api/__init__.py:400-445` (`QubesDaemonProtocol`): implements `connection_lost` / `watch_hangup()` to cancel in-flight `self.mgmt` operations when the caller disconnects — directly contrasting with `handle_client_connection`, which does not cancel `handle_request` on client disconnect.

- **Confidence:**
  `medium` — unbounded concurrent `ask` handling, 2-FD-per-request cost, lack of `OSError` handling around `get_system_info()`, and missing disconnect cancellation are directly verified in source (`r43` and `r44`), while real-world reachability to `EMFILE` vs earlier GUI/X11 saturation in `qrexec-policy-agent` and the live dom0 `RLIMIT_NOFILE` value remain unverified live.

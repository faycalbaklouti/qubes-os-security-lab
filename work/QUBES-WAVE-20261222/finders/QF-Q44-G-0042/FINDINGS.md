## LEAD Q44-G-0042-01 | qubes-core-qrexec/qrexec/client.py:77 | Unbounded stdout/stderr buffering and missing timeout in `call_async` allow a separate GuiVM to OOM-kill or stall dom0 `qrexec-policy-daemon` and `qubesd`

- **Trust boundary:** `GuiVM (sys-gui / sys-gui-gpu / sys-gui-vnc) -> dom0` (`qrexec-policy-daemon` and `qubesd`).
- **Call chains:**
  1. `qrexec-policy-daemon` (dom0): `qubes-core-qrexec/qrexec/tools/qrexec_policy_daemon.py:124` (`handle_client_connection`) -> `qubes-core-qrexec/qrexec/tools/qrexec_policy_exec.py:394` (`handle_request`) -> `AgentAskResolution.execute` (`qrexec_policy_exec.py:105`, `policy.Ask`) or `notify` (`qrexec_policy_exec.py:157`, `policy.Notify`, invoked on allow with `notify=yes` at `qrexec_policy_exec.py:141` and on deny at `qrexec_policy_exec.py:406`) -> `qrexec/server.py:96` (`call_socket_service`) -> `qrexec/server.py:119` (`call_socket_service_remote`) -> `qrexec/client.py:74-77` (`call_async`).
  2. `qubesd` (dom0): `qubes-core-admin/qubes/ext/block.py:628`, `qubes-gui-daemon/qubesguidaemon/mic.py:297`, `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:580`, or `qubes-core-admin/qubes/ext/utils.py:159` -> `confirm_device_attachment` / `_do_confirm_device_attachment` (`qubes/ext/utils.py:251`, `qubesusbproxy/utils.py:202`, `device-agent.GUI`) -> `qrexec/server.py:96` (`call_socket_service`) -> `qrexec/server.py:119` (`call_socket_service_remote`) -> `qrexec/client.py:74-77` (`call_async`).
- **Attacker control & vulnerable code:** A compromised separate GuiVM controls the `policy.Ask`, `policy.Notify`, and `device-agent.GUI` endpoints that dom0 invokes via `/usr/bin/qrexec-client -d <guivm>`, including all bytes written to `stdout` and `stderr` and whether/when EOF is sent. `call_async` pipes both streams (via `prepare_subprocess_kwds` at `qrexec/utils.py:197-200`) and calls `await process.communicate(to_communicate)` with no byte limit and no timeout:
  ```python
  # qubes-core-qrexec/qrexec/client.py:73-80
  command = make_command(dest=dest, rpcname=rpcname, arg=arg)
  kwds = prepare_subprocess_kwds(input)
  to_communicate = kwds.pop("input")
  process = await asyncio.create_subprocess_exec(*command, **kwds)
  stdout, _stderr = await process.communicate(to_communicate)
  if process.returncode != 0:
      raise subprocess.CalledProcessError(process.returncode, command)
  return stdout.decode()
  ```
  ```python
  # qubes-core-qrexec/qrexec/server.py:117-120
  async def call_socket_service_remote(remote_domain, service, params):
      input_data = json.dumps(params)
      output_data = await call_async(remote_domain, service, input=input_data)
      return output_data
  ```
  Although the protocol only expects `""` (`policy.Notify`) or a short `allow:<vm>`/`deny` token (`policy.Ask`, `device-agent.GUI`), streaming unbounded bytes on `stdout` or discarded `_stderr` grows dom0 process memory until the OOM killer terminates `qrexec-policy-daemon` (`systemd/qubes-qrexec-policy-daemon.service` has no `Restart=` or `MemoryMax=`, leaving `policy.EvalSimple`/`policy.EvalGUI` permanently down), `qubesd`, or other dom0 daemons. Holding the stream open without EOF stalls `NotifyAllowedResolution.execute()`, `handle_request()` (deny path), and `_do_confirm_device_attachment()` indefinitely, pinning `/usr/bin/qrexec-client` processes, vchan ports, and `qrexec-daemon` `policy_pending` slots in dom0.
- **Preconditions & unverified assumptions:** Requires an opt-in separate GuiVM (`guivm != "dom0"`, e.g. `sys-gui` or `sys-gui-gpu`); under default Qubes OS (dom0 as GuiVM), `call_socket_service` takes `call_socket_service_local`. Triggering `qrexec-policy-daemon` requires any VM assigned to that GuiVM to make one `ask`/`notify` qrexec call; triggering `qubesd` requires one `ask-to-attach` or conflicting device attachment when `dom0.guivm` is set to the separate GuiVM. Exact OOM-killer target selection depends on dom0 RAM headroom and OOM scores (source-review only; not run live).
- **Decisive verification observation:** With a separate GuiVM configured, have the GuiVM's `policy.Notify` or `policy.Ask` handler emit a multi-megabyte stream on `stdout` or `stderr` (or withhold EOF) during a single triggered call, and observe whether dom0 `qrexec-policy-daemon` RSS grows linearly without bound (or remains hung with a pinned `qrexec-client` child) before fix versus rejecting/truncating past a small protocol byte cap and timing out cleanly after fix.
- **Duplicate check:** Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/advisories/`. Not previously reported; `ADV:20` (`20-MEDIUM-OPTIN-qrexec-policy-remotevm-guivm-dispvm.md`) discusses `policy.Ask` target/icon disclosure design only, not `call_async` memory/timeout exhaustion. Status: **new**.
- **`r43` comparison:** Present in `r43` as well. `r43` `qrexec/client.py:90-94` already awaits unbounded `process.communicate(to_communicate)` on `stdout=subprocess.PIPE` with no timeout; `r44` additionally pipes `stderr=subprocess.PIPE` via `prepare_subprocess_kwds` (`qrexec/utils.py:199`), making discarded `stderr` a second direct dom0 heap-exhaustion channel.
- **Cross-repo variant check:** Ran `qubesidx.py similar` on `call_async` and `call_socket_service_remote` plus `qubesidx.py query` for unbounded `create_subprocess_exec`/`communicate` from remote VMs in dom0. Checked hits:
  - `qubes-core-admin/qubes/vm/qubesvm.py:QubesVM.run_service_for_stdio` (`2327-2356`) and `QubesVM.run_for_stdio` (`2375-2395`): **sibling variant** — defaults both `stdout` and `stderr` to `subprocess.PIPE` and awaits unbounded `p.communicate(input=input)` with no byte limit (callers in `qubes/ext/audio.py:109`, `qubes/ext/pci.py:516`, `qubes/api/admin.py:2448`, `qubes/storage/__init__.py:714` also omit timeouts).
  - `qubes-core-qrexec/qrexec/client.py:call` (`36-54`): uses `subprocess.check_output` without a byte cap, but all in-tree callers (`PolicyClient.call`) target trusted `dom0`.
  - `qubes-core-admin/qubes/vm/adminvm.py:AdminVM.run_service_for_stdio` (`391-417`): runs against local dom0 (`AdminVM`), not an untrusted guest.
- **Confidence:** `medium` — the unbounded buffering and missing timeout in `call_async` are clear and deterministic in source code, but exploitation applies only to opt-in separate-GuiVM deployments rather than default dom0-as-GuiVM installations.

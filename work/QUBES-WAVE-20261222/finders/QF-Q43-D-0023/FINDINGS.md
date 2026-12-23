# Findings — Chunk Q43-D-0023

## LEAD Q43-D-0023-01 | qubes-core-qrexec/qrexec/client.py:90 | Compromised GuiVM can OOM-kill or wedge dom0 qrexec-policy-daemon via unbounded stdout, missing timeout, and raw stderr in call_async()

### Trust boundary & exact call chain
- **Trust boundary:** `GuiVM (sys-gui / sys-gui-gpu / sys-gui-vnc) -> dom0 (qrexec-policy-daemon)`
- **Call chain:**
  1. Any qube whose `guivm` is set to a non-dom0 GuiVM (e.g., `sys-gui` itself or an AppVM managed by `sys-gui`) triggers a qrexec call that results in `ask` (`policy.Ask`) or a notified `allow`/`deny` (`policy.Notify` — including any denied qrexec call such as a nonexistent service, which sets `AccessDenied.notify = True` by default).
  2. `qrexec-daemon` connects to dom0 `qrexec-policy-daemon` (`/var/run/qubes/policy.sock`) -> `handle_client_connection()` (`qubes-core-qrexec/qrexec/tools/qrexec_policy_daemon.py:82-135`) -> `handle_request()` (`qubes-core-qrexec/qrexec/tools/qrexec_policy_exec.py:350-418`).
  3. On `ask`: `AgentAskResolution.execute()` (`qrexec_policy_exec.py:105`) calls `await call_socket_service(guivm, "policy.Ask", "dom0", params)`.
     On notified `allow` or `deny`: `NotifyAllowedResolution.execute()` (`qrexec_policy_exec.py:140`) or `handle_request()` `except exc.AccessDenied:` (`qrexec_policy_exec.py:406`) calls `await notify(guivm, ...)` -> `await call_socket_service(guivm, "policy.Notify", "dom0", params)` (`qrexec_policy_exec.py:157`).
  4. Because `guivm != "dom0"`, `call_socket_service()` (`qubes-core-qrexec/qrexec/server.py:83-96`) dispatches to `call_socket_service_remote()` (`qrexec/server.py:117-120`), which calls `await call_async(remote_domain, service, input=input_data)` (`qrexec/server.py:119`).
  5. `call_async()` (`qubes-core-qrexec/qrexec/client.py:58-97`) builds `['/usr/bin/qrexec-client', '-d', guivm, 'DEFAULT:QUBESRPC <service> dom0']` via `make_command()` (`client.py:74,107-113`), spawns `qrexec-client` with `stdout=subprocess.PIPE` and inherited `stderr` (`client.py:90-92`), and awaits `stdout, _stderr = await process.communicate(to_communicate)` (`client.py:94`) with no byte cap and no timeout.
  6. Inside dom0's `qrexec-client`, `handle_remote_data()` (`qubes-core-qrexec/libqrexec/remote.c:78-122`) forwards every `MSG_DATA_STDOUT` chunk from the GuiVM vchan straight to fd 1 (`stdout` pipe read into RAM by `qrexec-policy-daemon`) and every `MSG_DATA_STDERR` chunk straight to fd 2 (inherited from `qrexec-policy-daemon` -> dom0 `systemd-journald`, without `-T` control-character replacement).

*(Note: `qubes-core-admin/qubes/ext/utils.py:251` and `qubes-app-linux-usb-proxy/qubesusbproxy/utils.py:202` also invoke `call_socket_service(guivm, "device-agent.GUI", "dom0", ...)` inside dom0 `qubesd`, though `AdminVM` does not currently define a `guivm` attribute so `doms["dom0"].guivm` falls back to `"dom0"` locally unless `dom0` gains a `guivm` attribute.)*

### Attacker-controlled input, vulnerable code, and failure mode
- **Attacker controls:** The `/etc/qubes-rpc/policy.Notify` and `/etc/qubes-rpc/policy.Ask` service endpoints inside the compromised GuiVM, hence the entire `stdout` stream (bytes and rate), the entire `stderr` stream, whether/when EOF and exit occur, and the exit code returned to dom0's `qrexec-client`.
- **Vulnerable code (`qubes-core-qrexec/qrexec/client.py:90-97`):**
```python
    process = await asyncio.create_subprocess_exec(
        *command, stdin=stdin, stdout=subprocess.PIPE
    )

    stdout, _stderr = await process.communicate(to_communicate)
    if process.returncode != 0:
        raise subprocess.CalledProcessError(process.returncode, command)
    return stdout.decode()
```
- **What goes wrong:**
  1. **Unbounded dom0 memory exhaustion / OOM-kill of `qrexec-policy-daemon`:** `asyncio.subprocess.Process.communicate()` reads `process.stdout` until EOF into an unbounded in-memory `bytearray` inside dom0's single shared `qrexec-policy-daemon` process. Even though `policy.Notify` expects an empty response (`""`, `qrexec_policy_agent.py:619`) and `policy.Ask` expects `"deny"` or `"allow:<vmname>"` (<100 bytes), a compromised GuiVM can stream gigabytes on stdout from a single `policy.Notify` call (requiring zero user interaction) until dom0 memory (commonly capped at ~4 GiB) is exhausted and the Linux OOM-killer terminates `qrexec-policy-daemon` (or another critical dom0 daemon). Because `systemd/qubes-qrexec-policy-daemon.service` sets `Type=simple` with no `Restart=` and no `MemoryMax=`, an OOM-killed `qrexec-policy-daemon` stays dead permanently: `/etc/qubes-rpc/policy.EvalSimple` and `/etc/qubes-rpc/policy.EvalGUI` stop accepting connections system-wide, and every qrexec call from all qubes (including dom0-managed qubes outside `sys-gui`) degrades to slow fork+exec `qrexec-policy-exec` fallback.
  2. **Unbounded dom0 journald flood via inherited raw `stderr`:** `client.py:90-92` omits `stderr=...` (inheriting `qrexec-policy-daemon`'s stderr -> dom0 `systemd-journald`) and `make_command()` omits `-T`, so `qrexec-client` writes unbounded unsanitized `MSG_DATA_STDERR` bytes from the GuiVM directly to dom0's journald pipe (`libqrexec/remote.c:118`).
  3. **Indefinite stall / subprocess and coroutine pinning:** `await process.communicate(to_communicate)` has no timeout (even for fire-and-forget `policy.Notify`, which is awaited synchronously before `NotifyAllowedResolution.execute()` or `AccessDenied` returns the policy result at `qrexec_policy_exec.py:140,406`). A compromised GuiVM can leave up to ~255 concurrent `qrexec-client` processes (bounded by `sys-gui`'s `MAX_CLIENTS = MAX_FDS = 256` vchan data ports) permanently hung in dom0 alongside their pending `qrexec-daemon` child processes and pipes.

### Preconditions & unverified assumptions
- **Precondition:** Requires an opt-in non-dom0 GuiVM configuration (`sys-gui`, `sys-gui-gpu`, or `sys-gui-vnc`) where at least one running qube has `guivm=<guivm>` and the attacker has compromised `<guivm>`. Does **not** trigger under default Qubes OS where `guivm == "dom0"` (since `call_socket_service` takes the local `call_socket_service_local()` branch when `remote_domain == source_domain == "dom0"`).
- **Threat-model relevance:** Separating the GUI domain from dom0 is explicitly intended to contain a compromised GuiVM (for example, protecting dom0 and dom0-managed / headless qubes such as vaults or `admin-global-permissions: ro` setups). Persistent dom0 DoS / OOM-kill of the global `qrexec-policy-daemon` breaks that containment boundary (`GuiVM -> dom0`).
- **Unverified assumptions:** Exact dom0 OOM-killer victim selection (`qrexec-policy-daemon` vs other dom0 daemons) and `systemd-journald` rate-limiting behavior on a live Qubes OS 4.3.2 dom0 were not run live (source-only audit).

### Decisive observation for verification
- In a Qubes OS 4.3 system with a non-dom0 GuiVM (`sys-gui`) managing a qube `appvm`, replace `/etc/qubes-rpc/policy.Notify` inside `sys-gui` with a handler that continuously writes bytes to stdout (without exiting), then trigger a single denied qrexec call from `appvm` (or `sys-gui` if its `guivm` is itself).
- **Decisive before-fix observation:** `qrexec-policy-daemon` RSS in dom0 grows linearly and without bound (hundreds of MiB to multi-GiB) until the kernel OOM-killer terminates `qrexec-policy-daemon` (and `systemctl is-active qubes-qrexec-policy-daemon` remains `failed` with no automatic restart, breaking `policy.EvalSimple`/`policy.EvalGUI`).
- **Decisive after-fix observation:** With a bounded read limit (e.g. a few KiB for `policy.Ask` and 0/minimal bytes for `policy.Notify`), a timeout on `policy.Notify`, and `stderr=subprocess.DEVNULL` (or bounded pipe), `qrexec-policy-daemon` terminates the runaway `qrexec-client`, keeps RSS flat, stays active, and continues serving policy requests for other qubes.

### Duplicate check
- Checked `/srv/lanes/qubeswave/history.tsv` (no matches for `call_async`, `qrexec/client.py`, or GuiVM `policy.Notify`/`policy.Ask` OOM/DoS) and `/srv/lanes/qubeswave/ref/tracker/` (`advisories/` and `docs/` — prior GuiVM/policy advisories `ADV:16`, `ADV:20`, `ADV:84`, `ADV:89`, `ADV:90`, `ADV:91` and closed `qubes-core-qrexec#260` / `qubes-issues#11367` cover different bugs). **Status: New.**

### Other tree (`r44`) check
- **Vulnerable in `r44` as well (slightly worse on stderr memory):**
  `qubes-core-qrexec/qrexec/client.py:73-80` in `r44` calls `prepare_subprocess_kwds(input)` (`r44` `qrexec/utils.py:179-200`), which sets both `stdout=subprocess.PIPE` and `stderr=subprocess.PIPE`, then executes:
  ```python
  process = await asyncio.create_subprocess_exec(*command, **kwds)
  stdout, _stderr = await process.communicate(to_communicate)
  ```
  `r44` still has **no size bound and no timeout** on `communicate()`, and now buffers **both** `stdout` and `stderr` unbounded in `qrexec-policy-daemon` RAM (turning remote `MSG_DATA_STDERR` from a journald flood into a second in-memory OOM vector). *(Side observation outside chunk `r43`: `r44` `client.py:75` also calls `kwds.pop("input")` without a default, which raises `KeyError` whenever `input` is `None` or a file object.)*

### Cross-repo variant check (`qubesidx`)
- **`qubesidx.py similar r43:qubes-core-qrexec/qrexec/client.py:call_async`** (top hits checked):
  1. `qubes-core-qrexec/qrexec/client.py:call` (36-55): same unbounded `subprocess.check_output()`, but only called from `PolicyClient` targeting trusted `dom0` (no untrusted peer -> clean).
  2. `qubes-core-admin/qubes/vm/qubesvm.py:QubesVM.run_for_stdio` (1960-1980) and `run_service_for_stdio` (1912-1941): also use `await p.communicate(input=input)` with `stdout=PIPE, stderr=PIPE` and no size cap/timeout when dom0 runs a service/command in an untrusted VM — notable sibling pattern across `qubes-core-admin` whenever dom0 invokes guest services via `run_service_for_stdio`.
  3. `qubes-core-admin/qubes/vm/adminvm.py:AdminVM.run_service_for_stdio` (355-381): runs locally on `dom0` (`AdminVM`), trusted.
  4. `qubes-core-admin/qubes/utils.py:run_program` (314-322): runs local dom0 programs, trusted.
- **`qubesidx.py query --tree r43 "qrexec-client create_subprocess_exec communicate unbounded stdout stderr dom0 OOM"`** (top hits checked):
  - `qubes-core-admin/qubes/vm/qubesvm.py:QubesVM.run_for_stdio` (1960-1980) and `QubesVM.run_service` (1835-1910) — sibling unbounded `communicate()` pattern in `qubes-core-admin`.
  - `qubes-core-qrexec/daemon/qrexec-daemon-common.c:run_qrexec_to_dom0` (493-556) — C implementation, streams rather than buffering full stdout in RAM.
  - `qubes-core-qrexec/qrexec/server.py:call_socket_service_local` (99-115) — uses unbounded `await reader.read()`, but only for same-domain local socket (`dom0 -> dom0`), so trusted.

### Confidence
- **Medium.**
  - The vulnerable mechanism (`await process.communicate(to_communicate)` reading unbounded remote vchan stdout with no timeout and inherited raw stderr inside dom0's non-restarting `qrexec-policy-daemon`) is 100% concrete in source across both `r43` and `r44`, and `policy.Notify` is reachable with zero user interaction whenever any VM is assigned to a non-dom0 GuiVM.
  - Rated **medium** (rather than high) solely because the precondition requires an opt-in non-dom0 GuiVM (`sys-gui*`) rather than the default dom0-GUI installation, and under the default `sys-gui` Salt pillar `sys-gui` already has broader Admin API permissions unless restricted (`admin-global-permissions: ro`). Under a restricted or hardened `sys-gui` deployment (and as a cross-boundary dom0 daemon DoS), the defect is real and clear.

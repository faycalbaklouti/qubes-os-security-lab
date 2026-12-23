# Security Audit Findings: Q44-G-0050

## LEAD Q44-G-0050-01 | qubes-core-qrexec/qrexec/tools/qrexec_policy_exec.py:157 | Unbounded read and missing timeout in `notify()` and `AgentAskResolution.execute()` allow a compromised non-dom0 GuiVM to OOM or wedge dom0 `qrexec-policy-daemon`

- **Trust boundary & call chain**:
  - Boundary: `GuiVM -> dom0` (compromised opt-in non-dom0 GuiVM such as `sys-gui`, `sys-gui-gpu`, or `sys-gui-vnc` attacking the shared dom0 `qrexec-policy-daemon` process).
  - Deny-notification path (requires zero `allow` or `ask` rules):
    1. Any qube assigned to `guivm` (or `guivm` itself if self-assigned) issues any denied qrexec call -> `daemon/qrexec-daemon.c:1079` sends request to `/var/run/qubes/policy.sock`.
    2. `qrexec/tools/qrexec_policy_daemon.py:129` (`handle_client_connection`) -> `qrexec/tools/qrexec_policy_exec.py:343` (`handle_request`).
    3. `policy.evaluate(request)` raises `AccessDenied` (whose `notify` defaults to `True` in `qrexec/exc.py:34`) -> `qrexec_policy_exec.py:403-415` calls `await notify(guivm, ...)`.
    4. `qrexec_policy_exec.py:153-157` (`notify`) -> `qrexec/server.py:97,117-120` (`call_socket_service` -> `call_socket_service_remote`) -> `qrexec/client.py:66-92` (`call_async`), which spawns `/usr/bin/qrexec-client -d <guivm> DEFAULT:QUBESRPC policy.Notify dom0` with `stdout=PIPE, stderr=PIPE` and awaits `process.communicate(to_communicate)`.
  - Allow-notification and Ask paths:
    - `NotifyAllowedResolution.execute()` (`qrexec_policy_exec.py:140`) awaits `notify(guivm, ...)` before returning `result=allow`.
    - `AgentAskResolution.execute()` (`qrexec_policy_exec.py:105`) awaits `call_socket_service(guivm, "policy.Ask", "dom0", params)` through the exact same `call_async()` path.

- **Attacker control, vulnerable code, and failure mode**:
  - A compromised non-dom0 `guivm` controls the `policy.Notify` and `policy.Ask` RPC endpoints inside `guivm` (stdout bytes, stderr bytes, and whether/when the RPC exits).
  - Vulnerable code in `qubes-core-qrexec/qrexec/tools/qrexec_policy_exec.py:103-107` and `153-163`:
    ```python
        service = "policy.Ask"
        source_domain = "dom0"
        ask_response = await call_socket_service(
            guivm, service, source_domain, params
        )
    ```
    ```python
    async def notify(guivm, params):
        service = "policy.Notify"
        source_domain = "dom0"
        try:
            await call_socket_service(guivm, service, source_domain, params)
        # pylint: disable=broad-except
        except Exception:
            # qrexec-policy-agent might be dead or malfunctioning, log exception
            # but do not fail the whole operation
            log = logging.getLogger("policy")
            log.exception("error calling qrexec-policy-agent in %s", guivm)
    ```
  - Callee in `qubes-core-qrexec/qrexec/client.py:84-92`:
    ```python
        command = make_command(dest=dest, rpcname=rpcname, arg=arg)
        kwds = prepare_subprocess_kwds(input)
        to_communicate = kwds.pop("input")
        process = await asyncio.create_subprocess_exec(*command, **kwds)
        stdout, _stderr = await process.communicate(to_communicate)
        if process.returncode != 0:
            raise subprocess.CalledProcessError(process.returncode, command)
        return stdout.decode()
    ```
  - Neither `notify()`, `AgentAskResolution.execute()`, `call_socket_service_remote()`, nor `call_async()` enforces any maximum read size or timeout. Even though `notify()` discards all output, `call_async()` buffers unlimited `stdout` and `_stderr` into RAM inside the single shared dom0 `qrexec-policy-daemon` process.
  - Furthermore, `systemd/qubes-qrexec-policy-daemon.service` specifies neither `MemoryMax=` nor `Restart=always`. Streaming large stdout/stderr from `guivm` on a single `policy.Notify` or `policy.Ask` call can OOM-kill dom0's `qrexec-policy-daemon` (permanently until manual restart, degrading all qubes to `qrexec-policy-exec` fork/exec fallback) or trigger OOM kills of other dom0 processes (`qubesd`, `Xorg`, `qrexec-daemon`). Holding stdout open indefinitely on repeated `policy.Notify` / `policy.Ask` calls leaks `qrexec-client` subprocesses, pipe FDs, and asyncio tasks in `qrexec-policy-daemon` and stalls `NotifyAllowedResolution.execute()` / `handle_request()` responses.

- **Preconditions & unverified assumptions**:
  - Requires an opt-in non-dom0 GuiVM (`guivm != "dom0"`). Under default Qubes OS, all qubes use `guivm = dom0`, so `call_socket_service()` takes `call_socket_service_local()` to dom0's trusted `qrexec-policy-agent` socket.
  - Assumes no external systemd drop-in adds `MemoryMax=` or `Restart=always` to `qubes-qrexec-policy-daemon.service` (not present in the shipped unit file).

- **Decisive verification observation**:
  - On a system with a non-dom0 GuiVM whose `policy.Notify` endpoint writes a fixed large volume (e.g. 64 MiB) or sleeps indefinitely before closing stdout, trigger a denied qrexec call from a qube managed by that GuiVM; observe `qrexec-policy-daemon` RSS in dom0 grow monotonically by the full streamed size (and on sleep, observe the dom0 `qrexec-client` child and `policy.sock` handler remain open with no timeout, blocking completion of `handle_request`).

- **Duplicate check**:
  - **New**. Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/advisories/`; no prior QSB or advisory reports unbounded `call_socket_service()` / `call_async()` memory consumption or missing timeouts in `notify()` / `AgentAskResolution.execute()`.

- **Other tree (`r43`) status**:
  - **Present in `r43`**. `r43/qubes-core-qrexec/qrexec/tools/qrexec_policy_exec.py` and `qrexec/server.py` are byte-for-byte identical to `r44`. `r43/qubes-core-qrexec/qrexec/client.py:92-97` also calls `await process.communicate(to_communicate)` with `stdout=subprocess.PIPE` and no timeout or byte cap (in `r44`, `prepare_subprocess_kwds()` additionally pipes `stderr=subprocess.PIPE`, making both streams unbounded).

- **Cross-repo variant check**:
  - `qubesidx.py similar r44:qubes-core-qrexec/qrexec/tools/qrexec_policy_exec.py:notify` and `qubesidx.py query "call_socket_service call_async subprocess communicate without timeout or stdout size limit"`:
    - `qubes-core-qrexec/qrexec/server.py:call_socket_service_remote` (117-120) and `qrexec/client.py:call_async` (57-80) / `call` (36-54): directly share this unbounded read/no-timeout root cause.
    - `qubes-core-qrexec/qrexec/server.py:call_socket_service_local` (99-114): also uses `await reader.read()` with no cap/timeout (trusted local dom0 `qrexec-policy-agent` only).
    - `qubes-core-admin/qubes/vm/qubesvm.py:QubesVM.run_service_for_stdio` (2327-2356): cross-repo sibling pattern using unbounded `await p.communicate(input=input)` with `stdout=PIPE, stderr=PIPE` and no timeout when dom0 invokes guest RPC services.

- **Confidence**: `high`
  - Code path, missing bounds, missing timeout, and lack of systemd `MemoryMax=`/`Restart=` are directly verified in source with no mitigating checks in `qrexec-client` or `qrexec-policy-daemon` (scoped to opt-in non-dom0 GuiVM setups).

---

## LEAD Q44-G-0050-02 | qubes-core-qrexec/qrexec/tools/qrexec_policy_exec.py:105 | Unhandled `policy.Ask` exceptions in `AgentAskResolution.execute()` / `handle_request()` cause empty socket drops, `qrexec-daemon` fallback fork/exec amplification, and raw `ask_response` log injection

- **Trust boundary & call chain**:
  - Boundary: `GuiVM -> dom0` (compromised opt-in non-dom0 GuiVM), and `guest -> dom0` under default Qubes OS when dom0's `qrexec-policy-agent` socket is absent/stopped.
  - Call chain:
    1. Guest sends an `ask`-policy qrexec request (e.g. `qubes.Filecopy` or `qubes.OpenURL`, default `@anyvm @anyvm ask`) -> `daemon/qrexec-daemon.c:1079-1091` (`connect_daemon_socket`) queries `/var/run/qubes/policy.sock`.
    2. `qrexec/tools/qrexec_policy_daemon.py:84-138` (`handle_client_connection`) -> `qrexec/tools/qrexec_policy_exec.py:343-416` (`handle_request`) -> `line 394` (`await resolution.execute()`).
    3. `AgentAskResolution.execute()` (`qrexec_policy_exec.py:105`) awaits `call_socket_service(guivm, "policy.Ask", "dom0", params)`.
    4. If `call_socket_service()` raises `subprocess.CalledProcessError` (non-zero exit from remote `guivm`), `UnicodeDecodeError` (non-UTF-8 stdout bytes from remote `guivm` at `qrexec/client.py:92`), or `OSError` (`FileNotFoundError`/`ConnectionRefusedError` if local `policy.Ask` agent is down at `qrexec/server.py:108`), none of `AgentAskResolution.execute()`, `handle_request()`, or `handle_client_connection()` catches it.
    5. `handle_client_connection()` runs `finally: writer.close()` having written 0 bytes -> `qrexec-daemon.c:1084-1091` parses `RESPONSE_MALFORMED` -> `qrexec-daemon.c:1108-1163` forks and execs `/usr/bin/qrexec-policy-exec`, repeating `get_system_info()`, full policy parsing, and a second `policy.Ask` call.
    6. Separately, if a compromised non-dom0 `guivm` returns valid UTF-8 that is neither `"deny"` nor `"allow:..."`, `qrexec_policy_exec.py:118-123` logs `ask_response` verbatim into dom0's `policy` logger without sanitization or truncation.
    7. Secondary error-path bug in `handle_request()` (`qrexec_policy_exec.py:404-415`): unlike `NotifyAllowedResolution.execute()` (`lines 131-136`), `system_info["domains"][source]["guivm"]` lacks a `KeyError` guard and uses `source` (the `relayvm` for RemoteVM requests) rather than `request.source` (`requested_source`), misattributing RemoteVM deny notifications and dropping the socket with 0 bytes on `KeyError`.

- **Attacker control, vulnerable code, and failure mode**:
  - Compromised non-dom0 `guivm` controls the exit status and raw stdout bytes of `policy.Ask`; an ordinary guest controls request rate for `ask`-policy services when dom0's `qrexec-policy-agent` is unavailable.
  - Vulnerable code in `qubes-core-qrexec/qrexec/tools/qrexec_policy_exec.py:103-126` and `393-416`:
    ```python
        service = "policy.Ask"
        source_domain = "dom0"
        ask_response = await call_socket_service(
            guivm, service, source_domain, params
        )
        ...
        log = logging.getLogger("policy")
        log.error(
            "invalid ask response for %s: %s",
            self.request.service,
            ask_response,
        )
        self.handle_invalid_response()
    ```
    ```python
        resolution = policy.evaluate(request)
        return await resolution.execute()

    except exc.PolicySyntaxError as err:
        log.error("%s error loading policy: %s", log_prefix, err)
        return "result=deny"
    except exc.AccessDenied as err:
        log.info("%s denied: %s", log_prefix, err)

        if err.notify and not just_evaluate:
            guivm = system_info["domains"][source]["guivm"]
    ```
  - Every unhandled exception forces `qrexec-daemon` to treat `qrexec-policy-daemon` as broken and spawn a brand-new Python `/usr/bin/qrexec-policy-exec` process in dom0 (CPU/memory amplification and duplicate `policy.Ask` invocation). Unsanitized `ask_response` logging allows a compromised GuiVM to inject forged multi-line entries, terminal/ANSI control sequences, or multi-megabyte records into dom0's policy journal.

- **Preconditions & unverified assumptions**:
  - Attacker-controlled `CalledProcessError`, `UnicodeDecodeError`, and raw `ask_response` log injection require an opt-in non-dom0 GuiVM.
  - Under default Qubes OS (`guivm == "dom0"`), guest-triggered fallback fork/exec amplification requires dom0's `qrexec-policy-agent` socket (`/etc/qubes-rpc/policy.Ask`) to be missing or not listening (e.g. headless session, early boot, or crashed agent).

- **Decisive verification observation**:
  - With a non-dom0 GuiVM whose `policy.Ask` returns non-UTF-8 bytes (or exits 1), trigger an `ask`-policy call from a managed qube: observe `qrexec-policy-daemon` log an unhandled `UnicodeDecodeError`/`CalledProcessError` and close `policy.sock` with 0 bytes, followed immediately by `qrexec-daemon` spawning `/usr/bin/qrexec-policy-exec` and invoking `policy.Ask` a second time. With `policy.Ask` returning a multi-line string containing control sequences, observe the unsanitized string written verbatim to dom0's `policy` log.

- **Duplicate check**:
  - **New**. Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/advisories/`; distinct from QSB-087 (unsanitized log injection in qrexec service execution) and distinct from `ADV:20` (RemoteVM target substitution / missing `policy_source=`).

- **Other tree (`r43`) status**:
  - **Present in `r43`**. `r43/qubes-core-qrexec/qrexec/tools/qrexec_policy_exec.py` is identical to `r44`.

- **Cross-repo variant check**:
  - `qubesidx.py similar r44:qubes-core-qrexec/qrexec/tools/qrexec_policy_exec.py:handle_request` and `qubesidx.py query "qrexec policy handle_request unhandled exception CalledProcessError UnicodeDecodeError"`:
    - `qubes-core-qrexec/qrexec/tools/qrexec_policy_daemon.py:handle_client_connection` (84-139): lacks an `except Exception` handler and closes `writer` with 0 bytes on any uncaught exception from `handle_request()`.
    - `qubes-core-qrexec/qrexec/tools/qrexec_policy_daemon.py:qrexec_policy_eval` (181-273): passes `just_evaluate=True`, so never invokes `AgentAskResolution` or `notify()`.
    - `qubes-core-admin/qubes/api/__init__.py:QubesDaemonProtocol.send_exception` (579-588): properly catches exceptions and sends structured error responses instead of dropping the connection silently.

- **Confidence**: `medium`
  - High certainty in the code defect and fallback-amplification/log-injection mechanics; medium overall severity/confidence because exploitation against default Qubes OS requires `qrexec-policy-agent` to be unavailable in dom0, while the GuiVM-driven paths require an opt-in non-dom0 GuiVM.

---

## LEAD Q44-G-0050-03 | qubes-core-qrexec/qrexec/tools/qrexec_policy_exec.py:76 | `AgentAskResolution.execute()` sends every system domain's name, icon, and dispvm-template flag in `params["icons"]` to a scoped non-dom0 GuiVM

- **Trust boundary & call chain**:
  - Boundary: `GuiVM -> dom0` (opt-in limited/scoped non-dom0 GuiVM learning the names, labels/icons, and `template_for_dispvms` status of unrelated dom0-managed qubes such as `vault` and `internal=1` preloaded disposables).
  - Call chain:
    1. A qube whose `guivm` is a scoped non-dom0 GuiVM triggers an `ask` rule (even when policy rules restrict `targets_for_ask` solely to qubes owned by that GuiVM).
    2. `qrexec_policy_daemon.py:129` -> `qrexec_policy_exec.py:394` -> `AgentAskResolution.execute()` (`qrexec_policy_exec.py:62-107`).
    3. Lines 76-90 build `icons` from every entry in `self.request.system_info["domains"]` (excluding only `uuid:` keys) and pass it in `params["icons"]` to `call_socket_service(guivm, "policy.Ask", "dom0", params)`.

- **Attacker control, vulnerable code, and failure mode**:
  - A compromised limited GuiVM receives the complete `params["icons"]` JSON map on any `policy.Ask` call from a qube it displays.
  - Vulnerable code in `qubes-core-qrexec/qrexec/tools/qrexec_policy_exec.py:75-101`:
    ```python
        # prepare icons
        icons = {
            name: domains[name]["icon"]
            for name in domains.keys()
            if not name.startswith("uuid:")
        }
        for dispvm_base in domains:
            if (
                dispvm_base.startswith("uuid:")
                or not domains[dispvm_base]["template_for_dispvms"]
            ):
                continue
            dispvm_api_name = "@dispvm:" + dispvm_base
            icons[dispvm_api_name] = domains[dispvm_base]["icon"]
            icons[dispvm_api_name] = icons[dispvm_api_name].replace(
                "app", "disp"
            )

        params = {
            "source": self.request.source,
            "service": self.request.service,
            "argument": self.request.argument,
            "targets": self.targets_for_ask,
            "default_target": self.default_target or "",
            "icons": icons,
        }
    ```
  - `qrexec_policy_agent.py:PolicyAgent.handle_ask` only needs icons for `source` and `targets` (`self.targets_for_ask`). Sending icons for all domains in `system_info["domains"]` discloses every qube name, label color/icon, `internal=1` preloaded disposable name, and `template_for_dispvms` status on the host to a scoped GuiVM even when the administrator followed maintainer guidance (`qubes-issues#11367`) to restrict `targets_for_ask` in policy.

- **Preconditions & unverified assumptions**:
  - Requires an opt-in limited/scoped non-dom0 GuiVM (`guivm != "dom0"` with restricted Admin API permissions so it cannot already enumerate all qubes). Not reachable under default Qubes OS (`guivm == "dom0"`).

- **Decisive verification observation**:
  - With a scoped non-dom0 GuiVM and a narrow `ask` policy whose `targets_for_ask` lists only qubes managed by that GuiVM, capture the JSON payload received by `policy.Ask` inside the GuiVM and observe unrelated dom0-managed qube names (such as `vault` and `internal=1` preloaded disposables) and their `@dispvm:*` entries present as keys in `params["icons"]`.

- **Duplicate check**:
  - **Partially reported** in `/srv/lanes/qubeswave/ref/tracker/advisories/02-outside-threat-model-worth-fixing/20-MEDIUM-OPTIN-qrexec-policy-remotevm-guivm-dispvm.md` (H02-02) and closed PR `QubesOS/qubes-core-qrexec#260` (see also `ADV:89`). Maintainer feedback on `QubesOS/qubes-issues#11367` ruled unfiltered `targets_for_ask` intended (advising narrower policy rules), and `#260` was closed without landing `icons`-only filtering to `{source} | set(targets_for_ask)`.

- **Other tree (`r43`) status**:
  - **Present in `r43`**. `r43/qubes-core-qrexec/qrexec/tools/qrexec_policy_exec.py` is identical to `r44`.

- **Cross-repo variant check**:
  - `qubesidx.py similar r44:qubes-core-qrexec/qrexec/tools/qrexec_policy_exec.py:AgentAskResolution.execute` and `qubesidx.py query "guivm policy ask icons system_info all domains leak"`:
    - `qubes-core-qrexec/qrexec/utils.py:get_system_info` (151-176) and `qubes-core-admin/qubes/api/internal.py:SystemInfoCache.get_system_info` (110-171): dom0-internal only (`qubesd.internal.sock`).
    - `qubes-core-qrexec/qrexec/tools/qrexec_policy_daemon.py:qrexec_policy_eval` (181-273): enforces `guivm-<remote_domain>` tag on both source and target for `policy.EvalGUI`.
    - `qubes-core-qrexec/qrexec/tools/qrexec_policy_agent.py:PolicyAgent.handle_ask` (591-614): receives `params["icons"]` from dom0 and displays only `source` and `targets`.

- **Confidence**: `low`
  - Metadata-only leak (qube names/icons/dispvm-template flags) requiring an opt-in scoped non-dom0 GuiVM, and already partially documented in `ADV:20` H02-02.

---

## LEAD Q44-G-0050-04 | qubes-core-qrexec/qrexec/tools/qubes_policy_admin.py:56 | Unbounded `sys.stdin.buffer.read()` before `PolicyAdmin` checks `no_payload=True` allows an opt-in `admin-policy-ro` qube to OOM dom0

- **Trust boundary & call chain**:
  - Boundary: `guest (granted admin-policy-ro) -> dom0` (a compromised qube or limited GuiVM granted read-only policy access via `policy.d/include/admin-policy-ro` attacking dom0 memory).
  - Call chain:
    1. A qube listed in `policy.d/include/admin-policy-ro` calls any read-only policy service (`policy.List`, `policy.include.List`, `policy.Get`, `policy.include.Get`, or `policy.GetFiles`) -> `90-admin-policy-default.policy:16-20` allows the call to dom0.
    2. `qrexec-daemon` / `libqrexec/exec.c` executes `/etc/qubes-rpc/policy.<Method>` -> symlink to `/usr/bin/qubes-policy-admin` (`Makefile:60-63`) -> `qubes-core-qrexec/qrexec/tools/qubes_policy_admin.py:37` (`main`).
    3. `qubes_policy_admin.py:56` executes `payload = sys.stdin.buffer.read()` to EOF **before** calling `admin.handle_request(service_name, argument, payload)` at line 60, where `qrexec/policy/admin.py:143-145` checks `if func.api_no_payload: if payload != b"": raise PolicyAdminProtocolException("Unexpected payload")`.

- **Attacker control, vulnerable code, and failure mode**:
  - The calling qube controls the entire stdin byte stream sent over qrexec to `/usr/bin/qubes-policy-admin` (and can open multiple concurrent calls up to `MAX_CLIENTS`).
  - Vulnerable code in `qubes-core-qrexec/qrexec/tools/qubes_policy_admin.py:51-67`:
    ```python
        if "+" in service_full_name:
            service_name, argument = service_full_name.split("+", 1)
        else:
            service_name, argument = service_full_name, ""

        payload = sys.stdin.buffer.read()

        admin = PolicyAdmin(policy_path)
        try:
            response = admin.handle_request(service_name, argument, payload)
        except PolicyAdminException as exc:
            logging.warning(
                "%s+%s (%s): error: %s", service_name, argument, source, exc
            )
    ```
  - All five read-only methods (`admin.py:177,181,201,206,277`) declare `no_payload=True`, yet `qubes_policy_admin.py:56` buffers arbitrary gigabytes of attacker-supplied stdin into dom0 RAM before `PolicyAdmin.handle_request()` ever rejects the payload (and even for `Replace`/`Remove`, there is no maximum payload cap). A compromised `admin-policy-ro` qube—explicitly separated from dom0-equivalent `admin-policy-rwx` in `90-admin-policy-default.policy`—can therefore exhaust dom0 memory and trigger dom0 OOM kills.
  - Secondary observation: `logging.warning("%s+%s (%s): error: %s", service_name, argument, source, exc)` (`line 63`) logs `exc` verbatim to `/var/log/qubes/policy-admin.log` without sanitizing newlines/control characters or capping length (relevant for `PolicyAdminSyntaxException` quoting payload lines under `admin-policy-rwx`, and for repeated up-to-65 KB `argument` logs under `admin-policy-ro`).

- **Preconditions & unverified assumptions**:
  - Requires an opt-in configuration adding a qube to `/etc/qubes/policy.d/include/admin-policy-ro` (or `admin-policy-rwx`, which `90-admin-policy-default.policy:8-10` already notes is equivalent to full system control). In default Qubes OS, both `include/admin-policy-ro` and `include/admin-policy-rwx` are empty, so no untrusted qube can reach `qubes-policy-admin` by default.

- **Decisive verification observation**:
  - From a qube allowed in `include/admin-policy-ro`, invoke `policy.List` while streaming a large stdin payload (e.g. 256 MiB) without closing stdin early; observe the dom0 `qubes-policy-admin` process RSS grow linearly with the streamed bytes instead of rejecting non-empty stdin immediately after reading 1 byte.

- **Duplicate check**:
  - **New**. Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/advisories/`; no prior QSB or advisory reports unbounded stdin reading in `qubes_policy_admin.py:main()`.

- **Other tree (`r43`) status**:
  - **Present in `r43`**. `r43/qubes-core-qrexec/qrexec/tools/qubes_policy_admin.py:49` performs the identical unbounded `payload = sys.stdin.buffer.read()` before `admin.handle_request()` at line 53 (the `r44` diff only added `QREXEC_POLICY_DIR`/`QREXEC_POLICY_ADMIN_LOG` env vars and moved errors from `print()` to `sys.stderr.buffer.write()`).

- **Cross-repo variant check**:
  - `qubesidx.py similar r44:qubes-core-qrexec/qrexec/tools/qubes_policy_admin.py:main` and `qubesidx.py query "unbounded stdin buffer read in dom0 qrexec rpc service handler before validation"`:
    - `qubes-core-qrexec/qubes-rpc-dom0/policy.RegisterArgument:main` (90-147): **clean** — properly bounds stdin via `sys.stdin.buffer.read(MAX_ARGUMENT_LEN)` + 1-byte overflow read at lines 104-110 before validation.
    - `qubes-core-qrexec/qrexec/tools/qrexec_policy_daemon.py:qrexec_policy_eval` (181-273): **clean** — bounds stdin to 96 bytes via `read_all_up_to_limit(reader, 96)` (`line 206`).
    - `qubes-core-agent-linux/qubes-rpc/qrun-in-vm` (`<module-top>`, 20-45): guest-side handler, different trust boundary.

- **Confidence**: `medium`
  - High certainty in the unbounded dom0 memory allocation bug (contrasting directly with `policy.RegisterArgument`'s bounded read in the same repository); rated `medium` overall because `include/admin-policy-ro` is empty in a default Qubes OS installation.

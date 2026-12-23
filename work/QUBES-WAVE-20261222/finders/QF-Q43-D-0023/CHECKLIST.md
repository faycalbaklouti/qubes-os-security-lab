# Bug-Class Security Sweep — Chunk Q43-D-0023

Chunk: `Q43-D-0023` (`r43`, class `R43D`, 375 lines, 15 functions)
Files:
- `qubes-core-qrexec/qrexec/client.py:1-118`
- `qubes-core-qrexec/qrexec/exc.py:1-67`
- `qubes-core-qrexec/qrexec/utils.py:1-190`

## a. C memory & integer safety
- **Not directly applicable (Python-only chunk).** Checked all C/Python boundary interactions in `client.py` (spawning `qrexec-client` / `qrexec-client-vm`) and `utils.py` (`AF_UNIX` IPC to `qubesd` at `utils.py:96-119`, `ord()` single-char checks at `utils.py:34-48`).
- In `qubesd_call()` (`utils.py:105-111`), `sendall()` handles partial writes on the Unix socket and `makefile("rb").read()` reads to EOF from trusted local dom0 `qubesd`. No truncation or integer overflow exists in the Python chunk itself.

## b. Shared memory & double-fetch
- **Clean.** None of `client.py`, `exc.py`, or `utils.py` access Xen grant pages, vchan shared rings directly, X11 SHM, or QubesDB/XenStore keys.
- In `get_system_info()` (`utils.py:164-175`), `qubesd_call("dom0", "internal.GetSystemInfo")` returns a single JSON snapshot from dom0's trusted `qubesd` (`SystemInfoCache`), parsed once and indexed into `inner["uuid:" + j["uuid"]] = j` (`utils.py:169-174`).

## c. Path, filename & filesystem safety
- **Clean.**
- `client.py:25-33`: checks fixed absolute paths `/usr/bin/qrexec-client` and `/usr/bin/qrexec-client-vm` with `pathlib.Path.is_file()` to set `IN_DOM0`. No user/guest-controlled path enters `client.py`.
- `utils.py:92-98`: connects only to fixed constants `QUBESD_INTERNAL_SOCK` (`/var/run/qubesd.internal.sock`) or `QUBESD_SOCK` (`/var/run/qubesd.sock`) selected strictly by `method.startswith("internal.")`.
- `utils.py:34-83`: `_sanitize_char` / `_sanitize_name` / `sanitize_domain_name` / `sanitize_service_name` allow ASCII `[<redacted-email>]` (plus `+` for services), rejecting `/`, `\`, NUL, spaces, `:`, and control characters. Note: `.` is allowed (so `..` passes character sanitization), but `sanitize_domain_name` callers either verify exact membership in `system_info["domains"]` (`qrexec_policy_daemon.py:251`), pass through `parser.Request`/`IntendedTarget` (`qrexec_policy_daemon.py:261`), or use the value as a GTK label/dict key (`qrexec_policy_agent.py:94,457`) — never as a filesystem path.

## d. Protocol framing & escaping
- **Clean (with one cross-file hygiene note).**
- `utils.py:104-120` (`qubesd_call`): constructs `f"{method}+{arg or ''} dom0 name {dest}\0"` encoded as ASCII and parses `b"0\x00"` / `b"2\x00"` framing from trusted dom0 `qubesd`. Neither `dest`, `method`, `arg`, nor `payload` is attacker-controlled at any call site (`utils.py:164`, `qrexec_policy_exec.py:310-313`).
- `utils.py:34-48` (`_sanitize_char`): unlike C `daemon/qrexec-daemon.c:861-879` (`sanitize_name()`), which excludes `@` from its base allow-list and only passes `"@:"` for domain names (not service names), Python's `_sanitize_char` includes `"@"` in its base allow-list (`utils.py:41`), so both `sanitize_domain_name` and `sanitize_service_name` permit `@`. Checked every caller:
  - `qrexec_policy_daemon.py:236-237` (`policy.EvalGUI`): rejects `@`-tokens via `if i not in domains or tag not in domains[i]["tags"]` (`qrexec_policy_daemon.py:251`).
  - `qrexec_policy_daemon.py:236-237` (`policy.EvalSimple`): only allowed for dom0/explicitly permitted callers; `parser.Request` validates `intended_target` through `IntendedTarget(target).verify()`, and `source` cannot match `TypeVM`/`TagVM` unless present in `domains` (though `@adminvm` matches `is_dom0()`, a caller permitted to invoke `policy.EvalSimple` can already pass `"dom0"` directly to query dom0 policy).
  - `qrexec_policy_agent.py:94,457-458`: inputs arrive from trusted dom0 over `policy.Ask` and are additionally escaped with `GLib.markup_escape_text()` before GTK Pango markup rendering (`qrexec_policy_agent.py:557-558`).
- `exc.py:34-67`: `AccessDenied`, `PolicySyntaxError`, `PolicyNotFound`, and `QubesMgmtException` only construct plain exception strings / attributes. No second-stage format evaluation or markup rendering occurs inside `exc.py`.

## e. Command & option injection (Shell/C/Python)
- **Clean (with defensive observations).**
- `client.py:52-55` (`call`) and `client.py:74-92` (`call_async`): invoke `subprocess.check_output(command, ...)` and `asyncio.create_subprocess_exec(*command, ...)` directly without `shell=True`.
- `client.py:100-118` (`make_command`):
  - Uses `assert "+" not in rpcname`, `assert " " not in rpcname`, and `assert " " not in arg` (`client.py:101-105`). Using `assert` rather than `if ... raise ValueError` means these checks would be elided under `python3 -O`, though Qubes does not run Python services with `-O` and no caller passes untrusted values into `dest`, `rpcname`, or `arg` (`call_async` uses dom0's `guivm` name + hardcoded service name + `arg=None`; `call` is used only by operator CLI `PolicyClient` targeting `"dom0"` with `RPCNAME_ALLOWED_CHARSET` validation).
  - In the `IN_DOM0 is True` branch (`client.py:107-113`), `dest` is immediately preceded by `-d` (`required_argument` in `qrexec-client.c:186` `getopt_long`), so a leading `-` cannot be parsed as a flag, and `argv[3]` always begins with `"DEFAULT:QUBESRPC "`. In the `IN_DOM0 is False` branch (`client.py:114-115`), `"--"` explicitly terminates options before `dest` and `rpcname`.
  - No environment variables (`QREXEC_*`, `PATH`, `LD_*`) are modified or smuggled by this chunk.

## f. Policy, authorization & state machine
- **Clean inside this chunk.**
- `exc.py:25-60`: `PolicySyntaxError`, `PolicyNotFound`, and `RequestError` all inherit from `AccessDenied` (`notify=True` default), ensuring any policy parser or request validation error fails closed to `result=deny` in `qrexec_policy_exec.py:394-418`.
- `utils.py:142-147` (`uuid_to_name`): translates `uuid:<id>` and `@dispvm:uuid:<id>` (offset `8 == len("@dispvm:")`) using dom0-trusted `system_info["domains"]`. `get_system_info()` (`utils.py:169-174`) populates `j["name"] = i` and aliases `inner["uuid:" + j["uuid"]] = j` for every domain returned by `qubesd` (`qubes/api/internal.py:159` always stringifies `str(domain.uuid)`). `AbstractPolicy.collect_targets_for_ask` (`parser.py:1890-1892`) catches `KeyError`.
- `exc.py:51-55` (`PolicyNotFound.__init__`): dead/unreachable class with zero callers in `r43`.

## g. Network & firewall
- **Not applicable.** No network interface, nftables/iptables, conntrack, DNS, or proxy logic exists in `client.py`, `exc.py`, or `utils.py`.

## h. Error paths & resource exhaustion
- **LEAD FOUND (`LEAD Q43-D-0023-01`) in `qubes-core-qrexec/qrexec/client.py:58-97` (`call_async`).**
  - When dom0 runs `qrexec-policy-daemon` with a non-dom0 GuiVM (`sys-gui`, `sys-gui-gpu`, `sys-gui-vnc`), `AgentAskResolution.execute()` (`qrexec_policy_exec.py:105`) and `notify()` (`qrexec_policy_exec.py:157`) call `call_socket_service()` -> `call_socket_service_remote()` (`qrexec/server.py:119`) -> `call_async(guivm, service, input=input_data)` (`qrexec/client.py:58-97`).
  - `call_async()` spawns `/usr/bin/qrexec-client -d <guivm> "DEFAULT:QUBESRPC <service> dom0"` with `stdout=subprocess.PIPE` and inherited `stderr` (`client.py:90-92`), then calls `stdout, _stderr = await process.communicate(to_communicate)` (`client.py:94`) with **no byte limit** and **no timeout**.
  - A compromised GuiVM can stream unbounded bytes on stdout (even in response to `policy.Notify`, whose valid response is `""` and which requires no user interaction — any denied qrexec call from a VM under `sys-gui` triggers it), exhausting dom0 RAM and OOM-killing `qrexec-policy-daemon` (which has no `Restart=` and no `MemoryMax=` in `systemd/qubes-qrexec-policy-daemon.service`) or other dom0 daemons.
  - Because `call_async()` has no timeout, a compromised GuiVM can also stall `policy.Notify` / `policy.Ask` indefinitely, pinning `qrexec-client` processes, pipes, and pending policy tasks in dom0.
  - Because `call_async()` inherits `stderr` in `r43` and `make_command()` does not pass `-T`, a compromised GuiVM can also write arbitrary unbounded raw bytes via `MSG_DATA_STDERR` (`libqrexec/remote.c:109-122`) straight into `qrexec-policy-daemon`'s systemd journald stream in dom0. (In `r44`, `prepare_subprocess_kwds()` pipes `stderr=subprocess.PIPE`, turning remote stderr into a second unbounded in-memory buffer inside `process.communicate()`.)
- **Minor non-security hygiene notes (not leads):**
  - `utils.py:97-111` (`qubesd_call`): `client_socket` and `client_socket.makefile("rb")` are not closed via context managers (`with`), relying on CPython refcounting/GC. Only talks to trusted dom0 `qubesd`.
  - `client.py:97` (`call_async`): `stdout.decode()` does not handle `UnicodeDecodeError` when a remote GuiVM sends invalid UTF-8 on `policy.Ask` (fails closed in `qrexec-policy-daemon`, triggering fallback to `qrexec-policy-exec` which also fails closed).

## i. Historical QSB & duplicate check
- Searched `/srv/lanes/qubeswave/history.tsv` (636 entries) and `/srv/lanes/qubeswave/ref/tracker/` (advisories, docs, proofs, verification notes).
- Historical QSBs touching `qubes-core-qrexec` (`QSB-038`, `QSB-087`, `QSB-089`) concern C domain/service name handling, log sanitization in `qrexec-daemon`, and vchan request memory corruption — none address `qrexec/client.py:call_async` unbounded output / timeout / stderr handling.
- Prior tracker advisories touching `sys-gui` or `qrexec-policy` (`ADV:16-LOW-qrexec-policy-and-daemon-robustness`, `ADV:20-MEDIUM-OPTIN-qrexec-policy-remotevm-guivm-dispvm`, `ADV:84-LOW-OPTIN-sys-gui-keeps-global-admin-write-access`, `ADV:89-LOW-OPTIN-limited-gui-domain-sees-names-and-activity-of-other-qubes`, `ADV:90/91` popup focus stealing, and closed `qubes-core-qrexec#260` / `qubes-issues#11367` on `policy.Ask` target/icon scope) do **not** report the `call_async` unbounded stdout/stderr buffering and missing timeout DoS against dom0 `qrexec-policy-daemon`.
- Checked `r43` vs `r44` delta (`r43-delta.tsv`): `r44` refactored `call()` and `call_async()` to share `prepare_subprocess_kwds()`, adding `stderr=subprocess.PIPE` (`r44` `utils.py:199`), which leaves `call_async()` vulnerable to unbounded buffering on both `stdout` and `stderr` with no timeout (and incidentally introduced `kwds.pop("input")` without a default in `r44` `client.py:75`, which raises `KeyError` when `input=None` or a file object).

# Bug-Class Audit Checklist: Q44-G-0050

Chunk: `Q44-G-0050` | Tree: `r44` | Class: `G` | 505 lines | 14 functions
Files:
- `qubes-core-qrexec/qrexec/tools/qrexec_policy_exec.py` (lines 1-421)
- `qubes-core-qrexec/qrexec/tools/qubes_policy_admin.py` (lines 1-84)

## a. C memory & integer safety
- **Checked**: Both files in this chunk are pure Python. Checked all FFI/IPC boundaries with C callers/callees:
  - `qrexec_policy_exec.py:290-325` (`get_result`) and `328-339` (`main`) interacting with `daemon/qrexec-daemon.c:1052-1163` (`connect_daemon_socket`, `parse_policy_response`, `qubes_read_all_to_malloc(..., 64, 4096, &result_bytes)`).
  - `qrexec_policy_exec.py:105,157` calling `qrexec/server.py:call_socket_service` -> `qrexec/client.py:call_async` (`/usr/bin/qrexec-client`).
- **Found**: No C memory corruption or integer overflow defects inside this chunk. In `main()` (`qrexec_policy_exec.py:336`), return-code parsing checks exact `"\nresult=allow\n" in result or result == "result=allow"` and fails closed (`1`) on any non-allow output.

## b. Shared memory & double-fetch (TOCTOU)
- **Checked**:
  - `qrexec_policy_exec.py:359-394` (`handle_request`) fetches `system_info` (`line 361`) and `policy` (`line 378`) before awaiting interactive `AgentAskResolution.execute()` (`lines 105-115`), which may block indefinitely while a user answers `policy.Ask`.
  - `qubes_policy_admin.py:56-60` delegates file locking (`fcntl.flock` on policy directory) and token checks (`sha256:`/`new`/`any`) to `PolicyAdmin._lock()` (`qrexec/policy/admin.py:163-173`).
- **Found**: No exploitable cross-boundary TOCTOU. During a pending `policy.Ask` prompt, an untrusted guest cannot modify dom0 policy, tags, or VM definitions; `AllowResolution.execute()` emits `target_uuid` and `autostart`, so recreating a VM with the same name or stopping a target when `autostart=no` does not bypass isolation.

## c. Path, filename & filesystem safety
- **Checked**:
  - `qrexec_policy_exec.py:39-41` (`create_default_policy`): `open(str(POLICYPATH / service_name), "w")` lacks path-traversal sanitization and uses legacy `DEFAULT_POLICY`, but full-tree grep and `qubesidx callers` across `r44` and `r43` confirm zero callers and no console entry point (`unreachable`).
  - `qrexec_policy_exec.py:229-234,246-247,255`: `--path` option in `get_result` is dom0-CLI-only (`qrexec-daemon.c:1131` always passes `"--"`); line 247 has a dom0-only `AttributeError` (`args.path` instead of `parsed_args.path`, already tracked in `ADV:16`).
  - `qubes_policy_admin.py:38-46,58`: `QREXEC_POLICY_DIR` and `QREXEC_POLICY_ADMIN_LOG` come from dom0 `os.environ` (verified via `libqrexec/exec.c:140-203` that guests cannot inject arbitrary env vars); `PolicyAdmin._get_path()` (`admin.py:308-323`) enforces `^[a-z0-9_-]+$` and `path.resolve().parent == dir_path`.
- **Found**: Clean for reachable cross-boundary code (`create_default_policy` is dead/unreachable).

## d. Protocol framing & escaping
- **Checked**:
  - `qrexec_policy_exec.py:93-105` (`AgentAskResolution.execute`): serializes `params` via `json.dumps()` in `call_socket_service`.
  - `qrexec_policy_exec.py:108-125` (`AgentAskResolution.execute`): validates `ask_response == "deny"` or `ask_response.startswith("allow:")` followed by `handle_user_response(True, target)` membership check (`parser.py:956`), **but** line 119-123 logs raw unsanitized/unbounded `ask_response` via `log.error("invalid ask response for %s: %s", self.request.service, ask_response)`.
  - `qrexec_policy_exec.py:168-174` (`LogAllowedResolution.execute`): `.format(request=self.request)` does not recursively expand braces in values, and `log.info("%s allowed to %s", ...)` avoids `%`-format injection; upstream `qrexec-daemon.c:861-879,1442-1556` and `qrexec_policy_daemon.py:217-237` sanitize identifiers.
  - `qrexec_policy_exec.py:365-369` (`handle_request`): splits `service_and_arg` on first `"+"`; both `qrexec-daemon.c:1434-1445` (`validate_service_name`) and `qrexec_policy_daemon.py:194-205` reject empty or leading-`"+"` service names.
  - `qubes_policy_admin.py:51-54,62-77`: splits `QREXEC_SERVICE_FULL_NAME` on first `"+"`; `logging.warning` at line 63 logs `exc` verbatim (unsanitized newlines/content from `PolicyAdminSyntaxException` on `Replace`, though `Replace` requires dom0-equivalent `admin-policy-rwx`; `admin-policy-ro` can still log up to `MAX_SERVICE_NAME_LEN = 65000` byte arguments per call).
- **Found**: Lead on unsanitized/unbounded `ask_response` logging (`qrexec_policy_exec.py:119-123`, part of `LEAD Q44-G-0050-02`); secondary note on `qubes_policy_admin.py:63`.

## e. Command & option injection (Shell/C/Python)
- **Checked**:
  - `qrexec_policy_exec.py:245,261-271`: `qrexec-daemon.c:1129-1137` invokes `qrexec-policy-exec` with `"--"` before `remote_domain_name`, `target_domain`, and `requested_service_name`, preventing flag injection (e.g. `--assume-yes-for-ask`).
  - `qrexec_policy_exec.py:313-325` (`get_result` 5-arg deprecated mode): `subprocess.call` uses argument tuple with `"--"` and no `shell=True`; verified via full-tree grep that 5-arg mode has no cross-boundary callers in `r44`.
  - `qrexec_policy_exec.py:105,157` -> `qrexec/client.py:95-115` (`make_command`): invokes `QREXEC_CLIENT_DOM0` with `-d <guivm>` (dom0-configured domain name) and hardcoded service name (`policy.Ask` / `policy.Notify`) without a shell.
  - `qubes_policy_admin.py:37-80`: spawns no subprocesses and invokes no shell/eval.
- **Found**: Clean.

## f. Policy, authorization & state machine
- **Checked**:
  - `qrexec_policy_exec.py:45-58,179-191`: `JustEvaluateAllowResolution`, `JustEvaluateAskResolution`, `AssumeYesForAskResolution`, `prepare_resolution_types`. Confirmed `AssumeYesForAskResolution.execute` checks `self.request.target in self.targets_for_ask` via `handle_user_response()` (failing closed on disallowed or unexpanded special tokens); `JustEvaluateAllowResolution.execute` omits `AllowResolution.execute`'s loopback/RemoteVM checks, which affects only advisory `policy.EvalSimple`/`policy.EvalGUI` (no cross-boundary bypass).
  - `qrexec_policy_exec.py:62-92` (`AgentAskResolution.execute`): constructs `params["icons"]` from ALL entries in `system_info["domains"]` (and all `template_for_dispvms` domains) regardless of `self.targets_for_ask` or `guivm` scope.
  - `qrexec_policy_exec.py:403-415` (`handle_request`): on `AccessDenied`, uses `source` (the `relayvm` for RemoteVM calls) rather than `request.source` (`requested_source`) when looking up `guivm` and formatting the deny notification, and omits the `KeyError` guard used at `NotifyAllowedResolution.execute:131-136`.
- **Found**: Lead on unfiltered `params["icons"]` domain-name/label leak to a scoped non-dom0 GuiVM (`qrexec_policy_exec.py:76-90`, `LEAD Q44-G-0050-03`, noting partial overlap with `ADV:20` H02-02); secondary note on `handle_request:404-415` RemoteVM deny misattribution and unguarded `KeyError`.

## g. Network & firewall
- **Checked**: Inspected all 505 lines of both files.
- **Found**: Not applicable (no networking, routing, nftables/iptables, DNS, or proxy logic in this chunk).

## h. Error paths & resource exhaustion
- **Checked**:
  - `qrexec_policy_exec.py:105,153-163,394-416` (`AgentAskResolution.execute`, `notify`, `handle_request`) and callee chain `qrexec/server.py:92-120` -> `qrexec/client.py:57-80` (`call_async`) + `systemd/qubes-qrexec-policy-daemon.service`.
  - `qubes_policy_admin.py:56-77` (`main`) and `qrexec/policy/admin.py:114-151` (`PolicyAdmin.handle_request`).
  - `qrexec_policy_exec.py:359-364`: `utils.get_system_info()` runs synchronously in `async def handle_request()` and catches only `QubesMgmtException` (not `OSError`/`JSONDecodeError`).
- **Found**:
  - `LEAD Q44-G-0050-01`: `notify()` (`line 157`) and `AgentAskResolution.execute()` (`line 105`) await `call_socket_service(guivm, ...)` -> `call_async()` (`process.communicate()` with `stdout=PIPE, stderr=PIPE`, no timeout, no byte cap), allowing a compromised non-dom0 GuiVM to OOM dom0 `qrexec-policy-daemon` (which has no `MemoryMax=` and no `Restart=` in its systemd unit) or indefinitely hang allow/deny replies and leak `qrexec-client` subprocesses/FDs — triggerable even via any denied call (`handle_request:403-415`, default `notify=True`).
  - `LEAD Q44-G-0050-02`: `AgentAskResolution.execute()` (`line 105`) and `handle_request()` (`lines 394-416`) do not catch `CalledProcessError`, `UnicodeDecodeError`, or `OSError` from `call_socket_service()`, causing `qrexec_policy_daemon.py:handle_client_connection` (`lines 84-139`) to close the socket with 0 bytes -> `qrexec-daemon.c:1084-1163` falls back to forking `/usr/bin/qrexec-policy-exec` on every call (doubling `policy.Ask` and spawning full Python interpreters in dom0).
  - `LEAD Q44-G-0050-04`: `qubes_policy_admin.py:56` calls unbounded `payload = sys.stdin.buffer.read()` before `PolicyAdmin.handle_request()` checks `func.api_no_payload` (`admin.py:143`), letting a compromised opt-in `admin-policy-ro` qube OOM dom0 via `policy.List` / `policy.Get` / `policy.GetFiles`.

## i. Historical QSB & duplicate check
- **Checked**: Searched `/srv/lanes/qubeswave/history.tsv` (113 `qrexec` entries including QSB-038, QSB-087, QSB-099, QSB-104, QSB-118, QSB-119, QSB-120, `ADV:16`, `ADV:20`, `ADV:89`, `ADV:92`) and `/srv/lanes/qubeswave/ref/tracker/` (`advisories/` and `work/`).
- **Found**:
  - `LEAD Q44-G-0050-01` (unbounded `policy.Notify`/`policy.Ask` read + no timeout -> dom0 OOM/hang): **new** (not in `history.tsv` or `ref/tracker`).
  - `LEAD Q44-G-0050-02` (unhandled `policy.Ask` exceptions -> 0-byte drop & `qrexec-daemon` fork/exec amplification + unsanitized `ask_response` log injection): **new** (not in `history.tsv` or `ref/tracker`).
  - `LEAD Q44-G-0050-03` (`params["icons"]` leaking all system domains to a scoped GuiVM): **partially reported** in `ADV:20` H02-02 / closed PR `QubesOS/qubes-core-qrexec#260` (remains unfixed even when policy rules narrow `targets_for_ask`).
  - `LEAD Q44-G-0050-04` (`qubes_policy_admin.py:56` unbounded stdin read before `no_payload=True`): **new** (not in `history.tsv` or `ref/tracker`).
  - Known non-security items already tracked elsewhere and excluded as leads: `get_result:247` `--path` `AttributeError` (`ADV:16`), `AssumeYesForAskResolution.execute` fail-closed behavior on special targets (`EXP-U17-ver`), and `targets_for_ask` GuiVM scope (`ADV:20` H02-02 / `qubes-issues#11367`, ruled intended by `@marmarek`).

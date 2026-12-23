# Bug-Class Sweep Checklist — Chunk Q44-G-0042 (`r44`)

Files audited in source order (549 lines, 24 functions):
- `qubes-core-qrexec/qrexec/__init__.py:1-62`
- `qubes-core-qrexec/qrexec/client.py:1-101`
- `qubes-core-qrexec/qrexec/exc.py:1-66`
- `qubes-core-qrexec/qrexec/server.py:1-120`
- `qubes-core-qrexec/qrexec/utils.py:1-200`

## a. C memory & integer safety
- **Checked:** Chunk is pure Python (no C code, pointer arithmetic, or fixed C buffers). Checked Python stream/pipe reads for partial-read bugs and unbounded reads at `client.py:77` (`process.communicate()`), `server.py:56` (`reader.read()`), `server.py:113` (`reader.read()`), and `utils.py:112` (`client_socket.makefile("rb").read()`).
- **Result:** No partial-read truncation bugs. Unbounded read on `client.py:77` across `GuiVM -> dom0` is recorded as `LEAD Q44-G-0042-01`.

## b. Shared memory & double-fetch
- **Checked:** Inspected all five files for vchan ring access, Xen grant pages, X11 SHM, QubesDB, or XenStore reads.
- **Result:** Clean. All IPC uses Unix domain sockets or `qrexec-client` subprocess pipes; `utils.py:165-176` (`get_system_info`) reads a single JSON snapshot from dom0 `qubesd`.

## c. Path, filename & filesystem safety
- **Checked:**
  - `qrexec/__init__.py:34-52`: hardcoded `/etc` and `/run` paths; `RPCNAME_ALLOWED_CHARSET` (`A-Za-z0-9+-._`) permits `.`, verified callers (`qrexec/policy/admin.py:309-321` enforces `^[a-z0-9_-]+$` and `.resolve().parent == dir_path`).
  - `qrexec/server.py:47-52` (`SocketService.start`): `os.path.exists`/`os.unlink` on `/var/run/qubes/policy-agent.sock` inside `/run/qubes` (`2770 root:qubes` per `systemd/qrexec.conf:1`), inaccessible to untrusted qubes (minor non-security note: `os.path.exists` skips dangling symlinks).
  - `qrexec/server.py:107` (`call_socket_service_local`): `os.path.join(rpc_path, service)` receives only hardcoded service names (`policy.Ask`, `policy.Notify`, `device-agent.GUI`).
- **Result:** Clean.

## d. Protocol framing & escaping
- **Checked:**
  - `qrexec/server.py:56-74` (`SocketService._client_connected`): ASCII decode, `\0` split, space-delimited header, `json.loads`; reachable only from trusted dom0 under default policy.
  - `qrexec/server.py:102-110` (`call_socket_service_local`) and `server.py:118` (`call_socket_service_remote`): `json.dumps(params)` defaults to `ensure_ascii=True`, preventing NUL or non-ASCII smuggling.
  - `qrexec/utils.py:103-119` (`qubesd_call`): builds `f"{method}+{arg or ''} dom0 name {dest}\0"`; all in-tree callers pass hardcoded methods and trusted dom0 targets/UUIDs.
  - `qrexec/utils.py:34-83` (`_sanitize_char`, `_sanitize_name`, `sanitize_domain_name`, `sanitize_service_name`): ASCII allowlist has minor drift from `daemon/qrexec-daemon.c:861-876` (`@` is hardcoded into `_sanitize_char` even for `sanitize_service_name`, while `:` is omitted from `sanitize_domain_name`). Rejecting `:` fails closed, and `qrexec-daemon.c:1442` already strips `@` from service names while `qrexec_policy_agent.py` escapes GTK markup.
- **Result:** Clean.

## e. Command & option injection (Shell/C/Python)
- **Checked:** `qrexec/client.py:52-54`, `73-77`, `83-101` (`call`, `call_async`, `make_command`) and `qrexec/utils.py:179-200` (`prepare_subprocess_kwds`).
- **Result:** Clean. Both `subprocess.check_output` and `asyncio.create_subprocess_exec` execute argv arrays without a shell; `qrexec-client-vm` uses `--` (`client.py:98`), and `qrexec-client` uses `-d dest` with a `DEFAULT:QUBESRPC` command prefix (`client.py:91-96`). Note that `make_command`'s `assert` guards (`client.py:84-87`) are stripped under `python3 -O`, but no untrusted cross-boundary input reaches `dest`, `rpcname`, or `arg` from any in-tree caller.

## f. Policy, authorization & state machine
- **Checked:**
  - `qrexec/exc.py:25-66`: `PolicySyntaxError`, `PolicyNotFound` (unreachable in `r44`), and `RequestError` inherit `AccessDenied`, ensuring fail-closed handling.
  - `qrexec/utils.py:143-176` (`uuid_to_name`, `get_system_info`): indexes `uuid:<uuid>` alongside domain names; Qubes VM naming forbids `:`, preventing name/UUID key collisions, and all `parser.py` callers (`parser.py:403,670,1924`) guard missing entries.
  - `qrexec/server.py:54-77`: `SocketService._client_connected` forwards `source_domain` to `PolicyAgent.handle_request` (which does not re-check it), relying on default qrexec policy denying VM calls to `policy.Ask`/`policy.Notify`.
- **Result:** Clean under Qubes OS defaults.

## g. Network & firewall
- **Checked:** All five files for IP/socket/firewall/DNS/conntrack logic.
- **Result:** Clean (AF_UNIX IPC and local subprocess invocation only).

## h. Error paths & resource exhaustion
- **Checked:**
  - `qrexec/client.py:57-80` (`call_async`), `qrexec/server.py:117-120` (`call_socket_service_remote`), and `qrexec/utils.py:179-200` (`prepare_subprocess_kwds`): `await process.communicate(to_communicate)` buffers unbounded `stdout` and (in `r44`) unbounded discarded `_stderr` with no size cap and no timeout when dom0's `qrexec-policy-daemon` (`systemd/qubes-qrexec-policy-daemon.service` has no `Restart=` or `MemoryMax=`) or `qubesd` calls a separate GuiVM (`policy.Ask`, `policy.Notify`, `device-agent.GUI`).
  - Functional non-security bug in `qrexec/client.py:75`: `kwds.pop("input")` raises `KeyError` if `call_async` is called with `input=None` or a file object in `r44` (works in `r43`); no in-tree caller triggers it.
  - Minor local hygiene notes: `server.py:108-114` omits `try/finally: writer.close()` (asyncio closes transport on peer EOF) and `utils.py:97-112` omits `with` around `client_socket`.
- **Result:** **1 lead** (`LEAD Q44-G-0042-01`).

## i. Historical QSB & duplicate check
- **Checked:** `/srv/lanes/qubeswave/history.tsv` (QSB-001..QSB-120, ADV:01..ADV:49) and `/srv/lanes/qubeswave/ref/tracker/advisories/`.
- **Result:** Past `qubes-core-qrexec` QSBs (`QSB-038`, `QSB-087`, `QSB-089`, `QSB-099`, `QSB-118`, `QSB-119`) and prior tracker advisories (`ADV:16`, `ADV:20`, `ADV:41`) address unrelated defects (policy name handling, log injection, C daemon memory safety, `policy.RegisterArgument`, `policy.Ask` intended scope, RemoteVM/DispVM policy evaluation). `LEAD Q44-G-0042-01` is not previously reported in `history.tsv` or `ref/tracker/`.

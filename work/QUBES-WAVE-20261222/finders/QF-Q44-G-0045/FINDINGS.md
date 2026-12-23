# Findings — Chunk Q44-G-0045

Audited file: `qubes-core-qrexec/qrexec/policy/parser.py:890-1787` (tree `r44`, compared against `r43`).

---

## LEAD Q44-G-0045-01 | qubes-core-qrexec/qrexec/policy/parser.py:1066 | Request.__init__ accepts uuid:<uuid> in requested_source without canonicalizing to domain name

- **Trust boundary & call chain:** `compromised relayvm -> target AppVM / VaultVM / DispVM` (cross-qube RPC / `guest -> VaultVM`), and `compromised relayvm -> dom0` (`qrexec-policy-daemon` / `qrexec-policy-agent`).
  1. Compromised `relayvm` sends vchan `MSG_TRIGGER_SERVICE4` with 64-byte `source_domain` set to `"uuid:<36-char-remotevm-uuid>"` (41 bytes + NUL <= 64 bytes in `libqrexec/qrexec.h:158`).
  2. `daemon/qrexec-daemon.c:1554` sanitizes `source_domain` with `sanitize_name(untrusted_params4->source_domain, "@:")`, which explicitly allows `:`.
  3. `daemon/qrexec-daemon.c:1018-1019` sends `requested_source=uuid:<remotevm_uuid>` to `qrexec-policy-daemon` (`qrexec/tools/qrexec_policy_daemon.py:118`) -> `qrexec/tools/qrexec_policy_exec.py:386` -> `Request.__init__` (`qrexec/policy/parser.py:1011-1067`).
  4. `qrexec/utils.py:165-171` (`get_system_info()`) populates `system_info["domains"]["uuid:" + j["uuid"]] = j` alongside `system_info["domains"][name] = j`.
  5. `Request.__init__` (`parser.py:1047-1067`) accepts `"uuid:<remotevm_uuid>"` and sets `self.source = self.requested_source` without converting to `requested_source_info["name"]` (or `uuid_to_name()`).
  6. `Rule.is_match_but_target` (`parser.py:1627`) matches `Source` via `match_strings()` (`parser.py:224-239`), so policy rules naming `<remotevm_name>` still match `"uuid:<remotevm_uuid>"`.
  7. `AllowResolution.execute` (`parser.py:834-835, 874-875, 887-888`) emits `policy_source=uuid:<remotevm_uuid>`, which `daemon/qrexec-daemon.c:966-971` and `1221` accept verbatim and pass into `QUBESRPC <svc>+<arg> uuid:<remotevm_uuid>`.
  8. `libqrexec/exec.c:633` extracts `cmd->source_domain` verbatim and sets `QREXEC_REMOTE_DOMAIN="uuid:<remotevm_uuid>"` in the target qube.
- **Attacker control, vulnerable code, and what goes wrong:**
  The `relayvm` controls `source_domain` in `MSG_TRIGGER_SERVICE4` (any string up to 63 chars in `[A-Za-z0-9@_:.-]`). Vulnerable code in `qubes-core-qrexec/qrexec/policy/parser.py:1047-1067`:
  ```python
        if self.requested_source:
            requested_source_info = self.system_info["domains"].get(
                self.requested_source, {}
            )
            if not requested_source_info:
                raise RequestError(
                    f"unknown requested source qube '{self.requested_source}'"
                )
            if requested_source_info.get("type") != "RemoteVM":
                raise RequestError(
                    f"{self.requested_source}: requested source is only "
                    "authorized for RemoteVM"
                )
            if requested_source_info.get("relayvm", None) != self.source:
                raise RequestError(
                    f"{self.source} is not a relay for {self.requested_source}"
                )
            self.relayvm = self.source
            self.source = self.requested_source
  ```
  Because `self.source` is assigned the raw `uuid:<uuid>` alias rather than `requested_source_info["name"]`, downstream consumers that expect `request.source` / `QREXEC_REMOTE_DOMAIN` to be a canonical domain name break security and UI invariants:
  - **Split-GPG2 per-client policy bypass (`qubes-app-linux-split-gpg2/splitgpg2/__init__.py:1505-1516`):** `load_config_files(client_domain)` looks up section `'client:' + client_domain` (`[client:<remotevm_name>]`). With `QREXEC_REMOTE_DOMAIN="uuid:<remotevm_uuid>"`, `config.has_section('client:uuid:<remotevm_uuid>')` is `False` and Split-GPG2 silently falls back to `config['DEFAULT']`, bypassing any stricter per-client settings (`auto_accept`, `allow_keygen`, key restrictions) configured for that RemoteVM.
  - **Split-GPG v1 prompt spoofing & timer separation (`qubes-app-linux-split-gpg/qubes.Gpg.service:29-40`):** displays `uuid:<remotevm_uuid>` instead of the RemoteVM's name in the VaultVM confirmation prompt and creates a separate `/var/run/qubes-gpg-split/stat.uuid:<uuid>` timer file.
  - **Filecopy destination mismatch (`qubes-core-agent-linux/qubes-rpc/qfile-unpacker.c:208-221`):** writes received files to `~/QubesIncoming/uuid:<remotevm_uuid>` instead of `~/QubesIncoming/<remotevm_name>`.
  - **Loopback guard bypass (`parser.py:804`):** `if request.source == target:` evaluates `"uuid:<remotevm_uuid>" == "<remotevm_name>"` as `False`.
  - **`qrexec-policy-agent` crash on `policy.Ask` (`qrexec_policy_exec.py:76-103`, `qrexec_policy_agent.py:254-262`):** `icons` excludes `uuid:` keys, so `VMListModeler.apply_icon(self._source_entry, "uuid:<remotevm_uuid>")` raises `ValueError("The specified source qube does not exist!")` when a RemoteVM with a `guivm` triggers an `ask` rule.
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Opt-in `RemoteVM` with a configured `relayvm` is required (no `RemoteVM` exists in an unmodified default Qubes OS install).
  - Attacker must control `relayvm` (or the `source_domain` argument sent by the relay transport to `qrexec-client-vm`).
  - For Split-GPG2 per-client bypass, the VaultVM must have a `[client:<remotevm_name>]` config section stricter than `[DEFAULT]`.
  - Unverified at runtime: whether `qrexec-daemon` / `qrexec-agent` on a live system passes `policy_source=uuid:...` cleanly through `qrexec-client` (source inspection of `qrexec-daemon.c:966-971, 1221, 1249` and `libqrexec/exec.c:633` shows no validation rejecting `:`).
- **Decisive verification observation:**
  Instantiate `Request("qubes.Gpg2", "+", "relay-vm", "vault", system_info=..., requested_source=f"uuid:{remote_uuid}")` (where `remote-work` is a `RemoteVM` with `relayvm="relay-vm"` and UUID `remote_uuid`) and evaluate an `allow` rule `qubes.Gpg2 * remote-work vault allow`. Before fix: `request.source == f"uuid:{remote_uuid}"`, `AllowResolution.execute()` emits `policy_source=uuid:{remote_uuid}`, and `splitgpg2.load_config_files(f"uuid:{remote_uuid}")` returns `config['DEFAULT']` instead of `config['client:remote-work']`. After fix (`self.source = requested_source_info["name"]` or rejecting `uuid:` in `requested_source`): `request.source == "remote-work"`, `policy_source=remote-work`, and Split-GPG2 loads `[client:remote-work]`.
- **Duplicate check:** **NEW.** Not present in `/srv/lanes/qubeswave/history.tsv` or `/srv/lanes/qubeswave/ref/tracker/`. Distinct from `ADV:20` / `QubesOS/qubes-core-qrexec#263`, which covers `request.target` vs `self.target` in `AllowResolution.execute` (`parser.py:865`) and missing `policy_source=` for `dom0` targets (`parser.py:809-821`).
- **`r43` status:** **Same vulnerable code present in `r43`** (`trees/r43/qubes-core-qrexec/qrexec/policy/parser.py:1020-1065` is functionally identical).
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-core-qrexec/qrexec/policy/parser.py:Request.__init__` checked hits: `AllowResolution.__init__` (`parser.py:765`), `AskResolution.__init__` (`parser.py:913`), `AllowResolution.from_ask_resolution` (`parser.py:780`), `AbstractResolution.__init__` (`parser.py:735`) — none handles `requested_source`.
  - `qubesidx.py query --tree r44 "requested_source RemoteVM uuid domain name canonicalization"` checked hits: `qubes-core-admin/qubes/api/__init__.py:decode_vm` (`142-163`, returns `QubesVM` object so canonical name is always used), `qubes-core-admin/qubes/ext/relay.py:Relay.on_domain_start` (`34-42`), `qubes-core-admin/qubes/vm/qubesvm.py:QubesVM.libvirt_domain` (`1172-1193`). No other `requested_source` parser found.
- **Confidence:** **high** — entire chain from vchan sanitization (`qrexec-daemon.c:1554`) through `Request.__init__`, `AllowResolution.execute`, `parse_policy_response`, `libqrexec/exec.c:633`, and `splitgpg2/__init__.py:1505-1516` verified directly in source.

---

## LEAD Q44-G-0045-02 | qubes-core-qrexec/qrexec/policy/parser.py:1473 | Unvalidated user= action parameter enables colon-delimited root shell command injection in target VM qrexec-agent

- **Trust boundary & call chain:** `delegated policy.include.Replace qube -> any target AppVM / VaultVM / DispVM / TemplateVM` (escaping single-service `!include-service` delegation to arbitrary root command execution in target VMs).
  1. A qube delegated `policy.include.Replace+<file>` (where a dom0 policy file includes `include/<file>` via `!include-service <benign_service> * include/<file>`) submits a rule such as `<caller> <target-vm> allow user=root:sh;#` (or `ask user=root:sh;#`).
  2. `qrexec/policy/admin.py:242` (`PolicyAdmin._common_replace`) -> `_validate` (`admin.py:322`) -> `ValidateParser` -> `AbstractParser.load_policy_file_service` (`parser.py:1780`) -> `Rule.from_line_service` (`parser.py:1591`) -> `Rule.__init__` (`parser.py:1447-1479`) -> `Allow.__init__` (`parser.py:1177-1192`) / `Ask.__init__` (`parser.py:1266-1285`).
  3. None of `Rule.__init__`, `Allow.__init__`, or `Ask.__init__` validates `user=` (any non-whitespace, non-comma string is accepted, including `:`, `;`, `#`, shell operators), so `ValidateParser` succeeds and `PolicyAdmin` installs the rule.
  4. When `<caller>` invokes `<benign_service>` on `<target-vm>`, `Allow.evaluate` (`parser.py:1255`) / `AskResolution.handle_user_response` (`parser.py:962`) passes `user="root:sh;#"` to `AllowResolution.execute` (`parser.py:849`), which returns `user=root:sh;#`. (For `ask`, `AgentAskResolution.execute` at `qrexec_policy_exec.py:94-101` does not display `user=` in the confirmation prompt at all.)
  5. `daemon/qrexec-daemon.c:926-931` (`parse_policy_response`) accepts `user=` verbatim without rejecting `:`.
  6. `daemon/qrexec-daemon.c:1249-1255` formats `cmd` via `asprintf(&cmd, "%s:QUBESRPC %s%s %s", user, target_service_name, trailer, source_domain)`, yielding `"root:sh;#:QUBESRPC <benign_service>+ <caller>"`, and sends it to `target-vm` as `MSG_EXEC_CMDLINE`.
  7. Inside `target-vm`, `agent/qrexec-agent.c:613` calls `parse_qubes_rpc_command(params->cmdline, true)` (`libqrexec/exec.c:536-573`), which splits on the **first `:`**: `cmd->username = "root"`, `cmd->command = "sh;#:QUBESRPC <benign_service>+ <caller>"`.
  8. Because `cmd->command` does not start with `"QUBESRPC"`, `cmd->service_descriptor` remains `NULL`; `libqrexec/exec.c:697-701` takes the legacy shell branch `do_fork_exec(NULL, cmd->username, cmd->command, ...)`, and `agent/qrexec-agent.c:316` executes `execle(pw->pw_shell, arg0, "-c", cmd, NULL, env)` as `root` with stdin/stdout/stderr attached to the calling qube's qrexec data vchan.
- **Attacker control, vulnerable code, and what goes wrong:**
  A caller holding scoped `policy.include.Replace+<file>` controls the text of `include/<file>`, which `!include-service` is intended to confine to a single RPC service. Vulnerable code in `qubes-core-qrexec/qrexec/policy/parser.py:1187-1192` (`Allow.__init__`), `1277-1285` (`Ask.__init__`), and `1447-1479` (`Rule.__init__`):
  ```python
        # Allow.__init__ (parser.py:1187-1192)
        super().__init__(rule)
        self.target = Redirect(
            target, filepath=self.rule.filepath, lineno=self.rule.lineno
        )
        self.user = user
        self.notify = notify
        self.autostart = autostart
  ```
  ```python
        # Ask.__init__ (parser.py:1277-1285)
        super().__init__(rule)
        self.target = Redirect(
            target, filepath=self.rule.filepath, lineno=self.rule.lineno
        )
        self.default_target = Redirect(
            default_target, filepath=self.rule.filepath, lineno=self.rule.lineno
        )
        self.user = user
        self.notify = False if notify is None else notify
        self.autostart = True if autostart is None else autostart
  ```
  ```python
        # Rule.__init__ (parser.py:1447-1479)
        kwds: Dict[str, Union[str, bool]] = {}
        for param in params:
            try:
                key, value = param.split("=", maxsplit=1)
            except ValueError as err:
                ...
            kwds[key] = value
        ...
        try:
            #: policy action
            self.action = actiontype(rule=self, **kwds)
  ```
  Because `user=` is never checked to exclude `:` (or restricted to valid POSIX username characters), a single-service `!include-service` rule escapes its service restriction and executes arbitrary shell commands as `root` in any target VM (even if the delegated service is not installed in the target VM and `qubes.VMShell` is denied). dom0 itself is not affected because `qrexec-daemon.c:1232-1244` ignores `user=` for `target_is_dom0`.
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Default Qubes OS does not delegate `policy.include.Replace` or `policy.Replace` to any qube (`policy.d/include/admin-policy-rwx` is empty by default).
  - Applies whenever an administrator delegates a service-specific include file via `policy.include.Replace+<file>` (backed by `!include-service <svc> * include/<file>`) to a management/config qube or user-session editor.
  - Note: even without delegation, a typo or malicious `user=` containing `:` in a policy file silently bypasses `QUBESRPC` dispatch and invokes a shell in the target VM, and for `ask` rules the `user=` value is invisible in the `policy.Ask` UI.
- **Decisive verification observation:**
  Parse `"src dst allow user=root:sh;#"` via `StringPolicy` / `PolicyAdmin.handle_request("policy.include.Replace", ...)` and evaluate a request for a benign service `my.BenignService`. Before fix: `Rule.__init__` / `ValidateParser` succeeds, `AllowResolution.execute()` returns `user=root:sh;#`, and `parse_qubes_rpc_command("root:sh;#:QUBESRPC my.BenignService+ src", true)` produces `username="root"`, `service_descriptor=NULL`, `command="sh;#:QUBESRPC my.BenignService+ src"`. After fix (rejecting `:` or enforcing a strict username charset in `Rule.__init__` / `Allow.__init__` / `Ask.__init__` and defensively in `parse_policy_response`): `PolicySyntaxError` is raised at policy load/validation time.
- **Duplicate check:** **NEW.** Not present in `/srv/lanes/qubeswave/history.tsv` or `/srv/lanes/qubeswave/ref/tracker/`.
- **`r43` status:** **Same vulnerable code present in `r43`** (`trees/r43/qubes-core-qrexec/qrexec/policy/parser.py:1150-1465` is functionally identical).
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-core-qrexec/qrexec/policy/parser.py:Allow.__init__` checked hits: `Ask.__init__` (`parser.py:1266`, same defect — included in this lead), `AllowResolution.__init__` (`parser.py:765`, stores `user` without validation), `Deny.__init__` (`parser.py:1141`, no `user` param), `AbstractResolution.__init__` (`parser.py:735`).
  - `qubesidx.py query --tree r44 "policy rule user parameter colon injection command execution"` checked hits: `AllowResolution.execute` (`parser.py:795-889`, formats `user={self.user or 'DEFAULT'}` without validation), `qubes-rpc-dom0/policy.RegisterArgument:main` (`90-147`, emits plain `allow` with no `user=` param), `qrexec_policy_daemon.py:qrexec_policy_eval` (`181-273`), `parser_compat.py:Compat40Parser.execute` (`122-156`).
- **Confidence:** **high** — every step from `Rule.__init__` / `Allow.__init__` / `Ask.__init__` through `qrexec-daemon.c:1249`, `libqrexec/exec.c:546-573, 697-701`, and `agent/qrexec-agent.c:316` verified directly in source.

---

## LEAD Q44-G-0045-03 | qubes-core-qrexec/qrexec/policy/parser.py:1665 | AbstractParser.load_policy_file and load_policy_file_service lack include path confinement and cycle detection

- **Trust boundary & call chain:** `delegated policy.Replace / policy.include.Replace qube -> dom0` (`qubes-policy-admin` running as dom0 desktop user `user`, group `qubes`).
  1. Delegated qube invokes `policy.Replace+<file>` or `policy.include.Replace+<file>` with `!include <path>`, `!include-dir <path>`, `!include-service <svc> <arg> <path>`, or `$include:<path>`.
  2. `qrexec/tools/qubes_policy_admin.py:58-65` -> `PolicyAdmin._common_replace` (`admin.py:242`) -> `PolicyAdmin._validate` (`admin.py:322`) -> `ValidateParser` (`parser.py:2166-2207`) -> `AbstractParser.load_policy_file` (`parser.py:1651-1733`) or `AbstractParser.load_policy_file_service` (`parser.py:1735-1787`).
  3. Both methods construct `pathlib.PurePosixPath(included_path)` without checking for absolute paths, `..` segments, symlinks, or active include cycles, and call `handle_include` / `handle_include_dir` / `handle_include_service`.
  4. `AbstractFileSystemLoader.resolve_path` (`parser.py:2136`) returns `(self.policy_path / included_path).resolve()` (in Python `pathlib`, joining with an absolute `included_path` discards `self.policy_path` completely).
  5. `PolicySyntaxError` messages (including resolved symlink paths from `not a file: <resolved>` / `not a directory: <resolved>`, or first-line tokens from `validate_service_and_argument` / `Rule.__init__`) are returned to the calling qube via `PolicyAdminSyntaxException` on stderr (`qubes_policy_admin.py:61-65`).
- **Attacker control, vulnerable code, and what goes wrong:**
  A qube with delegated `policy.Replace` or `policy.include.Replace` controls directive arguments. Vulnerable code in `qubes-core-qrexec/qrexec/policy/parser.py:1665-1704` and `1765-1774`:
  ```python
            if line.startswith("!"):
                directive, *params = line.split()

                if directive == "!include":
                    try:
                        (included_path,) = params
                    except ValueError as err:
                        raise PolicySyntaxError(
                            filepath, lineno, "invalid number of params"
                        ) from err
                    self.handle_include(
                        pathlib.PurePosixPath(included_path),
                        filepath=filepath,
                        lineno=lineno,
                    )
                    continue
                if directive == "!include-dir":
                    try:
                        (included_path,) = params
                    except ValueError as err:
                        raise PolicySyntaxError(
                            filepath, lineno, "invalid number of params"
                        ) from err
                    self.handle_include_dir(
                        pathlib.PurePosixPath(included_path),
                        filepath=filepath,
                        lineno=lineno,
                    )
                    continue
                if directive == "!include-service":
                    try:
                        service, argument, included_path = params
                    except ValueError as err:
                        raise PolicySyntaxError(
                            filepath, lineno, "invalid number of params"
                        ) from err
                    self.handle_include_service(
                        service,
                        argument,
                        pathlib.PurePosixPath(included_path),
                        filepath=filepath,
                        lineno=lineno,
                    )
                    continue
  ```
  and in `load_policy_file_service` (`parser.py:1765-1774`):
  ```python
                if directive == "!include":
                    try:
                        (included_path,) = params
                    except ValueError as err:
                        raise PolicySyntaxError(
                            filepath, lineno, "invalid number of params"
                        ) from err
                    self.handle_include_service(
                        service,
                        argument,
                        pathlib.PurePosixPath(included_path),
                        filepath=filepath,
                        lineno=lineno,
                    )
                    continue
  ```
  A delegated qube can:
  - Probe existence and symlink targets of arbitrary dom0 files/directories readable by `user:qubes` (including `/home/user/*`, `/var/lib/qubes/qubes.xml`, `/etc/fstab`, and other policy files in `/etc/qubes/policy.d/` for which it lacks `policy.Get`).
  - Leak first-line tokens of dom0 text files via `PolicySyntaxError` (`service {!r} contains invalid characters` in `load_policy_file`; `invalid action: <token3>` after `,`->space substitution in `load_policy_file_service`).
  - Trigger uncaught `RecursionError` via self-include (`!include include/<self>`) or `!include-dir .` (in `FilePolicy` on disk, a cycle breaks all policy loading system-wide).
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Default Qubes OS (and `sys-gui*`) does not grant `policy.Replace` or `policy.include.Replace` to any qube (`include/admin-policy-rwx` is empty by default).
  - As documented in `90-admin-policy-default.policy`, full `policy.Replace` is already equivalent to full control; however, scoped `policy.include.Replace+<file>` is not supposed to disclose dom0 files or unrelated policy files.
  - Per the tracker live run, `qubes-policy-admin` runs as dom0 `user:qubes` (not `root`), so root-only files like `/etc/shadow` or `/proc/kcore` are not readable through this path, while `user`- and `qubes`-group-readable files (e.g., `/home/user/*`, `/var/lib/qubes/qubes.xml`) are.
- **Decisive verification observation:**
  Submit `b"any\n!include /etc/fstab\n"` or `b"any\n!include include/<self>\n"` via `PolicyAdmin.handle_request("policy.include.Replace", ...)`. Before fix: `/etc/fstab` is opened and tokens from its first non-comment line appear in `PolicyAdminSyntaxException`; self-include raises uncaught `RecursionError`. After fix: out-of-bounds includes raise `PolicySyntaxError` before opening the file, and cyclic includes raise `PolicySyntaxError` cleanly instead of `RecursionError`.
- **Duplicate check:** **Already reported in tracker (unsent patch), unfixed in `r44` and `r43`.** Path bounds are documented in `/srv/lanes/qubeswave/ref/tracker/proofs/QubesOS__qubes-core-qrexec__validateparser-include-bounds/README.md` (held after review noted a two-step write bypass when checking only `filepath in self.overrides`, plus dom0 external-include compatibility), and missing include-cycle detection is noted in `/srv/lanes/qubeswave/ref/tracker/audit/phase1/qrexec.md:147`.
- **`r43` status:** **Same vulnerable code present in `r43`** (`trees/r43/qubes-core-qrexec/qrexec/policy/parser.py:1620-1755`).
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-core-qrexec/qrexec/policy/parser.py:AbstractParser.load_policy_file` checked hits: `AbstractParser.load_policy_file_service` (`parser.py:1735`, same defect — included here), `Compat40Parser.load_policy_file` (`parser_compat.py:165`), `ToposortMixIn.load_policy_file` (`parser.py:2349`, enforces `include/` path bounds in `save_included_path` and cycle detection in `dfs`, but `FilePolicy` and `ValidateParser` do not inherit `ToposortMixIn`), `qubes_policy_lint.py:parse_file` (`89-144`, in-memory single-line lint only).
  - `qubesidx.py query --tree r44 "policy include path traversal outside directory recursion cycle"` checked hits: `AbstractFileSystemLoader.load_policy_dirs` (`parser.py:2111`), `ValidateParser.load_policy_dirs` (`parser.py:2182`), `AbstractDirectoryLoader.load_policy_dir` (`parser.py:2059`), `qrexec_policy_restore.py:main` (`53-82`), `PolicyAdmin.__init__` (`admin.py:110`).
- **Confidence:** **medium** — defect is directly verified in source and live-tested in the tracker, but requires opt-in delegation of `policy.Replace` or `policy.include.Replace`.

---

## LEAD Q44-G-0045-04 | qubes-core-qrexec/qrexec/policy/parser.py:1218 | Allow.evaluate passes raw uuid:<uuid> target without canonicalization, bypassing AllowResolution.execute loopback check

- **Trust boundary & call chain:** `compromised AppVM -> dom0 qrexec-policy-daemon / self` (defense-in-depth / loopback policy invariant bypass).
  1. Compromised AppVM sends `MSG_TRIGGER_SERVICE3`/`4` with `target_domain="uuid:<own_uuid>"` (allowed by `daemon/qrexec-daemon.c:1555` `sanitize_name(..., "@:")`).
  2. `Request.__init__` (`parser.py:1040`) calls `IntendedTarget("uuid:<own_uuid>").verify(system_info=system_info)`, which succeeds because `"uuid:<own_uuid>"` is in `system_info["domains"]`.
  3. Any `allow` rule covering the qube (e.g., `@anyvm` or `*`) matches via `match_strings()` (`parser.py:224-239`) and calls `Allow.evaluate` (`parser.py:1207-1261`).
  4. `Allow.evaluate` (`parser.py:1218, 1255`) passes `target="uuid:<own_uuid>"` verbatim to `AllowResolution`, without calling `uuid_to_name()`.
  5. `AllowResolution.execute` (`parser.py:804`) checks `if request.source == target:`, comparing `"<vm_name>" == "uuid:<own_uuid>"` -> `False`, allowing the unsupported loopback connection.
- **Attacker control, vulnerable code, and what goes wrong:**
  Any guest controls `target_domain` in `MSG_TRIGGER_SERVICE3`/`4`. Vulnerable code in `qubes-core-qrexec/qrexec/policy/parser.py:1218-1261`:
  ```python
        target: str = self.actual_target(request.target).verify(
            system_info=request.system_info
        )
        ...
        # expand @adminvm but keep uuid:0
        elif target == "@adminvm":
            target = "dom0"
        ...
        return request.allow_resolution_type(
            self.rule,
            request,
            user=self.user,
            target=target,
            autostart=self.autostart,
        )
  ```
  Because `uuid:<own_uuid>` is not canonicalized to its domain name (unlike `collect_targets_for_ask` at `parser.py:1900-1953`), the loopback guard at `parser.py:804` is bypassed and `NotifyAllowedResolution` (`qrexec_policy_exec.py:145-153`) also emits the raw `uuid:<uuid>` string in `policy.Notify`.
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Requires an `allow` policy rule matching `<qube> -> <qube>` (e.g., `@anyvm @anyvm allow` or custom rule).
  - Self-to-self loopback crosses no VM trust boundary; whether an allowed loopback qrexec connection causes a dom0 `qrexec-daemon` bug or merely fails/loops inside the calling qube is unverified.
- **Decisive verification observation:**
  Evaluate `Request("test.Svc", "+", "work", f"uuid:{work_uuid}", system_info=...)` against `test.Svc * @anyvm @anyvm allow` and call `AllowResolution.execute()`. Before fix: returns `result=allow` instead of raising `AccessDenied("loopback qrexec connection not supported")`. After fix: raises `AccessDenied`.
- **Duplicate check:** **Already reported in tracker (unsent), unfixed in `r44` and `r43`.** Tracked in `ADV:16` (`16-LOW-qrexec-policy-and-daemon-robustness.md`), `audit/phase1/qrexec.md` Finding 5, and `verification/02-gemini-4-carbon-c-boundary-review.md:46` (downgraded to Defense-in-Depth / LOW).
- **`r43` status:** **Same vulnerable code present in `r43`** (`trees/r43/qubes-core-qrexec/qrexec/policy/parser.py:1185-1235`).
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-core-qrexec/qrexec/policy/parser.py:Allow.evaluate` checked hits: `AbstractPolicy.evaluate` (`parser.py:1864`), `Ask.evaluate` (`parser.py:1302`, see LEAD Q44-G-0045-05), `Deny.evaluate` (`parser.py:1151`), `ActionType.evaluate` (`parser.py:1094`).
  - `qubesidx.py query --tree r44 "ask action target verification dispvm uuid loopback"` checked hits: `DispVM.verify` (`parser.py:618`), `IntendedTarget.verify` (`parser.py:431`).
- **Confidence:** **low** — defect is real, but self-loopback stays inside the calling qube and does not demonstrate cross-boundary compromise.

---

## LEAD Q44-G-0045-05 | qubes-core-qrexec/qrexec/policy/parser.py:1314 | Ask.evaluate skips verification, @dispvm expansion, uuid: canonicalization, and loopback filtering for ask target=...

- **Trust boundary & call chain:** `guest -> dom0 qrexec-policy-daemon / qrexec-policy-agent` (fail-closed reliability / defense-in-depth on custom `ask target=` rules).
  1. Guest triggers a service matching a custom policy rule of the form `<svc> <arg> <src> <dst> ask target=<X>` (with optional `autostart=no`).
  2. `qrexec_policy_exec.handle_request` (`qrexec_policy_exec.py:394`) -> `AbstractPolicy.evaluate` (`parser.py:1875`) -> `Ask.evaluate` (`parser.py:1302-1371`).
  3. When `self.target is not None`, `Ask.evaluate` (`parser.py:1314-1318`) bypasses `collect_targets_for_ask()`, `.verify()`, `DispVM.get_dispvm_template()`, `uuid_to_name()`, and `source == target` exclusion, placing raw `self.target` into `targets_for_ask`.
- **Attacker control, vulnerable code, and what goes wrong:**
  Guest triggers matching of an admin-configured `ask target=...` rule. Vulnerable code in `qubes-core-qrexec/qrexec/policy/parser.py:1313-1330`:
  ```python
        targets_for_ask: Iterable[str]
        if self.target is not None:
            if is_dom0(self.target):
                targets_for_ask = ["dom0"]
            else:
                targets_for_ask = [self.target]
        else:
            targets_for_ask = list(
                self.rule.policy.collect_targets_for_ask(request)
            )

        if not self.autostart:
            targets_for_ask = [
                target
                for target in targets_for_ask
                if self.allow_no_autostart(target, request.system_info)
            ]
  ```
  - `ask target=@dispvm`: places literal `"@dispvm"` into `targets_for_ask` without calling `get_dispvm_template()`. `qrexec-policy-agent` has no `"@dispvm"` entry in `entries_info`, and approval reaches `AllowResolution.execute` (`parser.py:840`), raising unhandled `KeyError: '@dispvm'`.
  - `ask target=<deleted_vm>` with `autostart=no`: `allow_no_autostart` (`parser.py:1135`) raises unhandled `AssertionError` (uncaught by `handle_request`, dropping the policy socket without denial notification); without `autostart=no`, approval fails with `KeyError` at `parser.py:840`.
  - `ask target=uuid:<uuid>` or `ask target=@dispvm:uuid:<uuid>`: passes raw `uuid:` string to `qrexec-policy-agent`, which skips `uuid:` entries in `icons` (`qrexec_policy_exec.py:76-81`) and rejects `:` in `sanitize_domain_name` (`qrexec_policy_agent.py:98`).
  - `ask target=<self>`: offers the calling qube to itself in the prompt before `AllowResolution.execute` refuses loopback (or bypasses loopback if specified as `uuid:<own_uuid>`).
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Requires a custom administrator policy using `ask target=@dispvm`, `ask target=<deleted_vm>`, `ask target=uuid:...`, or `ask target=<self>`. No default shipped Qubes policy uses these forms.
  - Fails closed (no unauthorized allow).
- **Decisive verification observation:**
  Evaluate `Request("test.Svc", "+", "work", "other", system_info=...)` against `test.Svc * work * ask target=@dispvm` (or `ask target=gone autostart=no`). Before fix: `Ask.evaluate` returns `targets_for_ask=["@dispvm"]` (causing `KeyError: '@dispvm'` in `AllowResolution.execute` on approval), or raises `AssertionError` in `allow_no_autostart` for `target=gone autostart=no`. After fix: `Ask.evaluate` resolves `@dispvm` via `get_dispvm_template()`, calls `.verify()`, canonicalizes `uuid:` via `uuid_to_name()`, filters out loopback, and raises `AccessDenied` for missing/invalid targets.
- **Duplicate check:** **Already reported in tracker (unsent), unfixed in `r44` and `r43`.** Tracked in `ADV:16` / `audit/phase1/qrexec.md` Finding 4 and `verification/02-gemini-4-carbon-c-boundary-review.md:45`.
- **`r43` status:** **Same vulnerable code present in `r43`** (`trees/r43/qubes-core-qrexec/qrexec/policy/parser.py:1285-1340`).
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-core-qrexec/qrexec/policy/parser.py:Ask.evaluate` checked hits: `AbstractPolicy.evaluate` (`parser.py:1864`), `Allow.evaluate` (`parser.py:1207`, see LEAD Q44-G-0045-04), `ActionType.evaluate` (`parser.py:1094`), `AgentAskResolution.execute` (`qrexec_policy_exec.py:62-126`).
  - `qubesidx.py query --tree r44 "ask action target verification dispvm uuid loopback"` checked hits: `DispVM.verify` (`parser.py:618`), `IntendedTarget.verify` (`parser.py:431`), `qubesusbproxy/utils.py:_do_confirm_device_attachment` (`172-214`), `qubes-gui-daemon/gui-daemon/xside.c:ask_whether_verify_failed` (`154-228`).
- **Confidence:** **low** — fails closed and requires custom non-default policy rules.

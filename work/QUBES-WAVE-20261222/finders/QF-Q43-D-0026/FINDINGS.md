# Security Audit Findings: Q43-D-0026

Chunk: `qubes-core-qrexec/qrexec/policy/parser.py:871-1766` (tree `r43`).

---

## LEAD Q43-D-0026-01 | qubes-core-qrexec/qrexec/policy/parser.py:1406 | Unvalidated `user=` action parameter permits colon injection into `QUBESRPC` command framing, enabling arbitrary root shell execution in target qubes

- **Trust boundary & call chain:** `delegated policy-admin qube (with narrow policy.include.Replace+<file> permission) -> any non-dom0 target qube` (via `dom0` policy engine and `qrexec-daemon`).
  1. Delegated qube invokes `policy.include.Replace+<file>` -> `qubes-core-qrexec/qrexec/tools/qubes_policy_admin.py:51` -> `qrexec/policy/admin.py:194-216` (`PolicyAdmin.policy_include_replace` -> `_common_replace` -> `_validate`).
  2. `ValidateParser` parses the included service file via `qrexec/policy/parser.py:1703-1755` (`AbstractParser.load_policy_file_service`) -> `parser.py:1517-1561` (`Rule.from_line_service`) -> `parser.py:1364-1457` (`Rule.__init__`) -> `Allow.__init__` (`parser.py:1148-1163`) / `Ask.__init__` (`parser.py:1236-1255`).
  3. On a matching qrexec call to the confined service, `Allow.evaluate` (`parser.py:1178-1231`) -> `AllowResolution.execute` (`parser.py:833,863`) emits `user={self.user or 'DEFAULT'}`.
  4. `qubes-core-qrexec/daemon/qrexec-daemon.c:927-933` (`parse_policy_response`) stores `user` verbatim and `daemon/qrexec-daemon.c:1244` (`handle_execute_service_child`) formats `"%s:QUBESRPC %s%s %s"` and sends it to the target VM's `qrexec-agent`.
  5. Inside the target VM, `qubes-core-qrexec/libqrexec/exec.c:549-560` (`parse_qubes_rpc_command`) splits on the **first** `:` (`strchr(cmdline, ':')`) into `cmd->username` and `cmd->command`, sees `cmd->command` does not start with `"QUBESRPC "` (`exec.c:569`), leaves `cmd->service_descriptor == NULL`, and `execute_parsed_qubes_rpc_command` (`exec.c:697-700`) runs `do_fork_exec(NULL, cmd->username, cmd->command, ...)` via `/bin/sh -c` as `cmd->username`.

- **Attacker control, vulnerable code, and defect:**
  A qube granted `policy.include.Replace+<file>` for a single `!include-service` file (for example, `include/admin-local-ro` for read-only dom0 service `admin.vm.List`, or any application-specific `!include-service my.SafeService * include/my-service`) controls the action parameters of rules in that file, including `user=<value>`. `Rule.__init__` validates `notify` and `autostart` as `'yes'`/`'no'` and validates `target`/`default_target` via `Redirect`, but performs zero validation on `user`:

  ```python
        # qubes-core-qrexec/qrexec/policy/parser.py:1406-1445
        kwds: Dict[str, Union[str, bool]] = {}
        for param in params:
            try:
                key, value = param.split("=", maxsplit=1)
            except ValueError as err:
                raise PolicySyntaxError(
                    filepath,
                    lineno,
                    "invalid action parameter syntax: {!r}".format(param),
                ) from err
            if key in kwds:
                raise PolicySyntaxError(
                    filepath, lineno, "parameter given twice: {!r}".format(key)
                )
            kwds[key] = value

        # boolean parameters
        for key in ["notify", "autostart"]:
            if key in kwds:
                if kwds[key] not in ["yes", "no"]:
                    raise PolicySyntaxError(
                        filepath,
                        lineno,
                        "{!r} is {!r}, but can be only 'yes' or 'no'".format(
                            key, kwds[key]
                        ),
                    )
                kwds[key] = kwds[key] == "yes"

        try:
            #: policy action
            self.action = actiontype(rule=self, **kwds)
  ```

  Both `Allow.__init__` (`parser.py:1161`) and `Ask.__init__` (`parser.py:1253`) assign `self.user = user` unchecked. Supplying a non-whitespace value containing a colon and shell command (containing no spaces, commas, or `$` so it also passes `load_policy_file_service`), such as a username followed by `:` and a shell path terminated with `;#`, passes `ValidateParser`, is persisted to disk, and causes `qrexec-daemon` to transmit `<user>:<injected_cmd>;#:QUBESRPC <svc>+ <src>` to the target VM. `libqrexec/exec.c` then bypasses `QUBESRPC` dispatch entirely and spawns a shell as `root` with the caller's qrexec stdin attached—even if the included service is a dom0-only read-only service like `admin.vm.List` that is not installed in the target VM.

- **Preconditions under Qubes OS defaults & assumptions:**
  - Under Qubes OS 4.3 defaults, `/etc/qubes/policy.d/include/admin-policy-rwx` is empty, so no untrusted qube can call `policy.include.Replace` or `policy.Replace` out of the box.
  - Exploitation requires an opt-in policy delegating `policy.include.Replace+<file>` (for an `!include-service`-referenced file) to a non-dom0 qube that is not already trusted with arbitrary root access to target qubes.
  - Note that `policy.d/90-admin-policy-default.policy` warns against granting full `admin-policy-rwx` to untrusted qubes, but per-file `policy.include.Replace+<arg>` and `!include-service` are specifically structured to scope policy edits to one service; `user=` colon injection breaks that service boundary completely.
  - Targets running `dom0` are not affected by the shell fallback because `qrexec-daemon.c:1224` ignores `user` for dom0 targets and uses `QUBESRPC ...` directly.

- **Decisive verification observation:**
  Submit a rule with a colon-bearing `user=` value through `PolicyAdmin.handle_request("policy.include.Replace", ...)` for a file included via `!include-service`, evaluate a request for that service, and verify that: (1) `ValidateParser` / `PolicyAdmin` accepts and persists the rule without raising `PolicyAdminException`, (2) `AllowResolution.execute()` emits the colon-bearing `user=` line, and (3) `parse_qubes_rpc_command("<user_val>:QUBESRPC <svc>+ <src>", true)` in `libqrexec/exec.c` returns `cmd->service_descriptor == NULL`, `cmd->username == "root"`, and `cmd->command` starting with the injected command rather than `QUBESRPC`. After a fix rejecting invalid username characters (matching `qubesvm.py:_setter_default_user` / `on_property_pre_set_default_user`), `Rule.__init__` raises `PolicySyntaxError` and `PolicyAdmin` rejects the update.

- **Duplicate check:**
  Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` (including `ADV:16`, `ADV:20`, `ADV:84`, and `audit/phase1/qrexec.md`). **New** — not previously reported or fixed.

- **`r44` parity:**
  **Present (identical vulnerable code)** in `/srv/lanes/qubeswave/trees/r44/qubes-core-qrexec/qrexec/policy/parser.py:1395-1488` (`Rule.__init__`), `1177-1192` (`Allow.__init__`), and `1266-1285` (`Ask.__init__`).

- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r43:qubes-core-qrexec/qrexec/policy/parser.py:Rule.__init__`: checked top hits `Rule.from_line` (`1481-1515`), `ActionType.__init__` (`1061-1064`), `Rule.from_line_service` (`1517-1561`), `Allow.__init__` (`1148-1163`, same unchecked `self.user = user`), `Ask.__init__` (`1236-1255`, same unchecked `self.user = user`).
  - `qubesidx.py query --tree r43 "parse username colon QUBESRPC command exec user parameter validation"`: checked hits `libqrexec/exec.c:parse_qubes_rpc_command` (`536-643`, splits on first `:`), `libqrexec/exec.c:execute_parsed_qubes_rpc_command` (`677-703`, legacy shell branch), `qubes-core-admin/qubes/vm/qubesvm.py:_setter_default_user` (`123-135`, explicitly forbids `:` with comment `# specifically forbid: ':', ' ', """, '"'`), `qubes-core-admin/qubes/vm/qubesvm.py:on_property_pre_set_default_user` (`1257-1274`, enforces `[A-Za-z0-9_.-]` and non-leading `-`), and `daemon/qrexec-daemon.c:do_exec` (`1167-1180`). Notably, `qubes-core-admin` enforces strict username validation specifically to prevent colon injection, whereas `qubes-core-qrexec` (`parser.py` and `qrexec-daemon.c`) does not.

- **Confidence:** `medium`
  - Technical certainty of the bug and the `QUBESRPC`-to-root-shell escalation path is high (directly verified in `parser.py` and `libqrexec/exec.c`, and confirmed against `qubesvm.py`'s explicit colon-prohibition precedent); overall confidence is rated `medium` because reaching it across a trust boundary requires opt-in delegation of `policy.include.Replace+<file>` to a non-dom0 qube (not enabled under default Qubes OS policy).

---

## LEAD Q43-D-0026-02 | qubes-core-qrexec/qrexec/policy/parser.py:1634 | Unvalidated `!include*` paths and missing recursion guards in `AbstractParser` enable dom0 arbitrary file-existence/content oracle and `RecursionError`/external-file DoS via `PolicyAdmin`

- **Trust boundary & call chain:** `delegated policy-admin qube (with policy.Replace or policy.include.Replace permission) -> dom0 (root)`
  1. Caller invokes `policy.Replace+<arg>` or `policy.include.Replace+<arg>` (running as `root` in dom0 via `qrexec-daemon` -> `/etc/qubes-rpc/policy.Replace` -> `/usr/bin/qubes-policy-admin`, `qrexec/tools/qubes_policy_admin.py:51`).
  2. `PolicyAdmin._common_replace` (`qrexec/policy/admin.py:203`) calls `self._validate(path, data_string)` (`admin.py:293-301`), instantiating `ValidateParser(policy_path=self.policy_path, overrides={path: content})` (`parser.py:2125-2175`).
  3. `ValidateParser.load_policy_dir` (`parser.py:2155`) calls `AbstractParser.load_policy_file` (`parser.py:1619-1701`), or for an included service file `AbstractParser.load_policy_file_service` (`parser.py:1703-1755`).
  4. On `!include`, `!include-dir`, or `!include-service` (`parser.py:1634-1670`) or service `!include` / `$include:` (`parser.py:1716-1737`), `AbstractParser` wraps the untrusted `included_path` directly in `pathlib.PurePosixPath(included_path)` and calls `handle_include` / `handle_include_dir` / `handle_include_service`.
  5. `AbstractFileSystemLoader.resolve_path` (`parser.py:2095-2101`) computes `(self.policy_path / included_path).resolve()` without verifying the result stays under `self.policy_path`, opens the arbitrary dom0 file as `root` (`parser.py:1942-1953`), and parses it.
  6. Any `PolicySyntaxError` raised while parsing the arbitrary dom0 file is wrapped into `PolicyAdminException` (`admin.py:298`) and printed verbatim to stdout back to the calling qube (`qubes_policy_admin.py:54-58`).

- **Attacker control, vulnerable code, and defect:**
  A qube permitted to call `policy.Replace` or `policy.include.Replace` (even scoped to a single file) controls directive lines inside the submitted payload. Neither `AbstractParser.load_policy_file` nor `AbstractParser.load_policy_file_service` constrains `included_path` to the policy directory or tracks visited files / include depth:

  ```python
            # qubes-core-qrexec/qrexec/policy/parser.py:1634-1672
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
                    ...
                    self.handle_include_dir(
                        pathlib.PurePosixPath(included_path),
                        filepath=filepath,
                        lineno=lineno,
                    )
                    continue
                if directive == "!include-service":
                    ...
                    self.handle_include_service(
                        service,
                        argument,
                        pathlib.PurePosixPath(included_path),
                        filepath=filepath,
                        lineno=lineno,
                    )
                    continue
  ```

  And in `load_policy_file_service`:

  ```python
            # qubes-core-qrexec/qrexec/policy/parser.py:1716-1737
            line = line.replace("$include:", "!include ")
            line = line.replace("$", "@")
            line = line.replace(",", " ")

            if line.startswith("!"):
                directive, *params = line.split()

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

  Three security consequences arise directly:
  1. **Arbitrary dom0 file/directory existence and verbatim line-1 content oracle (`guest -> dom0` confidentiality break):** Absolute paths (`/etc/...`, `/root/...`, `/var/lib/qubes/...`, `/proc/...`) and `..` traversals escape `/etc/qubes/policy.d/`. Distinguishable responses reveal file existence (`not a file: <resolved_path>` vs `wrong number of fields` vs `Internal error` on binary/`UnicodeDecodeError`), directory existence via `!include-dir` (`not a directory: <resolved_path>`), and **verbatim tokens from line 1 of root-readable dom0 files**: in `load_policy_file_service`, any line with `>=3` whitespace-or-comma tokens leaks token 3 verbatim in `invalid action: <TOKEN3>` (or token 1 if it starts with `@`/`$`/`*`), and in `load_policy_file`, any line with `>=5` tokens leaks token 1 (`service '<TOKEN1>' contains invalid characters`), token 2, or token 5 verbatim. Even a qube granted only `policy.include.Replace+<one-file>` (and no `policy.Get` or `admin.*` access) can probe arbitrary dom0 root files and other policy files.
  2. **Unhandled `RecursionError` on circular includes:** A self-include (`!include include/<self>`, `!include <self>.policy`, or `!include-dir .`) recurses until Python raises `RecursionError`, which bypasses `PolicyAdmin._validate`'s `except PolicySyntaxError` handler (and if ever present on disk, is also uncaught by `qrexec_policy_exec.handle_request`).
  3. **External-file DoS coupling:** Submitting `!include <path>` to an existing empty or comment-only dom0 file outside `policy.d/` passes `ValidateParser` and is persisted; whenever dom0 later writes non-policy content to or removes that file, `FilePolicy()` fails to load the entire policy directory, denying all inter-qube qrexec calls system-wide.

- **Preconditions under Qubes OS defaults & assumptions:**
  - Under Qubes OS 4.3 defaults, `include/admin-policy-rwx` is empty; reaching this requires an opt-in policy granting `policy.Replace` or `policy.include.Replace` (even for one single file) to a non-dom0 qube (such as `sys-gui` or a delegated policy-management qube).
  - Note that `PolicyAdmin._get_path` (`admin.py:277-291`) and `ToposortMixIn.save_included_path` (`parser.py:2257-2276`) explicitly enforce confinement to `policy_path` and `policy_path/include`, demonstrating that directory confinement is an intended invariant of the Policy Admin API that `ValidateParser` / `AbstractParser` fail to enforce.

- **Decisive verification observation:**
  Pass a payload containing `!include <path_outside_policy_dir>` pointing to a 3+ token text file through `PolicyAdmin.handle_request("policy.include.Replace", ...)` and `PolicyAdmin.handle_request("policy.Replace", ...)`, and verify that `PolicyAdminException` returns the file's resolved path and verbatim tokens from line 1 (e.g., `invalid action: <token3>`). Separately submit a self-referencing `!include` and verify `RecursionError` propagates past `PolicyAdmin._validate`. After a fix enforcing path containment within `policy_path` (at least for `ValidateParser` / PolicyAdmin, or via a configurable base check) and tracking active include stacks / max depth, both raise `PolicySyntaxError` with no external file open and no recursion crash.

- **Duplicate check:**
  Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`. `audit/phase1/qrexec.md:147` briefly noted a hand-edited include cycle causing `RecursionError` at `parser.py:1975-1979`, but **neither `history.tsv` nor `ref/tracker/` reports the `PolicyAdmin` / `ValidateParser` arbitrary path traversal, dom0 root file-existence and line-1 content disclosure oracle, or external-file DoS coupling**. **New** (with partial overlap only on the hand-edited cycle observation).

- **`r44` parity:**
  **Present (identical vulnerable code)** in `/srv/lanes/qubeswave/trees/r44/qubes-core-qrexec/qrexec/policy/parser.py:1651-1787` (`AbstractParser.load_policy_file` and `load_policy_file_service`) and `2127-2133` (`AbstractFileSystemLoader.resolve_path`).

- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r43:qubes-core-qrexec/qrexec/policy/parser.py:AbstractParser.load_policy_file` and `AbstractParser.load_policy_file_service`: checked hits `Compat40Parser.load_policy_file` (`parser_compat.py:180-182`, raises `RuntimeError`), `ToposortMixIn.load_policy_file` (`parser.py:2306-2310`, does enforce `save_included_path` confinement to `policy_path` and `include/`), `AbstractFileLoader.handle_include_service` (`parser.py:1974-1992`, calls `resolve_filepath` without confinement), and `Compat40Parser.execute` (`parser_compat.py:137-171`, iterates only validated `_list_compat_files` under `POLICYPATH_OLD`, though legacy files can still contain `$include:/abs/path` parsed by `load_policy_file_service`).
  - `qubesidx.py query --tree r43 "resolve_path include policy file path traversal directory confinement recursion"`: checked hits `AbstractFileSystemLoader.resolve_path` (`parser.py:2095-2101`, root of unrestricted `(self.policy_path / included_path).resolve()`), `PolicyAdmin._get_path` (`admin.py:277-291`, properly confined with regex + `path.parent != dir_path`), `AbstractDirectoryLoader.resolve_dirpath` (`parser.py:1998-2016`, unconfined), `ValidateParser.resolve_filepath` (`parser.py:2160-2174`, unconfined when path not in `self.overrides`).

- **Confidence:** `medium`
  - High technical certainty (directly reproduced on `r43` `PolicyAdmin` + `ValidateParser` leaking line-1 tokens verbatim and raising `RecursionError`), moderated to `medium` because reaching it across the `guest -> dom0` boundary requires opt-in delegation of `policy.Replace` or `policy.include.Replace` to a non-dom0 qube.

---

## LEAD Q43-D-0026-03 | qubes-core-qrexec/qrexec/policy/parser.py:1289 | `Ask.evaluate` and `AskResolution.handle_user_response` apply the matched `ask` rule's `user=` and `autostart=` to targets authorized only by stricter rules

- **Trust boundary & call chain:** `compromised AppVM (and optionally compromised GuiVM) -> higher-trust target qube (e.g., VaultVM)` (via `dom0` policy engine).
  1. Source qube requests service `S` targeting a domain `other` (or `@default` / nonexistent target normalized to `@default` by `IntendedTarget.verify` at `parser.py:440`) that matches an `ask` rule with looser parameters (e.g., `user=root` or default `autostart=yes`).
  2. `AbstractPolicy.evaluate` (`parser.py:1841`) invokes `Ask.evaluate` (`parser.py:1272-1340`).
  3. Because `self.target is None`, `Ask.evaluate` calls `self.rule.policy.collect_targets_for_ask(request)` (`parser.py:1290`), which collects targets from every rule matching `Rule.is_match_but_target(request)` (`parser.py:1576-1598`), including targets whose own policy rule specifies a restricted `user=` (e.g., `user=nobody`) and/or `autostart=no`.
  4. `Ask.evaluate` filters `targets_for_ask` with `allow_no_autostart` only if the *matched* `ask` rule has `self.autostart == False` (`parser.py:1293-1298`), and constructs `AskResolution` bound solely to `self.rule`, `user=self.user`, and `autostart=self.autostart` (`parser.py:1333-1340`).
  5. `AgentAskResolution.execute` (`qrexec_policy_exec.py:93-100`) sends `targets_for_ask` to `qrexec-policy-agent` (note: the confirmation dialog never shows `user=` or `autostart=`).
  6. When the user selects the restricted target (or a compromised opt-in GuiVM replies `allow:<restricted_target>`), `AskResolution.handle_user_response` (`parser.py:907-939`) checks only `target in self.targets_for_ask` (`parser.py:934`) and calls `AllowResolution.from_ask_resolution(self, target=target)` (`parser.py:937-939`), which copies `ask_resolution.user` and `ask_resolution.autostart` (`parser.py:765-777`) without re-evaluating the policy rule governing the selected `target`.

- **Attacker control, vulnerable code, and defect:**
  The calling qube chooses `request.target` to land on whichever `ask` rule for `(service, argument, source)` has the most permissive `user=` / `autostart=yes`, while still having the restricted target offered in `targets_for_ask`:

  ```python
        # qubes-core-qrexec/qrexec/policy/parser.py:1289-1299, 1333-1340 (Ask.evaluate)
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
        ...
        return request.ask_resolution_type(
            self.rule,
            request,
            user=self.user,
            targets_for_ask=targets_for_ask,
            default_target=default_target,
            autostart=self.autostart,
        )
  ```

  ```python
        # qubes-core-qrexec/qrexec/policy/parser.py:934-939 (AskResolution.handle_user_response)
        if target not in self.targets_for_ask:
            raise AccessDenied("target {} is not a valid choice".format(target))

        return self.request.allow_resolution_type.from_ask_resolution(
            self, target=target
        )
  ```

  For example, given:
  - `my.Svc * attacker vault allow user=nobody autostart=no` (with `vault` halted)
  - `my.Svc * attacker other ask user=root autostart=yes` (or `@anyvm ask user=root`)
  When `attacker` requests `my.Svc` targeting `other`, `targets_for_ask` contains `['vault', 'other']` despite `vault` being halted and constrained to `user=nobody autostart=no`. Approving `vault` emits `user=root` and `autostart=True`, autostarts the halted `vault`, and executes `my.Svc` as `root`.

- **Preconditions under Qubes OS defaults & assumptions:**
  - None of the 30 shipped `.policy` files in `r43` combine `user=` or `autostart=no` rules with an `ask` rule for the same service, so unmodified default Qubes OS installs are not affected.
  - Requires a custom administrator policy combining a restricted `user=` and/or `autostart=no` rule for a target qube with a more permissive `ask` rule for the same service and source, plus either (a) a dom0 user selecting the restricted target in the prompt (which hides `user=`/`autostart=`) or (b) a compromised opt-in non-dom0 GuiVM answering `allow:<restricted_target>` unilaterally.

- **Decisive verification observation:**
  Configure a `StringPolicy` with `my.Svc * attacker vault allow user=nobody autostart=no` (with `vault` `power_state="Halted"`) and `my.Svc * attacker other ask user=root autostart=yes`. Evaluate `Request("my.Svc", "+", "attacker", "other", ...)`, observe `'vault'` present in `ask_resolution.targets_for_ask`, invoke `ask_resolution.handle_user_response(True, "vault").execute()`, and verify the output contains `user=root` and `autostart=True` instead of denying halted `vault` or enforcing `user=nobody` / `autostart=False`.

- **Duplicate check:**
  Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` (`ADV:16`, `ADV:20`, `audit/phase1/qrexec.md`). **New** — prior reports covered `@dispvm`/`@adminvm` deny rules in `collect_targets_for_ask` (`ADV:20`) and explicit `ask target=` bugs (`audit/phase1/qrexec.md:56-67`), not cross-rule `user=`/`autostart=no` privilege/policy override in `Ask.evaluate` + `handle_user_response`.

- **`r44` parity:**
  **Present (identical vulnerable code)** in `/srv/lanes/qubeswave/trees/r44/qubes-core-qrexec/qrexec/policy/parser.py:1302-1370` (`Ask.evaluate`) and `931-965` (`AskResolution.handle_user_response`).

- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r43:qubes-core-qrexec/qrexec/policy/parser.py:Ask.evaluate` and `AskResolution.handle_user_response`: checked hits `Allow.evaluate` (`1178-1231`, single matched rule only so not affected), `AllowResolution.from_ask_resolution` (`764-777`, directly inherits `ask_resolution.user` and `ask_resolution.autostart`), `AskResolution.__init__` (`889-905`), and `AbstractPolicy.evaluate` (`1831-1842`).
  - `qubesidx.py query --tree r43 "collect_targets_for_ask ask resolution user autostart handle_user_response"`: checked hits `AbstractPolicy.collect_targets_for_ask` (`1857-1926`, discards per-rule action attributes `user`, `autostart`, `notify` when aggregating target sets), `Compat40Parser.collect_targets_for_ask` (`parser_compat.py:177-178`, delegates to master), and `AllowResolution.from_ask_resolution` (`764-777`). No sibling implementation exists in other repos.

- **Confidence:** `low`
  - The logic flaw itself is 100% confirmed in `r43` and `r44`, but confidence as an exploitable security issue under Qubes OS defaults is rated `low` because no shipped default policy sets `user=` or `autostart=no` alongside an `ask` rule for the same service, and exploitation also requires either user selection in the prompt or an opt-in compromised GuiVM.

---

## LEAD Q43-D-0026-04 | qubes-core-qrexec/qrexec/policy/parser.py:1022 | `Request.__init__` accepts `uuid:<uuid>` in `requested_source` without normalizing `self.source` to domain name, injecting raw `uuid:<uuid>` into `QREXEC_REMOTE_DOMAIN` and bypassing RemoteVM loopback checks

- **Trust boundary & call chain:** `compromised relayvm -> target AppVM / DispVM / RemoteVM` (in opt-in `RemoteVM` setups, via `dom0` `qrexec-daemon` and `qrexec-policy-daemon`).
  1. Compromised `relayvm` sends `MSG_TRIGGER_SERVICE4` (`libqrexec/qrexec.h:158-163`, `char source_domain[64]`) with `source_domain = "uuid:<remotevm_uuid>"` (41 bytes).
  2. `daemon/qrexec-daemon.c:1561` runs `sanitize_name(untrusted_params4->source_domain, "@:")`, which permits `:` in `source_domain`, and `qrexec-daemon.c:1022` sends `requested_source=uuid:<remotevm_uuid>` to `qrexec-policy-daemon`.
  3. `qrexec_policy_daemon.py:124` -> `qrexec_policy_exec.py:390` passes `requested_source` to `Request.__init__` (`parser.py:984-1039`).
  4. `Request.__init__` (`parser.py:1023-1039`) looks up `self.requested_source` in `self.system_info["domains"]`. Because `qrexec/utils.py:182-186` indexes every domain under both its name and `"uuid:" + j["uuid"]`, the lookup succeeds, `type == "RemoteVM"` and `relayvm == self.source` pass, and line `1039` sets `self.source = self.requested_source` (`"uuid:<remotevm_uuid>"`) instead of `requested_source_info["name"]`.
  5. Policy rules still match via `match_strings` / `domains[uuid:]`, and `AllowResolution.execute` (`parser.py:790,819,856,869`) emits `policy_source=uuid:<remotevm_uuid>`, which `qrexec-daemon.c:1214-1244` forwards as `source_domain` in `QUBESRPC <service> uuid:<remotevm_uuid>`. Inside the target VM, `libqrexec/exec.c:628-634` and `lib/qubes-rpc-multiplexer:37` export `QREXEC_REMOTE_DOMAIN="uuid:<remotevm_uuid>"`.

- **Attacker control, vulnerable code, and defect:**
  A compromised `relayvm` controls `requested_source` (up to 63 sanitized `[A-Za-z0-9_.-@:]` bytes). `Request.__init__` fails to canonicalize `self.source` to the RemoteVM's domain name:

  ```python
        # qubes-core-qrexec/qrexec/policy/parser.py:1022-1039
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
                    f"{self.requested_source}: requested source is only authorized for RemoteVM"
                )
            if requested_source_info.get("relayvm", None) != self.source:
                raise RequestError(
                    f"{self.source} is not a relay for {self.requested_source}"
                )
            self.relayvm = self.source
            self.source = self.requested_source
  ```

  Consequences:
  1. Target VM RPC services receive `QREXEC_REMOTE_DOMAIN="uuid:<remotevm_uuid>"` (containing `:`, which is not a valid Qubes VM name) instead of the RemoteVM's name, breaking caller-name invariants for target services performing per-caller name checks, ACLs, or directory naming (`QubesIncoming/<QREXEC_REMOTE_DOMAIN>`), and displaying a raw UUID instead of the qube name in `policy.Notify` (`qrexec_policy_exec.py:139` -> `qrexec_policy_agent.py:628`).
  2. In `AllowResolution.execute` (`parser.py:790`), the loopback check `if request.source == target:` compares `"uuid:<remotevm_uuid>"` against `"<remotevm_name>"`, allowing a RemoteVM call targeting its own name to bypass the loopback ban.

- **Preconditions under Qubes OS defaults & assumptions:**
  - Unmodified default Qubes OS 4.3 installs have no `RemoteVM` qubes; requires an opt-in `RemoteVM` configuration and a compromised `relayvm` (which by design can already originate calls as any `RemoteVM` whose `relayvm` property points to it).
  - Policy evaluation itself (`VMToken.match`, `TagVM.match`, `TypeVM.match`, `AnyVM.match`) still evaluates rules for the RemoteVM correctly because `match_strings` and `system_info["domains"]` handle `uuid:` keys; on `ask` rules, `qrexec_policy_agent.py:457` calls `sanitize_domain_name(source, assert_sanitized=True)` which rejects `:`, so only `allow` rules execute.

- **Decisive verification observation:**
  Instantiate `Request("my.Svc", "+", "relay", "vault", system_info=..., requested_source="uuid:<remote1_uuid>")` (and a second request with target `"remote1"`), evaluate under an `allow` rule for `remote1`, and verify that `request.source` remains `"uuid:<remote1_uuid>"`, `AllowResolution.execute()` emits `policy_source=uuid:<remote1_uuid>` instead of `policy_source=remote1`, and the `remote1 -> remote1` loopback check does not raise `AccessDenied`. After normalizing `self.source = requested_source_info["name"]` (or rejecting `uuid:` in `requested_source`), `policy_source` uses the canonical name and loopback is denied.

- **Duplicate check:**
  Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` (`ADV:16`, `ADV:20`, `ADV:41`, PR `#263`). **New** — `ADV:16` documented `target="uuid:<own_uuid>"` self-loopback at `parser.py:787-789` and `ADV:20` / `#263` documented RemoteVM `request.target` substitution and missing dom0 `policy_source`, but none reported `requested_source="uuid:<remotevm_uuid>"` in `Request.__init__`.

- **`r44` parity:**
  **Present (identical vulnerable code)** in `/srv/lanes/qubeswave/trees/r44/qubes-core-qrexec/qrexec/policy/parser.py:1049-1067` (`Request.__init__`).

- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r43:qubes-core-qrexec/qrexec/policy/parser.py:Request.__init__`: checked hits `AllowResolution.__init__` (`749-762`), `AskResolution.__init__` (`889-905`), `AllowResolution.from_ask_resolution` (`764-777`), `AbstractResolution.__init__` (`720-731`), `Ask.__init__` (`1236-1255`).
  - `qubesidx.py query --tree r43 "uuid_to_name requested_source relayvm RemoteVM policy_source"`: checked hits `qrexec/utils.py:uuid_to_name` (`142-147`, helper already exists to normalize `uuid:` -> name and is used in `collect_targets_for_ask` but not in `Request.__init__`), `qubes-core-admin/qubes/api/__init__.py:decode_vm` (`104-125`, properly decodes `uuid:` to canonical `QubesVM` domain object), and `AnyVM.match` / `WildcardVM.match` (`parser.py:463-529`).

- **Confidence:** `low`
  - Defect is 100% confirmed in `r43` and `r44`, but confidence as a standalone security issue is rated `low` because `RemoteVM` is opt-in, the attacker already controls the `relayvm` for that `RemoteVM`, dom0 policy matching itself is not bypassed, and security impact depends on target-VM RPC handlers relying on `QREXEC_REMOTE_DOMAIN` being a canonical VM name without `:`.

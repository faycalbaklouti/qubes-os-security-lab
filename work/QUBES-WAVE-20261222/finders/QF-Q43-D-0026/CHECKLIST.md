# Bug-Class Audit Checklist: Q43-D-0026

Chunk: `qubes-core-qrexec/qrexec/policy/parser.py:871-1766` (tree `r43`, 896 lines, 33 functions).

## a. C memory & integer safety
- **Checked**: All 33 functions in `qubes-core-qrexec/qrexec/policy/parser.py:871-1766` (pure Python). Checked interactions with downstream C consumers `daemon/qrexec-daemon.c:881-1010,1182-1260,1555-1585` (`parse_policy_response`, `handle_execute_service_child`, `MSG_TRIGGER_SERVICE4`) and `libqrexec/exec.c:536-703` (`parse_qubes_rpc_command`, `execute_parsed_qubes_rpc_command`).
- **Found**: No C memory-safety or integer-overflow bugs in this Python chunk. Downstream `qrexec-daemon-common.c:114` enforces `MAX_QREXEC_CMD_LEN` on the formatted command line; however, unvalidated `user=` content reaches `libqrexec/exec.c:550` (see classes d and e).

## b. Shared memory & double-fetch / TOCTOU
- **Checked**:
  - `Request.__init__` (`parser.py:984-1039`) and `ActionType.allow_no_autostart` (`parser.py:1096-1108`) reading `system_info["domains"]` snapshot fetched once per request in `qrexec_policy_exec.py:368`.
  - `AbstractParser.load_policy_file` (`parser.py:1619-1701`) and `AbstractParser.load_policy_file_service` (`parser.py:1703-1755`) opening included paths via `AbstractFileLoader.resolve_filepath` (`parser.py:1942-1953`).
- **Found**:
  - No shared-memory double-fetch bugs (all data is copied into dom0 Python objects before evaluation).
  - External-file TOCTOU / coupling in `load_policy_file` / `load_policy_file_service` (`parser.py:1634-1670,1723-1737`): because `!include` accepts paths outside `/etc/qubes/policy.d/`, a delegated `policy.Replace` / `policy.include.Replace` caller can persist an `!include` pointing to a currently empty or comment-only file outside `policy.d/` that passes `ValidateParser`, after which any subsequent dom0 write or removal of that file breaks all qrexec policy loads (tracked under **LEAD Q43-D-0026-02**).

## c. Path, filename & filesystem safety
- **Checked**:
  - `AbstractParser._fix_filepath` (`parser.py:1607-1617`): metadata normalization only; no filesystem I/O.
  - `AbstractParser.load_policy_file` (`parser.py:1634-1670`): `!include`, `!include-dir`, `!include-service` wrap raw `included_path` in `pathlib.PurePosixPath(included_path)` without checking for leading `/`, `..`, or containment under `self.policy_path`.
  - `AbstractParser.load_policy_file_service` (`parser.py:1716-1737`): `!include` (and legacy `$include:`) similarly passes arbitrary `PurePosixPath(included_path)` to `handle_include_service`.
  - Downstream path resolution in `AbstractFileSystemLoader.resolve_path` (`parser.py:2095-2101`): `(self.policy_path / included_path).resolve()` discards `self.policy_path` for absolute paths and traverses `..`/symlinks freely, even under `ValidateParser` called by `PolicyAdmin._validate` (`admin.py:293-301`, where `admin.py:277-291` and `ToposortMixIn.save_included_path` at `parser.py:2257-2276` explicitly confine filenames to `policy_path` / `policy_path/include`).
- **Found**: **LEAD Q43-D-0026-02** (`parser.py:1634-1670,1723-1737`) — arbitrary dom0 filesystem inclusion from `PolicyAdmin` (`policy.Replace` / `policy.include.Replace`, running as `root` in dom0 via `qubes-policy-admin`) yields a file/directory existence oracle, verbatim line-1 content exfiltration via `PolicySyntaxError` -> `PolicyAdminException` -> stdout (`qubes_policy_admin.py:58`), and external-file DoS coupling.

## d. Protocol framing & escaping
- **Checked**:
  - `Rule.from_line` (`parser.py:1481-1515`), `Rule.from_line_service` (`parser.py:1517-1561`), and `Rule.__init__` (`parser.py:1364-1457`): whitespace splitting (`line.split()`) prevents `\n`/`\r`/space inside `user=` or action parameters, preventing newline injection into `AllowResolution.execute`'s `key=value\n` daemon protocol.
  - However, `Rule.__init__` (`parser.py:1406-1445`), `Allow.__init__` (`parser.py:1148-1163`), and `Ask.__init__` (`parser.py:1236-1255`) perform zero validation on the `user=` value, permitting `:` (the username/command framing delimiter in `qrexec-daemon.c:1244` `%s:QUBESRPC %s%s %s` and `libqrexec/exec.c:550` `strchr(cmdline, ':')`).
  - `load_policy_file_service` (`parser.py:1716-1718`): applies `$include:` -> `!include `, `$` -> `@`, `,` -> ` ` before directive/rule parsing; `user=root:/bin/sh;#` contains none of `$`, `,`, or whitespace and survives intact.
  - `Request.__init__` (`parser.py:1022-1039`): accepts `uuid:<remotevm_uuid>` (containing `:`) in `requested_source` and stores it raw in `self.source`, emitting `policy_source=uuid:<uuid>` into `QREXEC_REMOTE_DOMAIN`.
- **Found**: **LEAD Q43-D-0026-01** (`user=` colon framing break in `Rule.__init__`) and **LEAD Q43-D-0026-04** (`uuid:` propagation in `Request.__init__`).

## e. Command & option injection (Shell/C/Python)
- **Checked**:
  - `Rule.__init__` (`parser.py:1406-1445`) -> `Allow.__init__` / `Ask.__init__` -> `AllowResolution.execute` (`parser.py:833,863`) -> `qrexec-daemon.c:1244` -> `libqrexec/exec.c:549-560,677-703`.
  - Checked `qubes-core-admin/qubes/vm/qubesvm.py:123-135,1257-1274` (`_setter_default_user` / `on_property_pre_set_default_user`), which explicitly forbids `:` in VM `default_user` for this exact reason, while `Rule.__init__` omits the check.
  - Checked `Rule.__str__`, `Allow.__str__`, `Ask.__str__`, `Deny.__str__` (`parser.py:1120,1170,1262,1472`) and caller `qrexec_legacy_convert.py`: no shell execution on formatted rule strings (minor non-security bug: `Rule.__str__` formats wildcard `service=None` as `'None'` and action `__str__` omits `notify=`/`autostart=`).
- **Found**: **LEAD Q43-D-0026-01** (`parser.py:1406-1445`) — `user=root:/bin/sh;#` breaks out of `QUBESRPC` service restriction into `libqrexec/exec.c:699` direct `/bin/sh -c` execution as `root` in any target VM, defeating `!include-service` service confinement for delegated `policy.include.Replace` callers.

## f. Policy, authorization & state machine
- **Checked**:
  - `AskResolution.__init__` (`parser.py:889-905`), `AskResolution.handle_user_response` (`parser.py:907-939`), `AskResolution.handle_invalid_response` (`parser.py:941-946`), `AskResolution.execute` (`parser.py:948-957`).
  - `Request.__init__` (`parser.py:984-1039`): empty target -> `@default`; `IntendedTarget.verify` turns unknown target names into `@default`; `requested_source` verifies domain existence, `type == "RemoteVM"`, and `relayvm == self.source`, but leaves `uuid:<uuid>` unnormalized.
  - `ActionType.actual_target` (`parser.py:1084-1094`) and `ActionType.allow_no_autostart` (`parser.py:1096-1108`): dom0 returns `True`, `@dispvm*` returns `False`, others require `power_state == "Running"`; note `RemoteVM.get_power_state()` (`remotevm.py:82`) always returns `"Running"` (actual relay autostart is still governed by `autostart=` flag in `qrexec-daemon`).
  - `Deny.*` (`parser.py:1113-1138`): always fail closed with `AccessDenied`.
  - `Allow.evaluate` (`parser.py:1178-1231`): verifies target, rejects `@default`, expands `@dispvm` via `get_dispvm_template` (lacks `.verify()`, but `qubesd` re-checks `template_for_dispvms` in `CreateDisposable`), expands `@adminvm` -> `dom0`, enforces `allow_no_autostart`. Leaves `uuid:<uuid>` unnormalized; self-target loopback bypass is at `AllowResolution.execute:790` (outside this chunk and already tracked in `ADV:16`).
  - `Ask.evaluate` (`parser.py:1272-1340`) & `AskResolution.handle_user_response` (`parser.py:907-939`): when `self.target is None`, `collect_targets_for_ask` includes targets authorized by other rules (matching `Rule.is_match_but_target` at `parser.py:1576-1598`) regardless of their `user=` or `autostart=no`; `Ask.evaluate:1293-1298,1333-1340` and `handle_user_response:937-939` apply the *matched* `ask` rule's `user=` and `autostart=` to whatever target is selected. Also checked `Ask.evaluate:1283-1287` explicit `self.target` (`@dispvm`, nonexistent, `uuid:`): all fail closed (functional bugs already noted in `audit/phase1/qrexec.md:56-67` and `ADV:16`).
  - `Rule.is_match` (`parser.py:1563-1574`) and `Rule.is_match_but_target` (`parser.py:1576-1598`): exact service/argument match (or wildcard `None`) plus `Source.match`/`Target.match`. (`@dispvm:` source and `@dispvm:uuid:` match defects reside in `DispVMTemplate`/`DispVMTag` outside this chunk and are already tracked in `ADV:20`.)
- **Found**: **LEAD Q43-D-0026-03** (`Ask.evaluate` + `AskResolution.handle_user_response` cross-rule `user=`/`autostart=no` bypass) and **LEAD Q43-D-0026-04** (`Request.__init__` unnormalized `uuid:` in `requested_source`).

## g. Network & firewall
- **Checked**: Entire chunk `parser.py:871-1766`.
- **Found**: Not applicable (qrexec policy parser performs no networking, socket I/O, or firewall rule generation).

## h. Error paths & resource exhaustion
- **Checked**:
  - `AbstractParser.load_policy_file` (`parser.py:1634-1670`) and `AbstractParser.load_policy_file_service` (`parser.py:1723-1737`): zero include-depth limit and zero cycle detection; circular `!include` / `!include-dir` raises unhandled `RecursionError` (not caught by `PolicyAdmin._validate` at `admin.py:298`, which only catches `PolicySyntaxError`, nor by `qrexec_policy_exec.handle_request` at `qrexec_policy_exec.py:409-413`).
  - `AskResolution.__init__` (`parser.py:902`): `assert default_target is None or default_target in targets_for_ask` — guarded by `Ask.evaluate:1322` (`Redirect("")` cannot construct an empty string, so falsy non-None `default_target` is impossible).
  - `Request.__init__` (`parser.py:998`): `assert argument and argument[0] == "+"` — guarded by callers `qrexec_policy_exec.py:374-378` and `qubes/ext/admin.py:116`.
  - `ActionType.allow_no_autostart` (`parser.py:1107`): raises `AssertionError` on `KeyError`, reachable only on misconfigured policy rules with explicit `ask target=<nonexistent> autostart=no` (fails closed, logs exception in `qrexec_policy_daemon` per-connection task without terminating the daemon).
- **Found**: Unbounded include recursion and external-file coupling DoS tracked under **LEAD Q43-D-0026-02**.

## i. Historical QSB & duplicate check
- **Checked**: `/srv/lanes/qubeswave/history.tsv` (QSB-038, QSB-099, QSB-104, QSB-118, QSB-119, ADV:16, ADV:20, ADV:41, ADV:84, ADV:89, PRs `#250`, `#256`, `#260`, `#262`, `#263`) and `/srv/lanes/qubeswave/ref/tracker/` (including `advisories/02-outside-threat-model-worth-fixing/16-LOW-qrexec-policy-and-daemon-robustness.md`, `20-MEDIUM-OPTIN-qrexec-policy-remotevm-guivm-dispvm.md`, and `audit/phase1/qrexec.md`).
- **Found**:
  - Previously known / already reported items seen during contextual inspection (not duplicated as new leads): RemoteVM `request.target` override and missing dom0 `policy_source` (`AllowResolution.execute`, `ADV:20` / `#263`); GuiVM `policy.Ask` scope (`ADV:20` / `#260`, intended behavior per `#11367`); `@dispvm:` source and `@dispvm:uuid:` deny bypass (`ADV:20` / `#250`); UUID self-target loopback bypass (`AllowResolution.execute:790`, `ADV:16`); explicit `ask target=@dispvm` / `ask target=gone` `KeyError` (`audit/phase1/qrexec.md:56-67`); hand-edited include cycle note (`audit/phase1/qrexec.md:147`).
  - **New leads not present in `history.tsv` or `ref/tracker/`**: **LEAD Q43-D-0026-01**, **LEAD Q43-D-0026-02** (path traversal / dom0 content oracle & PolicyAdmin vector; recursion aspect extends the hand-edited note in `audit/phase1/qrexec.md:147`), **LEAD Q43-D-0026-03**, and **LEAD Q43-D-0026-04**.

# Bug-Class Audit Checklist — Chunk Q44-G-0045

Target: `qubes-core-qrexec/qrexec/policy/parser.py:890-1787` (tree `r44`, class `G`, 898 lines, 32 functions).

## a. C memory & integer safety
- **Checked:** Not directly applicable to Python source in `parser.py:890-1787`. Checked C boundary interfaces that feed into and consume `parser.py`:
  - `daemon/qrexec-daemon.c:1552-1556` (`MSG_TRIGGER_SERVICE4` NUL-termination and `sanitize_name(..., "@:")` on 64-byte `source_domain` and `target_domain` buffers — fits 41-byte `uuid:<uuid>` and 49-byte `@dispvm:uuid:<uuid>`).
  - `daemon/qrexec-daemon.c:881-971` (`parse_policy_response` accepts `user=`, `policy_source=`, `target=`, `requested_target=`, `service=` with NUL rejection but no colon or UUID validation).
  - `libqrexec/exec.c:536-640` (`parse_qubes_rpc_command` splits `cmdline` on first `:` when `strip_username=true`, parses `source_domain` verbatim).
- **Found:** No memory-safety bug inside `parser.py`; C parser interaction enables **LEAD Q44-G-0045-01** (`uuid:<uuid>` in `requested_source`) and **LEAD Q44-G-0045-02** (`:` in `user=`).

## b. Shared memory & double-fetch
- **Checked:** `Request.__init__` (`parser.py:1011-1067`), `Allow.evaluate` (`parser.py:1207-1261`), `Ask.evaluate` (`parser.py:1302-1371`), and `qrexec_policy_exec.handle_request` (`qrexec_policy_exec.py:362-419`).
  - `system_info` is fetched once per request as an immutable JSON snapshot (`utils.get_system_info()` -> `SystemInfoCache.get_system_info()` in `qubes-core-admin/qubes/api/internal.py:111-171`).
  - `PolicyCache.get_policy()` loads policy snapshot once per request.
- **Found:** No shared-memory or double-fetch defect in this chunk. (Note: a domain deleted between `get_system_info()` and `qubesd` execution is rejected fail-closed by `qubesd`/`decode_vm`.)

## c. Path, filename & filesystem safety
- **Checked:** `AbstractParser._fix_filepath` (`parser.py:1639-1649`), `AbstractParser.load_policy_file` (`parser.py:1651-1733`), `AbstractParser.load_policy_file_service` (`parser.py:1735-1787`), and downstream `AbstractFileLoader.resolve_filepath` / `AbstractDirectoryLoader.resolve_dirpath` / `AbstractFileSystemLoader.resolve_path` (`parser.py:1985-2136`) and `ValidateParser` (`parser.py:2166-2207`) via `PolicyAdmin._validate` (`admin.py:322-331`).
- **Found:** **LEAD Q44-G-0045-03** — `!include`, `!include-dir`, `!include-service`, and `$include:` pass unconstrained `PurePosixPath(included_path)` (allowing absolute paths, `..` traversal, and symlinks outside `policy_path`, plus recursive include cycles). Already reported in `ref/tracker/proofs/QubesOS__qubes-core-qrexec__validateparser-include-bounds/README.md` (unsent patch) and `audit/phase1/qrexec.md:147`; still unfixed in `r44` and `r43`.
  - `_fix_filepath` (`parser.py:1639-1649`) only formats diagnostic paths and does not open files: clean.

## d. Protocol framing & escaping
- **Checked:**
  - `Rule.from_line` (`parser.py:1512-1546`) and `Rule.from_line_service` (`parser.py:1548-1592`): line splitting via `line.split()` (and `,` replacement in `load_policy_file_service:1748` / `p.split(",")` at `1579`).
  - `Rule.__init__` (`parser.py:1447-1479`), `Allow.__init__` (`parser.py:1177-1192`), `Ask.__init__` (`parser.py:1266-1285`): `user=` action parameter is stored without validating characters (allows `:`, `;`, `#`, shell metacharacters, NUL in Python strings).
  - `AskResolution.handle_user_response` (`parser.py:931-964`): validates `target in self.targets_for_ask` by exact `str` membership before `from_ask_resolution`.
  - `Request.__init__` (`parser.py:1011-1067`): `argument` verified to start with `+`; `target` verified via `IntendedTarget.verify`; `requested_source` allows `uuid:<uuid>` (colon-bearing alias) and sets `self.source = self.requested_source`.
- **Found:**
  - **LEAD Q44-G-0045-01** (`Request.__init__`, `parser.py:1066`): uncanonicalized `uuid:<uuid>` in `requested_source` flows into `policy_source=` and target VM `QREXEC_REMOTE_DOMAIN` (breaking Split-GPG2 `[client:<name>]` lookup, Split-GPG prompt/stat key, `qfile-unpacker` incoming dir, loopback guard, and `qrexec-policy-agent` icon lookup).
  - **LEAD Q44-G-0045-02** (`Rule.__init__` `parser.py:1473`, `Allow.__init__` `parser.py:1191`, `Ask.__init__` `parser.py:1283`): unvalidated `user=` allows `:` framing injection in `qrexec-daemon.c:1249` (`"%s:QUBESRPC %s%s %s"`).

## e. Command & option injection (Shell/C/Python)
- **Checked:**
  - Every field produced by `parser.py:890-1787` that reaches `AllowResolution.execute` -> `qrexec-daemon.c` -> `libqrexec/exec.c` -> `agent/qrexec-agent.c:do_exec`: `user`, `target`, `requested_target`, `service`, `argument`, `policy_source`.
  - `service` and `argument` in rules are checked by `validate_service_and_argument` (`parser.py:145-204`) against `RPCNAME_ALLOWED_CHARSET`.
  - `user` is NOT checked anywhere in `Rule.__init__`, `Allow.__init__`, `Ask.__init__`, `AllowResolution`, or `qrexec-daemon.c`.
- **Found:** **LEAD Q44-G-0045-02** — injecting `user=root:sh;#` in a scoped `!include-service` rule (`policy.include.Replace+<file>`) causes `daemon/qrexec-daemon.c:1249` to emit `"root:sh;#:QUBESRPC <svc>+ <src>"`; `libqrexec/exec.c:546-573` splits on the first `:`, sets `cmd->service_descriptor = NULL`, and `libqrexec/exec.c:697-701` -> `agent/qrexec-agent.c:316` executes `pw->pw_shell -c "sh;#:QUBESRPC ..."` as `root` in the target VM.

## f. Policy, authorization & state machine
- **Checked:**
  - `AskResolution.__init__`, `handle_user_response`, `handle_invalid_response`, `execute` (`parser.py:913-984`): fail-closed on deny, invalid response, non-interactive ask, and GuiVM responses outside `targets_for_ask`.
  - `Request.__init__` (`parser.py:1011-1067`): `requested_source` verifies domain exists, `type == "RemoteVM"`, and `relayvm == self.source` (so a non-relay VM cannot spoof a RemoteVM, and a relay VM cannot spoof a local VM or another relay's RemoteVM), but fails to canonicalize `uuid:<uuid>` to `requested_source_info["name"]`.
  - `ActionType.actual_target` (`parser.py:1112-1122`), `allow_no_autostart` (`parser.py:1124-1136`), `Deny.*` (`parser.py:1141-1167`): fail-closed. Verified `qubes-core-admin/qubes/vm/remotevm.py:87` returns `power_state == "Running"` and `SystemInfoCache` exports `power_state` for all VMs.
  - `Allow.evaluate` (`parser.py:1207-1261`): verifies target, denies `@default`, resolves `@dispvm` (verified `qubes-core-admin/qubes/app.py:1218` enforces `setter_disposable_template` on `default_dispvm`), expands `@adminvm -> dom0`, checks `allow_no_autostart`, but does not canonicalize `uuid:<uuid>`.
  - `Ask.evaluate` (`parser.py:1302-1371`): skips `verify()`, `@dispvm` expansion, `uuid_to_name`, and loopback filtering when `self.target is not None`; `default_target` expansion and `targets_for_ask` membership check (lines 1339-1360) keep `AskResolution.__init__` assertion (`parser.py:926`) intact.
  - `Rule.is_match` (`parser.py:1594-1605`) & `Rule.is_match_but_target` (`parser.py:1607-1630`): strict equality on service/argument (unless wildcard `None`) and delegates source/target matching to `VMToken` subclasses (outside this chunk).
- **Found:**
  - **LEAD Q44-G-0045-01** (`Request.__init__`: uncanonicalized `uuid:` in `requested_source` -> Split-GPG2 per-client policy bypass + loopback bypass + prompt/agent bugs).
  - **LEAD Q44-G-0045-04** (`Allow.evaluate`: uncanonicalized `uuid:<own_uuid>` skips `AllowResolution.execute` loopback check; duplicate of ADV:16 F5).
  - **LEAD Q44-G-0045-05** (`Ask.evaluate`: unverified/unexpanded `ask target=...`; duplicate of ADV:16 F4).

## g. Network & firewall
- **Checked:** Not applicable to `qrexec/policy/parser.py` (no network sockets, firewall rules, conntrack, or DNS handling).
- **Found:** None.

## h. Error paths & resource exhaustion
- **Checked:**
  - Exception hierarchy in `qrexec/exc.py`: `PolicySyntaxError`, `PolicyNotFound`, and `RequestError` all inherit from `AccessDenied`, which `qrexec_policy_exec.handle_request` (`qrexec_policy_exec.py:401-419`) catches fail-closed and returns `"result=deny"`.
  - Uncaught exceptions (`KeyError`, `AssertionError`, `RecursionError`, `UnicodeDecodeError`):
    - `Ask.evaluate` (`parser.py:1314-1330`) with `ask target=@dispvm` -> `KeyError` in `AllowResolution.execute:840`; with `ask target=<deleted_vm> autostart=no` -> `AssertionError` in `allow_no_autostart:1135` (**LEAD Q44-G-0045-05**).
    - `AbstractParser.load_policy_file` / `load_policy_file_service` (`parser.py:1665-1774`) with cyclic `!include` / `!include-dir .` -> uncaught `RecursionError` (**LEAD Q44-G-0045-03**); in `PolicyAdmin._validate`, runs under exclusive `flock(LOCK_EX)` on `policy_path` (`admin.py:165-171`).
    - `Request.__init__` (`parser.py:1066`) with `requested_source="uuid:<uuid>"` on a RemoteVM with a GuiVM hitting an `ask` rule -> `ValueError` in `qrexec_policy_agent.py:259` (**LEAD Q44-G-0045-01**).
- **Found:** Covered under **LEAD Q44-G-0045-01**, **LEAD Q44-G-0045-03**, and **LEAD Q44-G-0045-05**.

## i. Historical QSB & duplicate check
- **Checked:** `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - `QSB-038` (2018, qube name handling / policy bypass): checked `Request.__init__`, `Rule.is_match`, `VMToken` — distinct from `requested_source` UUID canonicalization (RemoteVM was added in 2024).
  - `QSB-087` (2022, log injection): checked formatting in `AskResolution`, `Allow`, `Ask`, `Rule` — clean inside chunk.
  - `QSB-099` (2024, `policy.RegisterArgument` policy leak): outside chunk (`qubes-rpc-dom0/policy.RegisterArgument`).
  - `ADV:16` / `audit/phase1/qrexec.md` (`F4`, `F5`, minor note `:147`): duplicates of **LEAD Q44-G-0045-04**, **LEAD Q44-G-0045-05**, and recursion half of **LEAD Q44-G-0045-03**; all remain unfixed in `r44` and `r43`.
  - `ref/tracker/proofs/QubesOS__qubes-core-qrexec__validateparser-include-bounds/README.md`: duplicate of path-confinement half of **LEAD Q44-G-0045-03** (unsent patch); remains unfixed in `r44` and `r43`.
  - `ADV:20` (`qubes-core-qrexec#263`): covers `AllowResolution.execute` (`request.target` instead of `self.target` for RemoteVM, and missing `policy_source` for dom0) and `DispVMTemplate.match` / `collect_targets_for_ask` (all outside lines 890-1787).
  - **LEAD Q44-G-0045-01** (`Request.__init__` `requested_source="uuid:<uuid>"`) and **LEAD Q44-G-0045-02** (`Rule.__init__` / `Allow.__init__` / `Ask.__init__` `user=` colon command injection) are **NEW** — absent from both `history.tsv` and `ref/tracker/`.

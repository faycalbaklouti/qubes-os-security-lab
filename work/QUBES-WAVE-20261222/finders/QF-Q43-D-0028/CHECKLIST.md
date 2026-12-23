# Bug-Class Sweep Checklist: Q43-D-0028

Chunk: `Q43-D-0028` | tree `r43` | class `R43D` | `qubes-core-qrexec/qrexec/policy/parser_compat.py:1-221` (221 lines, 17 functions)

## Context & Reachability Summary
- `qubes-core-qrexec/policy.d/35-compat.policy:16` ships `!compat-4.0` by default on Qubes OS 4.3 (`qubes-qrexec-dom0.spec.in:105`), invoking `FilePolicy.handle_compat40` (`parser.py:2117`) -> `Compat40Loader(master=self).execute(...)` (`parser_compat.py:137-171`) whenever `qrexec-policy-daemon`, `qrexec-policy-exec`, `PolicyAdmin` (`ValidateParser`/`policy.GetFiles`), `policy.RegisterArgument`, or `qrexec-legacy-convert` loads policy.
- `TestCompat40Loader` (`parser_compat.py:216-221`) is reached only via `StringPolicy.handle_compat40` (`parser.py:2379-2385`), used in unit tests and `qubes-policy-lint` (where `policy_compat` is `{}`).
- On a default Qubes OS 4.3 system, `/etc/qubes-rpc/policy` (`2775 root:qubes`) is dom0-owned and empty apart from the `include/` subdirectory and transient `qubes.USB+<port_id>` policy files written by dom0 `qubesd` (`qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:490-547`) during USB device attach.
- Comparison against `r44` (`qubes-core-qrexec/qrexec/policy/parser_compat.py`) shows only docstring edits (`+9/-5` normalized lines); no code or security-relevant changes were made to `parser_compat.py` in `r44`. (`r44` migrated `core3ext.py` from `/etc/qubes-rpc/policy` to `/run/qubes/policy.d/`.)

## Bug-Class Sweep

### a. C memory & integer safety
- **Checked:** `qubes-core-qrexec/qrexec/policy/parser_compat.py:1-221`.
- **Finding:** Clean / not applicable. Pure Python module using only standard-library modules (`abc`, `collections`, `functools`, `logging`, `pathlib`); no C extensions, `ctypes`, `struct`, manual buffer arithmetic, or low-level memory operations.

### b. Shared memory & double-fetch / TOCTOU
- **Checked:**
  - `parser_compat.py:78-99` (`_list_compat_files`): iterates `legacy_path.iterdir()`, checks `filepath.is_file()` (`line 80`), filters suffixes (`line 84`), dotfiles (`line 88`), and character set (`line 92`).
  - `parser_compat.py:64-75` (`_sorted_compat_files`): materializes all yielded filepaths in a `defaultdict(dict)` before yielding any tuple.
  - `parser_compat.py:137-143` (`Compat40Parser.execute`) -> `parser.py:1981-1993` (`AbstractFileLoader.handle_include_service`) -> `parser.py:1942-1963` (`resolve_filepath`): re-checks `resolved_included_path.is_file()` and opens the path.
  - Cross-component writer check: `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:490-547` (`modify_qrexec_policy`) creates a non-dotfile `tempfile.NamedTemporaryFile(prefix=f"/etc/qubes-rpc/policy/qubes.USB+{port_id}", delete=False)` (all random characters in `RPCNAME_ALLOWED_CHARSET`), renames it over `path`, and removes `path` in `finally:`.
- **Finding:** Clean for security under Qubes OS defaults. No Xen grant rings, vchan rings, or X11 SHM are accessed. A concurrent policy reload during USB attach can observe a transient temp file or removed `qubes.USB+<port_id>` file between `_list_compat_files` (`line 80`) and `resolve_filepath` (`parser.py:1954`), causing `PolicySyntaxError` or `FileNotFoundError` (`AccessDenied`). However:
  1. Under Qubes OS defaults, no USB device has a persistent auto-attach assignment, so a compromised `sys-usb` cannot trigger `modify_qrexec_policy` without user action or opt-in auto-attach.
  2. Failure is strictly fail-closed and non-persistent: `PolicyCache.get_policy()` (`qrexec/policy/utils.py:103-107`) keeps `self.outdated = True` when `FilePolicy` raises, so subsequent qrexec requests reload cleanly.
  3. The non-dotfile temp-file origin is `core3ext.py:521` (outside this chunk and replaced in `r44`); silently skipping vanished files in a policy loader would weaken fail-closed semantics (`parser.py:2077-2093` uses the same fail-closed list-then-open pattern).

### c. Path, filename & filesystem safety
- **Checked:**
  - `parser_compat.py:45` (`IGNORED_SUFFIXES = (".rpmsave", ".rpmnew", ".swp")`) and `parser_compat.py:78-99` (`_list_compat_files`): `filepath.is_file()` excludes directories (e.g., `/etc/qubes-rpc/policy/include`), FIFOs, sockets, device nodes, and dangling symlinks; dotfiles and characters outside `RPCNAME_ALLOWED_CHARSET` (`A-Za-z0-9+-._`) are skipped.
  - `parser_compat.py:207-209` (`Compat40Loader.resolve_path`): returns `(self.legacy_path / included_path).resolve()` without asserting containment inside `self.legacy_path`.
  - Caller & writer audit: `PolicyAdmin` (`qrexec/policy/admin.py:168-292`) restricts all RPC writes (`policy.Replace`, `policy.include.Replace`) to `/etc/qubes/policy.d` and `/etc/qubes/policy.d/include` and cannot write to `/etc/qubes-rpc/policy`. `core3ext.py:109,501,739` validates `port_id` via `^[0-9]+-[0-9]+(_[0-9]+)*$` (with `_` -> `.`) and writes only fixed `<frontend> <backend> allow,user=root\n` lines (no `$include:` / `!include`).
  - Edge case: a dom0-created file starting with `+` (e.g., `+foo`) passes `_list_compat_files` (since `+` is in `RPCNAME_ALLOWED_CHARSET`) and parses to `service=""`, `argument="+foo"`, which `validate_service_and_argument` accepts. No untrusted qube can create such a file or issue an empty-service qrexec call.
- **Finding:** Clean. Although `Compat40Loader.resolve_path` (`line 209`) does not enforce directory containment on `$include:` targets, it only reads dom0-owned files under `/etc/qubes-rpc/policy` and is not reachable with guest-controlled include paths (unlike `ValidateParser` in `parser.py`, which was separately audited in tracker `EXP-U17-ver`).

### d. Protocol framing & escaping
- **Checked:**
  - `parser_compat.py:68-70` (`_sorted_compat_files`): delegates filename splitting to `parser.parse_service_and_argument(filepath, no_arg="*")` (`split("+", 1)`).
  - `parser_compat.py:81,85,89,94-96` (`_list_compat_files`): parameterized `logging.info(..., filepath)` and `%r` formatting for `invalid_chars`.
  - `parser_compat.py:186-188` (`Compat40Parser.handle_compat40`): static error string `"!compat-4.0 is not recursive"`.
- **Finding:** Clean. No wire protocol framing, escaping expansion, XML/regex/glob injection, or unparameterized log formatting.

### e. Command & option injection (Shell/C/Python)
- **Checked:** `parser_compat.py:1-221`.
- **Finding:** Clean. No shell execution, `subprocess`, `os.system`, `eval`/`exec`, or environment-variable reads (`QREXEC_*`, `PATH`, `LD_*`).

### f. Policy, authorization & state machine
- **Checked:**
  - `parser_compat.py:48-61` (`_NoArgumentLastKey`) and `parser_compat.py:64-75` (`_sorted_compat_files`): total ordering puts `"*"` strictly after all specific arguments (`"+"`, `"+arg"`), ensuring specific-argument files and their implicit deny rules always precede generic legacy files.
  - `parser_compat.py:137-171` (`Compat40Parser.execute`): for every file with `argument != "*"`, appends synthetic `Rule`s `"@anyvm @anyvm deny"` (`lines 148-159`) and `"@anyvm @adminvm deny"` (`lines 160-171`). Verified against `parser.py:239-244` (`is_dom0`), `parser.py:482-530` (`AdminVM`, `AnyVM`), `parser.py:984-1044` (`Request.__init__`, including `RemoteVM` `requested_source` and `@default` target coercion), and `parser.py:1857-1927` (`collect_targets_for_ask`):
    - Every non-dom0 source (AppVM, DispVM, TemplateVM, RemoteVM, UUID-addressed domain) matches `@anyvm` (`not is_dom0(source)`).
    - Every target (`@default`, `@dispvm`, `@dispvm:<tpl>`, named VM, UUID VM) matches `@anyvm`, while `dom0` / `@adminvm` / `uuid:00000000-0000-0000-0000-000000000000` matches `@adminvm`.
    - Neither `qrexec-daemon`, `RemoteVM` (`type == "RemoteVM"` check), nor `policy.EvalGUI` (`guivm-<remote>` tag check) allows a guest to spoof `source = dom0`.
    - In `collect_targets_for_ask`, both implicit deny rules properly strip targets contributed by lower-priority policy files (`90-default.policy`, etc.).
    - Omitting implicit deny for `argument == "*"` is intentional and documented in `policy.d/35-compat.policy:7-10` and `TC_90_Compat40.test_100_implicit_deny`.
  - `parser_compat.py:173-178` (`handle_rule`, `collect_targets_for_ask`): correctly delegate to `self.master`; verified via grep that `collect_targets_for_ask` (`parser.py:1290`) is the only attribute/method accessed on `rule.policy`.
  - `parser_compat.py:180-188` (`load_policy_file`, `handle_compat40`): fail-closed guards (`RuntimeError` and `PolicySyntaxError`), preventing full-file parsing or recursive `!compat-4.0`.
  - `parser_compat.py:216-221` (`TestCompat40Loader`): MRO (`TestCompat40Loader -> Compat40Loader -> Compat40Parser -> AbstractDirectoryLoader -> StringLoader -> AbstractFileLoader -> AbstractParser`) resolves `resolve_filepath` to `StringLoader.resolve_filepath`; `load_policy_file_service` never calls `handle_include_dir` (rejects `!include-dir` as `"invalid directive"` at `parser.py:1739`), and `TestCompat40Loader` is never called with guest input.
- **Finding:** Clean. Policy ordering, implicit-deny coverage, delegation to `master`, and fail-closed guards hold across all guest-reachable policy evaluation paths.

### g. Network & firewall
- **Checked:** `parser_compat.py:1-221`.
- **Finding:** Clean / not applicable. Module does not configure interfaces, routing, conntrack, DNS, or nftables/iptables rules.

### h. Error paths & resource exhaustion
- **Checked:**
  - `parser_compat.py:78-99`, `137-171`, `201-213`, and callers `parser.py:1981-1993`, `parser.py:2040-2093`, `qrexec/policy/utils.py:103-107`, `qrexec/tools/qrexec_policy_exec.py:397-405`.
  - File descriptors opened during `handle_include_service` are closed deterministically by `with file:` (`parser.py:1989`).
  - Any `PolicySyntaxError` or `OSError` (wrapped as `AccessDenied`) fails closed (`result=deny`) without corrupting `PolicyCache` state (`self.outdated` remains `True`).
  - Cyclic `$include:` directives inside `/etc/qubes-rpc/policy` are not cycle-checked (would hit Python `RecursionError`), matching `FilePolicy`, but require dom0 root/qubes write access to `/etc/qubes-rpc/policy`.
  - Multiple `!compat-4.0` lines in a policy file edited by a delegated `policy.Replace` client re-scan `/etc/qubes-rpc/policy`, but `policy.Replace` is disabled by default and documented as equivalent to dom0 control (`90-admin-policy-default.policy:8-10`).
- **Finding:** Clean. No guest-triggerable resource leak, persistent DoS, or fail-open error path.

### i. Historical QSB & duplicate check
- **Checked:** `/srv/lanes/qubeswave/history.tsv` (636 entries) and `/srv/lanes/qubeswave/ref/tracker/`.
- **QSBs checked:** `QSB-038` (qube name handling in legacy `qubespolicy`), `QSB-087` (log injection), `QSB-089` (C memory corruption in service request handling), `QSB-099` (`policy.RegisterArgument` policy leak), `QSB-118`, `QSB-119`, `QSB-120`. None affect `parser_compat.py` or leave unpatched sibling defects here.
- **Tracker items checked:**
  - `ADV:16-LOW-qrexec-policy-and-daemon-robustness` (`PolicyAdmin` `!`-prefixed temp file in `/etc/qubes/policy.d/` vs `filter_filepaths`, UUID self-target, etc.).
  - `ADV:20-MEDIUM-OPTIN-qrexec-policy-remotevm-guivm-dispvm` (`parser.py` RemoteVM/DispVM handling).
  - `work/EXP-U17-ver/proofs/QubesOS__qubes-core-qrexec__validateparser-include-bounds/` (`ValidateParser.resolve_filepath`/`resolve_dirpath` bounds check in `parser.py`; verified `Compat40Loader.resolve_path` is not exposed to `PolicyAdmin` clients).
  - `verification/adversarial-review/third-pass/h06-proxies-input-usb-result.json` (previously examined and rejected path traversal/injection in `core3ext.py:modify_qrexec_policy`).
  - `QubesOS/qubes-issues#11378` / `QubesOS/qubes-core-qrexec#262` (`policy.RegisterArgument` validation).
- **Cross-repo index checks (`qubesidx.py`):** Checked `similar` hits for `_list_compat_files`, `Compat40Parser.execute`, and `Compat40Loader.resolve_path` as well as semantic queries for directory-loader TOCTOU/resolve_path and legacy policy fallback; all related policy loader functions reside in `parser.py` and `admin.py` (outside this chunk) and were traced as callers/callees.
- **Finding:** Clean. No unpatched QSB regressions or sibling defects in `parser_compat.py`.

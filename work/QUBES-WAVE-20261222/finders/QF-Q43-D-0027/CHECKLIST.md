# Bug-Class Audit Checklist: Q43-D-0027

Target chunk: `qubes-core-qrexec/qrexec/policy/parser.py:1767-2385` (tree `r43`, class `R43D`, 619 lines, 40 functions).
Comparison tree checked: `/srv/lanes/qubeswave/trees/r44/qubes-core-qrexec/qrexec/policy/parser.py` (diff vs `r43` is docstring and line-wrapping edits only; all runtime logic in lines 1767-2385 is identical in `r44`).

## a. C Memory and Integer Safety

- Scope: Pure Python module (`parser.py` uses only stdlib `abc`, `collections`, `enum`, `io`, `itertools`, `logging`, `pathlib`, `string`, `typing`). No C code, C extensions, `ctypes`, `cffi`, or raw buffer/length arithmetic exist in lines 1767-2385.
- Checked container growth and memory allocation: `AbstractPolicy.handle_rule` (`parser.py:1827-1829`) appends every parsed `Rule` into `self.rules` with no cap, whereas `ValidateParser.handle_rule` (`parser.py:2176-2177`) is a no-op `pass`. Combined with uncapped include fan-out (`parser.py:1965-1992, 2018-2024`), this creates a validation-vs-runtime memory asymmetry (tracked in LEAD-04).
- Result: No C memory or integer bugs; unbounded Python rule list growth noted under class h.

## b. Shared Memory and Double-Fetch (TOCTOU)

- Checked `AbstractFileLoader.resolve_filepath` (`parser.py:1952-1963`): performs `resolved_included_path.is_file()` (line 1953) followed by `open(str(resolved_included_path), encoding="utf-8")` (line 1961). Under normal dom0 permissions (`/etc/qubes/policy.d` owned by `root:qubes`, `PolicyAdmin` protected by `flock(LOCK_EX)` in `admin.py:132-141`), an untrusted qube cannot swap files in `policy.d`. However, if `resolve_path` (`parser.py:2095-2101`) resolves outside `policy.d` (LEAD-03), `is_file()` -> `open()` operates on arbitrary paths without `O_NOFOLLOW` or directory FD pinning.
- Checked `AbstractDirectoryLoader.resolve_dirpath` (`parser.py:2009-2016`) -> `load_policy_dir` (`parser.py:2026-2037`): `is_dir()` check followed by `dirpath.iterdir()` and `path.open()`, same trust boundary as above.
- Checked `AbstractFileSystemLoader.load_policy_dirs` (`parser.py:2077-2093`): iterates `[RUNTIME_POLICY_PATH, POLICYPATH]`, builds `final_list`, then opens each file sequentially. When `PolicyAdmin._common_replace` writes `!<name>.policy` in `/etc/qubes/policy.d` (`admin.py:204`, outside this chunk; known `ADV:16`), a concurrent `FilePolicy` reload fails `filter_filepaths` (`parser.py:93-94`).
- Checked `AbstractPolicy.collect_targets_for_ask` (`parser.py:1857-1926`): reads a single snapshot `request.system_info["domains"]` passed by caller (`SystemInfoCache.get_system_info` in `qubes/api/internal.py:111-171`). No shared-memory double-fetch; stale `default_dispvm` or deleted DispVM templates in policy cause `KeyError` (tracked in LEAD-02).
- Result: No guest-controllable shared-memory double-fetch; out-of-bounds `resolve_path` TOCTOU/symlink following is part of LEAD-03.

## c. Path, Filename, and Filesystem Safety

- Checked `AbstractFileSystemLoader.resolve_path` (`parser.py:2095-2101`): computes `(self.policy_path / included_path).resolve()` with NO rejection of absolute `included_path`, `..` segments, or symlinks escaping `self.policy_path`. Reached via `PolicyAdmin._validate` -> `ValidateParser` (`parser.py:2134-2174`, `admin.py:293-301`) on `policy.Replace` and `policy.include.Replace`. Contrast `PolicyAdmin._get_path` (`admin.py:278-291`) and `ToposortMixIn.save_included_path` (`parser.py:2251-2272`), which explicitly intend containment inside `POLICYPATH` and `POLICYPATH/include`. Tracked in LEAD-03 (known `EXP-U17-02`, unfixed in `r43` and `r44`).
- Checked `ValidateParser.resolve_filepath` (`parser.py:2160-2174`): looks up `self.resolve_path(included_path)` in `self.overrides`, then falls back to `super().resolve_filepath()` without checking containment inside `self.policy_path`. Tracked in LEAD-03.
- Checked `ValidateParser.load_policy_dir` (`parser.py:2151-2158`): parses overrides only where `path.parent == dirpath`. An unreferenced `policy.include.Replace` override under `policy_path/include/` is never parsed when saved, which enabled the two-request bypass of the draft patch in `EXP-U17-rev-02`.
- Checked `AbstractDirectoryLoader.load_policy_dir` (`parser.py:2026-2037`) and `AbstractFileSystemLoader.load_policy_dirs` (`parser.py:2077-2093`): both pass directory listings through `filter_filepaths` (`parser.py:67-98`), enforcing `is_file()`, `.policy` suffix, no leading `.`, and `FILENAME_ALLOWED_CHARSET`. Minor inconsistency: `path.open()` at lines 2036, 2088, and 2153 omits explicit `encoding="utf-8"` (unlike `resolve_filepath` line 1961).
- Checked `ToposortMixIn._path_to_key` (`parser.py:2202-2212`) and `ToposortMixIn.save_included_path` (`parser.py:2251-2272`): `include/..` passes the `"/" in key` check (`key.startswith("include/")` and `key.count("/") == 1`), and `ValueError` in `relative_to` falls through silently. Only reachable in `StringPolicy` (`qubes-policy-lint` local CLI and unit tests), which uses in-memory `StringLoader.resolve_filepath` (`parser.py:2327-2347`) and never touches disk.
- Checked sibling outside chunk: `Compat40Loader.resolve_path` (`parser_compat.py:207-209`) has the identical unconstrained `(self.legacy_path / included_path).resolve()` pattern.
- Result: Path-containment defect confirmed at `parser.py:2095-2101` and `2160-2174` (LEAD-03).

## d. Protocol Framing and Escaping

- Checked `AbstractFileLoader.handle_include_service` (`parser.py:1974-1992`): calls `validate_service_and_argument(service, argument, ...)` (`parser.py:1983`) before opening or parsing the service file.
- Checked `AbstractPolicy.collect_targets_for_ask` (`parser.py:1857-1926`): converts `uuid:` and `@dispvm:uuid:` via `uuid_to_name` (`qrexec/utils.py:142-147`). However, `uuid_to_name` leaves `@adminvm` and `@dispvm` unchanged, and `collect_targets_for_ask` only converts `@dispvm` -> `@dispvm:<default_dispvm>` (lines 1899-1905) and `@adminvm` -> `dom0` (lines 1907-1909) AFTER the reversed deny-subtraction loop (lines 1875-1896). Because `WildcardVM.expand()` emits `dom0`, `AdminVM.expand()` emits `@adminvm`, and `AnyVM.expand()` / `WildcardVM.expand()` emit both `@dispvm` and `@dispvm:<tpl>`, token-representation mismatch causes `difference_update` to miss aliases and post-loop expansion to re-add denied targets (LEAD-02).
- Checked error message disclosure in `AbstractFileLoader.resolve_filepath` (`parser.py:1954-1958`), `AbstractDirectoryLoader.resolve_dirpath` (`parser.py:2011-2015`), and `Rule.from_line`/`from_line_service`: `PolicySyntaxError` messages include the resolved filesystem path (`not a file: ...`, `not a directory: ...`) and invalid field tokens from parsed lines, which `qubes_policy_admin.py:52-55` prints directly to stdout of the RPC caller (feeding LEAD-03).
- Result: Alias normalization mismatch confirmed in `collect_targets_for_ask` (LEAD-02); error token reflection feeds LEAD-03.

## e. Command and Option Injection (Shell/C/Python)

- Checked entire chunk `parser.py:1767-2385` for `subprocess`, `os.system`, `popen`, `eval`, `exec`, `pickle`, `importlib`, or env var injection: none present. Only late Python import is `from .parser_compat import Compat40Loader` (`parser.py:2120`) and `TestCompat40Loader` (`parser.py:2382`), both static relative imports.
- Checked downstream command construction fed by chunk outputs: `AbstractPolicy.evaluate` (`parser.py:1831-1842`) -> `Ask.evaluate` (`1272-1340`) -> `collect_targets_for_ask` (`1857-1926`) -> `AskResolution.handle_user_response` (`934-939`) -> `AllowResolution.from_ask_resolution` (`765-777`) -> `qrexec-daemon.c:1264` (`"%s:QUBESRPC %s%s %s", user, ...`). Because `collect_targets_for_ask` does not enforce or exclude targets governed by higher-precedence rules carrying stricter `user=` / `autostart=no` / `target=` options, a fallback `ask` rule can override an earlier rule's `user=` option (e.g., running as `DEFAULT` or `user=root` from the fallback rule instead of `user=unprivileged` from the higher-precedence rule; LEAD-01).
- Result: No shell/command injection; policy `user=`/`autostart=` option override tracked in LEAD-01.

## f. Policy, Authorization, and State Machine

- Checked `AbstractPolicy.evaluate` (`parser.py:1831-1842`) and `find_matching_rule` (`parser.py:1844-1850`): strict first-match order, fail-closed `AccessDenied("no matching rule found")` when no rule matches. Clean.
- Checked `AbstractPolicy.find_rules_for_service` (`parser.py:1852-1855`): yields wildcard (`rule.service is None`) or exact `rule.service == service` rules for `policy.GetFiles`. Clean.
- Checked `AbstractPolicy.collect_targets_for_ask` (`parser.py:1857-1926`):
  1. **LEAD-01 (NEW)**: In the reversed-rules loop (`1875-1896`), non-deny rules with `target=` redirect (`getattr(rule.action, "target", None)`) add the redirected target to `targets` without removing `rule.target`, so targets meant to be redirected (e.g. `vault allow target=quarantine` above `@anyvm ask`) remain directly selectable and executable in `targets_for_ask`. Likewise, higher-precedence rules restricting a target with `user=`, `autostart=no`, or `notify=yes` are ignored by `collect_targets_for_ask` and `AskResolution.handle_user_response` (`934-939`), which applies only the fallback `ask` rule's `user`, `autostart`, and `notify` without re-evaluating policy for the chosen target.
  2. **LEAD-02 (KNOWN/UNFIXED, `ADV:20` / `H02-04`)**: Post-loop expansion of `@dispvm` (`1899-1905`) and `@adminvm` (`1907-1909`) resurrects targets explicitly denied by earlier `@dispvm:<default_dispvm>`, `@dispvm:@tag:<tag>`, `@adminvm`, `dom0`, `@type:AdminVM`, or `uuid:0000...` `deny` rules into `targets_for_ask` (and preserves them if named in `default_target=`).
  3. Checked loopback exclusion (`1911-1915`): removes both `source_name` and `source_uuid` from `targets`. Clean (the UUID loopback bypass in `AllowResolution.execute` at line 786 is outside this chunk).
  4. Checked `internal` VM filtering (`1917-1925`): removes internal VMs and `@dispvm:<internal>` after `@dispvm` expansion. Clean when `unwanted_target_name` exists in `info` (stale `default_dispvm` missing from `info` triggers `KeyError`, noted in LEAD-02).
- Checked `ValidateParser.load_policy_dirs` (`parser.py:2145-2149`): validates only `POLICYPATH` (`/etc/qubes/policy.d`), omitting `RUNTIME_POLICY_PATH` (`/run/qubes/policy.d`). Checked `r43` for writers to `/run/qubes/policy.d`: only perf tests write there; no default runtime policy uses `!include` into `/etc/qubes/policy.d`. Clean under defaults.
- Checked `AbstractFileSystemLoader.load_policy_dirs` (`parser.py:2077-2093`): `RUNTIME_POLICY_PATH` takes precedence over `POLICYPATH` for identical basenames, then merged files sort lexicographically by basename. Clean.
- Result: Two major policy-evaluation defects in `collect_targets_for_ask` (LEAD-01 new, LEAD-02 known/unfixed).

## g. Network and Firewall

- Not applicable: `qubes-core-qrexec/qrexec/policy/parser.py` performs in-process policy file parsing and qrexec authorization in dom0/CLI and contains no network socket, routing, nftables/iptables, DNS, or proxy logic. (Unix sockets `policy.sock`, `policy.EvalSimple`, `policy.EvalGUI` are handled in `qrexec_policy_daemon.py` outside this chunk and were checked only as callers.)
- Result: Clean / not applicable.

## h. Error Paths and Resource Exhaustion

- Checked `AbstractPolicy.collect_targets_for_ask` (`parser.py:1857-1926`) uncaught `KeyError` paths:
  - Line `1882`: `rule_target.expand(system_info=request.system_info)` executes in the `for` header OUTSIDE the `try: ... except KeyError:` block (lines `1885-1892`). A stale `@dispvm:<deleted-vm>` rule in policy hits `DispVMTemplate.expand()` (`parser.py:657`) and raises uncaught `KeyError` (known `ADV:50` / `audit/phase1/qrexec.md` #4, unfixed in `r43` and `r44`).
  - Line `1924`: `info[unwanted_target_name].get("internal", False)` raises uncaught `KeyError` if `source`'s `default_dispvm` is absent from `info` (known `ADV:50`).
  - Lines `1870-1872`: `info[source]["name"]` / `info[source]["uuid"]` raise uncaught `KeyError` if `policy.EvalSimple` (`qrexec_policy_daemon.py:222-270`, where `check_gui=False` does not verify `source in domains`) is called with a non-existent `source` name and hits a wildcard `ask` rule, aborting the daemon handler coroutine with no reply (variant noted under LEAD-02).
  - Note: in `qrexec_policy_exec.handle_request` (`390-416`), only `PolicySyntaxError` and `AccessDenied` are caught, and in `qubes-core-admin/qubes/ext/admin.py:126-131, 177-182`, only `AccessDenied` is caught.
- Checked `AbstractFileLoader.handle_include` (`1965-1972`), `handle_include_service` (`1974-1992`), `AbstractDirectoryLoader.handle_include_dir` (`2018-2024`), and `ValidateParser.resolve_filepath` (`2160-2174`):
  - No cycle detection, no recursion depth limit, and no total-include or rule-count cap in `FilePolicy` or `ValidateParser`.
  - Direct/mutual cycles (`!include <self>`, `!include-dir .`) trigger uncaught `RecursionError` (and hold open file descriptors across recursion frames in `with file:`).
  - Acyclic repeated-include / multi-level include DAGs ("billion laughs") exploit the memory asymmetry between `ValidateParser.handle_rule` (`pass`, O(1) memory, line `2177`) and `AbstractPolicy.handle_rule` (`self.rules.append(rule)`, O(expanded rules) memory, line `1829`), allowing small valid policy updates to exhaust CPU/RAM in `qrexec-policy-daemon` and `qubesd` (`AdminExtension.policy_cache`) on reload (LEAD-04).
- Checked `AbstractFileSystemLoader.__init__` (`parser.py:2069-2075`): wraps `OSError` from `load_policy_dirs` into fail-closed `AccessDenied`; `load_policy_dirs` (`2089-2093`) resets `self.policy_path = None` in `finally`. Clean.
- Checked `ToposortMixIn.toposort` (`2214-2229`) and `ToposortMixIn.dfs` (`2231-2249`): dead/unreachable code containing latent functional bugs (`itertools.chain(values())` yields unhashable `set` objects at line 2223; `self.state[nextnode]` raises `KeyError` at line 2235; `node.filepath` raises `AttributeError` at line 2238; `save_included_path` stores self-edges at line 2272). Unreachable in `r43` (`qrexec_policy_restore.py:73` calls non-existent module-level `parser.toposort`).
- Result: Uncaught `KeyError` paths (LEAD-02) and unbounded recursion / include-DAG DoS (LEAD-04) confirmed.

## i. Historical QSB and Duplicate Check

- Searched `/srv/lanes/qubeswave/history.tsv` (QSBs, advisories, audits, PRs/issues) and `/srv/lanes/qubeswave/ref/tracker/`:
  - Historical QSBs for `qubes-core-qrexec`: QSB-038 (2018, VM name handling), QSB-087 (2022, log injection), QSB-089 (2023, C daemon memory corruption), QSB-099 (2024, `policy.RegisterArgument` debug leak), QSB-118/119/120 (2026, qvm-copy/qvm-open/CTAP). None cover the `parser.py:1767-2385` findings.
  - Prior tracker advisories/audits covering items in this chunk (all still unfixed in `r43` and `r44`):
    - `ADV:20-MEDIUM-OPTIN-qrexec-policy-remotevm-guivm-dispvm.md` (`H02-04`): covers post-loop `@dispvm`/`@adminvm` normalization bypassing `deny` rules in `collect_targets_for_ask` (LEAD-02).
    - `ADV:50-LOW-linux-utils-utf8-unpacker-qrexec-u2f-split-gpg2-and-rpm-oxide.md` & `audit/phase1/qrexec.md` (#4): cover uncaught `KeyError` in `collect_targets_for_ask` for stale `@dispvm:<deleted>` and `default_dispvm` (LEAD-02).
    - `proofs/QubesOS__qubes-core-qrexec__validateparser-include-bounds/README.md` (`EXP-U17-02`) & `work/JUDGE-QUEUE/held/EXP-U17-rev-02-qubes-core-qrexec.md`: cover unbounded `resolve_path` / `ValidateParser` out-of-bounds `!include`/`!include-dir` and direct cycle `RecursionError` (LEAD-03 and direct-cycle part of LEAD-04).
    - `audit/phase1/qrexec.md:147-148`: notes missing include-cycle check at `parser.py:1975-1979` and dead `parser.toposort` call in `qrexec_policy_restore.py:73`.
  - **New findings not in `history.tsv` or `ref/tracker/`**:
    - **LEAD-01**: Redirect-rule (`allow/ask target=X`) bypass and higher-precedence `user=`/`autostart=no`/`notify=yes` override bypass in `AbstractPolicy.collect_targets_for_ask` (`parser.py:1875-1896`) + `AskResolution.handle_user_response` (`parser.py:934-939`).
    - **LEAD-04 (acyclic DAG / memory-asymmetry aspect)**: Acyclic exponential/repeated include-DAG DoS exploiting `ValidateParser.handle_rule` (`pass`, O(1) RAM) vs `AbstractPolicy.handle_rule` (`self.rules.append`, O(N) RAM) against `qrexec-policy-daemon` and `qubesd`.
    - **LEAD-02 (additional `KeyError` vector)**: Uncaught `KeyError` at `parser.py:1870-1872` via `policy.EvalSimple` with a non-existent `source` name hitting a wildcard `ask` rule.
- Cross-repo variant checks performed with `qubesidx.py similar` and `qubesidx.py query` on `r43`/`r44`: checked `Compat40Parser.collect_targets_for_ask` (`parser_compat.py:177-178`, delegates directly to `self.master`), `Compat40Loader.resolve_path` (`parser_compat.py:207-209`, sibling missing containment check on legacy `!include`), `PolicyAdmin._get_path` (`admin.py:277-291`, properly enforces `path.parent != dir_path`), and `AdminExtension.admin_vm_list`/`admin_events` (`qubes-core-admin/qubes/ext/admin.py:112-184`, calls `policy.evaluate` with `JustEvaluateAskResolution` and catches only `AccessDenied`).

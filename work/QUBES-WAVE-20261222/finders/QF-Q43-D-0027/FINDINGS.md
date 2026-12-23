# Findings: Q43-D-0027

Target chunk: `qubes-core-qrexec/qrexec/policy/parser.py:1767-2385` (`r43`, class `R43D`, 40 functions).

## LEAD Q43-D-0027-01 | qubes-core-qrexec/qrexec/policy/parser.py:1875 | AbstractPolicy.collect_targets_for_ask bypasses higher-precedence target= redirects and user=/autostart=no/notify= constraints

- **Trust boundary and call chain:**
  `guest (untrusted AppVM/DispVM) -> target qube (e.g. vault) / dom0 policy enforcement` (and `compromised non-dom0 GuiVM + guest -> higher-trust target qube`).
  Call chain:
  1. Untrusted qube invokes `qrexec-client-vm <non-denied-or-@default-target> <service>` over vchan to dom0 `qrexec-daemon` (`daemon/qrexec-daemon.c:1203-1205`).
  2. `qrexec-daemon` queries `/var/run/qubes/policy.sock` (`qrexec/tools/qrexec_policy_daemon.py:114-127` -> `qrexec/tools/qrexec_policy_exec.py:394`).
  3. `AbstractPolicy.evaluate` (`parser.py:1841-1842`) -> `find_matching_rule` (`parser.py:1844-1850`) matches a lower-precedence fallback `ask` rule (for example default `90-default.policy` `@anyvm @anyvm ask`).
  4. `Ask.evaluate` (`parser.py:1289-1291`) calls `AbstractPolicy.collect_targets_for_ask(request)` (`parser.py:1857-1926`).
  5. `AgentAskResolution.execute` (`qrexec_policy_exec.py:94-114`) sends `targets_for_ask` to GuiVM `policy.Ask`; on `allow:<target>`, `AskResolution.handle_user_response` (`parser.py:934-939`) checks only membership in `self.targets_for_ask` and returns `AllowResolution.from_ask_resolution` (`parser.py:765-777`), which inherits `user`, `autostart`, and `notify` solely from the matched fallback `ask` rule without re-evaluating policy.
  6. `qrexec-daemon.c:1264-1268` executes `user:QUBESRPC ...` with the fallback rule's `user` and `autostart` on the chosen target.

- **Attacker control, vulnerable code, and failure mode:**
  The untrusted caller chooses `intended_target` (for example `@default` or a sibling qube `work`) so `find_matching_rule` skips a higher-precedence target-specific rule and lands on a broader fallback `ask` rule.

  Vulnerable code (`qubes-core-qrexec/qrexec/policy/parser.py:1875-1896`):
  ```python
        # iterate over rules in reversed order to easier handle 'deny'
        # actions - simply remove matching domains from allowed set
        for rule in reversed(self.rules):
            if rule.is_match_but_target(request):
                # getattr() is for Deny, which doesn't have this attribute
                rule_target = (
                    getattr(rule.action, "target", None) or rule.target
                )
                expansion = set()
                for potential_target in rule_target.expand(
                    system_info=request.system_info
                ):
                    try:
                        # The policy agent cannot handle UUIDs (and rightly so,
                        # those are meaningless to humans). Convert them to names.
                        # VM names can be reused, but in practice, this is unlikely
                        # to happen except by user request or DispVM name reuse.
                        # The latter will not happen for a week and so is unlikely
                        # to confuse humans.
                        expansion.add(uuid_to_name(info, potential_target))
                    except KeyError:
                        continue
                if isinstance(rule.action, Action.deny.value):
                    targets.difference_update(expansion)
                else:
                    targets.update(expansion)
  ```

  Two distinct policy-precedence violations occur:
  1. **Target redirect bypass:** When a higher-precedence rule redirects a target (e.g., `qubes.Filecopy * untrusted vault allow target=quarantine` or `qubes.OpenURL * untrusted @tag:sensitive ask target=sandbox`) above a broader fallback `ask` rule (such as default `90-default.policy`), `rule_target` becomes `rule.action.target` (`quarantine` / `sandbox`) and `targets.update(expansion)` adds `quarantine` without subtracting `rule.target` (`vault` / `@tag:sensitive`) that the lower-precedence `ask` rule already added. `vault` remains in `targets_for_ask` and, when chosen, connects directly to `vault` instead of `quarantine`.
  2. **Higher-precedence `user=`, `autostart=no`, and `notify=yes` override bypass:** When a higher-precedence rule restricts a target with stricter options (e.g., `my.Svc * untrusted vault ask user=unprivileged autostart=no notify=yes` or `vault allow user=unprivileged autostart=no`) above a broader `ask` rule with looser options (`user=None`/`DEFAULT` or `user=root`, `autostart=True`, `notify=False`), `collect_targets_for_ask` ignores `rule.action.user`, `rule.action.autostart`, and `rule.action.notify`, leaving `vault` selectable even while halted (`Ask.evaluate:1293-1298` checks only the fallback rule's `autostart`). Approving `vault` executes via `AllowResolution.from_ask_resolution` using the fallback rule's `user`, `autostart`, and `notify` — autostarts a halted `vault`, runs as `DEFAULT` or `root` instead of `unprivileged`, and suppresses notification. In addition, a higher-precedence `@default allow target=vault user=lowpriv` (or `@default allow target=dom0`) rule injects its redirected target into a lower-precedence `@anyvm ask` rule's `targets_for_ask` under the lower rule's options.

- **Preconditions under Qubes OS defaults and unverified assumptions:**
  Default `90-default.policy` ships fallback `@anyvm @anyvm ask` rules for `qubes.Filecopy`, `qubes.OpenURL`, `qubes.OpenInVM`, `qubes.StartApp`, and `qubes.GetImageRGBA`, and `90-default-gui-daemon.policy` ships `qubes.ClipboardPaste * @anyvm @anyvm ask`. Triggering this bug requires an administrator-added higher-precedence rule using `target=` redirection, `user=`, `autostart=no`, or `notify=yes` for a specific target above a broader `ask` rule. Approval of the `ask` prompt is also required (either by the user selecting that target in dom0, or unilaterally by a compromised non-dom0 GuiVM such as `sys-gui` if configured). Static source review only; not run on a live Qubes OS host in this lane.

- **Decisive observation for verification:**
  Construct two policies on `StringPolicy` / `FilePolicy`: (1) `svc * untrusted vault allow target=quarantine` above `svc * untrusted @anyvm ask`, and (2) `svc * untrusted vault ask user=unprivileged autostart=no notify=yes` above `svc * untrusted @anyvm ask` (or `ask user=root`), with `vault` in `power_state="Halted"` and `"Running"`. Evaluate a `Request("svc", "+", "untrusted", "@default", ...)` and observe: in (1), `"vault"` is present in `resolution.targets_for_ask`, and `resolution.handle_user_response(True, "vault").execute()` emits `target=vault` instead of denying or redirecting to `quarantine`; in (2), `"vault"` is present in `resolution.targets_for_ask` even while halted, and `resolution.handle_user_response(True, "vault").execute()` emits `autostart=True` and `user=DEFAULT` (or `user=root`) instead of `autostart=False` / `user=unprivileged`, with `resolution.notify == False`.

- **Duplicate check:**
  **New.** Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`. Prior tracker advisory `ADV:20` (`H02-04`) and `reproducers/H02-01-to-04-qrexec-policy/fuzz_policy_invariants.py` only tested `deny` rules above fallback rules (late `@dispvm`/`@adminvm` expansion), and `ADV:50` covered only `KeyError` on missing templates. Neither `history.tsv` nor `ref/tracker/` reports the redirect-target non-subtraction or `user=`/`autostart=no`/`notify=` bypass via `collect_targets_for_ask` + `handle_user_response`.

- **Comparison tree (`r44`):**
  **Same vulnerable code present in `r44`** at `qubes-core-qrexec/qrexec/policy/parser.py:1890-1959` (diff between `r43` and `r44` is comment wrapping only).

- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r43:qubes-core-qrexec/qrexec/policy/parser.py:AbstractPolicy.collect_targets_for_ask`: checked `Compat40Parser.collect_targets_for_ask` (`parser_compat.py:177-178`, delegates to `self.master`), `Ask.evaluate` (`parser.py:1272-1340`, applies `self.autostart` only from the matched fallback rule at lines 1293-1298), `AllowResolution.from_ask_resolution` (`parser.py:765-777`, propagates `ask_resolution.user`/`autostart`/`rule` without re-evaluating policy).
  - `qubesidx.py query "policy ask target expansion deny bypass @adminvm @dispvm"`: checked `qubes-core-admin/qubes/ext/admin.py:112-184` (`AdminExtension.admin_vm_list` and `admin_events`, which evaluate with `JustEvaluateAskResolution` and treat `AskResolution` as False, so not affected by user-response override).

- **Confidence:**
  `medium` — the code-level policy-precedence bypass is deterministic and directly visible in `parser.py:1875-1896`, `1293-1298`, `934-939`, and `765-777`, but exploitation requires a non-default higher-precedence redirect or `user=`/`autostart=no` rule above an `ask` rule plus prompt approval (or a compromised non-dom0 GuiVM).

---

## LEAD Q43-D-0027-02 | qubes-core-qrexec/qrexec/policy/parser.py:1899 | AbstractPolicy.collect_targets_for_ask post-loop @dispvm/@adminvm expansion resurrects denied targets and misses KeyError guards

- **Trust boundary and call chain:**
  `guest (untrusted AppVM/DispVM) -> explicitly denied DispVM template or dom0` (deny-precedence bypass via ask target collection); also `permitted policy.EvalSimple caller -> qrexec-policy-daemon` (uncaught `KeyError` aborting evaluation coroutine).
  Call chain:
  1. Untrusted qube calls a service with `intended_target=@default` or a non-denied qube -> `qrexec-daemon.c:1203` -> `qrexec_policy_daemon.py:114` -> `qrexec_policy_exec.handle_request` (`394`) -> `AbstractPolicy.evaluate` (`parser.py:1841-1842`) -> `Ask.evaluate` (`parser.py:1290`) -> `AbstractPolicy.collect_targets_for_ask` (`parser.py:1857-1926`).
  2. For the `KeyError` variant on unknown `source`: a qube allowed to invoke `policy.EvalSimple` sends an arbitrary non-existent domain name (`qrexec_policy_daemon.py:217-270`, where `check_gui=False` omits existence check) -> `handle_request` -> `policy.evaluate` -> `Ask.evaluate` -> `collect_targets_for_ask` (`parser.py:1869-1872`).

- **Attacker control, vulnerable code, and failure mode:**
  The calling qube picks `intended_target` to bypass a top-priority `deny` rule (`@dispvm:<default_dispvm> deny`, `@dispvm:@tag:<tag> deny`, `@adminvm deny`, `dom0 deny`, `@type:AdminVM deny`, or `uuid:00000000-0000-0000-0000-000000000000 deny`) and match a fallback `ask` rule (`@anyvm ask`, `* ask`, or `@adminvm ask`).

  Vulnerable code (`qubes-core-qrexec/qrexec/policy/parser.py:1869-1925`):
  ```python
        source = request.source
        if source.startswith("uuid:"):
            source_uuid, source_name = source, info[source]["name"]
        else:
            source_uuid, source_name = "uuid:" + info[source]["uuid"], source

        # iterate over rules in reversed order to easier handle 'deny'
        # actions - simply remove matching domains from allowed set
        for rule in reversed(self.rules):
            if rule.is_match_but_target(request):
                # getattr() is for Deny, which doesn't have this attribute
                rule_target = (
                    getattr(rule.action, "target", None) or rule.target
                )
                expansion = set()
                for potential_target in rule_target.expand(
                    system_info=request.system_info
                ):
                    try:
                        expansion.add(uuid_to_name(info, potential_target))
                    except KeyError:
                        continue
                if isinstance(rule.action, Action.deny.value):
                    targets.difference_update(expansion)
                else:
                    targets.update(expansion)

        # expand default DispVM
        if "@dispvm" in targets:
            targets.remove("@dispvm")
            dispvm = DispVM("@dispvm").get_dispvm_template(
                source, system_info=request.system_info
            )
            if dispvm is not None:
                targets.add(dispvm)

        # expand other keywords
        if "@adminvm" in targets:
            targets.remove("@adminvm")
            targets.add("dom0")
  ```
  And at lines `1917-1925`:
  ```python
        for unwanted_target in targets.copy():
            if unwanted_target.startswith("@dispvm:"):
                unwanted_target_name = unwanted_target[len("@dispvm:") :]
            else:
                unwanted_target_name = unwanted_target
            if info[unwanted_target_name].get("internal", False):
                targets.remove(unwanted_target)
  ```

  What goes wrong:
  1. **Late `@dispvm` expansion bypasses `@dispvm:<default_dispvm>` / `@dispvm:@tag:` deny rules:** `AnyVM.expand()` (`parser.py:521-529`) and `WildcardVM.expand()` (`472-479`) emit both `"@dispvm:<tpl>"` and `"@dispvm"`. An earlier `deny` rule targeting `@dispvm:<default_dispvm>` or `@dispvm:@tag:<tag>` removes `"@dispvm:<default_dispvm>"` but leaves `"@dispvm"` in `targets` (unchanged by `uuid_to_name`). Lines `1899-1905` then expand `"@dispvm"` to `"@dispvm:<default_dispvm>"` and re-insert the denied template into `targets_for_ask` (even keeping it preselected if `default_target=@dispvm` is set). Because `AskResolution.handle_user_response` (`934-939`) never re-evaluates policy, approval connects to the explicitly denied disposable template.
  2. **Late `@adminvm` expansion bypasses `@adminvm` / `dom0` deny rules:** `WildcardVM.expand()` emits `"dom0"`, whereas `AdminVM.expand()` (`487-488`) emits `"@adminvm"` (unchanged by `uuid_to_name`). Thus `@adminvm deny` above `* ask` fails to subtract `"dom0"`, and `dom0 deny` / `@type:AdminVM deny` / `uuid:0000... deny` above `@adminvm ask` fails to subtract `"@adminvm"`, which lines `1907-1909` then expand to `"dom0"`.
  3. **Uncaught `KeyError` crashes:** (a) `rule_target.expand()` at line `1882` runs outside `try/except KeyError`, so any matching rule naming `@dispvm:<deleted-vm>` hits `DispVMTemplate.expand()` (`parser.py:657`) and aborts `collect_targets_for_ask` (breaking all `ask` prompts for that `(service, source)` and crashing `qubesd`'s `AdminExtension` callers that catch only `AccessDenied`); (b) line `1924` raises `KeyError` if `source`'s `default_dispvm` is missing from `info`; (c) lines `1870-1872` raise `KeyError` if `policy.EvalSimple` is called with a non-existent `source` name matching a wildcard `ask` rule, terminating the `qrexec-policy-daemon` handler coroutine without writing a response.

- **Preconditions under Qubes OS defaults and unverified assumptions:**
  Requires an administrator-configured deny rule (`@dispvm:<default_dispvm> deny`, `@dispvm:@tag:<tag> deny`, `@adminvm deny`, or `dom0 deny`) above a fallback `ask` rule (such as default `90-default.policy` `qubes.Filecopy`/`OpenURL`/`OpenInVM`/`StartApp * @anyvm @anyvm ask`), plus user or non-dom0 GuiVM approval. For the `KeyError` variants: requires a stale `@dispvm:<deleted>` rule in policy, a stale `default_dispvm`, or a qube granted `policy.EvalSimple`.

- **Decisive observation for verification:**
  Evaluate `qubes.Filecopy * untrusted @dispvm:default-dvm deny` above `qubes.Filecopy * @anyvm @anyvm ask` (with `untrusted.default_dispvm == "default-dvm"`) for `intended_target="@default"`, and `svc * untrusted @adminvm deny` above `svc * untrusted * ask` for `intended_target="@default"`. Confirm `"@dispvm:default-dvm"` and `"dom0"` appear in `targets_for_ask` and are accepted by `handle_user_response` returning `result=allow`. Also verify that calling `collect_targets_for_ask` with an unknown `source` string (as reachable via `policy.EvalSimple`) or a policy rule targeting `@dispvm:nonexistent` raises an uncaught `KeyError`.

- **Duplicate check:**
  **Already reported in tracker (unfixed upstream in `r43` and `r44`), with one new `KeyError` vector.**
  - Post-loop `@dispvm`/`@adminvm` deny bypass is already reported in `/srv/lanes/qubeswave/ref/tracker/advisories/02-outside-threat-model-worth-fixing/20-MEDIUM-OPTIN-qrexec-policy-remotevm-guivm-dispvm.md` (`H02-04`) and `history.tsv` (`ADV:20`).
  - Stale `@dispvm:<deleted>` and `default_dispvm` `KeyError`s are already reported in `advisories/02-outside-threat-model-worth-fixing/50-LOW-linux-utils-utf8-unpacker-qrexec-u2f-split-gpg2-and-rpm-oxide.md` (`ADV:50`) and `audit/phase1/qrexec.md` (#4).
  - The unknown-`source` `KeyError` at lines `1870-1872` via `policy.EvalSimple` (`qrexec_policy_daemon.py:222-270`) is not noted in `history.tsv` or `ref/tracker/`.

- **Comparison tree (`r44`):**
  **Same vulnerable code present in `r44`** at `qubes-core-qrexec/qrexec/policy/parser.py:1902-1958`.

- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r43:qubes-core-qrexec/qrexec/policy/parser.py:AbstractPolicy.collect_targets_for_ask`: checked `Compat40Parser.collect_targets_for_ask` (`parser_compat.py:177-178`, delegates to `self.master`), `WildcardVM.expand` (`parser.py:472-479`), `AdminVM.expand` (`487-488`), `AnyVM.expand` (`521-529`), `DispVM.expand` (`604-605`), `DispVMTemplate.expand` (`653-658`).
  - `qubesidx.py query "policy ask target expansion deny bypass @adminvm @dispvm"`: checked `qubes-core-admin/qubes/ext/admin.py:112-184` (`admin_vm_list` and `admin_events` call `policy.evaluate` and only catch `AccessDenied`, so an uncaught `KeyError` from `collect_targets_for_ask` propagates into `qubesd` if an `admin.*` rule uses `ask`).

- **Confidence:**
  `high` — exact mechanics verified directly in `r43`/`r44` source and corroborated by prior live reproduction in tracker `ADV:20`.

---

## LEAD Q43-D-0027-03 | qubes-core-qrexec/qrexec/policy/parser.py:2095 | AbstractFileSystemLoader.resolve_path and ValidateParser.resolve_filepath allow out-of-bounds !include* file probing and token leakage via PolicyAdmin

- **Trust boundary and call chain:**
  `delegated policy-admin qube (granted policy.Replace or policy.include.Replace) -> dom0 filesystem (user:qubes confidentiality & availability)`.
  Call chain:
  1. Authorized qube invokes `policy.Replace +<file>` or `policy.include.Replace +<name>` -> `/etc/qubes-rpc/policy.*` -> `/usr/bin/qubes-policy-admin` (`qrexec/tools/qubes_policy_admin.py:48-55`, runs in dom0 as `user:qubes`).
  2. `PolicyAdmin.handle_request` -> `_common_replace` (`qrexec/policy/admin.py:201-202`) -> `_validate` (`admin.py:293-301`) instantiates `ValidateParser(policy_path=self.policy_path, overrides={path: content})`.
  3. `ValidateParser` parses submitted `!include`, `!include-service`, or `!include-dir` directives -> `AbstractFileLoader.resolve_filepath` (`parser.py:1952-1963`) / `AbstractDirectoryLoader.resolve_dirpath` (`2009-2016`) / `ValidateParser.resolve_filepath` (`2160-2174`) -> `AbstractFileSystemLoader.resolve_path` (`2095-2101`).
  4. On `PolicySyntaxError`, `PolicyAdmin._validate` wraps the exception in `PolicyAdminException` (`admin.py:298-300`), and `qubes_policy_admin.py:55` prints the error message directly to stdout back to the calling qube.

- **Attacker control, vulnerable code, and failure mode:**
  A caller with `policy.Replace` or even a restricted single-file / service-scoped `policy.include.Replace` controls the `included_path` operand of `!include`, `!include-service`, and `!include-dir` directives.

  Vulnerable code (`qubes-core-qrexec/qrexec/policy/parser.py:2095-2101` and `2160-2174`):
  ```python
    def resolve_path(
        self, included_path: pathlib.PurePosixPath
    ) -> pathlib.Path:
        assert (
            self.policy_path is not None
        ), "Tried to resolve a path when not loading policy"
        return (self.policy_path / included_path).resolve()
  ```
  ```python
    def resolve_filepath(
        self, included_path: pathlib.PurePosixPath, *, filepath, lineno
    ) -> Tuple[TextIO, pathlib.PurePath]:
        path = self.resolve_path(included_path)
        if path in self.overrides:
            if self.overrides[path] is None:
                raise exc.PolicySyntaxError(
                    filepath,
                    lineno,
                    "including a file that will be removed: {}".format(path),
                )
            return io.StringIO(self.overrides[path]), path
        return super().resolve_filepath(
            included_path, filepath=filepath, lineno=lineno
        )
  ```

  In Python `pathlib`, `self.policy_path / included_path` replaces `self.policy_path` entirely when `included_path` is absolute (e.g. `/var/lib/qubes/qubes.xml`, `/home/user/...`), and `.resolve()` resolves `..` traversal and symlinks outside `self.policy_path` without verifying containment. Neither `AbstractFileSystemLoader.resolve_path` nor `ValidateParser.resolve_filepath` enforces that the resolved path stays inside `self.policy_path` (unlike `PolicyAdmin._get_path` at `admin.py:286-290` and `ToposortMixIn.save_included_path` at `parser.py:2260-2270`). Consequently:
  1. `resolve_filepath` (`1953-1961`) and `resolve_dirpath` (`2010-2015`) act as arbitrary dom0 file/directory existence oracles (`not a file: <resolved>` / `not a directory: <resolved>`).
  2. Any UTF-8 file readable by dom0 `user:qubes` (including `/home/user/*`, `/var/lib/qubes/qubes.xml`, `/etc/*`) is opened and parsed by `load_policy_file` / `load_policy_file_service`, reflecting first-line tokens verbatim in `PolicySyntaxError` messages (`service {!r} contains invalid characters`, `invalid action: {}`, etc.) back to the calling qube.
  3. Opening binary or large files triggers uncaught `UnicodeDecodeError` (`Internal error`, exit 2) or large reads while holding `PolicyAdmin._lock()`. Note also that `ValidateParser.load_policy_dir` (`2151-2158`) does not validate unreferenced `policy_path/include/` files when uploaded alone, so any containment fix must cover all files loaded during validation, not only direct override lines.

- **Preconditions under Qubes OS defaults and unverified assumptions:**
  Not reachable under default Qubes OS 4.3.2 or stock `sys-gui*` configurations: `90-admin-policy-default.policy` delegates `policy.Replace` and `policy.include.Replace` through `include/admin-policy-rwx`, which ships empty (deny-by-default) and explicitly warns that granting policy write access effectively grants full system control. This crosses a real trust boundary only if an administrator grants a restricted qube single-file `policy.Replace +<file>` or service-scoped `policy.include.Replace +<name>` (for a non-privileged service included via `!include-service`).

- **Decisive observation for verification:**
  Run `PolicyAdmin(policy_path).handle_request("policy.include.Replace", "<inc>", b"any\n!include /etc/fstab\n")` (where `<inc>` is referenced by an existing `.policy` file) and `!include-dir /tmp` via `policy.Replace`. Observe that `ValidateParser` opens `/etc/fstab` and reflects parsed tokens in `PolicyAdminException`, and accepts `!include-dir /tmp` (exiting 0 if `/tmp` has no invalid `.policy` filenames), rather than rejecting any path outside `policy_path` before opening.

- **Duplicate check:**
  **Already reported in tracker (`EXP-U17-02`, unfixed upstream in `r43` and `r44`).** Documented in `/srv/lanes/qubeswave/ref/tracker/proofs/QubesOS__qubes-core-qrexec__validateparser-include-bounds/README.md` and `work/JUDGE-QUEUE/held/EXP-U17-rev-02-qubes-core-qrexec.md` (classified `[bug:low]` defense-in-depth hardening and held without upstream PR).

- **Comparison tree (`r44`):**
  **Same vulnerable code present in `r44`** at `qubes-core-qrexec/qrexec/policy/parser.py:2129-2135` and `2197-2211`.

- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r43:qubes-core-qrexec/qrexec/policy/parser.py:AbstractFileSystemLoader.resolve_path`: found exact sibling `Compat40Loader.resolve_path` (`qubes-core-qrexec/qrexec/policy/parser_compat.py:207-209`: `return (self.legacy_path / included_path).resolve()`), also lacking containment checks; checked `PolicyAdmin._get_path` (`admin.py:277-291`, properly checks `path.parent != dir_path`); checked `StringLoader.resolve_filepath` (`parser.py:2327-2347`, pure in-memory dict lookup, safe).
  - `qubesidx.py query "policy include path resolve traversal directory containment"`: checked `qubes-core-admin/qubes/storage/__init__.py:search_pool_containing_dir` (dom0-only storage pool lookup, unrelated) and `qrexec/policy/admin.py` (proper `_get_path` check).

- **Confidence:**
  `low` (for default-Qubes security impact) / `high` (for code behavior) — verified live in prior tracker proof, but requires non-default delegation of `policy.Replace` / `policy.include.Replace` to a lower-trust qube.

---

## LEAD Q43-D-0027-04 | qubes-core-qrexec/qrexec/policy/parser.py:1965 | Unbounded !include/!include-service/!include-dir recursion and acyclic include-DAG memory-asymmetry DoS in FilePolicy and ValidateParser

- **Trust boundary and call chain:**
  `delegated policy-admin qube (granted policy.Replace or policy.include.Replace) -> dom0 qubes-policy-admin, qrexec-policy-daemon, and qubesd availability (persistent CPU/FD/RAM exhaustion)`.
  Call chain:
  1. Delegated qube invokes `policy.Replace` or `policy.include.Replace` -> `PolicyAdmin._common_replace` (`admin.py:202`) -> `_validate` (`admin.py:295`) -> `ValidateParser` -> `AbstractFileLoader.handle_include` (`parser.py:1965-1972`), `handle_include_service` (`1974-1992`), `AbstractDirectoryLoader.handle_include_dir` (`2018-2024`), `ValidateParser.resolve_filepath` (`2160-2174`).
  2. For acyclic repeated-include or multi-level include DAGs accepted by `ValidateParser`, `PolicyAdmin._common_replace` commits the file (`admin.py:213`), triggering `PolicyWatcher` in `qrexec-policy-daemon` (`qrexec/policy/utils.py:101-103`) and `qubesd` (`qubes-core-admin/qubes/ext/admin.py:59,112,162`), both of which instantiate `FilePolicy` -> `AbstractPolicy.handle_rule` (`parser.py:1827-1829`).

- **Attacker control, vulnerable code, and failure mode:**
  A caller with `policy.Replace` or `policy.include.Replace` controls the include directives inside one or more policy/include files.

  Vulnerable code (`qubes-core-qrexec/qrexec/policy/parser.py:1965-1992`, `2018-2024`, `2176-2177`, and `1827-1829`):
  ```python
    def handle_include(
        self, included_path: pathlib.PurePosixPath, *, filepath, lineno
    ):
        file, resolved_included_path = self.resolve_filepath(
            included_path, filepath=filepath, lineno=lineno
        )
        with file:
            self.load_policy_file(file, resolved_included_path)

    def handle_include_service(
        self,
        service,
        argument,
        included_path: pathlib.PurePosixPath,
        *,
        filepath,
        lineno,
    ):
        service, argument = validate_service_and_argument(
            service, argument, filepath=filepath, lineno=lineno
        )
        file, resolved_included_path = self.resolve_filepath(
            included_path, filepath=filepath, lineno=lineno
        )
        with file:
            self.load_policy_file_service(
                service, argument, file, resolved_included_path
            )
  ```
  ```python
    def handle_include_dir(
        self, included_path: pathlib.PurePosixPath, *, filepath, lineno
    ):
        resolved_included_path = self.resolve_dirpath(
            included_path, filepath=filepath, lineno=lineno
        )
        self.load_policy_dir(resolved_included_path)
  ```
  ```python
    # ValidateParser.handle_rule (lines 2176-2177):
    def handle_rule(self, rule, *, filepath, lineno):
        pass

    # AbstractPolicy.handle_rule (lines 1827-1829):
    def handle_rule(self, rule, *, filepath, lineno):
        # pylint: disable=unused-argument
        self.rules.append(rule)
  ```

  Neither `FilePolicy` nor `ValidateParser` tracks active include frames, enforces a recursion depth limit, or caps total included files / expanded rules (only `StringPolicy` inherits `ToposortMixIn`, whose cycle check is in unreachable `dfs()` anyway). Two failure modes result:
  1. **Direct/mutual cycle crash & FD exhaustion:** `!include <self>`, `!include-dir .`, or mutual `!include` between two files recurses indefinitely while keeping every parent file descriptor open inside `with file:` (`1971`, `1989`) until `RecursionError` or `EMFILE`. `PolicyAdmin._validate` catches only `PolicySyntaxError` (`admin.py:298`), and `AbstractFileSystemLoader.__init__` catches only `OSError` (`parser.py:2071`), so `RecursionError` escapes unhandled.
  2. **Acyclic exponential/repeated include-DAG memory-asymmetry DoS ("billion laughs"):** Even with zero cycles and all paths strictly under `/etc/qubes/policy.d/include`, repeated `!include` lines (either a single file repeating `!include 90-admin-default.policy` thousands of times, or a shallow multi-file DAG where each level includes the next level multiple times) expand into millions of rule parses. Because `ValidateParser.handle_rule` (`2177`) is a no-op `pass` (O(1) memory), a payload that expands to millions of rules can pass `ValidateParser` in bounded memory and be written to `/etc/qubes/policy.d/`, after which `FilePolicy` in `qrexec-policy-daemon` and `qubesd` retains every expanded `Rule` in `self.rules` (`1829`), exhausting dom0 RAM/CPU on every reload and stalling inter-qube qrexec and Admin API calls.

- **Preconditions under Qubes OS defaults and unverified assumptions:**
  Not reachable by unprivileged AppVMs under default Qubes OS 4.3.2 (`include/admin-policy-rwx` is empty by default). Becomes cross-boundary only when `policy.Replace` or `policy.include.Replace` is delegated to a lower-trust management/GUI qube (including a single service-scoped include file, which can repeat `!include` of existing files). Static analysis only; peak memory multiplier was not measured live.

- **Decisive observation for verification:**
  (1) Pass a self-including file or `!include-dir .` to `ValidateParser` and observe an uncaught `RecursionError` rather than `PolicySyntaxError`. (2) Create a small acyclic 2- or 3-level include fan-out inside a temporary policy directory (e.g. a policy file including `include/a` N times where `include/a` contains M rules, or a 3-level fan-out), observe `ValidateParser` succeeding with O(1) retained rules while `FilePolicy` allocates `N * M` (or exponential) `Rule` objects in `policy.rules` with no cap.

- **Duplicate check:**
  **Partially known (direct cycle noted; acyclic DAG / `ValidateParser`-vs-`FilePolicy` memory asymmetry is new).**
  - Direct include cycle `RecursionError` was briefly noted in `/srv/lanes/qubeswave/ref/tracker/audit/phase1/qrexec.md:147` and `work/JUDGE-QUEUE/held/EXP-U17-rev-02-qubes-core-qrexec.md` (cases D and E).
  - Neither `history.tsv` nor `ref/tracker/` notes acyclic repeated/exponential include-DAG expansion or the `ValidateParser.handle_rule` (`pass`) vs `FilePolicy.handle_rule` (`append`) memory asymmetry affecting both `qrexec-policy-daemon` and `qubesd`.

- **Comparison tree (`r44`):**
  **Same vulnerable code present in `r44`** at `qubes-core-qrexec/qrexec/policy/parser.py:1998-2025`, `2051-2057`, `2197-2214`, and `1860-1862`.

- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r43:qubes-core-qrexec/qrexec/policy/parser.py:AbstractFileLoader.handle_include`: checked `AbstractDirectoryLoader.handle_include_dir` (`parser.py:2018-2024`, same missing guard), `AbstractFileLoader.handle_include_service` (`1974-1992`, same missing guard), `Compat40Parser.execute` (`parser_compat.py:137-170`, calls `handle_include_service` which inherits the same lack of cycle/fan-out limits on legacy `$include:` directives).
  - `qubesidx.py query "recursive include policy file cycle depth limit"`: checked `ToposortMixIn.handle_include`/`handle_include_service` (`parser.py:2274-2304`, only used in `StringPolicy`, does not detect cycles during load either) and `PolicyClient.policy_include_replace` (`admin_client.py`, client side only).

- **Confidence:**
  `low` (for default-Qubes security impact) / `high` (for code behavior) — requires non-default delegation of `policy.Replace` or `policy.include.Replace`; defense-in-depth hardening against delegated-admin DoS and accidental policy lockout.

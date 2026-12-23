# Findings: Q44-G-0046

Chunk: `qubes-core-qrexec/qrexec/policy/parser.py:1788-2429` (`r44`).

## LEAD Q44-G-0046-01 | qubes-core-qrexec/qrexec/policy/parser.py:2129 | Unconfined !include/!include-service/!include-dir path resolution in ValidateParser and FilePolicy leaks arbitrary dom0 files

- **Trust boundary & call chain:**
  `restricted AdminVM / delegated policy-management qube -> dom0` (`qubes-policy-admin`, executed as `root` in dom0 via `/etc/qubes-rpc/policy.Replace` or `/etc/qubes-rpc/policy.include.Replace`).
  Call chain:
  1. `qrexec/tools/qubes_policy_admin.py:55` (`PolicyAdmin.handle_request`)
  2. `qrexec/policy/admin.py:139` -> `policy_replace` (`admin.py:222`) or `policy_include_replace` (`admin.py:227`) -> `_common_replace` (`admin.py:237`) -> `_validate` (`admin.py:327`)
  3. `qrexec/policy/parser.py:2180` (`ValidateParser.__init__`) -> `2104` (`AbstractFileSystemLoader.__init__`) -> `2186` (`ValidateParser.load_policy_dirs`) -> `2195` (`ValidateParser.load_policy_dir`)
  4. `qrexec/policy/parser.py:1691` (`!include` -> `AbstractFileLoader.handle_include` `2001`), `1704` (`!include-dir` -> `AbstractDirectoryLoader.handle_include_dir` `2054`), `1717` / `1766` (`!include-service` or nested `!include` inside `policy.include.Replace` -> `AbstractFileLoader.handle_include_service` `2019`)
  5. `qrexec/policy/parser.py:2200, 2209` (`ValidateParser.resolve_filepath`) or `2040` (`AbstractDirectoryLoader.resolve_dirpath`) -> `2135` (`AbstractFileSystemLoader.resolve_path`) -> `1986, 1994` (`AbstractFileLoader.resolve_filepath`)
  6. Parse error returns verbatim via `PolicyAdmin._validate` (`admin.py:330`) -> `qubes_policy_admin.py:57-62` to the calling qube on qrexec stderr.

- **Attacker-controlled input, vulnerable code, and defect:**
  The caller controls the policy payload sent to `policy.Replace+<file>` or `policy.include.Replace+<file>`, including the `included_path` argument of `!include`, `!include-service`, and `!include-dir` directives (and nested `!include` / `$include:` inside a service-include file).

  ```python
  # qubes-core-qrexec/qrexec/policy/parser.py:2129-2135
      def resolve_path(
          self, included_path: pathlib.PurePosixPath
      ) -> pathlib.Path:
          assert (
              self.policy_path is not None
          ), "Tried to resolve a path when not loading policy"
          return (self.policy_path / included_path).resolve()

  # qubes-core-qrexec/qrexec/policy/parser.py:1975-1996
      def resolve_filepath(
          self, included_path: pathlib.PurePosixPath, *, filepath, lineno
      ) -> Tuple[TextIO, pathlib.PurePath]:
          resolved_included_path: pathlib.Path = self.resolve_path(included_path)
          if not resolved_included_path.is_file():
              raise exc.PolicySyntaxError(
                  filepath,
                  lineno,
                  "not a file: {}".format(resolved_included_path),
              )
          # pylint: disable=consider-using-with
          return (
              open(str(resolved_included_path), encoding="utf-8"),
              pathlib.PurePath(resolved_included_path),
          )

  # qubes-core-qrexec/qrexec/policy/parser.py:2031-2049
      def resolve_dirpath(
          self, included_path: pathlib.PurePosixPath, *, filepath, lineno
      ) -> pathlib.Path:
          resolved_included_path = self.resolve_path(included_path)
          if not resolved_included_path.is_dir():
              raise exc.PolicySyntaxError(
                  filepath,
                  lineno,
                  "not a directory: {}".format(resolved_included_path),
              )
          return resolved_included_path

  # qubes-core-qrexec/qrexec/policy/parser.py:2197-2211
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

  Although `PolicyAdmin._get_path()` (`admin.py:307-320`) confines the replaced filename strictly inside `self.policy_path` or `self.policy_path / "include"` and `ToposortMixIn.save_included_path()` (`parser.py:2292-2313`) documents that the Policy API only allows paths inside `POLICYPATH` and `POLICYPATH/include`, `AbstractFileSystemLoader.resolve_path()` performs `(self.policy_path / included_path).resolve()` with no containment check. In Python `pathlib`, any absolute `included_path` (e.g. `/etc/shadow`, `/var/lib/qubes/qubes.xml`, `/etc/qubes/policy.d/30-user.policy`) discards `self.policy_path`, and relative `..` segments or symlinks escape `self.policy_path`.

  During RPC validation as `root` in dom0 (even though the invalid replacement is never written to disk):
  1. **Root-level file/directory/symlink existence oracle:** `resolve_filepath` and `resolve_dirpath` embed `resolved_included_path` verbatim in `PolicySyntaxError` (`not a file: <resolved_path>` / `not a directory: <resolved_path>`), returned to the caller on stderr (`qubes_policy_admin.py:61`). Non-UTF-8 files raise `UnicodeDecodeError` (exit 2), distinguishing binary files from UTF-8 text files and missing paths.
  2. **Root-owned file token disclosure:** For any existing UTF-8 file in dom0, `load_policy_file` / `load_policy_file_service` skips blank and `#`-prefixed lines and parses the first non-comment line. Under `!include`, if the line has >= 5 whitespace-separated fields, `validate_service_and_argument` (`parser.py:163-190`) reflects token 1 or token 2 verbatim in `PolicySyntaxError`. Under `!include-service` or nested `!include` inside `policy.include.Replace` (`load_policy_file_service`, `parser.py:1753-1755`), `$` is rewritten to `@` and `,` to space; any first non-comment line with >= 3 whitespace/comma tokens reflects token 1/2 (if starting with `@`/`$`, via `VMToken.__new__` at `326`) or token 3 (via `invalid action: <token3>` at `1433`) verbatim in `PolicySyntaxError`. Thus even a restricted AdminVM limited solely to `policy.include.Replace+<single-service-file>` (with no `policy.Get` access and unable to write rules for other services) can probe arbitrary root-owned dom0 paths and leak tokens from other policy files (such as `30-user.policy`) or dom0 configuration files.
  3. **Out-of-tree directory inclusion:** An authorized `policy.Replace` caller can commit `!include-dir /arbitrary/dir` for an empty or valid directory outside `/etc/qubes/policy.d`, which `PolicyCache` (`qrexec/policy/utils.py:76-92`) does not watch via inotify.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  Not reachable on an unmodified default Qubes OS installation where `/etc/qubes/policy.d/include/admin-policy-rwx` is empty and no qube has `policy.Replace` or `policy.include.Replace`. Reachable in opt-in restricted AdminVM or delegated policy-management setups (a supported use case referenced in `qubes_policy_editor.py:73`) where a qube is granted `policy.include.Replace+<single-service-include>` (for a file included via `!include-service <non-dom0-service> * include/<name>`) or `policy.Replace+<low-priority-file>` below `90-default.policy` / `90-admin-default.policy`. (Callers with unrestricted `policy.Replace *` are already warned in `90-admin-policy-default.policy` to be dom0-equivalent.) Note: whether `qubes-policy-admin` runs under `root` in a specific custom rule depends on no `user=` restriction being set in the rule granting `policy.*.Replace`.

- **Decisive observation for verification:**
  Invoke `PolicyAdmin(policy_dir).handle_request("policy.Replace", "95-test", b"any\n!include /path/to/secret\n")` (and `policy.include.Replace` on an include file referenced by `!include-service foo.Bar * include/foo`) with a temp file outside `policy_dir` containing a 5-token (or 3-token) secret line, and observe `PolicyAdminSyntaxException` carrying either `not a file: <resolved_path>` (for nonexistent/symlink targets) or verbatim secret tokens from the out-of-tree file in the error string. After fixing `ValidateParser` (and/or `AbstractFileSystemLoader.resolve_path` for `PolicyAdmin`) to reject paths whose resolved target is outside `self.policy_path`, the call must fail with a confinement error before calling `is_file()`/`is_dir()`/`open()`.

- **Duplicate check:**
  **New.** Absent from `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` (0 matches for `ValidateParser`, `resolve_path`, `policy.Replace`, or `!include` path traversal across all advisories and docs).

- **`r43` parity:**
  **Present in `r43`** with identical code at `/srv/lanes/qubeswave/trees/r43/qubes-core-qrexec/qrexec/policy/parser.py:1942-1963` (`AbstractFileLoader.resolve_filepath`), `1998-2016` (`AbstractDirectoryLoader.resolve_dirpath`), `2095-2101` (`AbstractFileSystemLoader.resolve_path`), and `2160-2174` (`ValidateParser.resolve_filepath`).

- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-core-qrexec/qrexec/policy/parser.py:AbstractFileSystemLoader.resolve_path` and `qubesidx.py query --tree r44 "pathlib resolve parent directory check path traversal"` identified:
    - **Variant present:** `qubes-core-qrexec/qrexec/policy/parser_compat.py:193-195` (`Compat40Loader.resolve_path`) uses the identical unconfined `(self.legacy_path / included_path).resolve()` for legacy `!compat-4.0` `$include:` directives (not writable via `PolicyAdmin`, but unconfined on disk).
    - **Checked clean:** `qubes-core-qrexec/qrexec/policy/admin.py:309-323` (`PolicyAdmin._get_path` properly enforces `^[a-z0-9_-]+$` and `path.parent != dir_path`); `qubes-core-admin/qubes/ext/custom_persist.py:57-60` (validates guest-side persistence paths with `os.path.isabs`); `qubes-core-admin/qubes/storage/kernels.py:238-243` (dom0-internal kernel directory existence check); `qubes-core-qrexec/qrexec/policy/parser.py:2370-2391` (`StringLoader.resolve_filepath`, in-memory dict only).

- **Confidence:**
  `medium` — the unconfined path resolution and verbatim error reflection are 100% confirmed in source on both `r44` and `r43`, and rated `medium` because reaching it requires opt-in delegation of `policy.Replace+<file>` or `policy.include.Replace+<file>` to a restricted AdminVM (not enabled in default `include/admin-policy-rwx`).

---

## LEAD Q44-G-0046-02 | qubes-core-qrexec/qrexec/policy/parser.py:1998 | Missing include cycle, depth, and expansion limits allow RecursionError crashes and exponential DAG include-bomb DoS on dom0 qrexec-policy-daemon

- **Trust boundary & call chain:**
  `restricted AdminVM / delegated policy-management qube -> dom0` (`qubes-policy-admin` validation and dom0 `qrexec-policy-daemon`, which runs as `root` and serves all inter-qube qrexec calls system-wide).
  Call chain:
  1. `qrexec/tools/qubes_policy_admin.py:55` -> `PolicyAdmin._common_replace` (`admin.py:237`) -> `PolicyAdmin._validate` (`admin.py:327`) -> `ValidateParser` (`parser.py:2164`)
  2. `AbstractParser.load_policy_file` (`1691`, `1704`, `1717`) / `load_policy_file_service` (`1766`) -> `AbstractFileLoader.handle_include` (`1998-2005`), `AbstractFileLoader.handle_include_service` (`2007-2025`), or `AbstractDirectoryLoader.handle_include_dir` (`2051-2057`) -> `ValidateParser.resolve_filepath` (`2197-2211`) / `ValidateParser.load_policy_dir` (`2188-2195`)
  3. On accepted writes, `PolicyWatcher` (`qrexec/policy/utils.py:113-126`) marks `PolicyCache.outdated = True`, and the next qrexec request in `qrexec-policy-daemon` (`qrexec_policy_exec.py:324`) calls `PolicyCache.get_policy()` (`utils.py:102`) -> `FilePolicy()` -> same `handle_include` / `handle_include_service` / `handle_include_dir`, storing every expanded rule via `AbstractPolicy.handle_rule` (`parser.py:1862`).

- **Attacker-controlled input, vulnerable code, and defect:**
  The caller controls the contents of one or more policy/include files submitted via `policy.Replace` / `policy.include.Replace`.

  ```python
  # qubes-core-qrexec/qrexec/policy/parser.py:1998-2025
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

  # qubes-core-qrexec/qrexec/policy/parser.py:2051-2057
      def handle_include_dir(
          self, included_path: pathlib.PurePosixPath, *, filepath, lineno
      ):
          resolved_included_path = self.resolve_dirpath(
              included_path, filepath=filepath, lineno=lineno
          )
          self.load_policy_dir(resolved_included_path)

  # qubes-core-qrexec/qrexec/policy/parser.py:2213-2214
      def handle_rule(self, rule, *, filepath, lineno):
          pass
  ```

  Despite `doc/multifile-policy.markdown:94` anticipating an include-depth limit, `AbstractFileLoader` and `AbstractDirectoryLoader` track neither active include frames, recursion depth, nor total expanded includes/rules:
  1. **Uncaught `RecursionError` on cycles:** Including the current file (`!include 30-user.policy`, `!include include/foo` inside `include/foo`), a mutual cycle, or `!include-dir .` recurses without bound (`ValidateParser.resolve_filepath` returns a fresh `io.StringIO` on each hit) until Python raises `RecursionError`. `PolicyAdmin._validate` catches only `PolicySyntaxError`, so `qubes-policy-admin` crashes with an opaque exit-2 internal error.
  2. **Validation-vs-daemon memory asymmetry (exponential DAG include bomb):** An acyclic DAG of repeated includes across a small set of valid files (e.g., `k` files where each level repeats `!include include/next` `m` times and the leaf holds `r` valid rules, expanding to `m^k * r` rules from a few hundred bytes on disk) passes `ValidateParser` in O(1) memory because `ValidateParser.handle_rule` (`2213-2214`) is `pass` and discards each `Rule` immediately. When dom0's `qrexec-policy-daemon` reloads the committed policy with `FilePolicy`, `AbstractPolicy.handle_rule` (`1862`) retains all `m^k * r` `Rule` objects simultaneously in `self.rules`, exhausting dom0 memory or stalling every qrexec call across all qubes (compounded by unbounded `sys.stdin.buffer.read()` in `qubes_policy_admin.py:51`).

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  Not reachable on a default install with empty `include/admin-policy-rwx`. Requires opt-in delegation of `policy.Replace` or `policy.include.Replace` to a restricted AdminVM or policy-management qube (one writable file suffices for `RecursionError` or large-payload rule flooding; two or more writable files — or one writable file referencing other writable `include/*` files — suffice for an exponential DAG bomb). Exact RAM growth per million `Rule` objects depends on Python object overhead and dom0 RAM cap (not measured live).

- **Decisive observation for verification:**
  1. Pass a self-including override (`!include file1.policy`) or `!include-dir .` to `ValidateParser` via `PolicyAdmin.handle_request("policy.Replace", ...)` and observe an uncaught `RecursionError` instead of `PolicyAdminSyntaxException`.
  2. Commit a small valid multi-level DAG of repeated `!include` directives (e.g., 6 levels x 4 repeats x 20 rules = 81,920 rules from <1 KB total files), confirm `ValidateParser` completes with near-constant heap growth, and observe `FilePolicy` materializing all 81,920 `Rule` instances in `policy.rules` (scaling exponentially with each additional include file).

- **Duplicate check:**
  **New.** Absent from `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`.

- **`r43` parity:**
  **Present in `r43`** with identical code at `/srv/lanes/qubeswave/trees/r43/qubes-core-qrexec/qrexec/policy/parser.py:1965-1992` (`handle_include`, `handle_include_service`), `2018-2024` (`handle_include_dir`), `2160-2177` (`ValidateParser.resolve_filepath`, `ValidateParser.handle_rule`).

- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-core-qrexec/qrexec/policy/parser.py:AbstractFileLoader.handle_include` and `qubesidx.py query --tree r44 "load config file include directory recursion depth"` checked:
    - **Variant present:** `qubes-core-qrexec/qrexec/policy/parser_compat.py:99, 197` (`Compat40Parser`/`Compat40Loader`) inherits `AbstractFileLoader.handle_include_service`, so nested `$include:` chains in legacy `/etc/qubes-rpc/policy` also lack cycle and depth limits.
    - **Variant (dead code):** `ToposortMixIn.dfs` (`parser.py:2272-2290`) was intended to detect cycles, but is unreachable and broken (`TypeError`/`KeyError`/`AttributeError`) and is never mixed into `FilePolicy` or `ValidateParser`.
    - **Checked clean:** `qubes-core-qrexec/libqrexec/exec.c:453-475` (`load_service_config_raw`, reads a single flat TOML file with no includes); `qubes-app-linux-split-gpg2/splitgpg2/__init__.py:1490-1511` (`load_config_files`, flat non-recursive `glob.glob` list).

- **Confidence:**
  `medium` — the missing recursion/cycle/expansion limits and validator-vs-daemon memory asymmetry are 100% certain in source on both `r44` and `r43`; rated `medium` because exploitation requires opt-in delegation of `policy.Replace` / `policy.include.Replace`.

---

## LEAD Q44-G-0046-03 | qubes-core-qrexec/qrexec/policy/parser.py:1890 | Late @dispvm/@adminvm normalization, unhandled KeyError, and cross-rule action-attribute loss in collect_targets_for_ask

- **Trust boundary & call chain:**
  `guest -> dom0` and `compromised GuiVM (sys-gui*) -> dom0 / target qube`.
  Call chain:
  1. Untrusted guest qrexec call (`qrexec-daemon`) -> `qrexec/tools/qrexec_policy_daemon.py:124` (`handle_client_connection`) -> `qrexec/tools/qrexec_policy_exec.py:345` (`handle_request`)
  2. `qrexec/policy/parser.py:1874-1875` (`AbstractPolicy.evaluate`) -> `1321` (`Ask.evaluate`) -> `1890-1959` (`AbstractPolicy.collect_targets_for_ask`)
  3. `qrexec/tools/qrexec_policy_exec.py:98-115` (`AgentAskResolution.execute` sends `targets_for_ask` to `domains[source]["guivm"]` over `policy.Ask`)
  4. `qrexec/policy/parser.py:958-964` (`AskResolution.handle_user_response` validates only `target in self.targets_for_ask`, without re-evaluating policy) -> `784-794` (`AllowResolution.from_ask_resolution` inherits `ask_resolution.user` and `ask_resolution.autostart`).

- **Attacker-controlled input, vulnerable code, and defect:**
  The calling qube controls `(service, argument, intended_target)` (e.g. requesting `@default` or another allowed VM to match an `ask` rule rather than a higher-priority `deny` or restricted rule). In an opt-in GuiVM setup, a compromised GuiVM additionally controls the `policy.Ask` response string (`allow:<target>`) returned to dom0.

  ```python
  # qubes-core-qrexec/qrexec/policy/parser.py:1890-1959
      def collect_targets_for_ask(self, request):
          targets: Set[str] = set()
          info: SystemInfo = request.system_info["domains"]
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

          # XXX remove when #951 gets fixed
          if source_name in targets:
              targets.remove(source_name)
          if source_uuid in targets:
              targets.remove(source_uuid)

          for unwanted_target in targets.copy():
              if unwanted_target.startswith("@dispvm:"):
                  unwanted_target_name = unwanted_target[len("@dispvm:") :]
              else:
                  unwanted_target_name = unwanted_target
              if info[unwanted_target_name].get("internal", False):
                  targets.remove(unwanted_target)

          return targets
  ```

  Three distinct defects exist in this function:
  1. **Late `@dispvm` and `@adminvm` normalization bypasses explicit `deny` rules (`1909-1945`):**
     - `AnyVM.expand()` (`527-535`) yields both `@dispvm:<template>` and bare `@dispvm`. When a higher-priority rule denies `@dispvm:<default_dispvm>` or `@dispvm:@tag:<tag>` above a lower-priority `@anyvm ask` (including stock `90-default.policy` rules for `qubes.Filecopy`, `qubes.OpenURL`, `qubes.OpenInVM`, `qubes.StartApp`), the `deny` removes `@dispvm:<default_dispvm>` during the loop while leaving `@dispvm`, which lines `1934-1940` then expand back into `@dispvm:<default_dispvm>` and re-add to `targets`.
     - Similarly, `AdminVM.expand()` (`494`) yields `"@adminvm"`, whereas `WildcardVM.expand()` (`483`), `TypeVM.expand()` (`568`), and `_BaseTarget.expand()` for `dom0` (`403`) yield `"dom0"`. A higher-priority `@adminvm deny` fails to remove `"dom0"` added by `* ask`, `@type:AdminVM ask`, or `dom0 ask`; conversely, a higher-priority `dom0 deny`, `@type:AdminVM deny`, or `* deny` fails to remove `"@adminvm"` added by `@adminvm ask`/`allow`, which lines `1943-1945` then rewrite to `"dom0"`.
     - **Compromised GuiVM impact (new beyond `ADV:20`):** When the caller's `guivm` is an opt-in GuiVM (`sys-gui`/`sys-gui-gpu`), `AgentAskResolution.execute()` delegates `policy.Ask` to that GuiVM, and `AskResolution.handle_user_response()` accepts any target in `targets_for_ask` without re-checking policy. A compromised GuiVM can therefore directly approve `allow:dom0` or `allow:@dispvm:<denied-template>` with zero dom0 user interaction, defeating explicit administrator `deny` rules written specifically to constrain GuiVM-managed qubes.
  2. **Unhandled `KeyError` crashes `ask` evaluation (`1901-1903`, `1915-1925`, `1956`):**
     - `rule_target.expand()` runs outside the `try ... except KeyError:` block (`1919-1925`), so `DispVMTemplate.expand()` (`653`) raises an uncaught `KeyError` whenever any rule matching `(service, argument, source)` names a deleted DispVM template (`@dispvm:<gone>`). Line `1956` (`info[unwanted_target_name]`) similarly raises `KeyError` if `source`'s `default_dispvm` is absent from `info`, and lines `1901-1903` raise `KeyError` if `source` is missing from `info` (reachable via `policy.EvalSimple` with a nonexistent source name). These fail closed by refusing all `ask` evaluations for that `(service, argument, source)`.
  3. **Cross-rule `user=`, `autostart=no`, and `target=` redirect loss (`1909-1931` + `784-794`):**
     - Because `collect_targets_for_ask` merges targets across all matching non-`deny` rules into a flat set and `AllowResolution.from_ask_resolution` always uses the matched `ask` rule's `user` and `autostart` attributes, a caller can invoke `@default` (or another VM) to hit a broader `ask` rule instead of a stricter higher-priority rule for `vault` (`vault allow user=nobody`, `vault ask autostart=no`, or `vault allow target=sandbox`), still get `vault` included in `targets_for_ask`, and execute on `vault` directly with the `ask` rule's `user` and `autostart=True` (bypassing `user=nobody`, `autostart=no`, or the `target=sandbox` redirect once approved by the user or a compromised GuiVM).

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - The `@dispvm:<default_dispvm> deny` bypass triggers immediately when an admin adds a custom `30-user.policy` deny rule on top of stock `90-default.policy` (`qubes.Filecopy`, `qubes.OpenURL`, `qubes.OpenInVM`, `qubes.StartApp`).
  - Zero-dom0-consent exploitation of the late normalization or qualifier loss additionally requires an opt-in GuiVM (`sys-gui` / `sys-gui-gpu`); on a default dom0-GUI system, the dom0 user must still pick the offered target in the confirmation prompt.
  - `@adminvm`/`dom0` deny bypass and qualifier loss require custom policy rules combining `deny` or restricted `allow`/`ask` with a broader `ask` rule.

- **Decisive observation for verification:**
  1. Construct a `StringPolicy` with `qubes.Filecopy * work @dispvm:default-dvm deny` above `qubes.Filecopy * @anyvm @anyvm ask` (and separately `svc * work @adminvm deny` above `svc * work * ask`, and `svc * work dom0 deny` above `svc * work @adminvm ask`), evaluate a request from `work` targeting `@default`, and observe that `AskResolution.targets_for_ask` still contains `"@dispvm:default-dvm"` or `"dom0"` and `handle_user_response(True, ...)` returns `AllowResolution` targeting the denied domain.
  2. Construct a `StringPolicy` with `svc * work vault allow user=nobody` (or `target=sandbox`) above `svc * work @anyvm ask`, evaluate a request from `work` targeting `@default`, call `handle_user_response(True, "vault")`, and observe `AllowResolution(target="vault", user=None, autostart=True)` bypassing the higher-priority rule's `user=nobody` / `target=sandbox`.
  3. Include a stale `@dispvm:deleted-dvm deny` rule for the same service/source and observe `collect_targets_for_ask` raising an unhandled `KeyError`.

- **Duplicate check:**
  **Partially duplicate, partially new.**
  - Late `@dispvm`/`@adminvm` normalization in `collect_targets_for_ask` is already recorded in `/srv/lanes/qubeswave/history.tsv` under `ADV:20-MEDIUM-OPTIN-qrexec-policy-remotevm-guivm-dispvm` (H02-04; upstream draft `qubes-core-qrexec#250`, still unfixed in both `r44` and `r43`). However, `ADV:20` treated the prompt cases as requiring dom0 user choice and did not document the zero-dom0-consent compromised-GuiVM bypass of explicit `@adminvm`/`@dispvm:<tpl>` `deny` rules.
  - Unhandled `KeyError` on deleted `@dispvm:<gone>` and missing `default_dispvm` is already recorded in `ADV:50-LOW-linux-utils-utf8-unpacker-qrexec-u2f-split-gpg2-and-rpm-oxide` (still unfixed in `r44` and `r43`).
  - Cross-rule `user=` / `autostart=no` / `target=` redirect loss through `collect_targets_for_ask` + `AllowResolution.from_ask_resolution` is **new** (not present in `history.tsv` or `ref/tracker/`).

- **`r43` parity:**
  **Present in `r43`** with identical code at `/srv/lanes/qubeswave/trees/r43/qubes-core-qrexec/qrexec/policy/parser.py:1857-1926`.

- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-core-qrexec/qrexec/policy/parser.py:AbstractPolicy.collect_targets_for_ask` and `qubesidx.py query --tree r44 "collect targets for ask deny rules dispvm adminvm expand normalization"` checked:
    - `qubes-core-qrexec/qrexec/policy/parser_compat.py:162-163` (`Compat40Parser.collect_targets_for_ask` delegates directly to `self.master.collect_targets_for_ask`, inheriting the same behavior).
    - `qubes-core-qrexec/qrexec/policy/parser.py:1302-1371` (`Ask.evaluate` applies `allow_no_autostart` filtering only using the matched `ask` rule's `self.autostart`, confirming cross-rule `autostart=no` loss).
    - `qubes-core-qrexec/qrexec/tools/qrexec_policy_exec.py:62-126` (`AgentAskResolution.execute` forwards `self.targets_for_ask` directly to `domains[source]["guivm"]` `policy.Ask` and trusts its `allow:<target>` reply against `targets_for_ask`).
    - `qubes-core-admin/qubes/ext/admin.py:192-217` (`AdminExtension.policy_allows` uses `JustEvaluateAskResolution`, which denies on `ask` without selecting from `targets_for_ask` — not affected).

- **Confidence:**
  `high` — all three sub-defects are directly verified in both `r44` and `r43` source, and the core late-normalization and `KeyError` behaviors are already corroborated by live Qubes OS 4.3.2 records in `ADV:20` and `ADV:50`.

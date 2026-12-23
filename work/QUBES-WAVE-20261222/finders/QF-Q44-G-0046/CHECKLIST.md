# Bug-Class Sweep Checklist: Q44-G-0046

Chunk: `qubes-core-qrexec/qrexec/policy/parser.py:1788-2429` (tree `r44`, class `G`, 642 lines, 41 functions).

## a. C memory & integer safety
- Checked: Full chunk (`parser.py:1788-2429`) for any C code, `ctypes`, `cffi`, `struct`, or native buffer/pointer operations.
- Result: Not applicable (pure Python policy parser/loader classes with no FFI or raw memory operations).

## b. Shared memory & double-fetch
- Checked:
  - `AbstractFileLoader.resolve_filepath` (`parser.py:1985-1996`): `is_file()` followed by `open(...)` has a filesystem TOCTOU window, but `/etc/qubes/policy.d` is owned by `root:qubes` (`0775`) inside dom0 and untrusted qubes cannot directly mutate dom0 filesystems.
  - `AbstractDirectoryLoader.resolve_dirpath` (`2040-2049`) and `load_policy_dir` (`2059-2070`): `is_dir()` followed by `iterdir()` / `open()` is likewise dom0-local only.
  - `PolicyAdmin._lock()` (`qrexec/policy/admin.py:165-173`) serializes concurrent `qubes-policy-admin` RPCs with `flock(LOCK_EX)` on `policy_path` before `ValidateParser` runs.
  - `AbstractPolicy.collect_targets_for_ask` (`1890-1959`): operates on an immutable in-memory `request.system_info` snapshot fetched once from `qubesd` (`internal.GetSystemInfo`) per request; no Xen shared memory or grant rings are touched.
- Result: Clean for shared-memory / guest double-fetch races.

## c. Path, filename & filesystem safety
- Checked:
  - `AbstractFileSystemLoader.resolve_path` (`2129-2135`): computes `(self.policy_path / included_path).resolve()` with **no containment check**. Absolute paths discard `self.policy_path`, and `..` segments or symlinks escape `/etc/qubes/policy.d`.
  - `AbstractFileLoader.resolve_filepath` (`1975-1996`) and `ValidateParser.resolve_filepath` (`2197-2211`): during `policy.Replace` / `policy.include.Replace` RPC validation (`PolicyAdmin._validate` at `admin.py:327`, running as `root` in dom0 via `qubes-policy-admin`), `ValidateParser.resolve_filepath` falls through to `super().resolve_filepath` for any path outside `self.overrides`, calling `is_file()` and `open(..., encoding="utf-8")` on arbitrary dom0 files.
  - `AbstractDirectoryLoader.resolve_dirpath` (`2031-2049`): resolves arbitrary dom0 directories via unconfined `resolve_path`, checks `is_dir()`, and lets `!include-dir` read `.policy` files from outside `/etc/qubes/policy.d` (outside `PolicyCache` inotify watches).
  - `AbstractDirectoryLoader.load_policy_dir` (`2068`), `AbstractFileSystemLoader.load_policy_dirs` (`2115`), `ValidateParser.load_policy_dir` (`2189`): all filter directory entries through `filter_filepaths()` (`parser.py:72-104`), which rejects dotfiles, non-`.policy` suffixes, and characters outside `FILENAME_ALLOWED_CHARSET` with `AccessDenied`.
  - `ToposortMixIn.save_included_path` (`2292-2313`): checks `"/" in key and (not key.startswith("include/") or key.count("/") > 1)`. It does not normalize `..` (so `include/..` passes the check), but `ToposortMixIn` is only inherited by in-memory `StringPolicy` (`qubes-policy-lint` and unit tests) and does not access the filesystem.
  - `StringLoader.resolve_filepath` (`2370-2391`): performs exact dictionary lookup in `self.policy` with no filesystem access.
- Result: **Found Lead Q44-G-0046-01** (`parser.py:2129`, `1975`, `2031`, `2197`, `2007`).

## d. Protocol framing & escaping
- Checked:
  - Error reflection in `AbstractFileLoader.resolve_filepath` (`1987-1991`), `AbstractDirectoryLoader.resolve_dirpath` (`2042-2046`), and `ValidateParser.resolve_filepath` (`2203-2207`): `PolicySyntaxError` messages embed the fully resolved path (`resolved_included_path`), and downstream parsing (`load_policy_file` / `load_policy_file_service` -> `Rule.from_line` / `Rule.from_line_service` -> `validate_service_and_argument` / `VMToken.__new__` / `Rule.__init__`) embeds verbatim tokens from the opened file in `PolicySyntaxError`, which `qubes_policy_admin.py:57-62` returns directly to the calling qube over qrexec stderr.
  - `AbstractFileLoader.handle_include_service` (`2016-2018`): validates `service` and `argument` via `validate_service_and_argument` (`parser.py:140`) before recursing.
  - Encoding: `AbstractFileLoader.resolve_filepath` (`1994`) opens files with `encoding="utf-8"`; non-UTF-8 files raise `UnicodeDecodeError` (caught by `qubes_policy_admin.py:63` as exit 2 internal error, creating a binary-vs-UTF-8 oracle alongside Lead 01).
- Result: Reflected error messages amplify **Lead Q44-G-0046-01** into a root-level dom0 file existence, symlink, and partial content oracle.

## e. Command & option injection (Shell/C/Python)
- Checked: Full chunk (`parser.py:1788-2429`) for `subprocess`, `os.system`, `popen`, `eval`, `exec`, `pickle`, dynamic imports, or environment-variable reads.
- Result: Clean. Only static late imports (`from .parser_compat import Compat40Loader` at `2158`, `TestCompat40Loader` at `2426`) exist to break circular imports.

## f. Policy, authorization & state machine
- Checked:
  - `AbstractPolicy.evaluate` (`1864-1875`) and `AbstractPolicy.find_matching_rule` (`1877-1883`): deterministic top-down first-match scan failing closed with `AccessDenied("no matching rule found")` when no rule matches.
  - `AbstractPolicy.find_rules_for_service` (`1885-1888`): exact `rule.service == service` or wildcard `rule.service is None`; caller `PolicyAdmin.policy_get_files` (`admin.py:280-292`) validates `service` against `RPCNAME_ALLOWED_CHARSET` excluding `+`.
  - `AbstractPolicy.collect_targets_for_ask` (`1890-1959`):
    1. Late normalization (`1934-1945`): `@dispvm` -> `@dispvm:<default_dispvm>` and `@adminvm` -> `dom0` run **after** the reversed-rule `deny` subtraction loop (`1909-1931`), so explicit higher-priority `deny` rules for `@dispvm:<template>`, `@dispvm:@tag:<tag>`, `@adminvm`, `dom0`, `@type:AdminVM`, or `*` fail to exclude the denied target from `targets_for_ask`. When a compromised GuiVM (`sys-gui*`) handles `policy.Ask`, it can directly reply `allow:dom0` or `allow:@dispvm:<template>` with no dom0 user interaction, because `AskResolution.handle_user_response` (`958-964`) checks only membership in `targets_for_ask`.
    2. Unhandled `KeyError` (`1901-1903`, `1915-1925`, `1956`): `rule_target.expand()` is outside the `try ... except KeyError:` block (crashing on deleted `@dispvm:<gone>` rules), `info[unwanted_target_name]` is unguarded (crashing if `default_dispvm` is absent from `info`), and `info[source]` is unguarded (crashing on unknown `source`, e.g., via `policy.EvalSimple`).
    3. Cross-rule action qualifier loss (`1909-1931` + `AllowResolution.from_ask_resolution` at `784-794`): `collect_targets_for_ask` flattens targets across all matching non-`deny` rules without preserving per-rule `user=`, `autostart=no`, or higher-priority `target=` redirects.
  - `AbstractFileSystemLoader.load_policy_dirs` (`2111-2127`): runtime policies (`/run/qubes/policy.d`) deterministically shadow same-named persistent policies (`/etc/qubes/policy.d`) and sort lexicographically by filename.
  - `FilePolicy.handle_compat40` (`2155-2161`): delegates `!compat-4.0` to `Compat40Loader`, which blocks recursive `!compat-4.0` and appends implicit `deny` rules for argument-specific legacy files.
  - `ValidateParser.load_policy_dirs` (`2182-2186`) and `ValidateParser.load_policy_dir` (`2188-2195`): validates `/etc/qubes/policy.d` with `self.overrides` applied; correctly rejects removal of still-included files (`2201-2207`). (Does not validate unreferenced files in `include/` until included, which is intentional because `include/` files can be either 5-column or 3-column syntax.)
- Result: **Found Lead Q44-G-0046-03** (`parser.py:1890-1959`).

## g. Network & firewall
- Checked: Entire chunk (`parser.py:1788-2429`) for any networking, socket, DNS, proxy, or firewall rules.
- Result: Not applicable (pure qrexec policy parser/evaluator module).

## h. Error paths & resource exhaustion
- Checked:
  - `AbstractFileLoader.handle_include` (`1998-2005`), `handle_include_service` (`2007-2025`), and `AbstractDirectoryLoader.handle_include_dir` (`2051-2057`): **no cycle detection, no recursion depth limit, and no total-include/rule cap**. Cycles (`!include 30-user.policy`, `!include-dir .`) trigger uncaught `RecursionError` in `ValidateParser` (exit 2). Acyclic DAG include bombs pass `ValidateParser` in O(1) memory because `ValidateParser.handle_rule` (`2213-2214`) discards rules (`pass`), then trigger O(m^k) `Rule` allocation and OOM/DoS in dom0's `qrexec-policy-daemon` (`FilePolicy` -> `AbstractPolicy.handle_rule` at `1862`).
  - File descriptor hygiene: `with file:` / `with path.open() as file:` is used consistently at `2004`, `2022`, `2069`, `2120`, `2191`, and `2420` (no FD leaks).
  - State cleanup on error: `AbstractFileSystemLoader.load_policy_dirs` (`2123-2127`) resets `self.policy_path = None` inside `finally:`; `AbstractFileSystemLoader.__init__` (`2103-2108`) catches `OSError` and fails closed with `AccessDenied`.
  - Dead/broken code: `ToposortMixIn.toposort` (`2255-2270`) passes `self.included_paths.values()` to `itertools.chain(...)` instead of `itertools.chain.from_iterable(...)` (raising `TypeError: unhashable type: 'set'`), and `ToposortMixIn.dfs` (`2272-2290`) indexes `self.state[nextnode]` without default (`KeyError`) and accesses `node.filepath` on strings (`AttributeError`). Both methods are unreachable in production and tests.
- Result: **Found Lead Q44-G-0046-02** (`parser.py:1998`, `2007`, `2051`, `2197`, `2213`).

## i. Historical QSB & duplicate check
- Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - Historical QSBs on `qubes-core-qrexec`: `QSB-038` (qube name handling / policy bypass), `QSB-087` (log injection), `QSB-089` (C daemon memory corruption), `QSB-099` (`policy.RegisterArgument` policy leak), `QSB-104` (GUI bugs), `QSB-118`/`QSB-119`/`QSB-120` (unrelated RPC helpers). None fixed the defects in this chunk.
  - Prior tracker advisories on `parser.py`:
    - `ADV:16-LOW-qrexec-policy-and-daemon-robustness` (`admin.py:242-251` `!` temp file, `parser.py:787-789` UUID self-target, C daemon bugs) — distinct from this chunk.
    - `ADV:20-MEDIUM-OPTIN-qrexec-policy-remotevm-guivm-dispvm` (`H02-04`, draft `qubes-core-qrexec#250`) — already documented late `@dispvm`/`@adminvm` normalization in `collect_targets_for_ask` (still unfixed in `r44`/`r43`), but only analyzed a dom0 human prompt and did not note the zero-dom0-consent compromised-GuiVM bypass or cross-rule `user=`/`autostart=no`/`target=` stripping.
    - `ADV:50-LOW-linux-utils-utf8-unpacker-qrexec-u2f-split-gpg2-and-rpm-oxide` — already documented the `KeyError` in `collect_targets_for_ask` on deleted `@dispvm:<gone>` and missing `default_dispvm` (still unfixed in `r44`/`r43`).
  - **Lead Q44-G-0046-01** (unconfined `!include`/`!include-service`/`!include-dir` dom0 file oracle/disclosure in `ValidateParser` / `AbstractFileSystemLoader`) and **Lead Q44-G-0046-02** (missing include cycle/depth/expansion limits causing `RecursionError` and DAG include-bomb OOM on `qrexec-policy-daemon`) are **new** and absent from `history.tsv` and `ref/tracker/`.

# Bug-Class Sweep Checklist - Chunk Q44-G-0043

Chunk: `Q44-G-0043` (`r44`, class `G`, 508 lines, 33 functions)
Files:
- `qubes-core-qrexec/qrexec/policy/admin.py:1-360`
- `qubes-core-qrexec/qrexec/policy/admin_client.py:1-148`

## a. C memory & integer safety
- **Checked**: Both files are pure Python; checked string/bytes slicing, encoding, and numeric/offset operations across all 33 functions (`admin.py:185-197`, `admin.py:211-251`, `admin.py:335-360`, `admin_client.py:56-148`).
- **Findings**: No C memory or integer overflow surfaces. Non-security edge cases in Python decoding/slicing: `admin.py:239` (`data.decode("utf-8")` raises unhandled `UnicodeDecodeError` -> exit 2 in `qubes_policy_admin.py`); `admin.py:197` (`.encode("ascii")` assumes ASCII filenames in `policy.d`/`include`); `admin_client.py:142` (`exc.stderr.decode()` assumes UTF-8 from dom0).

## b. Shared memory & double-fetch / TOCTOU
- **Checked**: Lock scope in `PolicyAdmin._lock` (`admin.py:162-173`) and file mutation sequences in `_common_replace` (`admin.py:231-251`), `_common_remove` (`admin.py:265-273`), `_check_token` (`admin.py:335-356`), and `qrexec-policy-daemon` (`qrexec/policy/utils.py:53-127`, `qrexec/policy/parser.py:75-106`).
- **Findings**:
  - **LEAD Q44-G-0043-01** (`admin.py:89, 242-251`): `PolicyAdmin._lock()` takes `flock(LOCK_EX)` on `self.policy_path`, which serializes concurrent `PolicyAdmin` invocations (and `policy.RegisterArgument`), but `qrexec-policy-daemon` (`PolicyCache` / `FilePolicy`) never takes this lock and watches `/etc/qubes/policy.d` via `pyinotify` (`IN_CREATE | IN_MODIFY | IN_MOVED_TO`). Writing `temp_path = path.with_name("!" + path.name)` creates `/etc/qubes/policy.d/!<arg>.policy` before `temp_path.rename(path)`, triggering an immediate `PolicyWatcher` invalidation. Any concurrent qrexec policy check during lines 243-251 reloads `FilePolicy()` -> `filter_filepaths()`, rejects `!` as outside `FILENAME_ALLOWED_CHARSET`, and raises `AccessDenied`.
  - No shared memory or xen/vchan ring reads exist in this chunk. Token check, validation, and atomic rename/unlink occur under `PolicyAdmin._lock()`, preventing concurrent `PolicyAdmin` races against each other.

## c. Path, filename & filesystem safety
- **Checked**: `PolicyAdmin.__init__` (`admin.py:110-112`), `_common_list` (`admin.py:185-197`), `_common_get` (`admin.py:211-217`), `_common_replace` (`admin.py:231-251`), `_common_remove` (`admin.py:265-273`), `policy_get_files` (`admin.py:277-305`), `_get_path` (`admin.py:309-323`), `_validate` (`admin.py:325-333`).
- **Findings**:
  - `_get_path` (`admin.py:309-323`) enforces `^[a-z0-9_-]+$` (rejecting `/`, `.`, `..`, uppercase, `+`, `!`) and verifies `path.resolve().parent == dir_path`, blocking directory traversal and symlinks pointing outside `dir_path`. (`$` matches before trailing `\n` in Python `re`, but `handle_request` at `admin.py:123` already rejects `\n` via `RPCNAME_ALLOWED_CHARSET`.) Note: if `self.policy_path` itself contains a symlink component, `path.resolve().parent != dir_path` fails closed.
  - **LEAD Q44-G-0043-01** (`admin.py:89, 242-251`): `RENAME_PREFIX = "!"` creates a non-dotfile `.policy` temporary file rejected by `filter_filepaths()`, and lacks `try/finally` cleanup on failure. Also `os.chown(temp_path, uid, gid)` at lines 245-250 silently swallows `PermissionError` when `qubes-policy-admin` runs as non-root dom0 `user:qubes` (no security impact on `/etc/qubes/policy.d` owned `0775 root:qubes`).
  - **LEAD Q44-G-0043-02** (`admin.py:325-333`): `_validate` delegates to `ValidateParser` (`qrexec/policy/parser.py:2164-2216`), which inherits `AbstractFileSystemLoader.resolve_path` (`(self.policy_path / included_path).resolve()` at `parser.py:2129-2135`) with no confinement check, allowing `!include` / `!include-dir` directives in submitted policy or include files to open arbitrary dom0-user-readable files and return content fragments in `PolicyAdminSyntaxException`.
  - Non-security functional defect in `policy_get_files` (`admin.py:296-303`): `rule.filepath.relative_to(self.policy_path)` succeeds for files under `include/` or subdirectories, then appends `rule.filepath.stem`, stripping the `include/` prefix (making `include/foo` indistinguishable from `foo.policy`).

## d. Protocol framing & escaping
- **Checked**: `handle_request` (`admin.py:114-151`), `_common_list` (`admin.py:197`), `_common_get` (`admin.py:215-217`), `_common_replace` (`admin.py:232-239`), `policy_get_files` (`admin.py:279-287, 305`), `PolicyClient.policy_list` (`admin_client.py:56-58`), `PolicyClient.policy_get` (`admin_client.py:68-75`), `PolicyClient.policy_replace` (`admin_client.py:85-98`), `PolicyClient.policy_get_files` (`admin_client.py:126-129`), `PolicyClient.call` (`admin_client.py:131-148`).
- **Findings**:
  - `handle_request` restricts `arg` to `RPCNAME_ALLOWED_CHARSET` (`A-Za-z0-9+-._`), preventing newline/NUL/control injection in arguments and logs.
  - `policy_get_files` further rejects `+` via `get_invalid_characters(arg, disallowed="+")`.
  - `_common_get` always prefixes a fixed-format `sha256:<64-hex>\n` token line (never contains `\n`), and `_common_replace` splits payload on the first `\n` (`payload.split(b"\n", 1)`).
  - `PolicyClient.call` (`admin_client.py:140-148`) decodes stderr from `dom0`, splits on `" "` for an exception class name, looks it up in `globals()`, and calls `issubclass(exception, PolicyAdminException)`. Minor robustness bug: missing `isinstance(exception, type)` before `issubclass(...)` raises `TypeError` if stderr starts with a non-class global name (`call`, `warn`, `List`, etc.); however, stderr comes exclusively from higher-trusted `dom0` (or local `qrexec-client`), never an untrusted peer, and instantiation is restricted to `PolicyAdminException` subclasses.
  - Minor API quirks (non-security): `PolicyClient.policy_list` returns `[""]` on empty stdout (vs `[]` in `policy_get_files`); `admin_client.py:28` docstring reverses `(content, token)` return order.

## e. Command & option injection (Shell/C/Python)
- **Checked**: `PolicyClient.call` (`admin_client.py:131-148`) and callee `qrexec.client.call` / `make_command` (`qrexec/client.py:36-102`), plus all `os.*` / `Path.*` calls in `admin.py`.
- **Findings**: Clean. `admin.py` executes no subprocesses or shells. `PolicyClient.call` hardcodes `dest="dom0"` and `"policy."` prefix and invokes `qrexec.client.call`, which runs `subprocess.check_output` with an argv list (`[QREXEC_CLIENT_VM, "--", dest, rpcname]` in VM, `[QREXEC_CLIENT_DOM0, "-d", dest, f"DEFAULT:QUBESRPC {rpcname} dom0"]` in dom0, asserting no spaces in `rpcname`/`arg`) and no shell.

## f. Policy, authorization & state machine
- **Checked**: Default qrexec policy (`policy.d/90-admin-policy-default.policy`, `policy.d/include/admin-policy-ro`, `policy.d/include/admin-policy-rwx`), `PolicyAdmin._find_method` (`admin.py:153-160`), `handle_request` (`admin.py:114-151`), `_validate` (`admin.py:325-333`), `_check_token` (`admin.py:335-356`), and `ValidateParser` (`qrexec/policy/parser.py:2164-2216`).
- **Findings**:
  - Under Qubes OS defaults, `include/admin-policy-ro` (includes only empty `admin-policy-rwx`) and `include/admin-policy-rwx` are empty, so all 9 `policy.*` RPC services fail closed (denied to every non-dom0 qube).
  - `_find_method` dispatches strictly to `@method`-decorated methods matching `api_service_name == service_name`.
  - **LEAD Q44-G-0043-02** (`admin.py:325-333`): Under opt-in delegated/restricted AdminVM configurations, even a narrow `!include-service` delegation (`policy.include.Replace +<inc>` for a non-dom0 service, where the caller cannot write rules granting dom0 RPCs) can submit `!include <arbitrary_dom0_path>` inside `load_policy_file_service` (`parser.py:1759`) and leak arbitrary dom0-user-readable files via `PolicyAdminSyntaxException`. Additionally, `ValidateParser` only validates `self.policy_path` (not `RUNTIME_POLICY_PATH` `/run/qubes/policy.d`) and skips `overrides` in `include/` that are not currently included by a `.policy` file.

## g. Network & firewall
- **Checked**: Full scan of `admin.py:1-360` and `admin_client.py:1-148`.
- **Findings**: Clean / not applicable. No network sockets, interfaces, nftables/iptables rules, DNS, or proxy logic exist in this chunk.

## h. Error paths & resource exhaustion
- **Checked**: Exception handling, FD lifecycle, file cleanup, and memory/CPU bounds across `admin.py` and `admin_client.py` plus caller `qubes_policy_admin.py` and callee `ValidateParser`.
- **Findings**:
  - `PolicyAdmin._lock` (`admin.py:168-173`) properly closes `lock_fd` in `finally`.
  - **LEAD Q44-G-0043-01** (`admin.py:242-251`): `_common_replace` does not unlink `temp_path` (`!<name>.policy`) if `write_bytes`, `chmod`, `getpwnam`, or `rename` raises or the process is killed, permanently breaking `FilePolicy`/`ValidateParser` until manual dom0 cleanup.
  - **LEAD Q44-G-0043-02** (`admin.py:325-333`): `ValidateParser.handle_rule` (`parser.py:2213-2214`) is a no-op (`pass`, O(1) memory), whereas `FilePolicy` (`parser.py:1860-1862`) appends every expanded rule to `self.rules` (O(N) memory), and neither bounds include DAG fanout (repeated `!include` amplification) or checks include depth cleanly (circular includes raise unhandled `RecursionError` -> exit 2 before write).
  - Non-security error-path quirks: `_check_token` (`admin.py:354`) raises unhandled `IsADirectoryError` if `path` is a subdirectory of `include/` and a `sha256:` token is sent; `_common_replace` (`admin.py:239`) raises unhandled `UnicodeDecodeError` on invalid UTF-8; `qubes_policy_admin.py:56` (outside chunk) reads unbounded `sys.stdin.buffer.read()` prior to `handle_request`.

## i. Historical QSB & duplicate check
- **Checked**: `/srv/lanes/qubeswave/history.tsv` (all `qubes-core-qrexec` entries: QSB-001, QSB-014, QSB-037, QSB-038, QSB-045, QSB-051, QSB-066, QSB-087, QSB-089, QSB-099, QSB-104, QSB-106) and `/srv/lanes/qubeswave/ref/tracker/` (`advisories/`, `proofs/`, `patches/`).
- **Findings**:
  - No QSB covers `qrexec/policy/admin.py` or `admin_client.py` (QSB-099 was `policy.RegisterArgument` printing the policy).
  - Both leads in this chunk correspond to known, still-unfixed tracker items in `r44` and `r43`:
    - `LEAD Q44-G-0043-01`: interrupted-save persistent DoS via `RENAME_PREFIX = "!"` + missing cleanup is documented in `/srv/lanes/qubeswave/ref/tracker/advisories/02-outside-threat-model-worth-fixing/16-LOW-qrexec-policy-and-daemon-robustness.md` (with an unmerged fix in `patches/qubes-core-qrexec.patch`); this audit also notes the live concurrent `PolicyWatcher` (`inotify`) race window during normal uninterrupted saves.
    - `LEAD Q44-G-0043-02`: out-of-bounds `!include`/`!include-dir` file read oracle via `ValidateParser` is documented in `/srv/lanes/qubeswave/ref/tracker/proofs/QubesOS__qubes-core-qrexec__validateparser-include-bounds/README.md` (patch held, not sent upstream); this audit also highlights that even a service-scoped `!include-service` `policy.include.Replace` delegation (which cannot grant dom0 RPCs) can trigger the dom0-user file read oracle, plus the `ValidateParser` vs `FilePolicy` DAG-expansion memory asymmetry.

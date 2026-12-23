# Findings - Chunk Q44-G-0043

## LEAD Q44-G-0043-01 | qubes-core-qrexec/qrexec/policy/admin.py:242 | Temporary file prefix `!` and missing cleanup cause live PolicyWatcher AccessDenied races and persistent system-wide qrexec DoS

### Trust boundary & call chain
- **Trust boundary**: `opt-in delegated AdminVM -> dom0` (persistent or repeated DoS on dom0 `qrexec-policy-daemon` and all qubes' qrexec calls); also affects `dom0 -> dom0` local policy saves (`qubes-policy`, `qubes-policy-editor`, `qubes-global-config`) as a reliability race/DoS.
- **Call chain**:
  - `qrexec-daemon` -> `/etc/qubes-rpc/policy.Replace` (`/usr/bin/qubes-policy-admin`)
  - `qubes-core-qrexec/qrexec/tools/qubes_policy_admin.py:60` (`main` -> `admin.handle_request`)
  - `qubes-core-qrexec/qrexec/policy/admin.py:151` (`PolicyAdmin.handle_request` under `PolicyAdmin._lock()` at lines 162-173)
  - `qubes-core-qrexec/qrexec/policy/admin.py:224` (`PolicyAdmin.policy_replace` -> `self._common_replace(path, payload)`)
  - `qubes-core-qrexec/qrexec/policy/admin.py:242-251` (`PolicyAdmin._common_replace`)
  - Concurrent / subsequent reader: `qubes-core-qrexec/qrexec/policy/utils.py:57-61, 100-127` (`PolicyWatcher` / `PolicyCache.get_policy`) -> `qubes-core-qrexec/qrexec/policy/parser.py:2115` (`AbstractFileSystemLoader.load_policy_dirs`) -> `qubes-core-qrexec/qrexec/policy/parser.py:75-106` (`filter_filepaths`)

### Attacker-controlled input, vulnerable code, and failure mode
- **Attacker controls** (when authorized for `policy.Replace` on any file name): the target policy filename stem (`arg`, matching `^[a-z0-9_-]+$`) and the replacement policy payload (`payload`, arbitrary size valid policy text such as large comment blocks).
- **Vulnerable code** (`qubes-core-qrexec/qrexec/policy/admin.py:89, 242-251`):
```python
RENAME_PREFIX = "!"
...
        temp_path = path.with_name(RENAME_PREFIX + path.name)
        temp_path.write_bytes(data)
        temp_path.chmod(0o664)
        uid = getpwnam("root").pw_uid
        try:
            gid = getgrnam("qubes").gr_gid
            os.chown(temp_path, uid, gid)
        except (PermissionError, KeyError):
            pass
        temp_path.rename(path)
```
- **What goes wrong**:
  1. `filter_filepaths()` (`qrexec/policy/parser.py:75-106`) ignores files starting with `.` (`not path.name.startswith(".")`) and files not ending in `.policy`, then rejects every remaining `.policy` file whose characters are not in `FILENAME_ALLOWED_CHARSET` (`0-9a-z_.-`) by raising `exc.AccessDenied("invalid filename: ...")`, aborting policy loading for the entire directory.
  2. For `policy.Replace`, `temp_path` is `/etc/qubes/policy.d/!<arg>.policy`. It ends with `.policy`, does not start with `.`, and contains `!` outside `FILENAME_ALLOWED_CHARSET`.
  3. **Live concurrent race on every normal save**: `temp_path.write_bytes(data)` immediately triggers `pyinotify` `IN_CREATE`/`IN_MODIFY` on `qrexec-policy-daemon`'s `PolicyWatcher` (`qrexec/policy/utils.py:57-61`), marking `cache.outdated = True`. Because `qrexec-policy-daemon` does not acquire `PolicyAdmin._lock()`, any concurrent qrexec policy evaluation between line 243 (`write_bytes`) and line 251 (`rename`) reloads `FilePolicy()`, hits `!<arg>.policy` in `filter_filepaths()`, and fails with `AccessDenied`, denying unrelated qubes' qrexec calls. A delegated caller can stretch this window by submitting large valid payloads (e.g., megabytes of comments) repeatedly.
  4. **Persistent system-wide fail-closed DoS on interruption/error**: There is no `try/finally` removing `temp_path`. If `write_bytes` (e.g., ENOSPC, OOM kill, SIGKILL), `chmod`, `getpwnam`, or `rename` fails, `!<arg>.policy` remains in `/etc/qubes/policy.d/` permanently, causing every subsequent qrexec call on the system (and subsequent `PolicyAdmin` `ValidateParser`/`FilePolicy` operations) to fail with `AccessDenied` until an administrator manually deletes the file in dom0.

### Preconditions & unverified assumptions
- **Under Qubes OS defaults**: `policy.d/90-admin-policy-default.policy` routes `policy.Replace` through `include/admin-policy-rwx`, which is empty by default. No untrusted qube can call `policy.Replace` under defaults. Furthermore, `90-admin-policy-default.policy` warns that `admin-policy-rwx` effectively gives the caller full control over the system (any writable `.policy` file before `90-default.policy` can already allow `qubes.VMShell` or deny all services).
- **Unverified assumptions**: Exact timing/hit rate of the live `PolicyWatcher` race window under real dom0 `qrexec-policy-daemon` load (code inspection only; no live lab run performed).

### Decisive verification observation
- **Concurrent race**: While running `policy.Replace` with a multi-megabyte valid policy file (or pausing between `temp_path.write_bytes()` and `temp_path.rename()`), issue an unrelated qrexec policy evaluation via `PolicyCache` / `qrexec-policy-daemon` and observe `AccessDenied: invalid filename: .../!<name>.policy` (pre-fix) versus normal rule evaluation when `RENAME_PREFIX = "."` (post-fix).
- **Interrupted write**: Abort `_common_replace` (e.g., raise `OSError` during `write_bytes`/`chmod`/`rename`), observe `!<name>.policy` left on disk causing subsequent `FilePolicy(policy_path=...)` calls to raise `AccessDenied`, versus clean rollback with no leftover file and `FilePolicy` succeeding after fixing `RENAME_PREFIX = "."` and adding `try/except` cleanup.

### Duplicate check (`history.tsv` and `ref/tracker/`)
- **Already reported in tracker (unfixed upstream)**: No QSB in `history.tsv`. The interrupted-save persistent DoS half (`RENAME_PREFIX = "!"` + missing cleanup) is documented in `/srv/lanes/qubeswave/ref/tracker/advisories/02-outside-threat-model-worth-fixing/16-LOW-qrexec-policy-and-daemon-robustness.md` (rated LOW, outside default threat model) with an unmerged fix in `/srv/lanes/qubeswave/ref/tracker/patches/qubes-core-qrexec.patch`. The concurrent `PolicyWatcher` (`inotify`) race during normal uninterrupted `policy.Replace` is an additional trigger of the same root cause not explicitly noted in `16-LOW`. Still unfixed in `r44` and `r43`.

### Presence in `r43`
- **Yes**: Identical code exists in `/srv/lanes/qubeswave/trees/r43/qubes-core-qrexec/qrexec/policy/admin.py:57` (`RENAME_PREFIX = "!"`) and lines `210-219` (`_common_replace`).

### Cross-repo variant check (`qubesidx.py`)
- `qubesidx.py similar -k 8 r44:qubes-core-qrexec/qrexec/policy/admin.py:PolicyAdmin._common_replace` and `qubesidx.py query --tree r44 -k 8 "write temporary file and atomic rename in policy directory"`:
  - `qubes-core-admin/qubes/utils.py:replace_file` (lines 224-253) and caller `qubes-core-admin/qubes/storage/reflink.py:_replace_file` (lines 442-446): Checked; uses `tempfile.NamedTemporaryFile(dir=tmp_dir, prefix=prefix, delete=False)` with `try/except` calling `remove_file(tmp.name)` on error and is not used on `/etc/qubes/policy.d`. Clean.
  - `qubes-core-qrexec/qrexec/tools/qrexec_policy_restore.py` (`main`, lines 53-92): Checked; dom0 CLI restore tool writing directly to `args.dest / path` (not exposed via qrexec). Clean.
  - `qubes-core-agent-linux/qubes-rpc/qopen-in-vm.c` (`recv_file_nowrite`, `actually_recv_file`) and `vm-file-editor.c` (`copy_file_by_name`): Checked; guest-side file transfer helpers, unrelated to policy directory naming.

### Confidence
- **low** (as a cross-boundary security vulnerability under Qubes OS defaults): Under default policy, no guest can call `policy.Replace`, and `admin-policy-rwx` is documented as equivalent to full dom0 control. As a code reliability defect and opt-in delegated-AdminVM DoS trigger, the root cause is directly confirmed from source (`admin.py:89, 242-251`, `parser.py:75-106`, `utils.py:57-61`).

---

## LEAD Q44-G-0043-02 | qubes-core-qrexec/qrexec/policy/admin.py:327 | PolicyAdmin._validate delegates to ValidateParser without include-path confinement, exposing an arbitrary dom0-user file read oracle even to service-scoped policy.include.Replace callers

### Trust boundary & call chain
- **Trust boundary**: `opt-in delegated/restricted AdminVM (including service-scoped !include-service delegation) -> dom0` (confidentiality break: arbitrary dom0-user-readable file content oracle; secondary resource exhaustion via unbounded include DAG fanout).
- **Call chain**:
  - `qrexec-daemon` -> `/etc/qubes-rpc/policy.include.Replace` or `/etc/qubes-rpc/policy.Replace` (`/usr/bin/qubes-policy-admin`)
  - `qubes-core-qrexec/qrexec/tools/qubes_policy_admin.py:60-66` (`main` -> `admin.handle_request`, returning `PolicyAdminException` message verbatim on stderr to calling qube)
  - `qubes-core-qrexec/qrexec/policy/admin.py:151` (`PolicyAdmin.handle_request`)
  - `qubes-core-qrexec/qrexec/policy/admin.py:224, 229` (`policy_replace` / `policy_include_replace` -> `_common_replace`)
  - `qubes-core-qrexec/qrexec/policy/admin.py:240` (`self._validate(path, data_string)`)
  - `qubes-core-qrexec/qrexec/policy/admin.py:325-333` (`PolicyAdmin._validate`)
  - `qubes-core-qrexec/qrexec/policy/parser.py:2164-2216` (`ValidateParser`) -> `parser.py:1759-1772` (`load_policy_file_service` `!include`) or `parser.py:1666-1704` (`load_policy_file` `!include` / `!include-dir` / `!include-service`) -> `parser.py:2129-2136` (`AbstractFileSystemLoader.resolve_path`) -> `parser.py:1975-1996` (`AbstractFileLoader.resolve_filepath` `open(...)`)

### Attacker-controlled input, vulnerable code, and failure mode
- **Attacker controls** (when authorized for `policy.Replace` or `policy.include.Replace` on a delegated file): the policy/include file contents (`data_string`), including `!include <path>` (in both `.policy` and `!include-service` files) and `!include-dir <path>` / `!include-service ... <path>` (in `.policy` files).
- **Vulnerable code** (`qubes-core-qrexec/qrexec/policy/admin.py:325-333`):
```python
    def _validate(self, path: Path, content: Optional[str]):
        try:
            ValidateParser(
                policy_path=self.policy_path, overrides={path: content}
            )
        except PolicySyntaxError as exc:
            raise PolicyAdminSyntaxException(
                "Policy change validation failed: {}".format(exc)
            ) from exc
```
  And in callee `qubes-core-qrexec/qrexec/policy/parser.py:2129-2136` (inherited by `ValidateParser`):
```python
    def resolve_path(
        self, included_path: pathlib.PurePosixPath
    ) -> pathlib.Path:
        assert (
            self.policy_path is not None
        ), "Tried to resolve a path when not loading policy"
        return (self.policy_path / included_path).resolve()
```
- **What goes wrong**:
  1. While `PolicyAdmin._get_path()` (`admin.py:309-323`) strictly confines the target filename (`path`) inside `self.policy_path` or `self.include_path`, `PolicyAdmin._validate()` delegates content validation to `ValidateParser`, whose `resolve_path()` joins `self.policy_path / included_path` without checking that the resolved target stays inside `self.policy_path`. In Python `pathlib`, an absolute `included_path` (e.g., `/home/user/...` or `/var/lib/qubes/qubes.xml`) or `../` traversal escapes `self.policy_path`.
  2. `ValidateParser` opens the external regular file in dom0 (as the `qubes-policy-admin` user, `user:qubes`), attempts to parse its lines as policy rules, and raises `PolicySyntaxError` containing text from the file; `_validate` wraps that message in `PolicyAdminSyntaxException` and `qubes_policy_admin.py:64-65` returns it over stderr to the calling qube.
  3. **Scoped-delegation privilege boundary**: Unlike full `policy.Replace`, a restricted AdminVM granted only `policy.include.Replace +<inc>` for a file included via `!include-service some.NonDom0Service * include/<inc>` can only author 3-column rules for `some.NonDom0Service` (it cannot grant itself `qubes.VMShell` or `admin.*` in dom0). Yet `load_policy_file_service()` (`parser.py:1759-1772`) still processes `!include <arbitrary_path>` directives, allowing that narrowly delegated qube to probe and read fragments of arbitrary dom0-user-readable files.
  4. **Additional validation gaps**: `ValidateParser` only loads `self.policy_path` (`/etc/qubes/policy.d`), omitting `RUNTIME_POLICY_PATH` (`/run/qubes/policy.d`), skips `overrides` under `include/` that are not currently referenced by any `.policy` file (`parser.py:2192-2195`), and uses `handle_rule = pass` (O(1) memory) with no include-DAG fanout bound while `FilePolicy` in `qrexec-policy-daemon` stores every expanded rule in `self.rules` (O(N) memory).

### Preconditions & unverified assumptions
- **Under Qubes OS defaults**: `policy.Replace` and `policy.include.Replace` are disabled for all guests (`include/admin-policy-rwx` is empty, and neither default R4.3/R4.4 nor `sys-gui*` delegates them). Exploitation requires an administrator to explicitly grant `policy.Replace` or `policy.include.Replace` (such as a restricted AdminVM rule) to a non-dom0 qube.
- **Unverified assumptions**: Whether real-world restricted AdminVM setups commonly delegate `!include-service` files via `policy.include.Replace +<name>` (supported by `qubes-policy-editor`'s restricted AdminVM design comment at `qubes_policy_editor.py:73`).

### Decisive verification observation
- Configure a policy file with `!include-service test.Service * include/scoped` and allow a restricted qube only `policy.include.Replace +scoped`. Call `policy.include.Replace+scoped` with payload `any\n!include /path/to/dom0_readable_file\n` and observe `PolicyAdminSyntaxException` on stderr containing content from line 1 of `/path/to/dom0_readable_file` (pre-fix), versus immediate rejection for out-of-bounds include path before opening the file (post-fix).

### Duplicate check (`history.tsv` and `ref/tracker/`)
- **Already reported in tracker (unfixed upstream)**: No QSB in `history.tsv`. Already documented and tested live on R4.3.2 in `/srv/lanes/qubeswave/ref/tracker/proofs/QubesOS__qubes-core-qrexec__validateparser-include-bounds/README.md` (draft patch held and not sent upstream due to two review issues). Note that the prior tracker README framed it as equivalent to full dom0 control via `policy.Replace`, whereas a service-scoped `!include-service` `policy.include.Replace` delegation actually crosses a narrower confidentiality boundary (`scoped AdminVM -> dom0 user files`). Still unfixed in `r44` and `r43`.

### Presence in `r43`
- **Yes**: Identical validation call exists in `/srv/lanes/qubeswave/trees/r43/qubes-core-qrexec/qrexec/policy/admin.py:293-301` (`_validate`), delegating to the same unbounded `ValidateParser` in `r43` `parser.py`.

### Cross-repo variant check (`qubesidx.py`)
- `qubesidx.py similar -k 8 r44:qubes-core-qrexec/qrexec/policy/admin.py:PolicyAdmin._validate` and `qubesidx.py query --tree r44 -k 8 "resolve include file path outside policy directory"`:
  - `qubes-core-qrexec/qrexec/policy/parser.py`: `AbstractFileSystemLoader.resolve_path` (2129-2135), `ValidateParser.resolve_filepath` (2197-2211), `AbstractFileLoader.resolve_filepath` (1975-1996), `AbstractDirectoryLoader.resolve_dirpath` (2031-2049), `AbstractDirectoryLoader.handle_include_dir` (2051-2057) — all share the same unconfined `resolve_path` root cause.
  - `qubes-core-qrexec/qrexec/policy/parser.py:StringLoader.resolve_filepath` (2370-2391) — reads from an in-memory dict (`self.policy`), not the filesystem. Clean.
  - `qubes-core-qrexec/qrexec/policy/parser_compat.py:Compat40Loader.resolve_path` (193-195) — legacy `!compat-4.0` loader (`POLICYPATH_OLD`), only parses dom0-owned `/etc/qubes-rpc/policy`.
  - `qubes-core-qrexec/qrexec/tools/qubes_policy_lint.py:parse_file` (89-144) — local CLI linter using `StringPolicy`, does not follow filesystem includes. Clean.

### Confidence
- **low** (under Qubes OS defaults, where `policy.Replace` and `policy.include.Replace` are disabled for all guests; **medium** specifically for opt-in restricted AdminVM setups delegating service-scoped `!include-service` files via `policy.include.Replace`). Code path and missing bounds check are directly verified in source and previously reproduced live in the tracker.

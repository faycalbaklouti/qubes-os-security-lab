# Bug-Class Sweep Checklist: Q43-D-0024

Chunk: `Q43-D-0024` (`r43`, class `R43D`, 402 lines, 33 functions)
Files:
- `qubes-core-qrexec/qrexec/policy/admin.py` (lines 1-328, 23 functions)
- `qubes-core-qrexec/qrexec/policy/admin_client.py` (lines 1-74, 10 functions)

## Reachability and Trust-Boundary Context

- All nine `PolicyAdmin` RPC services (`policy.List`, `policy.Get`, `policy.GetFiles`, `policy.Replace`, `policy.Remove`, `policy.include.List`, `policy.include.Get`, `policy.include.Replace`, `policy.include.Remove`) are installed in dom0 as symlinks `/etc/qubes-rpc/policy.* -> /usr/bin/qubes-policy-admin` (`qubes-core-qrexec/Makefile:57-60`, `rpm_spec/qubes-qrexec-dom0.spec.in:115-123`).
- `policy.d/90-admin-policy-default.policy:16-25` routes read-only services to `include/admin-policy-ro` and read-write services to `include/admin-policy-rwx`. Both include files ship empty (aside from `admin-policy-ro` including `admin-policy-rwx`), and no other shipped policy file in `r43` grants any qube access to `policy.*`. `90-admin-policy-default.policy:8-10` explicitly warns that these services effectively grant full control over the system and should be allowed only to trusted qubes.
- `PolicyClient` (`admin_client.py`) runs in dom0 (or a trusted AdminVM) inside operator CLI/GUI tools (`qubes-policy`, `qubes-policy-editor`, `qubes-global-config`, `qubes-policy-editor-gui`) and invokes `qrexec.client.call("dom0", ...)`, receiving responses only from trusted dom0.

## Per-Class Sweep Results

### a. C memory & integer safety
- Checked: `admin.py:1-328`, `admin_client.py:1-74`.
- Finding: Not applicable (pure Python modules; no C code, no `ctypes`/`cffi`, no manual buffer or integer-size arithmetic). No leads.

### b. Shared memory & double-fetch
- Checked: `admin.py:130-141` (`_lock`), `admin.py:180-185` (`_common_get`), `admin.py:199-219` (`_common_replace`), `admin.py:233-241` (`_common_remove`), `admin.py:303-324` (`_check_token`).
- Finding: No shared memory or Xen grant ring access. All `PolicyAdmin` operations serialize under `fcntl.flock(lock_fd, LOCK_EX)` on `self.policy_path` (`admin.py:118`, `136-141`), matching `policy.RegisterArgument`'s lock target (`qubes-rpc-dom0/policy.RegisterArgument:76-87`). Between `_get_path`'s `path.resolve()` and `_common_get`/`_common_replace`/`_common_remove`, only dom0 root/qubes processes can modify `/etc/qubes/policy.d` (`0775 root:qubes`). No cross-boundary TOCTOU or double-fetch defect.

### c. Path, filename & filesystem safety
- Checked: `admin.py:57` (`RENAME_PREFIX = "!"`), `admin.py:78-80` (`__init__`), `admin.py:91-96` (`RPCNAME_ALLOWED_CHARSET`), `admin.py:153-165` (`_common_list`), `admin.py:210-219` (`_common_replace` temp write/chmod/chown/rename), `admin.py:245-273` (`policy_get_files`), `admin.py:277-291` (`_get_path`), `admin.py:293-301` (`_validate` -> `ValidateParser`).
- Finding:
  - Direct filename traversal blocked: `_get_path` (`admin.py:278-291`) enforces `^[a-z0-9_-]+$` via `re.compile(...).match(arg)` combined with `handle_request`'s `RPCNAME_ALLOWED_CHARSET` check (`admin.py:91`, which rejects `\n`, `/`, etc. so regex `$` trailing-newline matching cannot be reached), then checks `path.resolve().parent == dir_path` (`admin.py:285-286`), preventing `..` traversal and out-of-directory symlink resolution.
  - Non-security reliability issue (already tracked in `ADV:16-LOW-qrexec-policy-and-daemon-robustness`): `_common_replace` (`admin.py:57, 210-219`) writes temporary file `RENAME_PREFIX + path.name` (`!<name>.policy`) directly in `/etc/qubes/policy.d` with no `try/except` cleanup. Because `!` is not in `parser.FILENAME_ALLOWED_CHARSET` (`parser.py:64, 91-94`), an interrupted save leaves `!<name>.policy` on disk and causes `filter_filepaths()` to raise `AccessDenied` for all policy evaluations (fail-closed) until removed in dom0; also `PolicyCache`'s inotify watcher (`policy/utils.py:55-65`) marks the cache outdated on `IN_CREATE` during the brief write-to-rename window. Outside the Qubes threat model because `policy.Replace` is denied to all qubes by default and already grants full system control.
  - Non-security hardening issue (already tracked in tracker proof `QubesOS__qubes-core-qrexec__validateparser-include-bounds`, `EXP-U17-02`, classified `[bug:low]`): `_validate` (`admin.py:293-301`) invokes `ValidateParser(policy_path=self.policy_path, overrides={path: content})`, which resolves `!include`, `!include-service`, and `!include-dir` directives without confining targets inside `self.policy_path` (`parser.py:2095-2101, 2160-2174`), and also lacks cycle/depth detection (`RecursionError`). Requires an attacker already granted `policy.Replace` or `policy.include.Replace`, which is denied by default and equivalent to dom0 control.
  - `temp_path.chmod(0o664)` and `os.chown(temp_path, uid, gid)` (`admin.py:212-218`): `chown` silently ignores `(PermissionError, KeyError)` (expected when `qubes-policy-admin` runs as non-root `user:qubes` in dom0). No untrusted user has write access to `/etc/qubes/policy.d` (`0775 root:qubes`) to plant a symlink at `!<name>.policy`.

### d. Protocol framing & escaping
- Checked: `admin.py:91-116`, `admin.py:153-165`, `admin.py:179-185`, `admin.py:199-208`, `admin.py:245-273`, `admin.py:303-324`; `admin_client.py:42-74`; `qubes_policy_admin.py:41-71`.
- Finding:
  - Token framing in `_common_replace` (`admin.py:200-204`) splits strictly once on `b"\n"`; `PolicyClient.policy_replace` (`admin_client.py:57`) prepends `token + "\n" + content`. A caller supplying a newline in `token` is already the trusted operator providing `content`, and `_check_token` only accepts `b"any"`, `b"new"`, or exact `b"sha256:<hex>"`.
  - `_common_list` (`admin.py:165`) joins filenames with `\n` and encodes ASCII; `PolicyClient.policy_list` (`admin_client.py:43`) splits on `\n` (returning `[""]` on an empty response, a known functional quirk handled by callers like `qubes_config/global_config/policy_manager.py:69-72`).
  - `policy_get_files` (`admin.py:247-255, 273`) rejects empty or invalid service names (including `+`) via `get_invalid_characters(arg, disallowed="+")`. Note that for included files under `policy_path/include/`, `rule.filepath.relative_to(self.policy_path)` succeeds and appends `rule.filepath.stem` without the `include/` prefix (`admin.py:265-269`), a minor functional quirk with no security impact.
  - No HTML/XML/shell/regex/Pango markup interpretation in either file.

### e. Command & option injection (Shell/C/Python)
- Checked: `admin.py:1-328`, `admin_client.py:41-74`, and callee `qrexec/client.py:36-55, 100-118`.
- Finding:
  - `admin.py` executes no subprocesses, `eval`, `exec`, or dynamic imports; `_find_method` (`admin.py:121-128`) dispatches strictly to methods decorated with `@method` (`hasattr(func, "api_service_name")` and exact equality).
  - `admin_client.py:73-74` calls `qrexec.client.call("dom0", service_name, arg, input=payload)`, which builds an argument list `[QREXEC_CLIENT_DOM0, "-d", dest, f"DEFAULT:QUBESRPC {rpcname} dom0"]` or `[QREXEC_CLIENT_VM, "--", dest, rpcname]` (`client.py:107-116`) and passes it to `subprocess.check_output(command, ...)` without `shell=True`. `make_command` (`client.py:100-105`) asserts no `"+"` or `" "` in `rpcname` and no `" "` in `arg`; `dest` is hardcoded to `"dom0"`.
  - Note: in `r44`, `admin_client.py:140-147` added stderr exception deserialization via `globals()[stderr_exc_type]` gated by `issubclass(exception, PolicyAdminException)` (only trusting dom0 stderr), whereas `r43` does not have that code at all.

### f. Policy, authorization & state machine
- Checked: `admin.py:82-128, 145-273, 293-325`; `policy.d/90-admin-policy-default.policy`; `policy.d/include/admin-policy-ro`; `policy.d/include/admin-policy-rwx`; `qubes_policy_admin.py:41-71`.
- Finding:
  - Default authorization is fail-closed: all 9 `policy.*` services delegate to empty `include/admin-policy-ro` or `include/admin-policy-rwx`, so no untrusted qube (AppVM, DispVM, TemplateVM, NetVM, USBVM, or stock GuiVM) can invoke any `PolicyAdmin` method under Qubes OS defaults.
  - Note on `r43` exception hierarchy (`admin.py:41` vs `qubes_policy_admin.py:54-68`): in `r43`, `PolicyAdminTokenException` inherits from `Exception` instead of `PolicyAdminException` (fixed in `r44`, `admin.py:41`). As a result, token mismatches (`_check_token` lines 309, 318, 324) fall into the broad `except Exception:` branch in `qubes_policy_admin.py:60`, logging a traceback and exiting 2 with `"Internal error..."` instead of exiting 1 with the token error message. This is a functional/UX bug only; no privilege or isolation bypass occurs because the operation is still aborted before any write or unlink.
  - Note on `ValidateParser` vs runtime policy (`admin.py:295-297`): `_validate` validates only `self.policy_path` (`/etc/qubes/policy.d`), not `RUNTIME_POLICY_PATH` (`/run/qubes/policy.d`), and `policy_get_files` (`admin.py:259`) likewise reads only `self.policy_path`. This does not enable a policy bypass by untrusted qubes.

### g. Network & firewall
- Checked: `admin.py:1-328`, `admin_client.py:1-74`.
- Finding: Not applicable (no networking, sockets, nftables/iptables, DNS, or proxy logic). No leads.

### h. Error paths & resource exhaustion
- Checked: `admin.py:130-141` (`_lock`), `admin.py:199-219` (`_common_replace`), `admin.py:233-241` (`_common_remove`), `admin.py:293-301` (`_validate`), `qubes_policy_admin.py:49` (`sys.stdin.buffer.read()`).
- Finding:
  - `_lock` properly closes `lock_fd` in a `finally:` block (`admin.py:136-141`), preventing FD leaks.
  - `_common_replace` does not clean up `temp_path` (`!<name>.policy`) if `write_bytes`, `chmod`, or `rename` fails, leaving an invalid filename that blocks policy loading until removed (documented above and in `ADV:16-LOW`; requires already-authorized `policy.Replace` caller).
  - Unbounded `payload = sys.stdin.buffer.read()` in `qubes_policy_admin.py:49` and unbounded recursion in `ValidateParser` (`!include` cycle) could consume memory/CPU in dom0 only if an untrusted qube were explicitly granted `policy.Replace` or `policy.include.Replace`; under Qubes OS defaults no qube has access, and any qube granted `policy.Replace` already has full control over the system by design.
  - `UnicodeDecodeError` in `_common_replace` (`admin.py:207`) on non-UTF-8 payload falls through to `qubes_policy_admin.py:60` (exit 2, no partial write).

### i. Historical QSB & duplicate check
- Checked: `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`.
- Historical QSBs/advisories/proofs matched for `qrexec/policy/admin.py` and `admin_client.py`:
  - `ADV:16-LOW-qrexec-policy-and-daemon-robustness` (`ref/tracker/advisories/02-outside-threat-model-worth-fixing/16-LOW-qrexec-policy-and-daemon-robustness.md`): covers `RENAME_PREFIX = "!"` interrupted-save fail-closed reliability bug in `admin.py:57, 210-219`; rated LOW and outside threat model.
  - `proofs/QubesOS__qubes-core-qrexec__validateparser-include-bounds/` (`EXP-U17-02`): covers `ValidateParser` opening `!include`/`!include-service`/`!include-dir` paths outside `policy_path` when called from `PolicyAdmin._validate`; downgraded to `[bug:low]` non-security hardening bug with no security impact under default or common Qubes OS configurations.
  - `verification/adversarial-review/third-pass/h02-qrexec-policy-result.json`: explicitly evaluated and rejected `PolicyAdmin` / `ValidateParser` leads because `90-admin-policy-default.policy` denies all `policy.*` calls by default and `policy.Replace` grants full system control.
  - `r43` vs `r44` diff verified: `r44` only refines exception subclasses (`PolicyAdminTokenException(PolicyAdminException)` and `PolicyAdminFileNotFoundException`/`Protocol`/`Syntax`/`InvalidFileName`/`InvalidFilePathException`), wraps `Path(policy_path)` in `__init__`, and adds `is_include` + typed exception parsing on stderr in `admin_client.py`. No security vulnerability fix was backport-missed between `r44` and `r43` in these two files.

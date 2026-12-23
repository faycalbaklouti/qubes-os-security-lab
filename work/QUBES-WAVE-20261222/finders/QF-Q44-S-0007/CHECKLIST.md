# Bug-Class Sweep Checklist - Q44-S-0007

Chunk: `Q44-S-0007` (tree `r44`, class `S`, 531 lines, 13 functions)
Files:
- `qubes-core-qrexec/qrexec/tools/qubes_policy.py` (1-138)
- `qubes-core-qrexec/qrexec/tools/qubes_policy_editor.py` (1-203)
- `qubes-core-qrexec/qrexec/tools/qubes_policy_lint.py` (1-190)

Reachability context verified across `trees/r44`:
All three files are local CLI utilities installed under `/usr/bin/qubes-policy`, `/usr/bin/qubes-policy-editor`, and `/usr/bin/qubes-policy-lint` (`setup.py:17-42`, `rpm_spec/qubes-qrexec.spec.in:135-138`, `debian/qubes-core-qrexec.install:17-20`). No qrexec RPC handler, `qubesd` endpoint, `qrexec-daemon`, GUI daemon, or guest-reachable service invokes any of them. `qubes_policy.py` and `qubes_policy_editor.py` act as `PolicyClient` frontends calling dom0 `policy.*` services (`admin_client.py:55-145`), which are denied to untrusted qubes under defaults (`policy.d/90-admin-policy-default.policy:16-25`, empty `policy.d/include/admin-policy-rwx`). `qubes_policy_lint.py` is called directly from the CLI, in-process by `qubes_policy_editor.py:39,160`, and by optional Vim compiler/ALE plugins (`vim/compiler/qrexec.vim:21,23`, `vim/ale_linters/qrexecpolicy/qubes_policy_lint.vim:9`).

## a. C memory & integer safety
- Checked: All three files (`qubes_policy.py:1-138`, `qubes_policy_editor.py:1-203`, `qubes_policy_lint.py:1-190`).
- Result: Clean (pure Python 3; no C code, no `ctypes`/FFI, no manual buffers, no native integer arithmetic or vchan/socket partial I/O).

## b. Shared memory & double-fetch
- Checked: All three files (`qubes_policy.py:83-138`, `qubes_policy_editor.py:70-168`, `qubes_policy_lint.py:47-186`) plus temp-file lifecycle in `qubes_policy_editor.py:96-128`.
- Result: Clean. No Xen grant rings, vchan rings, X11 SHM, QubesDB, or XenStore reads. `qubes_policy_editor.py:96` creates its temporary file via `tempfile.NamedTemporaryFile(suffix=suffix, delete=False)` (`O_CREAT|O_EXCL`, mode `0600`) and holds the open file object until line 127, avoiding cross-user `/tmp` TOCTOU races. Optimistic concurrency against concurrent policy edits in dom0 is protected by passing the SHA-256 `token` from `policy_get` (`qubes_policy_editor.py:83,116`) checked under an exclusive directory `flock` in dom0 (`qrexec/policy/admin.py:149,160-171,335-356`).

## c. Path, filename & filesystem safety
- Checked:
  - `qubes_policy.py:104-116` (`include/` stripping and `set(name) - RPCNAME_ALLOWED_CHARSET`).
  - `qubes_policy_editor.py:42-60` (`validate_name`), `77-80` (`suffix` construction), `96-110` (`NamedTemporaryFile` write/read), `127-128` (`close`/`os.remove`).
  - `qubes_policy_lint.py:47-63` (`retrieve_list`), `66-86` (`parse_string_policy`), `110-128` (`!include`, `!include-service`, `!include-dir` handling).
- Result: Clean for cross-boundary security.
  - Both `qubes_policy.py:110` and `qubes_policy_editor.py:48` restrict `name` to `RPCNAME_ALLOWED_CHARSET` (`A-Za-z0-9+-._`, `qrexec/__init__.py:48-50`), blocking `/`, NUL, control characters, and whitespace. Although `.` (including `..`) and uppercase characters pass `RPCNAME_ALLOWED_CHARSET`, they cannot escape `/tmp` when used as a `NamedTemporaryFile` suffix (`qubes_policy_editor.py:77-80,96`), and dom0's `PolicyAdmin._get_path` enforces `^[a-z0-9_-]+$` plus `path.resolve().parent == dir_path` (`qrexec/policy/admin.py:296-308`).
  - `qubes_policy_lint.py:66-86` uses `StringPolicy` backed by `StringLoader` (`io.StringIO` over an in-memory dict, `qrexec/policy/parser.py:2376-2429`) and skips `!include-dir` (`qubes_policy_lint.py:120-128`), so `!include*` directives in a linted file never traverse or read files on disk.
  - `qubes_policy_editor.py:96` creates `0600` temp files; exiting early on lint failure (`q` at `qubes_policy_editor.py:139-140`), editor error (`qubes_policy_editor.py:152-154`), or `policy_replace` error (`qubes_policy_editor.py:119-125`, intentional so edits are not lost) leaves the `0600` temp file in `/tmp` owned by the invoking user (local cleanup/usability issue only).

## d. Protocol framing & escaping
- Checked:
  - `qubes_policy.py:83-96` (`PolicyClient` calls and `print` output), `106-116` (`name` validation).
  - `qubes_policy_editor.py:70-128` (`PolicyClient` calls with `token` and `content`).
  - `qubes_policy_lint.py:54-63` (line reading), `66-86` (`StringPolicy` dict keys), `100-144` (line parsing and error formatting).
  - Downstream transport in `qrexec/policy/admin_client.py:55-145` and `qrexec/client.py:36-104`.
- Result: Clean for cross-boundary security.
  - `RPCNAME_ALLOWED_CHARSET` blocks spaces, newlines, and control characters in RPC arguments before `make_command` (`qrexec/client.py:90-104`).
  - In `qubes_policy_editor.py:83,113-118`, `token` is either `"new"` or the `sha256:<hex>` first line returned by trusted dom0 `policy.Get` (`admin_client.py:72-75`), preventing newline framing injection into `token + "\n" + content`.
  - Local functional quirk (not security): in `qubes_policy_lint.py:69-80`, if a policy line has `!include __main__` or (with `-i`) `!include inc`, setting `included_path: ""` in the `StringPolicy` dictionary overwrites the `"__main__"` or `"inc"` entry and silently passes lint. Dom0 still runs full `ValidateParser` on `policy.Replace` (`qrexec/policy/admin.py:239,325-333`).

## e. Command & option injection (Shell/C/Python)
- Checked:
  - `qubes_policy.py:83-138` -> `PolicyClient.call` -> `qrexec.client.call` (`subprocess.check_output` with argv list, no shell; `qrexec/client.py:55,95-103`).
  - `qubes_policy_editor.py:148-154`:
    ```python
    edit_cmd = "${VISUAL:-${EDITOR:-vi}} -- " + self.tmpfile_name
    subprocess.run(edit_cmd, shell=True, check=True)
    ```
  - `qubes_policy_editor.py:156-160`: `lint_args = ["--", self.tmpfile_name]` passed directly to in-process `lint(lint_args)` (no shell, `--` option terminator present).
  - `qubes_policy_lint.py:1-190`: no subprocess execution or dynamic eval anywhere.
- Result: Clean for cross-boundary security.
  - `qubes_policy_editor.py:149-151` uses `shell=True` with unquoted `self.tmpfile_name`. Because `self.policy` is restricted to `RPCNAME_ALLOWED_CHARSET` (`A-Za-z0-9+-._`, `qubes_policy_editor.py:48-55`), the user-supplied filename suffix contains no shell metacharacters, whitespace, quotes, or glob characters, and `--` terminates editor options. The only unquoted shell-controllable component is `tempfile.gettempdir()` (`$TMPDIR`/`$TEMP`/`$TMP`), which belongs to the same local process environment as `$VISUAL` and `$EDITOR` (already evaluated by `/bin/sh -c`). No untrusted qube controls these variables or invokes `qubes-policy-editor`. Noted as a local code-hygiene bug (missing `shlex.quote(self.tmpfile_name)` breaks if local `$TMPDIR` contains spaces); previously triaged the same way in `ref/tracker/audit/phase1/qrexec.md:136`.
  - In `qubes_policy.py`, `qrexec.client.make_command` places `arg` after `+` (`f"{rpcname}+{arg}"`) and uses `--` for `qrexec-client-vm` (`client.py:93-101`), preventing option injection from `-`-prefixed names.

## f. Policy, authorization & state machine
- Checked:
  - `qubes_policy.py:83-138`, `qubes_policy_editor.py:70-199`, `qubes_policy_lint.py:66-186`.
  - `r43` vs `r44` diffs for `qubes_policy.py` and `qubes_policy_editor.py`.
  - Server-side enforcement in `qrexec/policy/admin.py:108-356` and `policy.d/90-admin-policy-default.policy:16-25`.
- Result: Clean for cross-boundary security.
  - All authorization and policy validation boundaries live in dom0 (`qrexec-policy-daemon` checking `policy.*` calls against `90-admin-policy-default.policy` and `PolicyAdmin._validate` running `ValidateParser` under `flock`).
  - Removing the `IN_DOM0 and os.getuid() != 0` guard between `r43` and `r44` in `qubes_policy.py` and `qubes_policy_editor.py` does not weaken a Qubes trust boundary: dom0 is a single trust domain and `PolicyAdmin` creates policy files with mode `0664` (`root:qubes`, `admin.py:242-249`).
  - Local functional bugs (not security):
    - `qubes_policy_editor.py:157-158` unconditionally passes `--include-service` to `qubes_policy_lint` for all `include/` files, even though `include/` files included via `!include` (such as `include/admin-policy-ro`) use full 5-column policy syntax rather than 3-column service-include syntax. This fails closed (blocks editor save) and cannot weaken policy enforcement.
    - `qubes_policy_editor.py:188` calls `parser.parse_args()` instead of `parser.parse_args(args)`, ignoring the `args` parameter of `main(args=None)`.
    - `qubes_policy_editor.py:51-53` passes `file=sys.stderr` to `.format(...)` instead of `print(...)`.

## g. Network & firewall
- Checked: All three files (`qubes_policy.py`, `qubes_policy_editor.py`, `qubes_policy_lint.py`).
- Result: Clean (not applicable; no networking, sockets, nftables/iptables, DNS, or proxy logic).

## h. Error paths & resource exhaustion
- Checked:
  - `qubes_policy.py:91` (`sys.stdin.read()`), `130-138` (`CalledProcessError` and `PolicyAdminException` handlers).
  - `qubes_policy_editor.py:82-93` (exception handling on `policy_get`), `112-125` (exception handling on `policy_replace`), `130-142` (recursive `get_reply`), `150-168` (`lint_policy` exception paths).
  - `qubes_policy_lint.py:55,59` (`readlines()`), `60-63` (`FileNotFoundError`), `103-105,127-128` (no-op `lineno += 1`), `142-144` (`sys.exit(1)` inside `parse_file`), `177-186` (dead `except PolicySyntaxError` in `main`).
- Result: Clean for cross-boundary security.
  - None of these error paths can be triggered by an untrusted qube across a trust boundary.
  - Local CLI robustness defects noted:
    - `qubes_policy.py:132`: `e.output.decode()` can raise `UnicodeDecodeError` on non-UTF-8 subprocess output.
    - `qubes_policy_editor.py:82-93`: `PolicyAdminException` subclasses other than `PolicyAdminFileNotFoundException` (for example `PolicyAdminInvalidFileNameException` when passing uppercase or `.` names that pass `validate_name` but fail dom0's `^[a-z0-9_-]+$`) are uncaught; `subprocess.CalledProcessError` is uncaught on `policy_replace` (`qubes_policy_editor.py:112-125`); `get_reply` (`qubes_policy_editor.py:130-142`) uses unbounded recursion on invalid interactive input and does not clean up `tmpfile_name` on `q` or `EOFError`.
    - `qubes_policy_lint.py:60-63,142-144,177-186`: `FileNotFoundError` escapes `main` with a traceback; `parse_file` calls `sys.exit(1)` on the first failing file, making `main`'s `except PolicySyntaxError` dead code and skipping remaining CLI files.

## i. Historical QSB & duplicate check
- Checked: `/srv/lanes/qubeswave/history.tsv` (all 15 `QSB-*` entries touching `qubes-core-qrexec`, including `QSB-038`, `QSB-087`, `QSB-089`, `QSB-099`, `QSB-118`, `QSB-119`, `QSB-120`, plus all `ADV:*` entries referencing `qubes-core-qrexec`) and `/srv/lanes/qubeswave/ref/tracker/`.
- Result: Clean.
  - No historical QSB targeted `qubes_policy.py`, `qubes_policy_editor.py`, or `qubes_policy_lint.py`.
  - `QSB-099` (`policy.RegisterArgument` policy leak) and `ADV:16-LOW-qrexec-policy-and-daemon-robustness` (`qrexec/policy/admin.py`, `parser.py`, `qrexec_policy_exec.py`) are outside chunk `Q44-S-0007` and have no sibling defect in these three CLI tools.
  - `ref/tracker/audit/phase1/qrexec.md:136` previously reviewed bandit B602 on `qubes_policy_editor.py:151` (`shell=True`) and independently dismissed it as non-cross-boundary injection (`$EDITOR` expansion intended, suffix charset-checked, optional `shlex.quote` hardening).
  - `r43` vs `r44` delta check (`r43-delta.tsv:87,89,90`): `qubes_policy_lint.py` is identical between `r43` and `r44`; `qubes_policy.py` and `qubes_policy_editor.py` were refactored in `r44` to remove deprecated `policy_include_*` wrappers, catch `PolicyAdminException`, and drop the dom0 `os.getuid() != 0` check, introducing no cross-boundary vulnerabilities.

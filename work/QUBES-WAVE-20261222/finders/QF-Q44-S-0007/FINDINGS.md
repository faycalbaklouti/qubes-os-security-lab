No leads

All 13 functions across `qubes-core-qrexec/qrexec/tools/qubes_policy.py`, `qubes-core-qrexec/qrexec/tools/qubes_policy_editor.py`, and `qubes-core-qrexec/qrexec/tools/qubes_policy_lint.py` are local CLI utilities with no guest-reachable callers or cross-boundary trust-enforcement role under Qubes OS defaults.

Why each bug-class sweep came back clean:
- **a. C memory & integer safety:** Pure Python 3 modules with no C code, FFI, or manual memory/buffer handling.
- **b. Shared memory & double-fetch:** No vchan/grant/SHM/QubesDB/XenStore access; `qubes_policy_editor.py:96` uses `NamedTemporaryFile(delete=False)` (`O_CREAT|O_EXCL`, mode `0600`) and passes dom0's SHA-256 token to `policy_replace` (`qubes_policy_editor.py:83,116`).
- **c. Path, filename & filesystem safety:** `qubes_policy.py:110` and `qubes_policy_editor.py:48` restrict names to `RPCNAME_ALLOWED_CHARSET` (no `/`, whitespace, or control bytes), dom0 `PolicyAdmin._get_path` enforces `^[a-z0-9_-]+$` and resolved-parent containment server-side (`qrexec/policy/admin.py:296-308`), and `qubes_policy_lint.py:66-86` parses policies via in-memory `StringPolicy` (`io.StringIO`) without reading included files from disk.
- **d. Protocol framing & escaping:** RPC arguments are charset-restricted before `qrexec.client.make_command`, and `qubes_policy_editor.py` only uses `"new"` or trusted dom0 tokens in `token + "\n" + content`.
- **e. Command & option injection:** `qubes_policy.py` calls `subprocess.check_output` with argv lists (no shell); `qubes_policy_lint.py` executes no subprocesses; `qubes_policy_editor.py:149-151` runs `${VISUAL:-${EDITOR:-vi}} -- ` + `self.tmpfile_name` with `shell=True`, where the suffix is restricted to `[A-Za-z0-9+-._]` and only same-user local environment variables (`$VISUAL`, `$EDITOR`, `$TMPDIR`) influence the command string (no untrusted qube controls them).
- **f. Policy, authorization & state machine:** Authorization and full policy validation (`ValidateParser` under `flock`) are enforced server-side in dom0 (`qrexec/policy/admin.py`, `policy.d/90-admin-policy-default.policy`), not in these local client scripts.
- **g. Network & firewall:** No networking or firewall code exists in this chunk.
- **h. Error paths & resource exhaustion:** No error path or unbounded read is reachable by an untrusted qube across a trust boundary.
- **i. Historical QSB & duplicate check:** Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`; no past QSB affects these three files, and the local `shell=True` construct at `qubes_policy_editor.py:151` matches the prior non-security triage in `ref/tracker/audit/phase1/qrexec.md:136`.

Non-security local functional/hygiene bugs noted (not cross-boundary leads):
- `qubes_policy_editor.py:51-53`: `file=sys.stderr` is passed to `str.format(...)` instead of `print(...)`.
- `qubes_policy_editor.py:82-93,112-125`: uncaught `PolicyAdminException` subclasses on `policy_get` (e.g., uppercase/dot names passing `validate_name` but rejected by dom0's `^[a-z0-9_-]+$`) and uncaught `CalledProcessError` on `policy_replace`.
- `qubes_policy_editor.py:139-140,152-154`: exiting via `q` or editor failure leaves the `0600` temp file in `/tmp`; `get_reply` recurses without bound on invalid stdin.
- `qubes_policy_editor.py:149-151`: unquoted `self.tmpfile_name` with `shell=True` breaks if local `$TMPDIR` contains spaces (`shlex.quote` recommended as local hygiene).
- `qubes_policy_editor.py:157-158`: passes `--include-service` to `qubes_policy_lint` for all `include/` files, breaking linting of `!include` files that use 5-column rules.
- `qubes_policy_editor.py:188`: `parser.parse_args()` ignores the `args` parameter of `main(args=None)`.
- `qubes_policy_lint.py:69-80`: `included_path` equal to `"__main__"` (or `"inc"` with `-i`) overwrites the policy dict entry in `parse_string_policy` and skips linting that line.
- `qubes_policy_lint.py:104,127,144,182-183`: `lineno += 1` inside `enumerate` is a no-op; `parse_file` calls `sys.exit(1)` directly, making `main`'s `except PolicySyntaxError` dead code and stopping multi-file runs at the first error.

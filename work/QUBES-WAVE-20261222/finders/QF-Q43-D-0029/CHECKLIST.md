# Bug-Class Sweep Checklist: Q43-D-0029

Chunk: `Q43-D-0029` | tree: `r43` | class: `R43D` | 648 lines | 12 functions
Files:
- `qubes-core-qrexec/qrexec/tools/qrexec_policy_graph.py:1-213`
- `qubes-core-qrexec/qrexec/tools/qubes_policy.py:1-156`
- `qubes-core-qrexec/qrexec/tools/qubes_policy_admin.py:1-75`
- `qubes-core-qrexec/qrexec/tools/qubes_policy_editor.py:1-204`

## a. C memory & integer safety
- Checked: All four files are pure Python (`lang=py`) with standard-library imports only (`argparse`, `json`, `pathlib`, `sys`, `os`, `subprocess`, `logging`, `tempfile`) plus pure-Python `qrexec` modules. No C, `ctypes`, `cffi`, or manual memory/buffer math exists in the chunk.
- Found: Clean (not applicable to pure-Python code).

## b. Shared memory & double-fetch
- Checked:
  - `qrexec_policy_graph.py:135-139,164`: single snapshot read of `system_info` (`utils.get_system_info()` or JSON file) and single load of `parser.FilePolicy(policy_path=args.policy_dir)`.
  - `qubes_policy_admin.py:49-53`: reads stdin once and delegates to `PolicyAdmin.handle_request`, which acquires an exclusive `fcntl.flock` on `POLICYPATH` (`qrexec/policy/admin.py:130-141`) and verifies SHA-256 compare-and-swap tokens (`admin.py:301-323`).
  - `qubes_policy_editor.py:67,77,88-115`: carries the SHA-256 token (or `"new"`) from `policy_get` to `policy_replace`; re-opens `tmpfile.name` at lines 94 and 102, but `tmpfile` is created via `tempfile.NamedTemporaryFile` (`0600`, `O_CREAT|O_EXCL`) in sticky `/tmp` owned by the local admin user (single-user dom0/AdminVM, no cross-boundary double-fetch).
- Found: Clean.

## c. Path, filename & filesystem safety
- Checked:
  - `qrexec_policy_graph.py:131-137,164`: `--output`, `--system-info`, and `--policy-dir` come strictly from local dom0 admin CLI flags.
  - `qubes_policy.py:127-138`: strips a single leading `"include/"` prefix and enforces `set(name) - RPCNAME_ALLOWED_CHARSET` (`[A-Za-z0-9+-._]`, blocking `/` and NUL). Server-side `PolicyAdmin._get_path` (`admin.py:276-289`) further restricts names to `^[a-z0-9_-]+$` and verifies `path.resolve().parent == dir_path`.
  - `qubes_policy_admin.py:35-39,51-53`: writes log to `/var/log/qubes/policy-admin.log` (dom0 `/var/log/qubes` is `2770 root:qubes` per `core-dom0.spec.in:624`) and delegates all policy file path handling to `PolicyAdmin(POLICYPATH)`. (Note: `ValidateParser` `!include`/`!include-dir` path traversal lives in `qrexec/policy/parser.py`, outside this chunk, and was already analyzed in `EXP-U17-ver`.)
  - `qubes_policy_editor.py:43-55,86-115,192-199`: strips a single leading `"include/"` prefix, validates `name` against `RPCNAME_ALLOWED_CHARSET` (so `include/../foo` is rejected because `/` is disallowed), strips a single trailing `.policy`, creates an exclusive `0600` temp file with `NamedTemporaryFile`, and closes/deletes it at line 115 (and via `delete=True` on exit).
- Found: Clean (no cross-boundary path/filesystem vulnerability in chunk).

## d. Protocol framing & escaping
- Checked:
  - `qrexec_policy_graph.py:95-106`: formats Graphviz DOT output (`"source" -> "target" [label="..." color=...];`). `service`, `argument`, `source`, `target`, and `action` are parsed and constrained by `qrexec/policy/parser.py` (`RPCNAME_ALLOWED_CHARSET` = `[A-Za-z0-9+-._]`, valid domain/token identifiers, valid action keywords), preventing quote, newline, or DOT attribute injection.
  - `qubes_policy.py:84-113` and `qrexec/policy/admin_client.py:42-70`: client side of newline-delimited `<token>\n<content>` protocol talking to higher-trust dom0 `PolicyAdmin`.
  - `qubes_policy_admin.py:41-47`: splits `QREXEC_SERVICE_FULL_NAME` on the first `+` (`split("+", 1)`), matching qrexec multiplexer dispatch to `/etc/qubes-rpc/<service_name>`.
  - `qubes_policy_admin.py:54-67`: logs `PolicyAdminException` (`exc`) via `logging.warning` to `/var/log/qubes/policy-admin.log` (for `policy.Replace` callers, `PolicySyntaxError` messages embed the invalid token from `payload`, allowing oversized log entries if unbounded input reaches validation; covered alongside Lead 01). Also observed two non-security `r43`-only quirks fixed in `r44`: errors print to stdout at lines 58 and 64, and `PolicyAdminTokenException` does not inherit from `PolicyAdminException` (`admin.py:41`), causing token mismatches to fall into `except Exception:` at line 60.
  - `qubes_policy_editor.py:70-74,80-84`: matches exact `"Not found: <path>\n"` error text returned by dom0 `qubes-policy-admin`.
- Found: Clean for framing/escaping across trust boundaries (oversized syntax-error logging on `policy.Replace` noted under Lead 01).

## e. Command & option injection (Shell/C/Python)
- Checked:
  - `qrexec_policy_graph.py`: no subprocess or shell execution.
  - `qubes_policy.py:84-113,146`: uses `PolicyClient` -> `qrexec.client.call` (`qrexec/client.py:49-54,104-120`), which uses `subprocess.check_output` with an argv list (`shell=False`) and `--` before `dest` for `qrexec-client-vm`.
  - `qubes_policy_admin.py`: no subprocess or shell execution; reads only qrexec-populated `QREXEC_SERVICE_FULL_NAME` and `QREXEC_REMOTE_DOMAIN`.
  - `qubes_policy_editor.py:143-152`: runs `edit_cmd = "${VISUAL:-${EDITOR:-vi}} " + path` and `lint_cmd = "qubes-policy-lint [--include-service] " + path` with `subprocess.run(..., shell=True, check=True)`. `name` is restricted to `RPCNAME_ALLOWED_CHARSET` (`[A-Za-z0-9+-._]`, no shell metacharacters or whitespace), while the directory prefix of `path` comes from local `tempfile.gettempdir()` (`$TMPDIR`/`$TEMP`/`$TMP`). Using `shell=True` without `shlex.quote(path)` or `--` is a local-only hygiene bug if the local user sets a malformed `$TMPDIR` (partially refactored in `r44` to invoke `qubes_policy_lint.main(["--", self.tmpfile_name])` directly), but no untrusted qube invokes `qubes-policy-editor` or controls its environment/arguments, and the local user already controls `$VISUAL`/`$EDITOR`.
- Found: Clean under the cross-boundary threat model (local-only `shell=True` hygiene defect noted).

## f. Policy, authorization & state machine
- Checked:
  - `qrexec_policy_graph.py:81-106,141-205`: read-only policy evaluation/visualization CLI. Observed two minor local functional quirks (no security impact): line 144 `not key.startswith("uuid")` drops any VM whose name starts with `uuid` (unlike line 156 `not dom.startswith("uuid:")`), and line 183 `service + (argument or "")` raises `TypeError` when `--service` is passed and a wildcard `*` service rule (`service is None`) is present.
  - `qubes_policy.py:119-121` and `qubes_policy_editor.py:188-190`: enforce local root check in dom0 (`if IN_DOM0 and os.getuid() != 0`); remote AdminVM access is governed by dom0 qrexec policy (`policy.d/90-admin-policy-default.policy`).
  - `qubes_policy_admin.py:44-53`: relies on dom0 qrexec policy (`policy.d/90-admin-policy-default.policy`, `include/admin-policy-ro`, `include/admin-policy-rwx`) to authorize callers per service and delegates to `PolicyAdmin.handle_request` (`admin.py:82-119`). However, `qubes_policy_admin.py:49` reads the entire stdin stream into memory BEFORE `PolicyAdmin.handle_request` checks `func.api_no_payload`, `func.api_no_arg`, or argument validity.
- Found: Ordering/validation gap at `qubes_policy_admin.py:49` -> **LEAD Q43-D-0029-01**.

## g. Network & firewall
- Checked: None of the four files touch network interfaces, firewall rules, nftables/iptables, routing, conntrack, DNS, or proxy configuration.
- Found: Clean (not applicable).

## h. Error paths & resource exhaustion
- Checked:
  - `qubes_policy_admin.py:49`: `payload = sys.stdin.buffer.read()` performs a completely unbounded read of untrusted qrexec stdin into dom0 RAM before `PolicyAdmin.handle_request()` verifies `func.api_no_payload` or acquires `PolicyAdmin._lock()`. All five read-only services in `include/admin-policy-ro` (`policy.List`, `policy.include.List`, `policy.Get`, `policy.include.Get`, `policy.GetFiles`) declare `no_payload=True`, yet still buffer arbitrarily large stdin in dom0 memory. Concurrent qrexec calls spawn independent dom0 `qubes-policy-admin` processes before `_lock()`, multiplying memory consumption until dom0 OOM. In addition, `qubes_policy_admin.py:55-57` writes `PolicyAdminException` messages (which can include arbitrarily long invalid tokens from `policy.Replace` payloads) to `/var/log/qubes/policy-admin.log` without size truncation or logrotate rules in `qubes-core-qrexec`.
  - `qrexec_policy_graph.py:133,207-208`: `open(args.output, "w")` is not wrapped in `with`, leaking the FD if an exception occurs before exit (local CLI only).
  - `qubes_policy_editor.py:118-133`: `get_reply` recurses unboundedly on repeated invalid local stdin (local CLI only).
- Found: **LEAD Q43-D-0029-01** (`qubes_policy_admin.py:49`).

## i. Historical QSB & duplicate check
- Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - `QSB-099` (`policy.RegisterArgument` debug leak) and `QubesOS/qubes-core-qrexec#262` / `qubes-issues#11378` concern `qubes-rpc-dom0/policy.RegisterArgument`, outside this chunk.
  - `ADV:16-LOW-qrexec-policy-and-daemon-robustness` covered `qrexec/policy/admin.py` temp-file naming (`!file`), `parser.py` UUID self-target, `qrexec-daemon.c` slot leak / OOB log, and `qrexec_policy_exec.py --path` crash; none of the four tools in `Q43-D-0029` were reported there.
  - `ref/tracker/work/EXP-U17-ver/` covered `ValidateParser` `!include`/`!include-dir` path traversal in `qrexec/policy/parser.py` invoked via `qubes-policy-admin` (and confirmed live on Qubes 4.3.2 that `qubes-policy-admin` runs in dom0 as `user:qubes`); it did not report the unbounded `sys.stdin.buffer.read()` in `qubes_policy_admin.py:49`.
  - Compared against `/srv/lanes/qubeswave/trees/r44/qubes-core-qrexec/qrexec/tools/`: `r44` still has the exact same unbounded `payload = sys.stdin.buffer.read()` at `qubes_policy_admin.py:56`.
- Found: **LEAD Q43-D-0029-01** is new and present in both `r43` and `r44`.

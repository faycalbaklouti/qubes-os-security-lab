# Bug-Class Sweep Checklist: Q44-G-0052

Target file: `qubes-core-qrexec/qubes-rpc-dom0/policy.RegisterArgument` (tree `r44`, lines 1-151, 3 functions: `die`, `_lock`, `main`).
Comparison tree: `r43` (`qubes-core-qrexec/qubes-rpc-dom0/policy.RegisterArgument`, lines 1-151; diff is `+2/-2` lines: `MAX_ARGUMENT_LEN` changed from `64` to `65000` at line 67 and `+` added to `VALID_CHARS` at line 70).

## a. C memory & integer safety
- **Checked:** Full script `policy.RegisterArgument:1-151` is pure Python 3 with standard-library imports only (`contextlib`, `fcntl`, `logging`, `os`, `string`, `sys`, `pathlib`) plus `qrexec.policy.parser.FilePolicy` and `qrexec.POLICYPATH`. No C code, `ctypes`, `cffi`, or native extension bindings.
- **Length/boundary checks:** `sys.stdin.buffer.read(MAX_ARGUMENT_LEN)` followed by `sys.stdin.buffer.read(1)` (`policy.RegisterArgument:104-106`) bounds the per-call stdin read to `65001` bytes cleanly without integer truncation or off-by-one bugs. Note that `MAX_ARGUMENT_LEN = 65000` (line 67) is paired with a stale comment at lines 120-121 still referencing `64 bytes`.
- **Result:** Clean for memory/integer corruption; resource-consumption impact of `MAX_ARGUMENT_LEN = 65000` is tracked under class `h` (`LEAD Q44-G-0052-01`).

## b. Shared memory & double-fetch
- **Checked:** Script does not map vchan/Xen grant pages, X11 SHM, or QubesDB/XenStore directly; it reads stdin once into `untrusted_argument` (`policy.RegisterArgument:104-106`) and immediately closes stdin before acquiring `_lock()` at line 130.
- **Filesystem TOCTOU / concurrency:** `_lock()` (`policy.RegisterArgument:76-87`) takes `fcntl.flock(LOCK_EX)` on `POLICYPATH` (`/etc/qubes/policy.d`), matching `PolicyAdmin._lock()` (`qrexec/policy/admin.py:165-171`). However, `qrexec-policy-daemon` (`PolicyCache.get_policy()` in `qrexec/policy/utils.py:100-104`) does NOT acquire `flock` when reloading files after `pyinotify` `IN_CREATE`/`IN_MODIFY`. Unlike `PolicyAdmin._common_replace()` (`qrexec/policy/admin.py:242-251`), which validates via `ValidateParser` and atomically renames a temporary file, `policy.RegisterArgument:137-147` opens `60-registered-arguments.policy` directly in append mode (`'a'`). While CPython `TextIOWrapper(BufferedWriter)` issues one raw `write()` call for a 65,038-byte rule when the buffer is empty, a short write under `ENOSPC` or signal leaves a truncated rule permanently visible to `FilePolicy()`.
- **Result:** Lead (`LEAD Q44-G-0052-02`) on non-atomic direct append in `main:137-147`.

## c. Path, filename & filesystem safety
- **Checked:**
  - `POLICYPATH` (`/etc/qubes/policy.d`) and `POLICY_FILE` (`/etc/qubes/policy.d/60-registered-arguments.policy`) at lines 61-63 and `/var/log/qubes/policy-register.log` at line 94 are hardcoded constants; no attacker input enters any path or filename, so no `..` traversal or path injection is possible.
  - `_lock()` at line 82 opens `POLICYPATH` with `os.O_DIRECTORY` (owned `0775 root:qubes` per `rpm_spec/qubes-qrexec-dom0.spec.in:100`).
  - **Non-atomic append:** `open(str(POLICY_FILE), 'a')` at line 137 can leave a truncated line on `ENOSPC` or mid-write interruption (`LEAD Q44-G-0052-02`).
  - **File creation mode (`0600`) under `umask(0077)`:** `qrexec-daemon.c:206` sets `umask(0077)` and `qubes/vm/qubesvm.py:2572-2579` runs `qrexec-daemon` as the dom0 `qubes`-group user (`user`). Because `/etc/qubes/policy.d` is `0775 root:qubes` (no setgid bit), first creation at line 137 yields `0600 user:user`; `/var/log/qubes` is `2770 root:qubes` (setgid), so line 94 yields `0600 user:qubes`. Under default single-user dom0 where `qrexec-policy-daemon` runs as `root` (`systemd/qubes-qrexec-policy-daemon.service:7`), this does not break default policy loading, though multi-user dom0 `qubes`-group tooling or a `user=root` policy rule would hit `PermissionError` (minor packaging/robustness issue, already noted in `qubes-issues#11378` / `QI-fix`).
- **Result:** Lead (`LEAD Q44-G-0052-02`) for non-atomic append; minor umask/mode observation noted above.

## d. Protocol framing & escaping
- **Checked:**
  - `argument` (`policy.RegisterArgument:70,116-125`): strictly checked against `VALID_CHARS = set(map(ord, string.ascii_letters + string.digits + '-._+'))` and decoded with `.decode('ascii', errors='strict')`. Cannot contain whitespace, CR, LF, NUL, `#`, `!`, `*`, `@`, `{`, `}`, or ANSI escapes.
  - `backend` (`QREXEC_REMOTE_DOMAIN`, line 97) and `frontend` (`QREXEC_REQUESTED_TARGET`, line 98): populated by `qrexec-daemon.c:1244-1258` and `libqrexec/exec.c:140-165` from existing domain names / `uuid:<uuid>` (sanitized to `[A-Za-z0-9_.-:]`, no whitespace/newlines/control chars).
  - `rpcname` (`QREXEC_SERVICE_ARGUMENT`, line 99): sanitized by `qrexec-daemon.c:1442` to `[A-Za-z0-9_.-+]` — notably **allows `+` and empty string `""`**. `policy.RegisterArgument:138-147` formats `POLICY_RULE = '{service} +{argument} {frontend} {backend} allow\n'` without calling `validate_service_and_argument()` or `Rule.from_line()`. If a wildcard policy allows `policy.RegisterArgument *`, writing a `+` or empty `rpcname` causes `PolicySyntaxError` across the entire policy directory (`LEAD Q44-G-0052-04`, duplicate of `qubes-issues#11378` / `qubes-core-qrexec#262`).
  - **Logging format strings:** `die()` (lines 72-74) and all `logging.*` calls (lines 101, 109, 113, 117, 127, 135, 143, 145) use literal `%`-format strings (no attacker-controlled format string). Minor non-security defect at lines 145-146: `logging.debug('%s: %s → %s %s adding rule %r', rpcname, frontend, backend, rule)` has 5 format placeholders for 4 arguments (`argument` omitted); dormant because `level=logging.WARNING` at line 93.
  - **QSB-099 regression check:** Verified zero `print()` or `sys.stdout` writes anywhere in lines 1-151.
- **Result:** Lead (`LEAD Q44-G-0052-04`, duplicate of `#11378`/`#262`); dormant debug format bug noted.

## e. Command & option injection (Shell/C/Python)
- **Checked:** No `os.system`, `subprocess`, `popen`, `eval`, `exec`, or dynamic imports in `policy.RegisterArgument:1-151`.
- **Environment smuggling:** `libqrexec/exec.c:55-62,99-103` strips incoming `QREXEC_*` variables (except `_SERVICE_PATH` and `_AGENT_PID`) before `exec_qubes_rpc2` sets `QREXEC_REMOTE_DOMAIN`, `QREXEC_REQUESTED_TARGET` (when target type is `"name"`), and `QREXEC_SERVICE_ARGUMENT`.
- **Result:** Clean.

## f. Policy, authorization & state machine
- **Checked:**
  - **Default policy:** `qubes-core-admin/qubes-rpc-policy/90-default.policy:13-15` denies `policy.RegisterArgument *` to `@anyvm` and `dom0`. In real Qubes OS deployments, enabling U2F/CTAP registration via Qubes Global Config (`qubes_config/global_config/usb_devices.py:604-633`) writes `policy.RegisterArgument +u2f.Authenticate <sys-usb> @anyvm allow target=dom0` (the same configuration covered by `QSB-099`).
  - **Duplicate check (`policy.RegisterArgument:132-136`):** Loads full `FilePolicy()` (both `/run/qubes/policy.d` and `/etc/qubes/policy.d`) and refuses if any existing rule has `rule.service == rpcname and rule.argument == "+" + argument`. Correctly blocks re-registering an already-registered argument for another frontend (note `rule.argument` is `None` for `*`, so wildcard deny/allow rules do not falsely block registration).
  - **Silent qube-name & registered-argument existence oracle (`policy.RegisterArgument:98,132-147`):** Under the Global Config rule (`@anyvm allow target=dom0`, `notify=False` by default), `IntendedTarget.verify()` (`qrexec/policy/parser.py:451-458`) converts any nonexistent target name to `DefaultVM("@default")`, which still matches `AnyVM` (`not is_dom0("@default")`). `qrexec-daemon.c:1237-1244` then passes `keyword default`, so `exec_qubes_rpc2` omits `QREXEC_REQUESTED_TARGET`. Line 98 raises unhandled `KeyError` -> exit code `1` returned to caller over vchan (`libqrexec/process_io.c:226`), whereas any existing non-dom0 qube (running or halted) sets `QREXEC_REQUESTED_TARGET` and returns exit code `0` with no desktop notification (`LEAD Q44-G-0052-03`). Similarly, probing with a known VM name and candidate arguments returns exit `1` if already registered in any policy file vs `0` otherwise.
  - **Rule syntax validation (`policy.RegisterArgument:99,137-147`):** Missing `Rule.from_line()` validation (`LEAD Q44-G-0052-04`, duplicate of `#11378`/`#262`).
  - **Stale name-bound rules on VM/DispVM deletion:** `60-registered-arguments.policy` binds rules by qube name (`{frontend}`), and nothing in `qubes-core-admin` removes entries when a VM or `dispXXXX` disposable is deleted. Because `qubes/app.py:891-906` reuses `dispXXXX` IDs after `_no_dispid_reuse_period` (or after restart), a later disposable inheriting the same `dispXXXX` name would inherit any previously registered rule if it also learns the argument (for U2F/CTAP, key handle + physical key touch still required; noted as a low-impact design limitation rather than an independent high-confidence exploit).
- **Result:** Leads (`LEAD Q44-G-0052-03` new; `LEAD Q44-G-0052-04` duplicate of `#11378`/`#262`).

## g. Network & firewall
- **Checked:** `policy.RegisterArgument` is a dom0 qrexec policy registration service; it performs no socket, routing, netfilter, DNS, or firewall operations.
- **Result:** Clean (not applicable).

## h. Error paths & resource exhaustion
- **Checked:**
  - **Unbounded `60-registered-arguments.policy` growth (`policy.RegisterArgument:67,130-147`):** No limit on total rules, per-backend rules, or file size. In `r44`, `MAX_ARGUMENT_LEN = 65000` (1,015x larger than `r43`'s `64`). Each unique call appends ~65 KB to `/etc/qubes/policy.d/60-registered-arguments.policy`, which sorts before `90-default.policy`, triggers synchronous `FilePolicy()` reloads in single-threaded `qrexec-policy-daemon` (`qrexec/policy/utils.py:100-115`), is linearly scanned on every subsequent qrexec request (`parser.py:1877-1883`), persists across VM and dom0 reboots, and holds `_lock()` during `FilePolicy()` parsing (blocking `PolicyAdmin` / Global Config). Leads to persistent dom0 disk/RAM exhaustion and system-wide qrexec DoS (`LEAD Q44-G-0052-01`).
  - **Unbounded, unrotated dom0 log flood (`policy.RegisterArgument:67,92-95,135-136,143-144`):** `logging.basicConfig(level=logging.WARNING, filename='/var/log/qubes/policy-register.log', ...)` writes the full 65,000-byte `argument` on both `WARNING` (line 143) and `ERROR` via `die()` on duplicate registration (line 135). Zero logrotate configuration exists for `policy-register.log` in `r44`. Repeating a single already-registered 65 KB argument floods dom0 `/` at O(1) cost per call (`LEAD Q44-G-0052-01`).
  - **Partial write on `ENOSPC` / error (`policy.RegisterArgument:137-147`):** Direct append without temp-file + `fsync` + atomic `rename()` leaves a truncated policy line if disk fills mid-write, permanently causing `PolicySyntaxError` across all qrexec calls (`LEAD Q44-G-0052-02`).
  - **FD / lock leak check:** `sys.stdin.buffer.close()` runs at line 106 before `_lock()` at line 130 (so a caller cannot hold stdin open while holding `_lock()`). `_lock()` closes `lock_fd` in `finally` (line 87) even when `die()` raises `SystemExit`. `with open(...)` closes `POLICY_FILE` on exit/exception.
- **Result:** Leads (`LEAD Q44-G-0052-01` and `LEAD Q44-G-0052-02`).

## i. Historical QSB & duplicate check
- **Checked `/srv/lanes/qubeswave/history.tsv`, `/srv/lanes/qubeswave/ref/qubes-secpack/QSBs/qsb-099-2024.txt`, and `/srv/lanes/qubeswave/ref/tracker/`:**
  - **`QSB-099` (2024-01-19):** Leftover debug print in `policy.RegisterArgument` leaked full qrexec policy to stdout. Verified completely removed in `r44` and `r43`.
  - **`QubesOS/qubes-issues#11378` & `QubesOS/qubes-core-qrexec#262` (open, Dec 2026):** Reported unvalidated `QREXEC_SERVICE_ARGUMENT` (`+` or empty service name under wildcard policy -> `PolicySyntaxError`, plus earlier observation of `0600` creation permissions). Still unmerged in `r44` and `r43` -> recorded as duplicate `LEAD Q44-G-0052-04`. Note PR `#262` only adds `Rule.from_line()` validation and does NOT address `LEAD Q44-G-0052-01`, `02`, or `03`.
  - **`ADV:16-LOW-qrexec-policy-and-daemon-robustness`:** Covered `PolicyAdmin` interrupted temp-file (`!name`) save in `qrexec/policy/admin.py`, UUID self-target, `--path` crash, and `qrexec-daemon` C defects; did not cover `policy.RegisterArgument`'s 65 KB unbounded growth/log flood, non-atomic append truncation, or `QREXEC_REQUESTED_TARGET` existence oracle.
  - **`AUDIT:exp-u44-2026-12-14`:** Audited `qubes-app-u2f` (`ctap.*` proxy) on R4.3.2 (`qubes-core-qrexec-dom0-4.3.15` where `MAX_ARGUMENT_LEN` was 64); did not cover `policy.RegisterArgument` leads `01`, `02`, or `03`.
- **Result:** `LEAD Q44-G-0052-01`, `02`, and `03` are new; `LEAD Q44-G-0052-04` is an already-reported open bug (`#11378`/`#262`).

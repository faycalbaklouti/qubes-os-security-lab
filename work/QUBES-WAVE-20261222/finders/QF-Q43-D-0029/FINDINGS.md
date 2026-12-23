# Security Findings: Q43-D-0029

## LEAD Q43-D-0029-01 | qubes-core-qrexec/qrexec/tools/qubes_policy_admin.py:49 | Unbounded stdin read in dom0 policy-admin RPC handler allows OOM DoS by read-only or restricted policy callers

### Trust boundary and call chain
- **Trust boundary:** Compromised qube with opt-in read-only policy access (`include/admin-policy-ro` or individual `policy.List`/`policy.Get`/`policy.GetFiles` rules) or restricted single-file `policy.Replace`/`policy.Remove` access -> `dom0`.
- **Call chain:**
  1. Caller VM invokes any permitted `policy.*` / `policy.include.*` qrexec RPC targeting `dom0` (configured via `/etc/qubes/policy.d/90-admin-policy-default.policy:16-25`, which separates read-only services into `include/admin-policy-ro` from write services in `include/admin-policy-rwx`).
  2. `qubes-core-qrexec/daemon/qrexec-daemon.c:1281` (`handle_execute_service`) -> `qubes-core-qrexec/daemon/qrexec-daemon-common.c:493` (`run_qrexec_to_dom0`) -> `qubes-core-qrexec/libqrexec/exec.c:659,677` (`execute_qubes_rpc_command` / `execute_parsed_qubes_rpc_command`) launches `/etc/qubes-rpc/policy.<Method>`, which is a symlink to `/usr/bin/qubes-policy-admin` (`qubes-core-qrexec/Makefile:57-60`, `rpm_spec/qubes-qrexec-dom0.spec.in:115-123`).
  3. `/usr/bin/qubes-policy-admin` executes `qubes-core-qrexec/qrexec/tools/qubes_policy_admin.py:34` (`main`), running in `dom0` as the desktop user (`user`, group `qubes`).
  4. `qubes_policy_admin.py:49` reads the entire qrexec stdin stream into `dom0` memory (`payload = sys.stdin.buffer.read()`) before calling `admin.handle_request(service_name, argument, payload)` at `qubes_policy_admin.py:53`, which only afterwards checks `func.api_no_payload` (`qrexec/policy/admin.py:111-115`), validates `arg` (`admin.py:91-96`), and acquires `self._lock()` (`admin.py:117`).

### Attacker-controlled input, vulnerable code, and impact
- **Attacker controls:** The complete byte stream sent over qrexec stdin (size and content) and concurrency of invocations (multiple parallel qrexec calls to any permitted `policy.*` service).
- **Vulnerable code (`qubes-core-qrexec/qrexec/tools/qubes_policy_admin.py:44-59`):**
```python
    if "+" in service_full_name:
        service_name, argument = service_full_name.split("+", 1)
    else:
        service_name, argument = service_full_name, ""

    payload = sys.stdin.buffer.read()

    admin = PolicyAdmin(POLICYPATH)
    try:
        response = admin.handle_request(service_name, argument, payload)
    except PolicyAdminException as exc:
        logging.warning(
            "%s+%s (%s): error: %s", service_name, argument, source, exc
        )
        print(exc)
        sys.exit(1)
```
- **What goes wrong:**
  1. `sys.stdin.buffer.read()` imposes no upper bound on bytes read into `dom0` heap memory.
  2. All five read-only methods in `include/admin-policy-ro` (`policy.List`, `policy.include.List`, `policy.Get`, `policy.include.Get`, `policy.GetFiles`) are declared with `no_payload=True` (`qrexec/policy/admin.py:145,149,169,174,245`), yet `qubes_policy_admin.py:49` buffers an arbitrarily large stdin stream into RAM before `PolicyAdmin.handle_request()` ever sees the request and rejects non-empty payloads at `admin.py:111-113`.
  3. Because `qubes_policy_admin.py:49` runs before `PolicyAdmin._lock()` (`admin.py:117`), concurrent calls spawn independent `qubes-policy-admin` processes in `dom0` that allocate memory in parallel, enabling a compromised VM holding only read-only policy delegation (or restricted per-file delegation) to exhaust `dom0` RAM and trigger the `dom0` OOM killer (cross-boundary denial of service).
  4. Secondary effect for restricted `policy.Replace` callers: when validation fails on an oversized invalid token, `PolicySyntaxError` embeds the offending token (`qrexec/policy/parser.py:169-195`) into `PolicyAdminException`, which `qubes_policy_admin.py:55-57` writes verbatim without truncation to `/var/log/qubes/policy-admin.log` (no logrotate configuration exists for this file in `qubes-core-qrexec`).

### Preconditions under Qubes OS defaults and unverified assumptions
- **Preconditions:** Stock Qubes OS 4.3 ships empty `/etc/qubes/policy.d/include/admin-policy-ro` and `include/admin-policy-rwx` files (`admin-policy-ro` only includes `admin-policy-rwx`). Triggering this defect therefore requires an opt-in policy rule granting a non-dom0 VM at least one `policy.*` service — notably the explicitly documented read-only `include/admin-policy-ro` delegation (`90-admin-policy-default.policy:14`) or restricted AdminVM per-file delegation (`qubes_policy_editor.py:61`). While `90-admin-policy-default.policy:8-10` warns that modifying policy equals full system control, `include/admin-policy-ro` is specifically separated for read-only inspection and is not intended to allow `dom0` memory exhaustion.
- **Unverified assumptions:** Source review only. Exact `dom0` OOM threshold depends on `dom0` memory sizing, swap configuration, and whether any systemd slice/cgroup memory cap constrains qrexec-spawned `dom0` RPC children on a live host.

### Decisive verification observation
- On a Qubes OS system where a test qube is granted only a read-only policy service (for example `policy.List * testvm dom0 allow` in `/etc/qubes/policy.d/`), invoke `policy.List` from `testvm` while streaming a large continuous byte payload (e.g., tens or hundreds of megabytes) on stdin without closing stdin early, and measure the resident set size (RSS) of the `dom0` `qubes-policy-admin` process.
- **Pre-fix observation:** The `dom0` `qubes-policy-admin` process stays blocked inside `sys.stdin.buffer.read()` with RSS growing monotonically in proportion to the bytes streamed (never rejecting the unexpected payload until EOF or OOM).
- **Expected post-fix observation:** For `no_payload=True` services, `qubes-policy-admin` reads at most 1 byte and immediately rejects non-empty input with constant small RSS; for payload-bearing services (`policy.Replace`, `policy.Remove`, `policy.include.Replace`, `policy.include.Remove`), it enforces a fixed maximum payload size (matching `qubesd_query.py` / `policy.RegisterArgument`) and aborts once `MAX_SIZE + 1` bytes are read without buffering unbounded input.

### Duplicate check
- Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - `QSB-099`, `QubesOS/qubes-issues#11378`, and `QubesOS/qubes-core-qrexec#262` concern `qubes-rpc-dom0/policy.RegisterArgument` (which already bounds stdin to 64 bytes).
  - `ADV:16-LOW-qrexec-policy-and-daemon-robustness` covered `admin.py` temp-file naming (`!file`), `parser.py` UUID self-target, `qrexec-daemon.c` slot leaks, and `qrexec_policy_exec.py --path`.
  - `ref/tracker/work/EXP-U17-ver/` covered `ValidateParser` `!include`/`!include-dir` path traversal in `qrexec/policy/parser.py` reached via `qubes-policy-admin` (and confirmed live that `qubes-policy-admin` runs in `dom0` as `user:qubes`), not the unbounded stdin read in `qubes_policy_admin.py:49`.
- **Verdict:** New (not previously reported or fixed).

### Status in comparison tree (`r44`)
- **Affected identically in `r44`.** `/srv/lanes/qubeswave/trees/r44/qubes-core-qrexec/qrexec/tools/qubes_policy_admin.py:56` still executes unbounded `payload = sys.stdin.buffer.read()` prior to `admin.handle_request(service_name, argument, payload)` at line 60.

### Cross-repo variant check
- Ran `qubesidx.py similar -k 10 r43:qubes-core-qrexec/qrexec/tools/qubes_policy_admin.py:main` and `qubesidx.py query --tree all -k 12 "sys.stdin.buffer.read unbounded stdin memory exhaustion qrexec RPC handler"`, plus repo-wide grep for `stdin(.buffer)?.read` and `stdin.readlines` across `r43` and `r44`:
  - `qubes-core-qrexec/qubes-rpc-dom0/policy.RegisterArgument:104-106` — bounded (`sys.stdin.buffer.read(MAX_ARGUMENT_LEN)` = 64 bytes + 1-byte overflow read). Clean.
  - `qubes-core-admin/qubes/tools/qubesd_query.py:161` — bounded (`sys.stdin.buffer.read(MAX_PAYLOAD_SIZE + 1)`). Clean.
  - `qubes-core-admin/qubes/api/__init__.py:296-303` (`QubesDaemonProtocol.data_received`) — bounded by `self.buffer_size`. Clean.
  - `qubes-core-qrexec/qrexec/tools/qrexec_policy_daemon.py:142-155` (`read_all_up_to_limit`) — bounded. Clean.
  - `qubes-core-agent-linux/qubes-rpc/qubes-sync-clock:28` — bounded (`sys.stdin.buffer.read(36)`). Clean.
  - `qubes-core-qrexec/qrexec/tools/qubes_policy.py:100` (`r43` / `:91` `r44`), `qubes_policy_lint.py:55`, and `qubes-desktop-linux-common/qubesappmenus/__init__.py:790` (`r43` / `:815` `r44`) — local admin CLI utilities, not qrexec RPC handlers. Clean.
- `qubes_policy_admin.py` is the only Python qrexec RPC handler in the audited `r43` and `r44` trees performing an unbounded `sys.stdin.buffer.read()`.

### Confidence
- **medium** — The unbounded read in `dom0` before `api_no_payload` / lock / size checks is unambiguous in both `r43` and `r44` and directly contradicts the bounded-read pattern used by every sibling `dom0` Python RPC handler (`policy.RegisterArgument`, `qubesd_query.py`, `QubesDaemonProtocol`, `qrexec_policy_daemon.py`). Confidence is `medium` rather than `high` because reaching `qubes-policy-admin` from a guest is not enabled under stock default Qubes OS policy (`include/admin-policy-ro` and `include/admin-policy-rwx` are empty by default) and requires an opt-in read-only or restricted policy delegation rule.

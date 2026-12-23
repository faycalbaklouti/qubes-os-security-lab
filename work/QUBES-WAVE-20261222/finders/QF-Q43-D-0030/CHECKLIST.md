# Whole-Chunk Bug-Class Sweep: Q43-D-0030

Chunk: `Q43-D-0030` (`r43`, class `R43D`, 192 lines, 4 functions)
Files:
- `qubes-core-qrexec/qubes-rpc-dom0/policy.RegisterArgument` (lines 1-151, Python)
- `qubes-core-qrexec/qubes-rpc-dom0/qubes.WaitForSession` (lines 1-41, Bash)

## a. C memory & integer safety
- **Checked:** Neither file in chunk `Q43-D-0030` is written in C (Python and Bash only). Checked C boundaries feeding into this chunk: `daemon/qrexec-daemon.c:1440-1580` (`validate_service_name`, `sanitize_name`, `handle_message_from_agent`), `daemon/qrexec-daemon-common.c:372-415, 493-556` (`wait_for_session_maybe`, `run_qrexec_to_dom0`), and `libqrexec/exec.c:120-215, 931-949` (`exec_qubes_rpc2`, `exec_wait_for_session`).
- **Found:** No C memory or integer defects inside the chunk files. In the direct caller `daemon/qrexec-daemon-common.c:407`, `wait_for_session_maybe()` passes `local_pid` (still `0`) instead of `pid` to `waitpid(local_pid, &status, 0)`, which waits for any child in the caller's process group (functioning as intended only because no other child exists yet in `handle_execute_service_child`).

## b. Shared memory & double-fetch
- **Checked:**
  - `policy.RegisterArgument:76-87, 130-147`: Locking around policy check and file append. `_lock()` acquires exclusive `fcntl.flock` on `POLICYPATH` (`/etc/qubes/policy.d`), serializing concurrent `policy.RegisterArgument` and `PolicyAdmin` (`qrexec/policy/admin.py:132-141`) writers. However, `qrexec-policy-daemon` (`qrexec/policy/utils.py:100-104`) reloads on `pyinotify` `IN_MODIFY`/`IN_CREATE` without acquiring `flock(POLICYPATH)`, while `policy.RegisterArgument:137-147` performs an in-place append (`open(..., 'a')`) rather than atomic temp-file + `rename()` (`qrexec/policy/admin.py:242-251`).
  - `qubes.WaitForSession:12-41`: Reads `/var/run/qubes/qrexec.$QREXEC_REMOTE_DOMAIN` once via `readlink -e` (line 19), then polls `[ -f "$guid_running" ]` and `[ -e "$qrexec_id_sock" ]` every 0.5 seconds (lines 30-41).
- **Found:**
  - In `qubes.WaitForSession:35`, path-only liveness checking (`[ -e "$qrexec_id_sock" ]`) suffers a TOCTOU across `qrexec-daemon.c:1590-1665` (`handle_agent_restart()`): when a guest rapidly disconnects and reconnects `qrexec-agent` within the 0.5 s `sleep` window, `qrexec-daemon` unlinks and recreates `/var/run/qubes/qrexec.<domid>` at the same path while zeroing `policy_pending[]` without killing in-flight children. Sleeping `qubes.WaitForSession` processes miss the transient removal and remain alive indefinitely (see `LEAD Q43-D-0030-03`).
  - In `policy.RegisterArgument:137-147`, non-atomic in-place append without error/truncation recovery leaves a partial line on `ENOSPC` (amplified in `r44` where `MAX_ARGUMENT_LEN` increased from 64 to 65000 bytes; see `LEAD Q43-D-0030-02`).

## c. Path, filename & filesystem safety
- **Checked:**
  - `policy.RegisterArgument:63, 82, 94, 137`: Constant paths `POLICYPATH = Path('/etc/qubes/policy.d')`, `POLICY_FILE = POLICYPATH / '60-registered-arguments.policy'`, and `/var/log/qubes/policy-register.log`. `_lock()` uses `os.O_DIRECTORY` (line 82). Both `/etc/qubes/policy.d` (`0775 root:qubes`) and `/var/log/qubes` (`2770 root:qubes`) are dom0-only directories inaccessible to untrusted qubes. `open(str(POLICY_FILE), 'a')` does not pass `O_NOFOLLOW` and inherits `qrexec-daemon`'s `umask` (creating `60-registered-arguments.policy` as `0600` owned by the dom0 user rather than `0664 root:qubes`), which is a local dom0 permission quirk (not guest-exploitable; `qrexec-policy-daemon` runs as `root`).
  - `qubes.WaitForSession:12-28`: Constructs `qrexec_name_sock="/var/run/qubes/qrexec.$QREXEC_REMOTE_DOMAIN"` in dom0-only `/var/run/qubes` (`0770 root:qubes`). `QREXEC_REMOTE_DOMAIN` comes from `qubes-core-admin` (`qubes/vm/__init__.py:44-95`, `validate_name`: ASCII letters/digits/`_`/`-`, no `/` or `..`). Checks `[ -L "$qrexec_name_sock" ]` (line 14), resolves with `readlink -e` (line 19), and rewrites `qrexec.` -> `guid-running.` on line 28 (only the first match; safe for `/run/qubes/qrexec.<domid>`).
- **Found:** No path traversal or symlink escape reachable across a guest -> dom0 boundary.

## d. Protocol framing & escaping
- **Checked:**
  - `policy.RegisterArgument:64, 67-70, 104-126, 137-147`: Reads at most `MAX_ARGUMENT_LEN` (64) bytes plus 1 overflow byte from `sys.stdin.buffer` (lines 104-105), rejects overflow (line 108), empty input (line 112), and any byte outside `VALID_CHARS` (`A-Za-z0-9-._`, line 116), then decodes strictly as ASCII (line 125). Every allowed `argument` character is in `RPCNAME_ALLOWED_CHARSET` (`qrexec/__init__.py:52-54`), preventing newline, whitespace, `#`, `@`, or `*` injection from `stdin`.
  - However, `rpcname` (`QREXEC_SERVICE_ARGUMENT`, line 99) is interpolated directly into `POLICY_RULE = '{service} +{argument} {frontend} {backend} allow\n'` (lines 64, 138-142) with zero syntax validation.
  - Logging calls (`lines 101, 109, 113, 117, 127, 135, 143, 145`): All interpolated variables are sanitized (`backend` is VM name, `frontend` is existing VM name or `uuid:<uuid>`, `rpcname` is sanitized to `[A-Za-z0-9_.-+]`, `argument` is logged only after `VALID_CHARS` filtering). Line 145 has a dead format-string arity bug (5 placeholders `%s: %s → %s %s adding rule %r` for 4 args, missing `argument`), inert at `level=logging.WARNING`.
- **Found:** Unvalidated `rpcname` (`QREXEC_SERVICE_ARGUMENT`) can contain `+` (permitted by `qrexec-daemon.c:1446` `sanitize_name(..., "+")`) or be empty `""`, writing a syntactically invalid rule into `60-registered-arguments.policy` that causes `PolicySyntaxError` across all dom0 qrexec calls (see `LEAD Q43-D-0030-01`, duplicate of `QubesOS/qubes-issues#11378` / `QubesOS/qubes-core-qrexec#262`).

## e. Command & option injection (Shell/C/Python)
- **Checked:**
  - `policy.RegisterArgument`: Pure Python; no subprocess, `os.system`, `eval`, or shell calls.
  - `qubes.WaitForSession:1-41`: Bash script. Checked every variable expansion and external command:
    - Line 5: `[ -z "$QREXEC_REMOTE_DOMAIN" ]` (quoted)
    - Line 12: `qrexec_name_sock="/var/run/qubes/qrexec.$QREXEC_REMOTE_DOMAIN"` (quoted; leading `/var/run/qubes/qrexec.` prevents option injection)
    - Line 14: `[ -L "$qrexec_name_sock" ]` (quoted)
    - Line 19: `readlink -e "$qrexec_name_sock"` (quoted; non-option path prefix)
    - Line 21: `[ -z "$qrexec_id_sock" ]` (quoted)
    - Line 28: `guid_running=${qrexec_id_sock/qrexec./guid-running.}` (assignment, no word splitting or globbing)
    - Lines 31, 35: `[ -f "$guid_running" ]`, `[ -e "$qrexec_id_sock" ]` (quoted)
    - Line 40: `sleep 0.5` (literal argument)
- **Found:** Clean. No command injection, option injection, word splitting, or glob expansion.

## f. Policy, authorization & state machine
- **Checked:**
  - `policy.RegisterArgument:21-51, 97-99, 130-147`:
    - Default policy (`qubes-core-admin/qubes-rpc-policy/90-default.policy:14-15`) denies `policy.RegisterArgument * @anyvm @anyvm` and `policy.RegisterArgument * @anyvm dom0`.
    - Documented U2F rule pins the service: `policy.RegisterArgument +u2f.Authenticate sys-usb @anyvm allow,target=dom0`.
    - Checked `QREXEC_REQUESTED_TARGET` (`frontend`): `qrexec-daemon.c:1209` uses `requested_target` normalized by `Request.__init__` (`qrexec/policy/parser.py:1009`), which runs `IntendedTarget.verify()` (`parser.py:442-454`). Any non-existent VM becomes `@default` (keyword -> `QREXEC_REQUESTED_TARGET` unset -> `KeyError` exit before write). Any `@...` token sets `QREXEC_REQUESTED_TARGET_KEYWORD` instead of `QREXEC_REQUESTED_TARGET` (`libqrexec/exec.c:140-145`). Under `@anyvm`, `dom0`/`@adminvm`/`uuid:0000...` are excluded (`AnyVM.match` at `parser.py:513`). Only existing non-dom0 VM names or their `uuid:<uuid>` reach `frontend`, and both are valid `Source` tokens in `parser.py:285`.
    - Checked duplicate registration check (`lines 132-135`): scans `FilePolicy().rules` (which loads `[RUNTIME_POLICY_PATH, POLICYPATH]`, `parser.py:2060`) for `rule.service == rpcname and rule.argument == "+" + argument` and refuses re-registration. Generated rule only allows `frontend -> backend` (`{service} +{argument} {frontend} {backend} allow`), not `backend -> frontend`.
  - `qubes.WaitForSession:1-41`:
    - Invoked automatically by dom0 `qrexec-daemon` via `wait_for_session_maybe()` (`daemon/qrexec-daemon-common.c:372-414`) for any dom0 RPC whose `/etc/qubes/rpc-config/<service>` sets `wait-for-session=1`.
    - Under Qubes OS 4.3.2 defaults, `qubes-gui-daemon/common/90-default-gui-daemon.policy:14` has `qubes.WindowIconUpdater * @anyvm dom0 allow` and `qubes-gui-daemon/window-icon-updater/qubes.WindowIconUpdater.config:1` has `wait-for-session=1`.
    - `qubes.WaitForSession` assumes every calling domain will eventually create `/run/qubes/guid-running.<domid>` in dom0, with no check for headless/non-dom0-GuiVM qubes or terminated `qubes-guid` (`xside.c:4120, 5083`).
- **Found:**
  - `policy.RegisterArgument` fails to validate `rpcname` or parse-check the generated rule before writing (`LEAD Q43-D-0030-01`, wildcard-rule precondition, duplicate of `#11378`/`#262`).
  - `qubes.WaitForSession` is reachable by `@anyvm` under defaults via `qubes.WindowIconUpdater` and never terminates when `guid-running.<domid>` is absent (`LEAD Q43-D-0030-03`).

## g. Network & firewall
- **Checked:** Neither `policy.RegisterArgument` nor `qubes.WaitForSession` touches network interfaces, nftables/iptables, routing, DNS, or proxy configuration.
- **Found:** Not applicable to this chunk (clean).

## h. Error paths & resource exhaustion
- **Checked:**
  - `policy.RegisterArgument:92-95, 104-118, 130-147`:
    - `sys.stdin.buffer.read(MAX_ARGUMENT_LEN)` + `read(1)` bounds stdin memory per invocation (65 bytes in `r43`, 65001 bytes in `r44`).
    - No cap on total rules appended to `/etc/qubes/policy.d/60-registered-arguments.policy`, no rate limit, and no size cap or logrotate rule on `/var/log/qubes/policy-register.log`.
    - Every accepted registration parses all existing policies via `FilePolicy()` (`O(N)` per call, `O(N^2)` cumulative), appends to `60-registered-arguments.policy` (priority 60, ahead of `80-*` and `90-default.policy`), triggers `pyinotify` `IN_MODIFY` reload in root-run `qrexec-policy-daemon`, retains all `Rule` objects in dom0 RAM persistently across reboots, and slows every subsequent qrexec call from every qube. Rejected calls (`die()` at lines 109/113/117) bypass `FilePolicy()` and append to `/var/log/qubes/policy-register.log` in O(1) per call without bound.
  - `qubes.WaitForSession:30-41`:
    - Unbounded `while true` loop with no timeout and active `sleep 0.5` subprocess spawning twice per second per instance.
    - Runs before `data_vchan` initialization (`daemon/qrexec-daemon-common.c:526` vs `533`), so caller disconnect does not terminate it.
    - Combined with `MSG_CONNECTION_TERMINATED` (`qrexec-daemon.c:1321-1339`) + rapid control-vchan reconnect (`handle_agent_restart()`, `qrexec-daemon.c:1590-1665`), the `MAX_CLIENTS = 256` `policy_pending[]` cap is bypassed because `handle_agent_restart()` zeroes `policy_pending[i].pid` without killing children and recreates `/var/run/qubes/qrexec.<domid>` within milliseconds (well inside `sleep 0.5`). All `qrexec-daemon` instances share `qubesd.service`'s cgroup (`qubesvm.py:2140-2148`, `qubesd.service`), enabling PID/`TasksMax`/CPU exhaustion affecting `qubesd` and every other qube on the host.
- **Found:** Two resource-exhaustion leads: `LEAD Q43-D-0030-02` (`policy.RegisterArgument` unbounded policy/log growth) and `LEAD Q43-D-0030-03` (`qubes.WaitForSession` unbounded dom0 process/fork-storm accumulation under defaults).

## i. Historical QSB & duplicate check
- **Checked:** Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` for `policy.RegisterArgument`, `60-registered-arguments`, `policy-register.log`, `qubes.WaitForSession`, `WindowIconUpdater`, `wait_for_session_maybe`, and `handle_agent_restart`.
- **Found:**
  - `QSB-099` (2024-01-19): `policy.RegisterArgument` leaked the whole qrexec policy via a leftover `print(policy)` debug statement. Confirmed fixed in both `r43` and `r44` (no stdout printing of `policy`; logging goes to `/var/log/qubes/policy-register.log` at `WARNING`).
  - `QSB-087` (2022): Injection of unsanitized data into log output via qrexec. Checked both chunk files: no unsanitized guest bytes reach logs.
  - `QubesOS/qubes-issues#11378` and `QubesOS/qubes-core-qrexec#262` (open, unmerged in `r43` and `r44`; tracked in `ADV:16` and `proofs/QubesOS__qubes-core-qrexec__262-v3/README.md`): Covers `LEAD Q43-D-0030-01` (unvalidated `QREXEC_SERVICE_ARGUMENT` breaking policy loading with `PolicySyntaxError` under wildcard rule).
  - `ADV:25` / `QubesOS/qubes-issues#11331` / `qubes-core-qrexec#256`: Documented `handle_agent_restart()` clearing `policy_pending[]` without killing children in the context of ident reuse and OOB log read, but did NOT identify `qubes-rpc-dom0/qubes.WaitForSession` or `qubes.WindowIconUpdater`'s `wait-for-session=1` infinite polling loop as a default-config dom0 process/fork-storm exhaustion vector (`LEAD Q43-D-0030-03` is **new**).
  - `LEAD Q43-D-0030-02` (`policy.RegisterArgument` unbounded `60-registered-arguments.policy` + `policy-register.log` growth / `qrexec-policy-daemon` RAM & latency degradation / non-atomic append truncation) is **new** (not in `history.tsv` or `ref/tracker/`).

# Whole-Chunk Bug-Class Checklist — Q44-G-0142

Chunk: `Q44-G-0142` (`r44`, class `G`, 138 lines, 3 functions)
Files:
- `qubes-core-admin/qvm-tools/qvm-console-dispvm:1-52` (`<script-main>`, `print_usage`)
- `qubes-core-admin/qvm-tools/qvm-sync-clock:1-86` (`main`)

Comparison tree check: `diff -u` confirmed both files in `/srv/lanes/qubeswave/trees/r43` are byte-for-byte identical to `r44`.

## a. C memory & integer safety
- Checked: Both target files are scripts (`bash` and `python3`), so no direct C buffer/pointer/integer memory corruption exists in the chunk itself.
- Checked integer/length handling in `qvm-sync-clock:45,51-61`: `p.stdout.read(36)` bounds memory allocation to 36 bytes; `untrusted_date_len` must be exactly `36` or `26`.
- Checked native C callees invoked across the boundary (`qubes-core-qrexec/daemon/qrexec-client.c`, `libqrexec/remote.c`, `libqrexec/replace.c`): `handle_remote_data_v2` validates `hdr.len <= max_len` and handles partial reads via `read_vchan_all`.
- Result: Clean in this chunk.

## b. Shared memory & double-fetch
- Checked: Neither script maps Xen grant pages or X11 SHM directly.
- Checked indirect vchan grant usage in `qvm-sync-clock:44`: `clockvm.run_service('qubes.GetDate+nanoseconds')` spawns `qrexec-client`, which allocates a 2x64 KiB vchan server (33 dom0 `xen_gntalloc` grant pages against the default 1024-page dom0 limit); these grants remain pinned indefinitely when `qvm-sync-clock` hangs (**LEAD Q44-G-0142-01**).
- Checked TOCTOU in `qvm-console-dispvm:35,38,41,45,52`: `QREXEC_REQUESTED_TARGET`, `DISPVM`, and `GUIVM` are dom0-controlled VM properties; an untrusted guest cannot rename itself or modify its `management_dispvm`/`guivm`. If the target halts between line 38 and line 52, `QubesAdminAPI.vm_console` (`qubes/api/admin.py:872`) rejects it with `QubesVMNotRunningError` and `qvm-run` cleans up the disposable.
- Checked TOCTOU in `qvm-sync-clock:39,44`: `clockvm.is_running()` at line 39 is followed by `clockvm.run_service(...)` at line 44 with default `autostart=True` (`qubesadmin/app.py:893`). If `clockvm` halts in that narrow window, `run_service` starts it again; minor functional race only, no security impact.
- Result: Grant-exhaustion impact folded into **LEAD Q44-G-0142-01**; no double-fetch vulnerability.

## c. Path, filename & filesystem safety
- Checked `qvm-console-dispvm:52`: hardcoded `/etc/qubes-rpc/admin.vm.Console`; no temp files created in `qvm-console-dispvm`. Inside `admin.vm.Console:4,7`, `mktemp` is used for query output and the lock path is `/run/qubes/$QREXEC_REQUESTED_TARGET.terminal.lock`, where `$QREXEC_REQUESTED_TARGET` is validated by `qubes.vm.validate_name` (`[a-zA-Z][a-zA-Z0-9_.-]*`, no `/`, no `..` prefix since names cannot start with `.`).
- Checked `qvm-sync-clock:74,77`: no filesystem writes or temp files created; executes `b'date'` (via dom0 root `PATH`) and `b'/sbin/hwclock'`. Dom0 root `PATH` is trusted; the relative `b'date'` vs absolute `b'/sbin/hwclock'` (and `/usr/bin/date` in `qubes-rpc/qubes.GetDate:46`) is a minor consistency nit only.
- Result: Clean.

## d. Protocol framing & escaping
- Checked `qvm-sync-clock:45-67,81`:
  - `p.stdout.read(36)` + `decode('ascii', 'strict')` rejects all non-ASCII bytes (`>= 0x80`).
  - Exact length (`36` or `26`), `[-7:] == b'+00:00\n'`, and anchored `bytes` regexes (`rb'\A\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(,[0-9]{9})?\+00:00\n\Z'`) restrict bytes strictly to ASCII digits and `-T:,+\n` (`\d` on `bytes` matches ASCII `0-9` only; `\A`/`\Z` forbid trailing newlines).
  - Error path (`qvm-sync-clock:81`) prints `e.cmd` only after regex validation succeeds, so no terminal control characters can be injected into dom0 stderr.
  - `QubesLocal.run_service` (`qubesadmin/app.py:981`) sets `stderr=subprocess.PIPE` by default, so `clockvm` stderr is never printed to dom0's terminal or journal.
- Checked `qvm-console-dispvm:52`:
  - Target VM console bytes are routed via `admin.vm.Console` into `qubes.ShowInTerminal` (`xterm`) inside the spawned management DispVM, never dom0's terminal.
  - `qvm-run -p --localcmd=...` (`qvm_run.py:210-214`) passes `stderr=None` and does not set `filter_esc=True`. When run from a dom0 TTY, `qubesadmin/app.py:970` automatically adds `qrexec-client -T`, which passes `MSG_DATA_STDERR` through `do_replace_chars()` (`libqrexec/replace.c:24-35`, replacing all bytes outside `0x20..0x7e` except `\t\n\r\b\a` with `_`). When launched without a TTY stderr (e.g., `qui/tray/domains.py:454`), `-T` is not added and raw `MSG_DATA_STDERR` from the spawned management DispVM reaches `qui-domains` stderr/log. Exploiting this requires first compromising the offline `default-mgmt-dvm` DispVM (e.g., via an `xterm` RCE) and then having the dom0 user view `~/.xsession-errors` unsanitized in a vulnerable dom0 terminal; recorded as defense-in-depth note only, not a standalone lead.
- Result: Clean (with defense-in-depth note on non-TTY stderr filtering in `qvm-console-dispvm:52`).

## e. Command & option injection (Shell/C/Python)
- Checked `qvm-console-dispvm:1-52`:
  - Shebang uses `#!/bin/bash --` (line 1) and `set -eu` (line 2).
  - `print_usage` (lines 3-12) outputs a static heredoc with only dom0-supplied `$0`.
  - Line 14 (`if [ "$1" == "--help" ] || [ "$1" == "-h" ]; then`) triggers an unbound variable error under `set -eu` when called with 0 arguments — local dom0 CLI bug only, no untrusted input reaches `argv`.
  - Lines 35, 38, 41, 45 pass `--` option terminators and quote `"$QREXEC_REQUESTED_TARGET"` and `"$DISPVM"`.
  - Line 52 interpolates `$QREXEC_REQUESTED_TARGET` unquoted inside `--localcmd="QREXEC_REQUESTED_TARGET=$QREXEC_REQUESTED_TARGET QREXEC_REMOTE_DOMAIN=dom0 /etc/qubes-rpc/admin.vm.Console"`, which `qvm_run.py:282-284` executes via `subprocess.Popen(..., shell=True)`. Shell injection is blocked because lines 35/38 verify `$QREXEC_REQUESTED_TARGET` exists in `app.domains` (`qvm_check.py:55-58`) and `qubes.vm.validate_name` (`qubes/vm/__init__.py:42-92`) enforces `\A[a-zA-Z][a-zA-Z0-9_.-]*\Z` (<=31 chars).
  - `sudo` in line 52 resets untrusted environment variables and runs only when invoked by the dom0 user.
- Checked `qvm-sync-clock:74-78`:
  - `subprocess.check_call([b'date', b'-u', b'-I' + precision, b'-s', date_out[:-1]], stdout=subprocess.DEVNULL)` and `subprocess.check_call([b'/sbin/hwclock', b'--systohc'], stdout=subprocess.DEVNULL)` use argv lists (`shell=False`).
  - `date_out[:-1]` always starts with four ASCII digits (`\d{4}`), preventing option injection into `date -s`.
- Result: Clean.

## f. Policy, authorization & state machine
- Checked `qvm-console-dispvm:41-52`:
  - Looks up `management_dispvm` (default `default-mgmt-dvm`) and requires `guivm` to be non-empty.
  - Checked `qubes-core-admin/qubes-rpc-policy/90-default.policy` and `admin.vm.Console.policy`: disposables spawned from `default-mgmt-dvm` have `netvm=None` and hold no standing `admin.*` or `qubes.VMShell` privileges (per `QSB-045`); using `management_dispvm` isolates console viewing from the user's networked/customized `default-dvm`.
  - Passing `dom0` as `$1` passes `qvm-check --running` (line 38) but fails cleanly at line 41 because `AdminVM` (`qubes/vm/adminvm.py`) has no `management_dispvm` property.
- Checked `qvm-sync-clock:30,68-78`:
  - Enforces `os.geteuid() == 0` (line 30).
  - **LEAD Q44-G-0142-02**: Only checks `untrusted_date_out[:19] <= b'2022-07-10T17:08:31'` (lines 68-71), with no upper bound and no step/monotonic check against dom0's current clock, then sets `CLOCK_REALTIME` (`date -s`) and persists it to the hardware RTC (`/sbin/hwclock --systohc`). A compromised `clockvm` (`sys-net`) can roll dom0's clock back >4 years to `2022-07-10T17:08:32` or jump it decades/centuries ahead (e.g., `2099-12-31` or `2261-12-31`), surviving reboots.
- Result: 1 lead (**LEAD Q44-G-0142-02**).

## g. Network & firewall
- Checked: Neither script directly edits nftables/iptables rules or routing tables.
- Checked cross-component firewall state interaction: `qubes-core-admin/qubes/firewall.py:242-244, 510-561` evaluates temporary firewall rule expiration (`expire=<epoch>`) using dom0 wall-clock `datetime.datetime.now()`. Rolling dom0's clock back to `2022-07-10T17:08:32` via `qvm-sync-clock:69-78` prevents `qubesd`'s `_expire_rules()` from expiring temporary `action=accept expire=...` rules for >4 years (and persists the rolled-back time in the hardware RTC via `/sbin/hwclock --systohc`), defeating `sys-firewall` temporary-access expiration from `sys-net` (**LEAD Q44-G-0142-02**).
- Result: Cross-component impact documented in **LEAD Q44-G-0142-02**.

## h. Error paths & resource exhaustion
- Checked `qvm-sync-clock:44-45`:
  - **LEAD Q44-G-0142-01**: `with clockvm.run_service('qubes.GetDate+nanoseconds') as p: untrusted_date_out = p.stdout.read(36)` has no timeout on `p.stdout.read(36)` and no timeout on `Popen.__exit__()` (`p.wait()`). Additionally, `QubesLocal.run_service` (`qubesadmin/app.py:981`) opens `stderr=subprocess.PIPE` by default, which `qvm-sync-clock` never drains, so >64 KiB of stderr from `clockvm` also deadlocks `qrexec-client` in `write_all(2, ...)` (`libqrexec/remote.c:118`).
  - Each stalled invocation pins a root `qvm-sync-clock` process, a `qrexec-client` process, and 33 `xen_gntalloc` grant pages in dom0 (default pool: 1024 pages). Repeated cron/resume runs accumulate hung processes and grant pages in dom0.
- Checked `qvm-console-dispvm:52`:
  - `qvm-run` cleans up the spawned DispVM in `finally:` (`qvm_run.py:446-447`); only user-initiated interactive invocations occur.
- Result: 1 lead (**LEAD Q44-G-0142-01**).

## i. Historical QSB & duplicate check
- Checked `/srv/lanes/qubeswave/history.tsv`, `/srv/lanes/qubeswave/ref/qubes-secpack/QSBs/`, and `/srv/lanes/qubeswave/ref/tracker/`:
  - `QSB-013` (2015): fixed old `QubesVm.run(passio=False, wait=True)` stdout leak in `qvm-sync-clock`; current `qvm-sync-clock` uses `run_service` with `stdout=PIPE`/`stderr=PIPE` (not regressed).
  - `QSB-045` (2018): introduced `management_dispvm` (`default-mgmt-dvm`) for offline management isolation; `qvm-console-dispvm` conforms to this design.
  - `QSB-087` (2022): fixed unsolicited `MSG_DATA_STDERR` in qrexec service direction; `qrexec-client` `-T` / `do_replace_chars()` covers TTY stderr in `qvm-console-dispvm`.
  - `QubesOS/qubes-issues#11373`, `QubesOS/qubes-core-admin#1016`, and `ADV:61-MEDIUM-core-qubes-getdate-gntalloc-backup-usb-proxy-qvc-and-aem`: **exact prior report of LEAD Q44-G-0142-01** (open, not yet merged in `r44` or `r43`).
  - No prior QSB, advisory, issue, or PR in `history.tsv` or `ref/tracker/` covers **LEAD Q44-G-0142-02** (unbounded backward/far-future clock & hardware RTC jump in `qvm-sync-clock` stalling `qubes/firewall.py` rule expiration and persistently breaking TLS/GPG/updates).

# Bug-Class Sweep Checklist - Chunk Q44-G-0033

Target: `qubes-core-qrexec/lib/qubes-rpc-multiplexer:1-64` (tree `r44`; identical to `r43`, 0 lines diff)
Function: `<script-main>` (lines 3-64, POSIX `sh`)

## a. C memory & integer safety
- **Checked:** Whole file (`qubes-core-qrexec/lib/qubes-rpc-multiplexer:1-64`).
- **Result:** Not applicable (POSIX shell script, no C memory allocation, pointer arithmetic, or integer overflow surfaces). Verified `libqrexec/exec.c` replacement only as caller-reachability context; no C code resides in chunk `Q44-G-0033`.

## b. Shared memory & double-fetch
- **Checked:** Whole file (`qubes-core-qrexec/lib/qubes-rpc-multiplexer:1-64`), especially FIFO setup (`lines 14-22`) and service file probe/exec (`lines 50-62`).
- **Result:** No Xen grant rings, vchan rings, X11 SHM, or QubesDB/XenStore reads. Between `[ -s "$CFG_FILE" ]` (`lines 52, 56`) and `exec "$CFG_FILE"` (`line 62`), the target directories (`/usr/local/etc/qubes-rpc`, `/etc/qubes-rpc`) are root-owned in the target domain, so no untrusted qube can race them.

## c. Path, filename & filesystem safety
- **Checked:**
  - `line 8`: `tmpdir=${XDG_RUNTIME_DIR-/tmp}`
  - `lines 14-22`: `stderr_pipe=$tmpdir/qrexec-rpc-stderr.$$`, `return_stderr_pipe=$tmpdir/qrexec-rpc-stderr-return.$$`, `mkfifo --`, `cat <"$return_stderr_pipe"`, `tee -- "$return_stderr_pipe" <"$stderr_pipe"`, `rm -f --`, `exec 2>"$stderr_pipe"`.
  - `lines 5-7, 48-62`: `QREXEC_SERVICE_PATH`, `CFG_FILE="$DIR/$1"` (`line 51`), `CFG_FILE="$DIR/$SERVICE_WITHOUT_ARGUMENT"` (`line 55`), `[ -s "$CFG_FILE" ]` (`lines 52, 56`), `exec "$CFG_FILE"` (`line 62`).
- **Result (clean cross-boundary; local/hardening notes recorded):**
  1. **Service path lookup (`lines 50-62`):** `qubes-rpc-multiplexer` does not itself reject `/` or `..` in `$1`, does not initialize `CFG_FILE` if `QREXEC_SERVICE_PATH` is explicitly set to `""`, and uses `[ -s ]` (which matches non-empty directories and skips 0-byte masking files). However, no untrusted qube can pass `/` or control `QREXEC_SERVICE_PATH` / `CFG_FILE`:
     - `qubes-core-qrexec` stopped invoking `qubes-rpc-multiplexer` in 4.3.2-1 (`libqrexec/exec.c:exec_qubes_rpc2` handles service execution).
     - Active dom0 caller `qubes-core-admin/qubes/vm/adminvm.py:382` (`AdminVM.run_service`) is only invoked in `r44` with hardcoded service names (`qubes.USBDetach`, `qubes.Backup`, `qubes.SetGuiMode`), `<hardcoded-prefix>+<vm.name>` (`qubesappmenusext/__init__.py:74,100`, `qubesguidaemon/mic.py:148,183`) where `vm.name` is validated by `qubes.vm.validate_name` (`\A[a-zA-Z][a-zA-Z0-9_.-]*\Z`, len <= 31), or `qubes.BackupPassphrase+<profile_name>` (`qubes/api/admin.py:2448`) where `"/" not in self.arg` (`admin.py:2521`), `/etc/qubes/backup/<profile_name>.conf` must exist in dom0 (`admin.py:2401`), and `admin.backup.Execute` is not granted to untrusted qubes by default.
     - Legacy `qrexec-agent` callers (e.g., older R4.2 templates or stubdom `qrexec` submodule `fdd306fe4fe8`) receive service descriptors only after dom0 `qrexec-daemon.c:validate_service_name()` (`1432-1445`) and `sanitize_name(..., "+")` (`861-879`) replace all characters outside `[a-zA-Z0-9_.-+]` (including `/`) with `_` and reject empty or leading-`+` names, and after `qrexec/policy/parser.py:validate_service_and_argument()` (`144-211`) enforces `RPCNAME_ALLOWED_CHARSET`. Without `/`, even literal `..` resolves only to a parent directory (`/usr/local/etc`), which fails `exec`.
  2. **Predictable FIFOs in `/tmp` (`lines 8, 14-22`):** When `XDG_RUNTIME_DIR` is unset (e.g., `AdminVM.run_service` from `qubesd` or `stubdom`), `tmpdir` falls back to `/tmp` with PID-based names and unchecked `mkfifo` (no `set -e`), and if `XDG_RUNTIME_DIR=""`, `${XDG_RUNTIME_DIR-/tmp}` evaluates to `""` (`/`). This is purely local/intra-domain: no untrusted qube can write to dom0's `/tmp`, stubdom's `/tmp`, or another VM's `/tmp`; in addition, Linux `fs.protected_symlinks=1` and `fs.protected_fifos=1/2` mitigate cross-UID `O_CREAT` FIFO/symlink attacks in sticky `/tmp`.

## d. Protocol framing & escaping
- **Checked:** `lines 20-21` (`tee` / `logger -t "$1-$2"`), `lines 38-45` (`+` splitting of `QREXEC_SERVICE_FULL_NAME` into `SERVICE_WITHOUT_ARGUMENT` and `QREXEC_SERVICE_ARGUMENT`), `line 62` (argument forwarding).
- **Result:** Clean.
  - `SERVICE_WITHOUT_ARGUMENT="${1%%+*}"` (`line 39`) strips from the first `+`; `QREXEC_SERVICE_ARGUMENT="${QREXEC_SERVICE_FULL_NAME#*+}"` (`line 41`) preserves any subsequent `+` characters inside the argument, matching `libqrexec/exec.c:134,155`.
  - If no `+` is present (`lines 42-45`), `QREXEC_SERVICE_ARGUMENT` stays unset and `set -- "$1+" "$2"` searches for `service+` before `service`, matching `libqrexec/exec.c:617-623`.
  - `logger -t "$1-$2"` (`line 21`) receives only the local service handler's `stderr` (not caller `stdin`); `stdin`/`stdout` are untouched and redirected to `/dev/null` in both background subshells (`lines 19-21`).

## e. Command & option injection (Shell/C/Python)
- **Checked:** Every line `1-64` for shell word splitting, globbing, option injection, `eval`/subshell injection, and environment smuggling.
- **Result:** Clean.
  - `line 1`: `#!/bin/sh -l` sources only local trusted profile files (`/etc/profile`, `~/.profile`).
  - `line 3`: `set -f` disables pathname expansion (globbing) globally, protecting unquoted `$QREXEC_SERVICE_PATH` in `for DIR in $QREXEC_SERVICE_PATH` (`line 50`).
  - `lines 15, 18, 19, 20, 21, 44`: `--` option terminators are present on `mkfifo`, `rm`, `tee`, and `set`.
  - `line 21`: `logger -t "$1-$2"` passes `"$1-$2"` as `-t`'s mandatory option argument; verified against `util-linux` `logger 2.39.3` that leading `-` / `--` tags (`-h-vmname`, `--help-vmname`) are treated verbatim as the syslog tag, not parsed as flags.
  - `lines 24, 31, 33, 40`: `[ $# = 2 -o $# = 4 ]` uses integer `$#`; `[ "$QREXEC_REQUESTED_TARGET_TYPE" = "name" ]`, `[ ... = "keyword" ]`, and `[ "${QREXEC_SERVICE_FULL_NAME}" != "${SERVICE_WITHOUT_ARGUMENT}" ]` are 3-argument POSIX binary `test` forms, verified safe in `/bin/sh` and `/bin/bash` even for operator-like inputs (`!`, `(`, `-a`, `-z`, `-n`, `-f`).
  - `lines 29-38`: `unset QREXEC_REQUESTED_TARGET QREXEC_REQUESTED_TARGET_KEYWORD QREXEC_SERVICE_ARGUMENT` clears inherited values; `QREXEC_REQUESTED_TARGET_TYPE`, `QREXEC_REMOTE_DOMAIN`, and `QREXEC_SERVICE_FULL_NAME` are unconditionally overwritten.
  - `line 62`: `exec "$CFG_FILE" ${QREXEC_SERVICE_ARGUMENT:+"$QREXEC_SERVICE_ARGUMENT"}` expands to 0 args if unset/empty or 1 unsplit, unglobbed arg if non-empty (verified in `/bin/sh` and `/bin/bash`), and `"$CFG_FILE"` begins with `$DIR/` so leading `-` in `QREXEC_SERVICE_ARGUMENT` cannot be parsed as an `exec` option.

## f. Policy, authorization & state machine
- **Checked:** `lines 5-7, 24-60` against `libqrexec/exec.c` and `qubes-core-qrexec/qrexec/policy/`.
- **Result:** Clean for security; minor functional differences noted:
  - `qubes-rpc-multiplexer` runs only after policy enforcement (or from trusted `AdminVM.run_service` in dom0).
  - Non-security functional discrepancies vs `libqrexec/exec.c`: default `QREXEC_SERVICE_PATH` (`line 6`) omits `/run/qubes-rpc` (`libqrexec/qrexec.h:188`), and `lines 50-59` test both `$DIR/$1` and `$DIR/$SERVICE_WITHOUT_ARGUMENT` inside each directory before checking the next directory (whereas `exec.c:792-798` checks `$service_descriptor` across all directories before falling back to `$service_name`). Neither enables a cross-boundary bypass because all `QREXEC_SERVICE_PATH` directories are root-owned in the target domain.

## g. Network & firewall
- **Checked:** Whole file (`qubes-core-qrexec/lib/qubes-rpc-multiplexer:1-64`).
- **Result:** Not applicable (no networking, sockets, `/dev/tcp` handling, or firewall rules).

## h. Error paths & resource exhaustion
- **Checked:** `lines 14-27, 62-64`.
- **Result:** Clean cross-boundary; local/functional edge cases noted:
  - Both background subshells close stdin/stdout (`</dev/null >/dev/null`, and subshell B also closes original stderr via `2>&1`) so they never hold caller stdin/stdout FDs open after the handler exits, preventing RPC EOF hangs.
  - On bad argument count (`lines 24-26`, checked after FIFO setup), usage is written to `$stderr_pipe` and the script exits 1; both subshells drain and unlink the FIFOs.
  - Functional edge cases (not cross-boundary exploitable): `mkfifo` errors (`lines 15, 18`) are unchecked; a `SIGKILL` between `line 15` and `line 22` leaves orphaned FIFOs and background subshells blocked in FIFO `open()`; in POSIX `sh`/`dash`/`bash` (without `execfail`), a failed `exec` (`line 62`) exits directly with 126/127 without reaching `lines 63-64` (`echo ...; exit 1`). No untrusted qube can trigger `SIGKILL` in dom0/target VM or reach `qubes-rpc-multiplexer` without an allowed policy rule.

## i. Historical QSB & duplicate check
- **Checked:** `/srv/lanes/qubeswave/history.tsv`, `/srv/lanes/qubeswave/ref/qubes-secpack/QSBs/`, and `/srv/lanes/qubeswave/ref/tracker/`.
- **Result:**
  - **QSB-038 (2018)** ("Qrexec policy bypass and possible information leak"): stemmed from `$` allowed in service/target names combined with shell-command invocation of `qubes-rpc-multiplexer`. Fixed by removing `$` from `sanitize_name()` (`qrexec-daemon.c:861-879`) and stopping shell invocation of `qubes-rpc-multiplexer` (and subsequently retiring `qubes-rpc-multiplexer` from `qubes-core-qrexec` in 4.3.2-1). No regression in `lib/qubes-rpc-multiplexer`.
  - **QSB-087 (2022)** ("Qrexec: Injection of unsanitized data into log output"): caused by `MSG_DATA_STDERR` in the wrong direction in C qrexec protocol handling, not in `lib/qubes-rpc-multiplexer`.
  - **Prior PRs/issues in tracker reference data:** PR #97 (`exec` failure exit code 126/127 on lines 62-64), PR #105 (empty original target arg count), PR #141 & commits `8728002`/`1adc290` (retiring `qubes-rpc-multiplexer` from `qubes-core-qrexec`), issue #9900 (`#!/bin/sh -l` sourcing non-sh `~/.profile`). No open security advisories or duplicate leads apply.

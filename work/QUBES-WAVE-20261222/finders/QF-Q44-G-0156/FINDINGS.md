# Security Audit Findings: Q44-G-0156

## LEAD Q44-G-0156-01 | qubes-core-agent-linux/qubes-rpc/vm-log.c:134 | Unbuffered fprintf on shared O_APPEND log file splits writes across syscalls, enabling single-sender column-0 VM attribution forgery

- **Trust boundary & call chain:**
  - Boundary: `peer qube (untrusted sender) -> log-collector VM` (`cross-qube RPC`).
  - Call chain: `/etc/qubes-rpc/qubes.Log` (symlink to `/usr/lib/qubes/vm-log`, `qubes-core-agent-linux/qubes-rpc/Makefile:102`) -> `main()` (`vm-log.c:300-319`) -> `handle_untrusted(remote_domain)` (`vm-log.c:243-297`) -> `open_log_backend(ident)` (`vm-log.c:86-148`, line 134) -> `write_log(trusted_prio, trusted_msg, vm)` (`vm-log.c:157-176`, line 166).

- **Attacker control, vulnerable code, and root cause:**
  - The untrusted sender controls both the log payload written to `stdin` (up to 4095 sanitized ASCII characters per line) and the number and timing of concurrent `qubes.Log` RPC connections it opens to the log VM.
  - Vulnerable code in `qubes-core-agent-linux/qubes-rpc/vm-log.c`:
    ```c
    // lines 118-137 (open_log_backend)
        const char *file_prefix = "file://";
        if (strncmp(raw, file_prefix, strlen(file_prefix)) == 0) {
            const char *path = raw + strlen(file_prefix);

            FILE *f = fopen(path, "a");
            if (!f) {
                ...
                return;
            }

            // Disable buffering
            setbuf(f, NULL);

            backend.type = BACKEND_FILE;
            backend.handle.file = f;
            free(raw);
            return;
        }
    ```
    ```c
    // lines 164-169 (write_log)
        case BACKEND_FILE:
            // VM name + priority + message
            if (backend.handle.file)
                fprintf(backend.handle.file, "%s <%d> %s\n", vm, prio, msg);
            else
                syslog(prio, "%s", msg);  // fallback
            break;
    ```
  - Calling `setbuf(f, NULL)` puts the `FILE *` stream into unbuffered (`_IONBF`) mode. Under glibc stdio, `fprintf(f, "%s <%d> %s\n", vm, prio, msg)` on an unbuffered stream emits separate `write(2)` syscalls for each literal segment and format conversion (`vm`, `" <"`, `prio`, `"> "`, `msg`, `"\n"`).
  - Although `fopen(path, "a")` opens the descriptor with `O_APPEND`, POSIX/Linux guarantees atomic seek-to-EOF only within a single `write(2)` syscall, never across 6 separate `write(2)` syscalls.
  - Consequently, even a **single** compromised sender qube (`evil`) opening two concurrent `qubes.Log` connections to the log VM (no benign concurrent sender required) can race Connection 1 and Connection 2: if Connection 1 executes `write("evil")`, `write(" <")`, `write("6")`, `write("> ")` and is preempted before `write(msg)` while Connection 2 completes its trailing `write("\n")`, Connection 1's subsequent `write(msg)` + `write("\n")` starts at **column 0 on a fresh line** with no `evil <prio> ` prefix. Because `msg` is attacker-controlled printable ASCII (e.g. `dom0 <6> <6>forged event` or `vault <6> <6>forged event`), the resulting line in the shared log file is syntactically indistinguishable from a genuine entry attributed to another VM or `dom0`.
  - Fix direction: format the entire record (`"%s <%d> %s\n"`) into a single buffer with `snprintf()` and commit it in one `write(2)` call to an `O_WRONLY | O_CREAT | O_APPEND` file descriptor (or serialize appends with `flock()`), checking that all bytes were written.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - `qubes.Log` has no default `allow` rule in `qubes-core-admin/qubes-rpc-policy/90-default.policy`; an administrator must explicitly configure a qrexec policy permitting the untrusted qube to call `qubes.Log` on a log-collector VM, and must configure `vm-config.log-backend` to `file://<path>` on that log VM.
  - Assumption: glibc `_IONBF` `vfprintf` issues separate `write(2)` syscalls per format specifier on the target Fedora/Debian templates (strongly corroborated by the prior live Fedora 44 observation of `unprefixed=1` and mid-line splits in `exp-u36`, though exact `strace` write counts on the target template were not run here).

- **Decisive observation for verification:**
  - Run `strace -e write` on `vm-log` with `vm-config.log-backend=file:///tmp/test.log` and confirm that a single input line produces multiple `write(2)` syscalls to the log file fd (one for `vm`, separators, `msg`, and `"\n"`), then drive two concurrent `qubes.Log` sessions from a single sender (`sender-a`) sending a payload prefixed with `dom0 <6> FORGED` and verify that lines appear in `/tmp/test.log` starting at column 0 with `dom0 <6> FORGED` (and zero lines start with `dom0` once fixed to single-`write` framing).

- **Duplicate check (`history.tsv` & `ref/tracker/`):**
  - **Partially previously tracked (tracker-only, unfixed upstream), with new root cause and new security impact.** `AUDIT:exp-u36-2026-12-14` (`ref/tracker/docs/audits/exp-u36-2026-12-14.md` Finding 6; `ref/tracker/proofs/QubesOS__qubes-core-agent-linux__qubes-log-service/README.md`) observed mixed lines and `unprefixed=1` between two distinct senders in `file://` mode, classified it as non-security `bug:mid`, stayed in the tracker (not filed upstream), and explicitly wrote: *"the split remains unexplained"* and *"no line started with a false sender name"*. This audit identifies the exact `setbuf(f, NULL)` + multi-`write(2)` `fprintf` root cause and shows that a **single** untrusted sender can reliably exploit the split to forge column-0 lines attributed to any arbitrary VM name.

- **Comparison with `r43`:**
  - `qubes-core-agent-linux/qubes-rpc/vm-log.c` does not exist in `r43` (new in `r44`).

- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r44:qubes-core-agent-linux/qubes-rpc/vm-log.c:open_log_backend` and `write_log` returned `qubes-core-qrexec/libqrexec/log.c:setup_logging` (lines 83-97) and `qrexec_logv` (lines 54-73), `qubes-core-qrexec/libqrexec/open_logger.c:open_logger` (lines 7-38), `qubes-linux-utils/gptfixer/gpt.c:vlog` (lines 177-186), `qubes-core-qubesdb/daemon/db-daemon.c:vchan_logger` (lines 863-869), and `qubes-core-vchan-xen/windows/src/init.c:_Log` (lines 45-57).
  - `qubesidx.py query --tree r44 "unbuffered setbuf fprintf fopen append log file concurrent write"` returned `libqrexec/ioall.c:write_all`, `libqrexec/log.c:setup_logging`, and `qubes-linux-utils/qrexec-lib/ioall.c:write_all`.
  - Inspected `libqrexec/log.c:91-94`: it explicitly enables line buffering (`setvbuf(stderr, NULL, _IOLBF, 0)`) to avoid splitting multi-`fprintf` writes. A tree-wide grep across `r44` confirmed `vm-log.c:134` is the only call to `setbuf()` in the entire `r44` source tree. No sibling variants found.

- **Confidence:** `high` — deterministic mechanism in C/glibc `_IONBF` stdio combined with `O_APPEND`, directly explaining the live `unprefixed=1` / mid-line split already observed on Fedora 44 in `exp-u36`.

---

## LEAD Q44-G-0156-02 | qubes-core-agent-linux/qubes-rpc/vm-log.c:70 | Untrusted peer controls syslog severity including LOG_EMERG (plus LOG_CONS), enabling cross-qube wall broadcast to all log-VM terminals

- **Trust boundary & call chain:**
  - Boundary: `peer qube (untrusted sender) -> log-collector VM` (`cross-qube RPC`).
  - Call chain: `/etc/qubes-rpc/qubes.Log` -> `main()` (`vm-log.c:300-319`) -> `handle_untrusted()` (`vm-log.c:243-297`) -> `open_log_backend()` (`vm-log.c:87`), `sanitize()` (`vm-log.c:195-241`, lines 204-228) -> `extract_priority()` (`vm-log.c:69-75`) -> `write_log()` (`vm-log.c:157-176`, line 161).

- **Attacker control, vulnerable code, and root cause:**
  - The untrusted sender controls the leading `<NNN>` prefix on each line sent over `stdin`. `sanitize()` extracts up to 3 ASCII digits and calls `extract_priority(atoi(prio_str))`, which computes `pri % 8` and maps severity `0` directly to `LOG_EMERG` (and `1` to `LOG_ALERT`). `open_log_backend()` also opens syslog with `LOG_CONS`.
  - Vulnerable code in `qubes-core-agent-linux/qubes-rpc/vm-log.c`:
    ```c
    // lines 36-45
    const int SEV2SYSLOG_ARRAY[] = {
        LOG_EMERG,
        LOG_ALERT,
        LOG_CRIT,
        LOG_ERR,
        LOG_WARNING,
        LOG_NOTICE,
        LOG_INFO,
        LOG_DEBUG,
    };
    ```
    ```c
    // lines 69-75 (extract_priority)
    int extract_priority(int pri) {
        int severity = pri % 8;
        if (severity >= 0 && severity <= 7) {
            return SEV2SYSLOG_ARRAY[severity];
        }
        return DEFAULT_PRIO;
    }
    ```
    ```c
    // line 87 (open_log_backend)
    openlog(ident, LOG_PID | LOG_CONS, LOG_USER);
    ```
    ```c
    // lines 160-162 (write_log)
    case BACKEND_SYSLOG:
        syslog(prio, "%s", msg);
        break;
    ```
  - When a compromised peer qube sends any line prefixed with `<0>`, `<8>`, `<16>`, ..., `<992>`, `vm-log` invokes `syslog(LOG_EMERG, "%s", msg)`. On default Qubes OS Linux templates (Fedora 44 / Debian 13), `systemd-journald` runs with `ForwardToWall=yes` by default and forwards `LOG_EMERG` entries (even those submitted via `/dev/log` by unprivileged `user`) as `wall` broadcasts onto every interactive terminal/PTY in the log VM. This enables an untrusted qube to spoof urgent system-wide emergency alerts or continuously disrupt interactive admin sessions in the log VM. In addition, `LOG_CONS` instructs glibc `syslog()` to write directly to `/dev/console` if the syslog daemon is unavailable.
  - Fix direction: clamp untrusted severity so `LOG_EMERG` (and optionally `LOG_ALERT`) cannot be selected by peer qubes (for example, map severity `< LOG_CRIT` or `< LOG_ERR` to `LOG_CRIT`/`LOG_ERR`), and drop `LOG_CONS` from `openlog()`.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - `qubes.Log` has no default `allow` rule in `90-default.policy`; requires an admin-configured policy permitting the untrusted qube to call `qubes.Log` on a log VM using the default `syslog` backend (or falling back to syslog).
  - Terminal wall impact requires `systemd-journald` `ForwardToWall=yes` (upstream/template default) or `rsyslog` `*.emerg :omusrmsg:*` and an open terminal/PTY in the log VM; `LOG_CONS` console fallback additionally requires write permission on `/dev/console` (typically root-only, so `LOG_CONS` applies only if `qubes.Log` is configured to run as `root`).

- **Decisive observation for verification:**
  - With a policy allowing `sender -> logvm` for `qubes.Log` (default `syslog` backend) and an open interactive terminal/PTY in `logvm`, send a line beginning with `<0>` from `sender` to `qubes.Log` and verify that `journalctl` records `PRIORITY=0` and `systemd-journald` emits a `Broadcast message` (`wall`) containing the untrusted text on `logvm`'s active terminal.

- **Duplicate check (`history.tsv` & `ref/tracker/`):**
  - **Previously observed in tracker (not filed upstream, unfixed in `r44`).** `AUDIT:exp-u36-2026-12-14` (`ref/tracker/proofs/QubesOS__qubes-core-agent-linux__qubes-log-service/README.md`) observed a `<0>` line appearing on a log-qube pseudo-terminal in its first run and confirmed `PRIORITY=0` storage in its second and 17 December reruns, but left it tracker-only without an upstream issue or patch.

- **Comparison with `r43`:**
  - `qubes-core-agent-linux/qubes-rpc/vm-log.c` does not exist in `r43` (new in `r44`).

- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r44:qubes-core-agent-linux/qubes-rpc/vm-log.c:extract_priority` returned `qubes-core-qrexec/libqrexec/open_logger.c:open_logger` (lines 7-38) and `qubes-core-vchan-xen/windows/src/init.c:libvchan_register_logger`.
  - `qubesidx.py query --tree r44 "syslog openlog LOG_CONS LOG_EMERG untrusted priority severity"` returned `vm-log.c` functions, `libqrexec/log.c:setup_logging`, `libqrexec/open_logger.c:open_logger`, and `qubes-linux-utils/not-script/not-script.c:redirect_stderr`.
  - Inspected `libqrexec/open_logger.c:7-38`: spawns `logger -t <service>-<source>` without parsing priority from untrusted input (defaults to `user.notice`). Tree-wide grep confirmed `vm-log.c` is the only file in `r44` referencing `LOG_EMERG` or `LOG_CONS`. No sibling variants found.

- **Confidence:** `medium` — the code unambiguously forwards untrusted severity 0 to `syslog()` (and `exp-u36` observed live terminal delivery), rated `medium` rather than `high` because `qubes.Log` is disabled by default until an administrator adds a policy.

---

## LEAD Q44-G-0156-03 | qubes-core-agent-linux/qubes-rpc/vm-log.c:255 | Unbounded qubes.Log stream without rate/size limits or write error checks enables cross-qube log DoS and silent log loss

- **Trust boundary & call chain:**
  - Boundary: `peer qube (untrusted sender) -> log-collector VM (and other qubes logging to the same log VM)` (`cross-qube RPC`).
  - Call chain: `/etc/qubes-rpc/qubes.Log` -> `main()` (`vm-log.c:300-319`) -> `handle_untrusted()` (`vm-log.c:243-297`, lines 255-294) -> `sanitize()` (`vm-log.c:195-241`) -> `write_log()` (`vm-log.c:157-176`).

- **Attacker control, vulnerable code, and root cause:**
  - An untrusted sender controls the volume, rate, content, and number of concurrent connections sent to `qubes.Log`.
  - Vulnerable code in `qubes-core-agent-linux/qubes-rpc/vm-log.c`:
    ```c
    // lines 164-175 (write_log)
        case BACKEND_FILE:
            // VM name + priority + message
            if (backend.handle.file)
                fprintf(backend.handle.file, "%s <%d> %s\n", vm, prio, msg);
            else
                syslog(prio, "%s", msg);  // fallback
            break;

        case BACKEND_STDERR:
            fprintf(stderr, "<%d> %s\n", prio, msg);
            break;
    ```
    ```c
    // lines 255-294 (handle_untrusted)
        while (fgets(buffer, sizeof(buffer), stdin) != NULL) {
            // Determine the actual length of the string read (before NUL)
            size_t len = strlen(buffer);
            ...
            int trusted_prio = sanitize(buffer, trusted_msg, MAX_LINE_SIZE);

            if (truncated) {
                strcat(trusted_msg, "...");
            }

            write_log(trusted_prio, trusted_msg, vm);

            // confrimation to the sender
            printf("OK\n");
            fflush(stdout);
        }
    ```
  - Three interacting defects create a cross-qube logging DoS and log-evasion surface:
    1. **No rate limit, per-VM quota, or file-size limit:** `handle_untrusted()` reads and writes 4 KB lines in an unbounded loop (and compiles/frees a POSIX regex via `regcomp`/`regfree` on every single line at `sanitize:207-232`). In `BACKEND_FILE` mode, one compromised qube can rapidly fill the log VM's filesystem, causing disk exhaustion for the log VM and blocking logs from all other qubes. In `BACKEND_SYSLOG` mode, because all `qubes.Log` handler instances run under the log VM's qrexec session scope/cgroup, one flooding qube can trigger `systemd-journald` per-unit rate-limiting (`RateLimitBurst`/`RateLimitIntervalSec`) or journal rotation, causing legitimate audit/security logs from other qubes to be suppressed or evicted.
    2. **Silent write failure with false `"OK"` ACK:** `write_log()` ignores the return value of `fprintf()` (and `close_log_backend()` ignores `fclose()`), and `handle_untrusted()` unconditionally prints `"OK\n"` after every line. Once disk fills (`ENOSPC`) or a write error (`EIO`) occurs, all subsequent logs from every qube are silently discarded while callers receive `"OK"`.
    3. **Minor embedded-NUL framing desync (`handle_untrusted:257-279`):** Using `strlen(buffer)` on `fgets()` output lets an untrusted sender embed `\0` inside an overlong line to bypass truncation/draining, or lead with `\0` to hit `len == 0 ... continue` without returning `"OK\n"`.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - `qubes.Log` has no default `allow` rule in `90-default.policy`; requires an admin-configured policy permitting the untrusted qube (and other victim qubes) to send logs to a shared log VM.
  - Journald cross-qube suppression depends on all `qubes.Log` invocations sharing one systemd unit/cgroup scope and exceeding journald's configured rate limit or disk cap (confirmed load-dependent in `exp-u36`).

- **Decisive observation for verification:**
  - In `BACKEND_FILE` mode on a bounded filesystem, have an allowed sender flood lines until `ENOSPC` and observe that the filesystem hits 100% full, subsequent lines from a second benign sender are lost, and `vm-log` still replies `"OK"` with zero error logged. In `BACKEND_SYSLOG` mode, verify whether high-rate flooding from one sender triggers `systemd-journald` `"Suppressed ... messages"` in the shared qrexec scope while dropping concurrent lines from a second sender.

- **Duplicate check (`history.tsv` & `ref/tracker/`):**
  - **Previously observed in tracker (not filed upstream, unfixed in `r44`).** `AUDIT:exp-u36-2026-12-14` (`ref/tracker/proofs/QubesOS__qubes-core-agent-linux__qubes-log-service/README.md` and `exp-u36-2026-12-14.md` 17 Dec rerun `p-live06c`) observed 603 MB written in 25 seconds in `file://` mode, confirmed silent `"OK"` replies on `ENOSPC`, and reproduced journald rate-limit suppression dropping a second sender's lines under flood; kept in tracker, not yet fixed upstream. The embedded-NUL `strlen(buffer)` truncation/ACK desync in `handle_untrusted:257-279` is a newly noted secondary defect.

- **Comparison with `r43`:**
  - `qubes-core-agent-linux/qubes-rpc/vm-log.c` does not exist in `r43` (new in `r44`).

- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r44:qubes-core-agent-linux/qubes-rpc/vm-log.c:handle_untrusted` returned `qubes-app-linux-split-gpg2/splitgpg2/__init__.py:GpgServer.log_io`, `qubes-core-qrexec/daemon/qrexec-daemon.c:sanitize_message_from_agent` (inspected: fixed-size message header validator, no log loop), and `qubes-app-linux-split-gpg/src/gpg-common.c:sanitize_string_from_vm`.
  - `qubesidx.py query --tree r44 "fgets stdin loop log write without rate limit or size limit"` returned `qubes-core-admin/qvm-tools/qubes-bug-report:get_log_file`, `qubes-core-qrexec/qrexec/tools/qrexec_policy_daemon.py:read_all_up_to_limit` (which enforces an explicit size limit), and `qubes-app-linux-split-gpg2/splitgpg2/__init__.py:GpgServer.read_one_line_from_client`. No sibling `qubes.Log`-style unlimited file/syslog receiver found.

- **Confidence:** `medium` — unbounded logging and ignored `fprintf` errors are unambiguous in source and confirmed in prior live runs (`exp-u36`), rated `medium` because `qubes.Log` is opt-in (no default allow policy) and syslog suppression depends on journald rate-limiting configuration.

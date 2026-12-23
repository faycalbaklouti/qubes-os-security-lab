## LEAD Q44-G-0038-01 | qubes-core-qrexec/libqrexec/log.c:54 | Unbounded un-rate-limited qrexec_logv writes allow any guest to exhaust dom0 root disk space via /var/log/qubes/qrexec.<vm>.log

- **Trust boundary:** `guest -> dom0` (any compromised AppVM, DispVM, or TemplateVM attacking dom0 and all other qubes via dom0 root filesystem exhaustion).

- **Call chain:**
  - Setup in dom0:
    1. `qubes-core-admin/qubes/vm/qubesvm.py:2577-2633` (`start_daemon` / `start_qrexec_daemon`) starts `/usr/sbin/qrexec-daemon -q -u <uuid> -- <xid> <name> <default_user>` (without `-D` and without `RLIMIT_FSIZE`).
    2. `qubes-core-qrexec/daemon/qrexec-daemon.c:1707` (`main`) calls `setup_logging("qrexec-daemon")` (`libqrexec/log.c:83-97`).
    3. `qubes-core-qrexec/daemon/qrexec-daemon.c:367-385` (`init`) opens `/var/log/qubes/qrexec.<vm>.log` (`O_WRONLY | O_CREAT | O_TRUNC`, mode `0660`) on dom0's root filesystem and redirects FDs 1 and 2 (`stderr`) to it.
  - Trigger Path 1 (control vchan, no policy allow rule needed — reachable from any running qube):
    1. `qubes-core-qrexec/daemon/qrexec-daemon.c:1798-1799` (`main`): `while (libvchan_data_ready(vchan)) handle_message_from_agent();`
    2. `qubes-core-qrexec/daemon/qrexec-daemon.c:1494-1582` (`handle_message_from_agent`): receives `MSG_TRIGGER_SERVICE3` or `MSG_TRIGGER_SERVICE4` (or `MSG_TRIGGER_SERVICE` on v2) from the guest.
    3. `qubes-core-qrexec/daemon/qrexec-daemon.c:1399-1444` (`validate_request_id` at `:1422`, `validate_service_name` at `:1436,1439`, or NUL checks at `:1514,1519,1560,1565`): invokes `LOG(ERROR, ...)` -> `qrexec_log()` (`libqrexec/log.c:75-81`) -> `qrexec_logv()` (`libqrexec/log.c:54-73`), then sends `MSG_SERVICE_REFUSED` and returns without disconnecting or throttling.
  - Trigger Path 2 (data vchan to any default-allowed dom0 service such as `qubes.WindowIconUpdater` or `qubes.NotifyUpdates` — ~13.6x amplification):
    1. `qubes-core-qrexec/daemon/qrexec-daemon.c:1251` (`handle_execute_service_child`, forked child inheriting FD 2 -> `/var/log/qubes/qrexec.<vm>.log`) -> `daemon/qrexec-daemon-common.c:503-591` (`run_qrexec_to_dom0` -> `handshake_and_go` -> `select_loop`) -> `libqrexec/process_io.c:325` (`qrexec_process_io`) -> `libqrexec/remote.c:61-128` (`handle_remote_data_v2`).
    2. For every 8-byte `MSG_DATA_STDERR` (`hdr.len == 0`) or `MSG_DATA_EXIT_CODE` (`hdr.len == 0`) header sent by the guest, `remote.c:111` or `remote.c:125` invokes `LOG(ERROR, ...)` -> `qrexec_log()` -> `qrexec_logv()` and executes `continue;` inside `while (libvchan_data_ready(data_vchan) > 0)` (unlike `MSG_DATA_STDOUT` at `remote.c:79-83`, which uses `msg_data_warned` to log once).

- **Attacker control and vulnerable code:**
  The attacker controls the contents and rate of vchan packets sent from any compromised guest to dom0's `qrexec-daemon` (and to its per-service dom0 data workers). `qrexec_logv` (`qubes-core-qrexec/libqrexec/log.c:54-73`) writes and immediately flushes every message to `stderr` with no rate limit, no duplicate suppression, no level filtering, and no size cap:
  ```c
  static void __attribute__((format(printf, 6, 0)))
  qrexec_logv(__attribute__((unused)) int level, int errnoval,
              const char *file, int line,
              const char *func, const char *fmt, va_list ap) {
  #define buf_len 64
      char buf[buf_len];
      char *err;
      int _errno = errno;

      log_time();
      fprintf(stderr, "%s[%d]: ", qrexec_program_name, getpid());
      fprintf(stderr, "%s:%d:%s: ", file, line, func);
      vfprintf(stderr, fmt, ap);
      if (errnoval >= 0 && (err = strerror_r(errnoval, buf, buf_len)))
          fprintf(stderr, ": %s", err);
      fprintf(stderr, "\n");
      fflush(stderr);
      errno = _errno;
  #undef buf_len
  }
  ```
  Each 8-byte `MSG_DATA_STDERR` header (`len=0`) on a 64 KiB data vchan ring produces an ~109-byte timestamped line (~13.6x amplification) flushed directly to `/var/log/qubes/qrexec.<vm>.log` in dom0; each ~100-byte malformed `MSG_TRIGGER_SERVICE4` control packet produces an ~125-byte line while draining `MSG_SERVICE_REFUSED` replies. Because dom0 stores `/var/log/qubes` on its root filesystem (default ~20 GiB LVM volume), continuous writes at vchan speed can fill dom0's root filesystem, preventing `qubesd` state updates, VM creation/startup, policy operations, and logging for all qubes until manual cleanup in dom0. (Additionally, on Path 1, `qrexec-daemon.c:1798` loops continuously in `while (libvchan_data_ready(vchan))` without yielding to check `SIGTERM`/`SIGCHLD` or local clients.)

- **Preconditions and unverified assumptions:**
  - Preconditions under Qubes OS defaults: none beyond running a single compromised qube (Path 1 requires zero policy allow rules; Path 2 uses default-allowed dom0 services such as `qubes.WindowIconUpdater`).
  - Unverified assumptions (source-only review):
    1. Whether dom0 packaging outside the audited `r44` repositories installs a `/etc/logrotate.d/*` rule for `/var/log/qubes/qrexec.*.log` (no logrotate rule exists anywhere in `/srv/lanes/qubeswave/trees/r44`; even a daily logrotate rule cannot stop a multi-MiB/s flood, and rotation without `copytruncate` would not reclaim space while `qrexec-daemon` holds the open FD).
    2. Exact write throughput (MiB/s) in a live dom0 environment before disk saturation.
    3. Note on Qubes threat-model triage: Qubes Security Team generally classifies pure availability/DoS issues as non-QSB and previously declined hard truncation of `xenconsoled` logs (`qubes-vmm-xen#230`), so a fix should use token-bucket rate limiting and repeated-message suppression (plus `msg_data_warned` or disconnect on `MSG_DATA_STDERR`/`MSG_DATA_EXIT_CODE`) rather than silently dropping unique diagnostic logs.

- **Decisive observation for verification:**
  Measure the size growth rate of `/var/log/qubes/qrexec.<vm>.log` in dom0 (and check `cat /proc/$(pgrep -f "qrexec-daemon.*<vm>")/limits | grep "Max file size"` and `/etc/logrotate.d/`) over a short bounded window (e.g., 5 seconds, stopped well below any disk risk) while a throwaway guest sends invalid `MSG_TRIGGER_SERVICE4` request-ID packets on its control vchan or zero-length `MSG_DATA_STDERR` frames on a `qubes.WindowIconUpdater` data vchan. Before fix: log file grows linearly without bound at multi-MiB/s with no rate-limit/suppression notice and `Max file size` is `unlimited`. After fix: repeated guest-triggered error messages are rate-limited/suppressed and log growth is bounded to a small steady ceiling.

- **Duplicate check:**
  New. Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - `QSB-087` addressed raw byte injection into `/var/log/qubes/qrexec.*.log` via `MSG_DATA_STDERR` (in fact, its fix introduced `remote.c:110-112` without `msg_data_warned` or rate limiting).
  - `ADV:60` covered unbounded `xenconsoled` console logs (`guest-*.log`), and `ADV:61` item 10 covered stubdom QEMU GUI logs.
  - `ADV:25` / `QubesOS/qubes-issues#11331` / `QubesOS/qubes-core-qrexec#256` covered the `policy_pending[i]` OOB read logged via `LOG(ERROR, ...)`.
  - No existing QSB, advisory, issue, or PR covers dom0 disk exhaustion via unbounded `qrexec_logv` writes to `/var/log/qubes/qrexec.<vm>.log`.

- **r43 comparison:**
  Affected identically in `r43`. `diff -u` confirmed `r43` and `r44` have identical `qrexec_logv` (`libqrexec/log.c:54-73`; the only diff in `log.c` is `125` -> `QREXEC_EXIT_PROBLEM` at line 88 in `setup_logging`), identical `libqrexec/remote.c`, and identical control-vchan error logging paths in `daemon/qrexec-daemon.c`.

- **Cross-repo variant check (`qubesidx.py similar` & `qubesidx.py query`):**
  Ran `qubesidx.py similar r44:qubes-core-qrexec/libqrexec/log.c:qrexec_logv` and `qubesidx.py query "dom0 daemon vfprintf stderr log file without rate limit or size cap"`. Checked hits:
  - `qubes-gui-daemon/pulse/pacat-simple-vchan.c:104-115` (`pacat_log`): same pattern — writes timestamped `vfprintf(stderr, ...)` lines to `/var/log/qubes/pacat.<vm>.log` with no rate limiting or size cap (potential sibling variant if reachable from guest audio vchan events).
  - `qubes-core-qubesdb/daemon/db-daemon.c:863-869` (`vchan_logger`): `#ifdef _WIN32` Windows logging path; Linux `db-daemon.c:970` opens `/var/log/qubes/qubesdb.<vm>.log` similarly without a size cap (potential sibling variant depending on guest-triggerable stderr errors in `db-daemon.c`).
  - `qubes-gui-daemon/gui-daemon/xside.c:5319`: opens `/var/log/qubes/guid.<vm>.log` without `RLIMIT_FSIZE` on the daemon (`RLIMIT_FSIZE` at `xside.c:1231` applies only to the forked clipboard-copy helper).
  - `qubes-core-agent-linux/qubes-rpc/vm-log.c:157-176` (`write_log`): `qubes.Log` backend writing to syslog/file/stderr (already audited separately in `AUDIT:exp-u36-2026-12-14`).
  - `qubes-linux-utils/gptfixer/gpt.c:177-186` (`vlog`): one-shot CLI tool, not a persistent dom0 per-VM daemon.

- **Confidence:** `medium` — the full guest-to-dom0 trigger paths (`qrexec-daemon.c` control vchan and `remote.c` data vchan -> `qrexec_logv` -> `/var/log/qubes/qrexec.<vm>.log`) and absence of any in-tree rate limit or `RLIMIT_FSIZE` are directly verified in both `r44` and `r43` source trees, while live dom0 throughput and any out-of-tree Fedora dom0 logrotate rules are not verified in a source-only review (and Qubes maintainers treat pure DoS below QSB severity).

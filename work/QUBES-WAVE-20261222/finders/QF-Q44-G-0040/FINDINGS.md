# Security Audit Findings: Chunk Q44-G-0040

## LEAD Q44-G-0040-01 | qubes-core-qrexec/libqrexec/remote.c:131 | Unvalidated 32-bit MSG_DATA_EXIT_CODE lets untrusted remote qube mask failing local program exit status as 0 or collide with -1 sentinel

Trust boundary and call chain:
- Boundary: `cross-qube RPC` (compromised target AppVM/DispVM -> trusted client AppVM/VaultVM running `qrexec-client-vm` with a local program) and `guest -> dom0` (compromised target VM -> dom0 `qrexec-client -l <local_program>`).
- Call chain:
  - Client qube: `main` (`qubes-core-qrexec/agent/qrexec-client-vm.c:337,347`) -> `handle_data_client` (`qubes-core-qrexec/agent/qrexec-agent-data.c:410`) -> `qrexec_process_io` (`qubes-core-qrexec/libqrexec/process_io.c:115,232,322,404-406`) -> `handle_remote_data_v2` (`qubes-core-qrexec/libqrexec/remote.c:123-138`).
  - Dom0 client: `main` (`qubes-core-qrexec/daemon/qrexec-client.c:423,432`) -> `handshake_and_go` / `select_loop` (`qubes-core-qrexec/daemon/qrexec-daemon-common.c:495,583`) -> `qrexec_process_io` (`qubes-core-qrexec/libqrexec/process_io.c:322,404-406`) -> `handle_remote_data_v2` (`qubes-core-qrexec/libqrexec/remote.c:123-138`).
  - Default caller with destructive post-step on exit 0: `qvm-move` / `qvm-move-to-vm` (`qubes-core-agent-linux/qubes-rpc/qvm-copy:111-116`, `qubes-core-agent-linux/qubes-rpc/qvm-copy-to-vm.gnome:78-80`) invokes `qrexec-client-vm` with local `/usr/lib/qubes/qfile-agent` and runs `rm -rf -- "${SOURCE[@]}"` when `qrexec-client-vm` exits with status `0`.

Attacker-controlled input and vulnerable code:
The untrusted target qube controls the 4-byte payload of `MSG_DATA_EXIT_CODE` over `data_vchan`. In `qubes-core-qrexec/libqrexec/remote.c:123-138`:

```c
            case MSG_DATA_EXIT_CODE:
                if (is_service) {
                    LOG(ERROR, "client sent MSG_DATA_EXIT_CODE");
                    continue;
                }

                /* remote process exited, so there is no sense to send any data
                 * to it */
                if (hdr.len < sizeof(*status)) {
                    LOG(ERROR, "MSG_DATA_EXIT_CODE too short: %u < %zu",
                        hdr.len, sizeof(*status));
                    *status = 255;
                } else
                    memcpy(status, buf, sizeof(*status));
                rc = REMOTE_EXITED;
                goto out;
```

What goes wrong:
`handle_remote_data_v2` copies any 32-bit signed integer into `*status` (`remote_status` in `process_io.c:115`) without restricting it to a valid 8-bit exit status (`0..255`).
1. Exit-status masking via 8-bit truncation: In `libqrexec/process_io.c:404-406`, `if (!is_service && remote_status) return remote_status; return local_pid ? local_status : 0;`. When the remote exits with `0`, `qrexec_process_io` preserves a non-zero `local_status` so callers detect local failures. If the untrusted remote instead sends a non-zero multiple of 256 (such as `256` / `0x00000100`, or `-256` / `0xFFFFFF00` followed by vchan close), `remote_status` is non-zero (`256 >= 0` also satisfies `process_io.c:232`), so `qrexec_process_io` returns `256` and discards the failing `local_status`. Both `qrexec-client.c:432` and `qrexec-client-vm.c:347` return that integer from `main()`, where POSIX `exit()` truncates it modulo 256 to `0` (success). Under `qvm-move`, even if local `qfile-agent` fails and exits non-zero to prevent data loss, `qrexec-client-vm` exits `0` and `qvm-move` executes `rm -rf` on the source files. Any dom0 `qrexec-client -l` or VM `qrexec-client-vm` caller relying on a local helper's non-zero exit status is similarly bypassed.
2. State-machine sentinel collision: `process_io.c:115` initializes `remote_status = -1` to mean "remote has not exited". If the remote sends a negative 32-bit value (e.g., `-1`), `handle_remote_data_v2` sets `*status = -1` and returns `REMOTE_EXITED`, closing `stdout_fd` (`process_io.c:346`), while `process_io.c:232` (`remote_status >= 0`) remains false and `process_io.c:354` (`remote_status == -1`) remains true, preventing clean loop exit after all local FDs close until vchan disconnects and triggering a spurious early-close error at `process_io.c:250-254`.

Preconditions and assumptions:
- Requires an allowed qrexec call from a client qube (using `qrexec-client-vm` with a local program) or from dom0 (using `qrexec-client -l`) to a compromised target qube that controls its data vchan endpoint (root/compromised `qrexec-agent` inside the target VM).
- For `qvm-move` data deletion, requires the local `qfile-agent` to fail while the malicious target sends a multiple of 256 (note that if `qfile-agent` succeeds, a malicious target could already discard received files and return `0` legitimately).
- Fix should validate/clamp `*status` in `handle_remote_data_v2` (e.g., treat values outside `0..255` as `255` or protocol error `REMOTE_ERROR`, and optionally reject `hdr.len != sizeof(*status)`).

Decisive verification observation:
- Run `qrexec-client-vm` (or `qrexec-client -l`) with a local program that exits with status `1` against a mock data-vchan service that replies with `MSG_DATA_EXIT_CODE` carrying 4-byte little-endian `256` (`0x00000100`). Observe that `qrexec-client-vm` / `qrexec-client` exits with `0` before the fix instead of a non-zero failure status.
- Repeat with 4-byte little-endian `-1` (`0xFFFFFFFF`) while keeping vchan open after all FDs close; observe that `qrexec_process_io` stays in its poll loop instead of exiting cleanly.

Duplicate check:
- Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`: not reported in any QSB, advisory, or open/closed submission. New finding.

Other tree (`r43`):
- Affected identically: `diff -u trees/r43/qubes-core-qrexec/libqrexec/remote.c trees/r44/qubes-core-qrexec/libqrexec/remote.c` and `process_io.c` are empty (byte-identical).

Cross-repo variant check:
- `qubesidx.py similar r44:handle_remote_data_v2 -k 10` and `qubesidx.py query "MSG_DATA_EXIT_CODE remote exit status memcpy return code" -k 10`:
  - `qubes-core-qrexec/libqrexec/remote.c:send_exit_code` (sender only, sends local `int` 0..255).
  - `qubes-core-qrexec/libqrexec/process_io.c:qrexec_process_io` (consumer of `*status`, exposes the `remote_status` truthiness and `< 0` sentinel bugs).
  - `qubes-core-qrexec/agent/qrexec-agent-data.c:handle_data_client` (returns `qrexec_process_io` directly to `qrexec-client-vm.c:main`).
  - `qubes-linux-utils/qrexec-lib/unpack.c:send_status_and_crc` and `do_exit` (sends filecopy `struct result_header`, no peer exit-code truncation variant).
  - `qubes-core-qubesdb/daemon/db-cmds.c:handle_vchan_data` (no exit status propagation).
  - `qubes-vmm-xen-stubdom-linux/helpers/vchan-socket-proxy.c:data_loop` (raw stream proxy, no exit status).

Confidence: `high`
The unvalidated 32-bit `memcpy` into `*status` (`remote.c:136`) and its direct propagation into `process_io.c:232,404` and `main()` return (`qrexec-client.c:432`, `qrexec-client-vm.c:347`) are directly verified in source with zero intermediate checks; impact is bounded to callers with a failing local child program (`qvm-move` / `qrexec-client -l`) or negative-status loop hangs.

---

## LEAD Q44-G-0040-02 | qubes-core-qrexec/libqrexec/remote.c:109 | Unthrottled LOG(ERROR) and continue on client MSG_DATA_STDERR/MSG_DATA_EXIT_CODE allows dom0 log-disk exhaustion and relay loop starvation

Trust boundary and call chain:
- Boundary: `guest -> dom0` (any compromised unprivileged AppVM, DispVM, or TemplateVM -> dom0 `qrexec-daemon` child serving an allowed-by-default dom0 qrexec service, writing to `/var/log/qubes/qrexec.<vm>.log` on dom0's root filesystem) and `cross-qube RPC` (compromised client qube -> target AppVM/VaultVM `qrexec-agent` child).
- Call chain:
  - Dom0 daemon setup: `qubes-core-admin/qubes/vm/qubesvm.py:2604-2631` spawns `qrexec-daemon` without `-D`/`--direct`; `qubes-core-qrexec/daemon/qrexec-daemon.c:368-385` opens `/var/log/qubes/qrexec.<vmname>.log` with `O_WRONLY | O_CREAT | O_TRUNC` and `dup2`s it to fd 1 and fd 2.
  - Per-call dom0 service execution: guest triggers any allowed-by-default dom0 service (e.g., `qubes.GetDate`, `qubes.NotifyTools`, `qubes.FeaturesRequest`, `qubes.NotifyUpdates`) -> `handle_execute_service_child` (`daemon/qrexec-daemon.c:1252`) -> `run_qrexec_to_dom0` (`daemon/qrexec-daemon-common.c:499,556,563`, sets `remote_send_first = true`) -> `handshake_and_go` / `select_loop` (`qrexec-daemon-common.c:481,495`, sets `req.is_service = true`) -> `qrexec_process_io` (`libqrexec/process_io.c:322`) -> `handle_remote_data_v2` (`libqrexec/remote.c:63-128`).
  - Target VM service execution: `handle_new_process` / `handle_new_process_common` (`agent/qrexec-agent-data.c:296,310`, `req.is_service = true`) -> `qrexec_process_io` -> `handle_remote_data_v2`.

Attacker-controlled input and vulnerable code:
An untrusted client qube controls all `struct msg_header` frames sent on `data_vchan`. In `qubes-core-qrexec/libqrexec/remote.c:47,63-83,109-128`:

```c
    bool msg_data_warned = false;
...
    while (libvchan_data_ready(data_vchan) > 0) {
        if (libvchan_recv(data_vchan, &hdr, sizeof(hdr)) != sizeof(hdr))
            goto out;
...
            case MSG_DATA_STDIN:
            case MSG_DATA_STDOUT:
                if (hdr.type != (is_service ? MSG_DATA_STDIN : MSG_DATA_STDOUT) &&
                        !msg_data_warned) {
                    LOG(ERROR, is_service ? "client sent MSG_DATA_STDOUT" : "service sent MSG_DATA_STDIN");
                    msg_data_warned = true;
                }
...
            case MSG_DATA_STDERR:
                if (is_service) {
                    LOG(ERROR, "client sent MSG_DATA_STDERR");
                    continue;
                }
...
            case MSG_DATA_EXIT_CODE:
                if (is_service) {
                    LOG(ERROR, "client sent MSG_DATA_EXIT_CODE");
                    continue;
                }
```

What goes wrong:
1. Unthrottled amplified dom0 log flood: Unlike `default:` (`remote.c:139-142`), which immediately terminates the connection with `REMOTE_ERROR`, receiving `MSG_DATA_STDERR` or `MSG_DATA_EXIT_CODE` while `is_service == true` logs an ~90-byte line via `qrexec_logv` (`libqrexec/log.c:63-70`, timestamp + program/pid + file/line/func + message + `fflush(stderr)`) for every single 8-byte zero-length frame and executes `continue;`. There is no warning-once flag (unlike `msg_data_warned` at line 79, which itself is a stack local reset on every invocation of `handle_remote_data_v2`), no rate limit, no connection termination, and no file size limit on `/var/log/qubes/qrexec.<vm>.log` (`qrexec-daemon.c:368-385`). An untrusted guest can sustain >11x byte amplification into dom0's root filesystem over a single allowed dom0 qrexec call, exhausting dom0 root disk space and causing persistent cross-qube denial of service.
2. Relay event-loop starvation: Because `while (libvchan_data_ready(data_vchan) > 0)` has no iteration cap and `continue;` stays in the loop (the same also holds at `remote.c:85-87` when `stdin_fd < 0` and peer keeps sending `MSG_DATA_STDIN`), continuously streaming invalid frames keeps `handle_remote_data_v2` from ever returning to `qrexec_process_io`. Consequently, `qrexec_process_io` never processes `SIGCHLD` (leaving the local service child unreaped), never drains `stdout_fd`/`stderr_fd`, and never exits even after the local service finishes.

Preconditions and assumptions:
- Default Qubes OS configuration: every AppVM/DispVM has at least one allowed dom0 qrexec service (such as `qubes.GetDate`, `qubes.NotifyTools`, `qubes.FeaturesRequest`, or `qubes.NotifyUpdates`) and runs with `qrexec-daemon` logging directly to `/var/log/qubes/qrexec.<vm>.log` on dom0's root filesystem without a file-size cap or logrotate `maxsize` enforcement.
- Threat-model caveat: per `ADV:60`, Qubes OS maintainers generally treat guest-driven dom0 disk exhaustion via logs as DoS rather than a QSB-level isolation breach. However, unlike `xenconsoled` console logs, `MSG_DATA_STDERR`/`MSG_DATA_EXIT_CODE` from a client are invalid protocol frames, so returning `REMOTE_ERROR` (or logging once per connection and capping loop iterations) prevents the flood without any loss of legitimate logs.

Decisive verification observation:
- Open one allowed dom0 qrexec service (or run `qrexec-daemon` child against a mock data vchan with `is_service=true`) and send `N` 8-byte frames with `type = MSG_DATA_STDERR` (0x192) and `len = 0`. Observe `N` `client sent MSG_DATA_STDERR` error lines (~90 bytes each) appended to `/var/log/qubes/qrexec.<vm>.log` without disconnecting, and observe that `handle_remote_data_v2` does not return to `qrexec_process_io` while data remains ready.

Duplicate check:
- Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`: not reported in any QSB, advisory, or submission. Distinct from `ADV:60` (`xenconsoled` legitimate guest console logs) and `QSB-087` (unsanitized control characters in service stderr logs). New finding.

Other tree (`r43`):
- Affected identically: `trees/r43/qubes-core-qrexec/libqrexec/remote.c` is byte-identical to `trees/r44`.

Cross-repo variant check:
- `qubesidx.py similar r44:handle_remote_data_v2 -k 10` and `qubesidx.py query "libvchan_data_ready while loop LOG ERROR continue unexpected message type" -k 10`:
  - `qubes-core-qubesdb/daemon/db-cmds.c:handle_vchan_data` (lines 707-786): processes one message per call (no unbounded inner `while` loop) and disconnects (`return 0`) on spurious `MULTIREAD` or unknown types; note one mild sibling at lines 765-771 where zero-length `QDB_RESP_ERROR` logs `received error from peer\n` and returns `1` without disconnecting.
  - `qubes-vmm-xen-stubdom-linux/helpers/vchan-socket-proxy.c:data_loop` (lines 294-407): bounds reads by `outsiz < BUFSIZE` and logs only under `verbose`.
  - `qubes-gui-daemon/gui-daemon/xside.c:discard_vchan_data` (lines 1321-1326): discards fixed message length without looping over new messages or logging.

Confidence: `high`
Directly verified in `remote.c:63-128`, `log.c:63-70`, `qrexec-daemon.c:368-385,1252`, and `qubesvm.py:2604-2631`; impact classification as DoS/non-QSB vs security depends on Qubes OS's dom0 log-exhaustion policy, but the protocol-handling bug and 11x log-amplification / loop-starvation behavior are unambiguous.

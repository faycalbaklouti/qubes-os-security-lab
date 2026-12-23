# Findings: Q44-G-0037

## LEAD Q44-G-0037-01 | qubes-core-qrexec/libqrexec/ioall.c:325 | Unconditional double close(sock) and errno clobber in qubesd_call2()

**Classification note:** Confirmed reliability/API bug (`bug:low`), **not** a default-configuration cross-boundary security vulnerability. Included here because the function is executed in dom0 on guest-triggered RPCs and exported as a public `libqrexec-utils.so` API, and it fails both FD-lifetime hygiene and its documented `errno` contract.

- **Trust boundary and call chain:**
  - Triggerable across `guest -> dom0` whenever an untrusted qube invokes a policy-allowed qrexec service targeting a halted qube (`autostart=True`) or a disposable (`@dispvm:*`):
    1. Guest `qrexec-agent` sends `MSG_TRIGGER_SERVICE3` / `MSG_TRIGGER_SERVICE4` over control vchan to dom0 `qrexec-daemon`.
    2. `qubes-core-qrexec/daemon/qrexec-daemon.c:1279` (`handle_execute_service`) forks a child -> `qrexec-daemon.c:1182` (`handle_execute_service_child`) -> `qrexec-daemon.c:1269` (`qrexec_execute_vm`).
    3. `qubes-core-qrexec/daemon/qrexec-daemon-common.c:138` calls `qubesd_call2(..., "admin.vm.CreateDisposable", ...)`, `qrexec-daemon-common.c:171` calls `qubesd_call(..., "admin.vm.Start", ...)`, and `qrexec-daemon-common.c:225` calls `qubesd_call(..., "admin.vm.Kill", ...)` (also called locally in dom0 from `daemon/qrexec-client.c:427`).
    4. `qubes-core-qrexec/libqrexec/ioall.c:255` (`qubesd_call`) -> `ioall.c:258` (`qubesd_call2`) -> `ioall.c:325` (`qubes_read_all_to_malloc`) -> `ioall.c:195` (`close(fd)`) -> returns to `ioall.c:334-335` (`close(sock)`).

- **Attacker control, vulnerable code, and defect:**
  - The untrusted guest controls only whether a policy-allowed RPC request causes dom0's forked `qrexec-daemon` child to invoke `qubesd_call2` / `qubesd_call` (it does not control `method`, `arg`, `payload`, or arbitrary `dest` strings, which `qrexec-policy-daemon` validates against `system_info["domains"]` in `qrexec/policy/parser.py:823,839,860`).
  - Vulnerable code in `qubes-core-qrexec/libqrexec/ioall.c:195` (`qubes_read_all_to_malloc`) and `ioall.c:323-342` (`qubesd_call2`):
    ```c
    // ioall.c:195 (end of qubes_read_all_to_malloc)
        close(fd);
        return buf;
    }
    ```
    ```c
    // ioall.c:323-342 (qubesd_call2)
    #define BUF_SIZE 35
    #define BUF_MAX 65535
        buf = qubes_read_all_to_malloc(sock, BUF_SIZE, BUF_MAX, out_len);
        if (buf && (*out_len < 2 || strlen(buf) >= *out_len)) {
            LOG(ERROR,
                "Truncated response to %s: got %zu bytes",
                method,
                *out_len);
            goto fail;
        }
    out:
        if (sock != -1)
            close(sock);
        return buf;
    fail:
        *out_len = 0;
        free(buf);
        buf = 0;
        goto out;
    }
    ```
  - `qubes_read_all_to_malloc()` unconditionally closes `fd` before returning (both on success and on error), as documented in `libqrexec-utils.h:425`. Because `qubesd_call2()` never sets `sock = -1` after line 325, `out:` at lines 334-335 unconditionally calls `close(sock)` a second time on every path past line 325 (normal return, `qubes_read_all_to_malloc` failure returning `NULL`, and truncated-response `goto fail`).
  - Two concrete effects follow:
    1. Every call to `qubesd_call` / `qubesd_call2` issues a redundant `close(sock)` that fails with `EBADF` in single-threaded processes and would close an unrelated, newly allocated file descriptor in any multi-threaded consumer of exported `libqrexec-utils.so` (`libqrexec-utils.h:418-421`, `__attribute__((visibility("default")))`).
    2. When `qubes_read_all_to_malloc()` fails (e.g., `ENOBUFS` for a response >= 65535 bytes, `ENOMEM`, or socket read error), `qubesd_call2()` falls through to `out:` and the second `close(sock)` overwrites `errno` with `EBADF`, violating `libqrexec-utils.h:417` ("On failure returns NULL and sets errno").

- **Preconditions under Qubes OS defaults and unverified assumptions:**
  - Triggering the double `close(sock)` in dom0 requires only default Qubes OS configuration and any allowed qrexec call that starts a halted VM or creates/kills a disposable VM.
  - Exploiting the double close as an FD-confusion vulnerability requires concurrent FD allocation between `ioall.c:195` and `ioall.c:335` (for example, a multi-threaded process linking `libqrexec-utils.so`). Under Qubes OS defaults, all in-tree callers (`qrexec-daemon` child `handle_execute_service_child` and `qrexec-client`) are single-threaded and install no signal handler that opens file descriptors (`qrexec-daemon.c:780-793,1303`; `qrexec-client.c:262`), so the closed FD number cannot be reused in between and no cross-boundary security impact occurs. Current in-tree callers (`qrexec-daemon-common.c:141,172`) also do not inspect `errno` after a `NULL` return.

- **Decisive observation for verification:**
  - Invoke `qubesd_call()` or `qubesd_call2()` from `libqrexec-utils.so` against `/run/qubesd.sock` (or a mock local Unix socket in a unit test) while tracing `socket()` and `close()` syscalls (or interposing `close()`): before the fix, the same socket FD returned by `socket()` is passed to `close()` twice, with the first returning `0` and the second returning `-1` (`EBADF`), and on a read failure (`ENOBUFS` / `ECONNRESET`) `errno` observed by the caller is `EBADF` instead of the read error; after setting `sock = -1` right after `qubes_read_all_to_malloc()` (or before `out:`), `close()` is called exactly once on that FD and `errno` is preserved on read failure.

- **Duplicate check:**
  - `/srv/lanes/qubeswave/history.tsv`: no QSB or upstream PR covers this defect.
  - `/srv/lanes/qubeswave/ref/tracker/`: **Already reported/tracked** (duplicate of tracker item in `/srv/lanes/qubeswave/ref/tracker/work/LHF-SWEEP-C-20261217-ver/proof-for-publish/qubes-core-qrexec__qubesd_call-double-close/README.md`, `SUMMARY.md` item 5, and `tracker-notes.md` Lead 5; verified live on `qubes-core-qrexec-libs-4.3.15-1.fc41`, classified as `bug:low`, tracker-only). Not yet fixed in either `r44` or `r43` source trees.

- **Comparison with `r43`:**
  - Present identically in `/srv/lanes/qubeswave/trees/r43/qubes-core-qrexec/libqrexec/ioall.c` (`diff -u` returned exit code 0, zero line differences).

- **Cross-repo variant check (`qubesidx.py similar` and `qubesidx.py query`):**
  - Ran `qubesidx.py similar r44:qubesd_call2 -k 8`, `qubesidx.py similar r44:qubes_read_all_to_malloc -k 8`, `qubesidx.py query "close socket twice after helper already closed file descriptor" --tree r44 -k 8`, and `qubesidx.py query "connect AF_UNIX qubesd socket sendmsg read all close fd cleanup" --tree r44 -k 8`.
  - Checked all other callers of `qubes_read_all_to_malloc` and top similar/query hits:
    - `qubes-core-qrexec/daemon/qrexec-daemon.c:1088,1147` (`connect_daemon_socket`): explicitly comments `// this closes the socket` and does not call `close(daemon_socket)` afterward (only closes `daemon_socket` in the `connect() != 0` else-branch at line 1101) — clean.
    - `qubes-core-qrexec/qrexec/utils.py:86-120` (`qubesd_call`): Python implementation using `socket` + `makefile("rb").read()`, no raw FD double-close — clean.
    - `qubes-core-qrexec/daemon/qrexec-daemon-common.c:499-564` (`run_qrexec_to_dom0`): does not call `qubes_read_all_to_malloc` or double-close `s` — clean.
    - `qubes-core-qrexec/libqrexec/process_io.c:51-79` (`close_stdio`, `close_stderr`): callers reset FD to `-1` and guard `if (fd == -1)` — clean.
    - `qubes-core-qrexec/agent/qrexec-agent.c:838-843` (`close_trigger_client`): resets `client->fd = -1` right after `close()` — clean.
    - `qubes-core-qubesdb/client/qdb-client.c:104-162` (`connect_to_daemon`): closes first `fd` at line 129, immediately reassigns `fd = socket(...)` at line 132 (if that returns `-1`, `error:` guards `if (fd >= 0)`) — clean.
    - `qubes-core-qubesdb/daemon/db-daemon.c:800-841` (`close_server_socket`): closes `rw_socket_fd` and `ro_socket_fd` once at shutdown (note: does not reset fields to `-1`, though only invoked once on exit) — not a variant of close-by-helper double-close.
    - `qubes-core-qrexec/libqrexec/exec.c:302-341` (`qubes_connect`) and `qubes-vmm-xen-stubdom-linux/helpers/add-fd.c:21-92`: neither closes the socket inside a helper — clean.
  - No other caller of `qubes_read_all_to_malloc` or comparable `qubesd` socket helper exhibits this double-close variant.

- **Confidence:** `low` (for security impact; high certainty that the double-close and `errno`-clobber bug exists unconditionally, but low security confidence because under Qubes OS defaults all callers are single-threaded and cannot race FD reuse, making this a `bug:low` reliability defect already recorded in `ref/tracker` rather than an exploitable cross-boundary vulnerability).

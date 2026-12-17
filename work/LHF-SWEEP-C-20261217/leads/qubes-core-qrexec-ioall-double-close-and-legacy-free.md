# Lead: `libqrexec` double `close(sock)` in `qubesd_call2()` and invalid `free(user)` in exported `load_service_config()`

Plausible severity: LOW (dom0 `libqrexec-utils` reliability/fd-lifecycle bug and latent library API invalid-free; no direct cross-qube code execution shown on stock single-threaded binaries).

## Code reference

- Repository: `QubesOS/qubes-core-qrexec` (commit `af105736920a`)
- `libqrexec/ioall.c`: `qubes_read_all_to_malloc()` (lines 125-197, specifically `close(fd)` at line 195) and `qubesd_call2()` (lines 258-342, specifically lines 325 and 334-335)
- `libqrexec/exec.c`: `load_service_config()` (lines 510-518, specifically `free(user)` at line 515)

## Data path from the other qube

1. Double `close(sock)` in `qubesd_call2()`: whenever a qube makes a qrexec call that starts a target qube or creates a disposable (`@dispvm`), dom0's `qrexec-daemon-common.c` (lines 138, 171, 225) or `qrexec-client.c` (line 427) invokes `qubesd_call()` / `qubesd_call2()` in `libqrexec/ioall.c`. Inside `qubesd_call2()`, line 325 calls `qubes_read_all_to_malloc(sock, BUF_SIZE, BUF_MAX, out_len)`, which unconditionally calls `close(fd)` before returning at line 195. Execution then falls through to `out:` at lines 334-335 where `if (sock != -1) close(sock);` closes the same file descriptor number a second time (CWE-1341, flagged by `gcc -fanalyzer` `-Wanalyzer-fd-double-close`).
2. Invalid `free(user)` in `load_service_config()`: exported in `libqrexec/libqrexec-utils.h:132` with signature `int load_service_config(struct qrexec_parsed_command *cmd, int *wait_for_session, char **user)`. On success (`rc >= 0`), line 515 executes `free(user)` instead of freeing `*user` (or leaving ownership with the caller), freeing the address of the caller's `char *` out-parameter (typically a stack pointer) and causing immediate heap corruption / crash for any caller.

## Threat-model placement

- Attacker and control: for `qubesd_call2()`, any qube permitted to trigger a qrexec call that invokes `qubesd` (`@dispvm` or target start) exercises the double-close in dom0. However, stock `qrexec-client` and `qrexec-daemon-common` are single-threaded, so the second `close(sock)` returns `EBADF` without closing another thread's fd; real security/integrity impact requires a multi-threaded `libqrexec-utils` consumer.
- For `load_service_config()`, no in-tree QubesOS binary currently calls the legacy wrapper (`qrexec-agent` calls `load_service_config_v2`), so it affects only external callers of the public shared-library symbol.
- Boundary crossed: dom0 `libqrexec-utils` library (reliability/hardening).

## Minimal reproduction idea

1. Run `strace -e trace=close,socket,connect` on a dom0 `qrexec-client` call that starts a stopped qube (or call `qubesd_call()` in a small C test harness against a mock UNIX socket) and observe two consecutive `close(fd)` calls on the same descriptor, the second returning `-1 EBADF`.
2. Call `load_service_config(cmd, &wait, &user)` in a unit test linked against `libqrexec-utils` under ASan to observe an immediate `free()` on stack address `&user`.

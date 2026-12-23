# QSC43-01 correctness spot check

Reviewed all 31 entries in the `release4.3` batch: 19 `agree`, 6 `clean-with-note`, and 6 `missed-defect`. This was a source review of the pinned `trees/r43` checkout and relevant callers. It did not include runtime testing.

`SPOTCHECK.tsv` keeps the inventory order and preserves repeated chunk IDs. `agree` means no source-level defect was found in the reviewed scope. `clean-with-note` records a limitation, unchecked result, or caller issue without attributing a separate defect to the reviewed function.

## Missed defects

### `Q43-D-0004` · `handle_clipboard_data`

`qubes-gui-daemon/gui-daemon/xside.c:1345` opens the existing clipboard file in truncating mode. If the write or close fails (`:1350-1357`), the handler reports the error and unlocks without resetting the clipboard or updating its metadata. The payload can be empty or incomplete while the metadata still describes the preceding copy (`:1359-1366`).

### `Q43-D-0007` · `dummy_signal_handler`

`qubes-gui-daemon/gui-daemon/xside.c:4142` calls `unset_alive_flag()`. That helper formats the flag path with `snprintf` (`:4136`, `:4125-4130`), which is not async-signal-safe. The final `_exit()` does not make the preceding formatting call safe in a signal handler.

### `Q43-D-0008` · `parse_cmdline`

`qubes-gui-daemon/gui-daemon/xside.c:4617-4623` checks whether `sscanf` read an unsigned integer, not whether it consumed the whole `--max-clipboard-size` argument. An in-range numeric prefix followed by text is accepted. The range error also prints the maximum before the minimum.

### `Q43-D-0015` · `qrexec-fork-server` `main`

`qubes-core-qrexec/agent/qrexec-fork-server.c:146-156` treats any `accept()` error as a normal end to the loop. The fork server closes and removes its listening socket, then returns status zero without reporting the error that stopped it.

### `Q43-D-0017` · `create_qrexec_socket`

`qubes-core-qrexec/daemon/qrexec-daemon.c:194` allocates the numeric socket path. The function frees the alias strings but not the numeric path before returning (`:203-207`). `get_server_socket()` copies the address rather than taking its ownership (`qubes-core-qrexec/libqrexec/unix-server.c:32-60`). The daemon calls `create_qrexec_socket()` again after a successful agent reconnect (`qubes-core-qrexec/daemon/qrexec-daemon.c:1659-1669`).

### `Q43-D-0026` · `Ask.__str__`

`qubes-core-qrexec/qrexec/policy/parser.py:1254-1255` stores `notify` and `autostart`, but `Ask.__str__` omits both (`:1262-1270`). `Rule.__str__` uses that string (`:1478`), and the legacy converter writes it into policy files (`qubes-core-qrexec/qrexec/tools/qrexec_legacy_convert.py:275-277`, `:294`). On reload, explicit `notify=yes` and `autostart=no` are replaced by the defaults.

## Clean with notes

### `Q43-D-0007` · `release_mapped_mfns`

`qubes-gui-daemon/gui-daemon/xside.c:3713-3716` submits the detach and immediately clears the tracked segment ID. `check_xcb_void()` checks only for a nonzero request sequence (`qubes-gui-daemon/include/util.h:10-17`). It does not confirm that the X server completed the detach. No persistent mapping leak was established.

### `Q43-D-0008` · `cleanup`

`qubes-gui-daemon/gui-daemon/xside.c:4914-4917` releases the X resources and lock descriptor. The issue is in its caller: if `execv()` fails, `restart_guid()` logs the error and returns (`:4922-4924`). The EOF path then returns to its caller after teardown instead of stopping (`qubes-gui-daemon/gui-common/txrx-vchan.c:125-130`).

### `Q43-D-0017` · `handle_client_hello`

`qubes-core-qrexec/daemon/qrexec-daemon.c:722-744` validates the message type, size, and minimum version before advancing client state. The daemon calls the handler in its event loop (`:748-755`, `:1811`), and the reads have no receive deadline. A client that stalls during the exchange can delay other event handling.

### `Q43-D-0020` · `do_fork_exec`

`qubes-core-qrexec/libqrexec/exec.c:261-276` returns on a socket, pipe, or fork failure without closing descriptors allocated earlier in the function. The agent reports spawn failure and returns from the per-request worker (`qubes-core-qrexec/agent/qrexec-agent-data.c:250-272`, `:336-340`), so this does not establish a cumulative leak in the long-lived agent.

### `Q43-D-0020` · `fix_fds`

`qubes-core-qrexec/libqrexec/exec.c:235-246` closes all extra descriptors when `close_range` succeeds. The fallback scans only descriptors 3 through 255. Descriptors numbered 256 and higher are left open on that fallback path.

### `Q43-D-0024` · `PolicyAdmin._get_path`

`qubes-core-qrexec/qrexec/policy/admin.py:277` annotates `dir_path` as `str`, but the path join at `:284` requires a `Path` in the existing callers. The code resolves the candidate, not the base (`:285-286`). A relative or symlinked base can therefore cause the helper to reject a file inside that directory. The shipped entry point supplies the absolute `Path` constant (`qubes-core-qrexec/qrexec/tools/qubes_policy_admin.py:51`; `qubes-core-qrexec/qrexec/__init__.py:40`).

# Spot-check of the finder's triage decisions in default boundary components

Ten rows of `lane-triage.tsv` (copy of the finder's `triage.tsv`) on cross-qube input paths, checked against the code at the commits the finder scanned. The code excerpts are in `spotcheck-code.txt` and `spotcheck-code2.txt`. All ten decisions hold.

| # | Finder's row (tool, file:line, decision) | What the code shows | Holds |
|---|---|---|---|
| 1 | gcc-fanalyzer, `qubes-core-qubesdb/daemon/db-cmds.c:291`, not reachable from another qube | `verify_hdr()` (lines 96-134) rejects `data_len >= QDB_MAX_DATA`; on vchan a failed header returns 0 and disconnects (line 721), so only the local-socket path (line 816 then 824) reaches `discard_data()` with the unchecked length | yes |
| 2 | gcc-fanalyzer, `db-cmds.c:713`, false positive | a negative `libvchan_data_ready()` becomes a huge unsigned value, the following `libvchan_recv() < 0` returns 0 and the peer is dropped | yes |
| 3 | semgrep, `db-cmds.c:566` and `:584`, false positive | `verify_hdr()` forces `path[sizeof-1] = '\0'` and runs `verify_path()` (length below `QDB_MAX_PATH`) before the copies | yes |
| 4 | cppcheck, `qubes-gui-daemon/gui-daemon/xside.c:929`, false positive | `line`, `key`, `value` are `char[256]`, `fgets(line, sizeof(line))`, so each `%[` conversion writes at most 255 characters plus NUL | yes |
| 5 | cppcheck doubleFree, `qubes-gui-daemon/shmoverride/shmoverride.c:375`, false positive | `close(fd)` runs only when `fdopen()` returned NULL | yes |
| 6 | semgrep, `qubes-core-qrexec/daemon/qrexec-daemon-common.c:289`, false positive | `strncpy(..., sizeof(ident) - 1)` followed by an explicit NUL at line 290 | yes |
| 7 | semgrep, `qubes-core-qrexec/libqrexec/exec.c:396`, false positive | line 388 rejects `path_length + name_length + 1 >= buffer_size`, so the `strcpy()` at `path_length + 1` fits with its NUL | yes |
| 8 | cppcheck uninitvar, `qubes-app-linux-split-gpg/src/multiplex.c:104`, false positive | lines 89-101 loop until exactly `sizeof(untrusted_hdr)` bytes are read or exit | yes |
| 9 | semgrep strcat, `qubes-core-agent-linux/qubes-rpc/vm-log.c:286`, false positive | `trusted_msg[MAX_LINE_SIZE + 4]`; `sanitize()` passes `MAX_LINE_SIZE` to `qubes_pure_sanitize_string_safe_for_display()`, so `"..."` fits | yes |
| 10 | gcc-fanalyzer null deref, `qubes-core-qrexec/agent/qrexec-agent.c:695`, false positive | `qrexec_cmd_use_fork_server()` returns false for `cmd == NULL` (`exec.c:477-479`) | yes |

Commits: qubes-core-qubesdb `ec6e82998c4a`, qubes-gui-daemon `4d8c2519ec70`, qubes-core-qrexec `af105736920a`, qubes-app-linux-split-gpg `7cf73390709f`, qubes-core-agent-linux `573c5c057134`.

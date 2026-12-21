# Class Review — Chunk X43-0083

Chunk: `X43-0083` (`r43` = Xen `4.19.6` + `qubes-vmm-xen` `release4.3` rel 9 `60777e871b5a`, initial class `D0`, `tools/xenstored/lu_daemon.c:1-130`, 8 functions, all `built=yes`).

Summary: **0 functions moved to another class**. All 8 functions in `tools/xenstored/lu_daemon.c` remain `D0`.

## Functions Moved to Another Class

None.

## Verification That All 8 Functions Remain D0

1. **Privilege gate for `XS_CONTROL` (`lu_arch`, `lu_binary`, `lu_destroy_arch`, `lu_dump_open`, `lu_dump_close`, `lu_exec`)**:
   - `wire_funcs[XS_CONTROL]` (`tools/xenstored/core.c:2006-2007`) carries `XS_FLAG_PRIV`.
   - `process_message()` (`core.c:2066-2070`) rejects every connection where `domain_is_unprivileged(conn)` is true with `EACCES` before invoking `do_control()`, and `do_control()` (`tools/xenstored/control.c:341-342`) repeats `if (domain_is_unprivileged(conn)) return EACCES;`.
   - `domain_is_unprivileged(conn)` (`core.h:382-390`) checks `conn->id != dom0_domid && conn->id != priv_domid`. Under Qubes OS defaults, `dom0_domid == priv_domid == 0` (`core.c:2569,2571`), so every unprivileged PVH/HVM qube, PV64 stub domain, and driver domain has `domain_is_unprivileged(conn) == true`.
   - `do_set_target()` (`tools/xenstored/domain.c:1059-1085`) sets `domain->conn->target`, never `conn->id`, so a stub domain cannot satisfy `!domain_is_unprivileged(conn)`.
   - Unix domain socket connections receive `conn->id = dom0_domid` (`tools/xenstored/posix.c:269`), and the socket `/var/run/xenstored/socket` is created with `chmod(soc_str, 0600)` (`posix.c:305`) owned by root in dom0.
   - None of these 6 functions reads or parses guest-controlled Xenstore data: `lu_arch()` and `lu_binary()` process only dom0's `-f <filename>` argument; `lu_destroy_arch()` is an empty no-op; `lu_dump_open()` opens root-owned `0600` `xenstore_rundir()/state_dump`; `lu_dump_close()` wraps `fclose(fp)`; `lu_exec()` calls `execvp(lu_status->filename, argv)` with dom0's binary path and argv.

2. **Live-update `-U` startup dump-file mapping (`lu_get_dump_state`, `lu_close_dump_state`)**:
   - Called solely from `lu_read_state()` (`tools/xenstored/lu.c:81,117`) <- `main()` (`core.c:2778-2779`) when `xenstored` is started with `-U` during a dom0 live update.
   - `lu_get_dump_state()` opens root-owned `0600` `xenstore_rundir()/state_dump`, calls `fstat()`, and maps `state->size` bytes read-only with `mmap()`; it does not inspect or parse any record bytes inside `state_dump` (record parsing lives in `lu.c:lu_read_state`, outside this chunk).
   - While guest nodes, watches, and pending buffers contribute to the file's total size when dom0 runs live update, guest Xenstore memory is capped by `hard_quotas[ACC_MEM] = 2.5 MiB` per domain (`domain.c:69`), so an unprivileged guest cannot force `st_size == 0` (dom0 preamble/global/nodes are always present) or overflow 32-bit `unsigned int state->size` (`4 GiB`).
   - `lu_close_dump_state()` only unmaps `state->buf`, closes `state->fd`, unlinks `state->filename`, and frees `state->filename`.

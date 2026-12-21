# Summary — Lane XF43-0083 (Chunk X43-0083)

- **Chunk**: `X43-0083` (`r43` = Xen `4.19.6` + `qubes-vmm-xen` `release4.3` rel 9 `60777e871b5a`)
- **File**: `tools/xenstored/lu_daemon.c:1-130` (130 lines, 8 functions, all `built=yes`)
- **Initial class**: `D0` -> **Final class**: `D0` (`0` class changes)

## Counts

| Metric | Count |
|---|---:|
| Functions reviewed | 8 |
| `clean` | 0 |
| `lead` | 1 |
| `unreachable` | 7 |
| `not-built` | 0 |
| Class changes (`D0 -> G`) | 0 |
| Security leads | 0 |
| Dom0-only `code-note` leads | 1 (`X43-0083-01`: `defect: low`, `trigger under Qubes defaults: low`) |

## Key Findings & Non-Memory-Safety Notes

- **Class check**: All 8 functions remain `D0`. Every live-update entry point is gated behind `XS_FLAG_PRIV` (`core.c:2006-2007,2066-2070`) and `domain_is_unprivileged()` (`control.c:341-342`, `core.h:382-390`) or dom0 `-U` startup (`core.c:2778-2779`), and none of the 8 functions parses guest-controlled Xenstore payloads.
- **`LEAD X43-0083-01` (`code-note`, `tools/xenstored/lu_daemon.c:114`)**: `lu_binary()` calls `lu_begin(conn)` before `talloc_strdup(lu_status, filename)` and returns `"Allocation failure."` without freeing `lu_status` on OOM, leaving `lu_status` active with `lu_status->filename == NULL`. If the same persistent dom0 connection later sends `live-update -s`, `lu_start()` does not check `lu_status->filename`, and `lu_exec()` (`lu_daemon.c:86-87`) calls `execvp(NULL, argv)`, causing a NULL-pointer dereference (`SIGSEGV`) in glibc `execvpe`. Unfixed in `r44` and newest upstream `dev-qubes` HEAD (`119f9b8f47`).
- **Minor dom0-only non-memory-safety issues noted in `LEDGER.tsv` (not filed as leads)**:
  - `lu_dump_open()` (`lu_daemon.c:76`): leaks `fd` (opened without `O_CLOEXEC`) if `fdopen(fd, "w")` fails on OOM.
  - `lu_dump_close()` (`lu_daemon.c:81`): ignores the return value of `fclose(fp)` on write-flush errors (`ENOSPC`/`EIO`).
  - `lu_binary()` (`lu_daemon.c:106`): checks `statbuf.st_mode & (S_IXOTH | S_IXGRP | S_IXUSR)` without `S_ISREG(statbuf.st_mode)`, allowing a directory to pass `-f` and fail `execvp()` after `domain_deinit()` unbound `virq_port` (`r43`'s `domain_deinit()` only unbinds `virq_port` and does not have `r44`'s `xenmanage_close(xm_handle)` UAF/double-free).
  - `lu_get_dump_state()` (`lu_daemon.c:36`): narrows 64-bit `statbuf.st_size` to 32-bit `unsigned int state->size` (unreachable wrap on real Xenstore dumps).

## Gate Check

`python3 /srv/lanes/xenwave/ledger_check.py X43-0083 LEDGER.tsv` -> `OK X43-0083 rows=8` (exit 0).

## Models Used (from session transcript)

- Source inspection, caller/class verification, bug-class checklist (a–l), duplicate/variant search, and lane deliverables (`LEDGER.tsv`, `LEDGER.times`, `FINDINGS.md`, `CLASS.md`, `SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`) — 100% of assistant turns in session transcript (no refusal fallbacks).

# Audit Summary: Q44-G-0093

- **Chunk:** `Q44-G-0093` | tree `r44` | class `G` | `qubes-core-admin/qubes/backup.py:824-1031` (208 lines)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (`thinking=xhigh`)

## Function Ledger Counts (`LEDGER.tsv`)
- **Total functions:** 2
- **clean:** 1 (`handle_streams`, lines 995-1028)
- **lead:** 1 (`Backup.backup_do`, lines 825-992)
- **unreachable:** 0
- **not-built:** 0

## Leads Grouped by Confidence (`FINDINGS.md`: 2 leads total)

### High confidence (2)
1. **`Q44-G-0093-01` (`qubes-core-admin/qubes/backup.py:879`) — NEW (`r44` and `r43`):**
   `Backup.backup_do` spawns `target_vm`'s `qubes.Backup` (`qrexec-client`) with `stderr=subprocess.PIPE`, while `_monitor_process` awaits `proc.wait()` before ever reading `proc.stderr` (ignoring unused `MAX_STDERR_BYTES = 1024`). Because `qrexec-client` writes `MSG_DATA_STDERR` to blocking fd 2 via `write_all(2, ...)` and Python `asyncio.StreamReader` pauses reading at `128 KiB`, an untrusted `target_vm` (`sys-usb` or AppVM) emitting >= ~192 KiB to stderr permanently deadlocks `qrexec-client` in `write(2, ...)` even after `target_vm` exits or is destroyed, pinning queued chunks in dom0 `/tmp` and locking `app.api_admin_running_backups[profile]` in `qubesd`.
2. **`Q44-G-0093-02` (`qubes-core-admin/qubes/backup.py:954`) — PARTIALLY KNOWN (open PR `QubesOS/qubes-core-admin#1024` / `#9739`) + NEW uncancellable stalled-target hang (`r44` and `r43`):**
   `Backup.backup_do`'s `except:`/`finally:` state machine deadlocks on (1) full `to_send` queue when `target_vm` fails (`958`), (2) awaiting `vmproc_task` before closing `backup_stdout` (`964-965` vs `973`), and (3) `admin.backup.Cancel` against a stalled/EOF-ignoring `target_vm`, where neither `except:` nor `finally:` cancels `send_task` (or its `tar` child holding `write_fd`) or `vmproc_task` (including cancellation at line `969`). Sub-defects (1)-(2) are unmerged in open PR `#1024`; sub-defect (3) remains unfixed even with PR `#1024` applied. Impact: up to ~1.2 GiB of encrypted chunks + `qubes.xml` stay pinned in dom0 `/tmp` tmpfs and `app.api_admin_running_backups[profile]` stays permanently locked (`BackupAlreadyRunningError`).

### Medium confidence (0)
- None.

### Low confidence (0)
- None.

## Non-Security Hardening / Reliability Notes (Not Leads)
- `handle_streams` (`qubes/backup.py:1013, 1026`): omits `await stream_out.drain()`, transiently buffering up to `self.chunk_size` (100 MiB) in `qubesd` heap per chunk; `if size_limit:` also treats `0` as unlimited (unreachable from current caller `_split_and_send`).
- `Backup.backup_do` (`qubes/backup.py:875-888`): raw `int` pipe FDs `read_fd`/`write_fd` leak in `qubesd` if `target_vm.run_service()` or `os.write()` raises before the `try:` block at line `954`.

# Summary: Chunk Q43-D-0041 (`qubes-core-admin/qubes/backup.py:1-830`)

- **Chunk**: `Q43-D-0041` (`r43`, class `R43D`, `qubes-core-admin/qubes/backup.py:1-830`)
- **Model run**: `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)
- **Function counts**:
  - Total functions: `22`
  - `clean`: `17`
  - `lead`: `5`
  - `unreachable`: `0`
  - `not-built`: `0`

## Leads by Confidence

### High (2)
- **LEAD Q43-D-0041-01** (`qubes-core-admin/qubes/backup.py:797`, `Backup._monitor_process`) — Untrusted `target_vm` stderr (> ~150 KiB) deadlocks `qrexec-client` in `write_all(2)` because `_monitor_process` awaits `proc.wait()` before reading `proc.stderr`, hanging `backup_do()` even across `admin.backup.Cancel`, leaking `tmpdir` chunks, locking the profile in `api_admin_running_backups`, and ignoring `MAX_STDERR_BYTES = 1024`. **New**; also present in `r44`.
- **LEAD Q43-D-0041-02** (`qubes-core-admin/qubes/backup.py:488`, `Backup.get_backup_summary`) — Authorization filter bypass in `admin.backup.Info`: `filtered_domains` from `AdminExtension.admin_vm_list` is applied only to `vms_not_for_backup`, leaking names, types, disk usage, running/snapshot status, and total size of unauthorized selected VMs to scoped callers. **New**; also present in `r44`.

### Medium (2)
- **LEAD Q43-D-0041-03** (`qubes-core-admin/qubes/backup.py:206`, `launch_scrypt`) — `launch_proc_with_pty` disables only `ECHO`, leaving `ICANON`/`ISIG`/`ICRNL` active; a `passphrase_vm` (or passphrase with TTY control bytes) can strip chunk domain-separation prefixes (`backup-header!`, `{backup_id}!{filename}!`) via `\x15` (`Ctrl-U`), or hang `scrypt` indefinitely via `\r`, `\x1a` (`Ctrl-Z`), or >4095-byte lines (with `_prepare_backup_header` leaking `scrypt` on cancel). **New**; also present in `r44` and identically mirrored in `qubes-core-admin-client/qubesadmin/backup/restore.py:277-336`.
- **LEAD Q43-D-0041-04** (`qubes-core-admin/qubes/backup.py:135`, `SendWorker.run`) — Checking `if retcode >= 2:` ignores negative signal exit codes (`-13` `SIGPIPE`, `-9` `SIGKILL`), silently deleting encrypted chunks and marking all VMs backed up (`backup_timestamp`) when `target_vm` closes stdin and exits `0` early or `tar` is killed by a signal. **Not reported/not fixed** (previously observed in PR `#1024` diagnostics without a fix); also present in `r44`.

### Low (1)
- **LEAD Q43-D-0041-05** (`qubes-core-admin/qubes/backup.py:407`, `Backup.get_files_to_backup`) — Runs blocking `subprocess.check_call(["sudo", "chown", "-R", local_user, home_dir])` and synchronous `get_disk_usage(home_dir)` even during read-only `admin.backup.Info`, mutating dom0 home ownership and blocking `qubesd`'s event loop. **Already reported** in open PR `QubesOS/qubes-core-admin#1030` (removing the `chown -R`); also present in `r44`.

## Gate Verification
- `python3 /srv/lanes/qubeswave/ledger_check.py Q43-D-0041 LEDGER.tsv`: `OK Q43-D-0041 rows=22` (exit `0`).

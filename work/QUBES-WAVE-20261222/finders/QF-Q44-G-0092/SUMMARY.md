# Audit Summary: Q44-G-0092 (`qubes-core-admin/qubes/backup.py:1-823`)

- **Chunk:** `Q44-G-0092` (`tree: r44`, `class: G`, `qubes-core-admin/qubes/backup.py:1-823`)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (`reasoning: xhigh`)

## Function Verdict Counts
- **Total functions:** 21
- **clean:** 16
- **lead:** 5
- **unreachable:** 0
- **not-built:** 0

## Leads Grouped by Confidence

### High Confidence (2)
1. **LEAD Q44-G-0092-01** (`qubes-core-admin/qubes/backup.py:790`, `Backup._monitor_process`) — **New.** Untrusted backup target VM (`target_vm -> dom0`) can write >= ~192 KiB to stderr to pause `asyncio.StreamReader` and block dom0 `qrexec-client` in `write_all(2, ...)` (`libqrexec/remote.c:120`), permanently deadlocking `backup_do` (even with open PR `#1024`), leaking up to ~1.2 GB in dom0 `/tmp`, and locking `api_admin_running_backups[profile]`. Also ignores `MAX_STDERR_BYTES = 1024` (`backup.py:58`) via unbounded `proc.stderr.read()`. Same code in `r43`.
2. **LEAD Q44-G-0092-02** (`qubes-core-admin/qubes/backup.py:481`, `Backup.get_backup_summary`) — **New.** `admin.backup.Info` domain-filter bypass (`scoped Admin API / limited GuiVM -> dom0`): `filtered_domains` from `AdminExtension.admin_vm_list` (`ext/admin.py:127-146`) is applied only to `vms_not_for_backup` (`backup.py:567`), never to `_files_to_backup` (`backup.py:501-546`) or `total_backup_bytes` (`backup.py:554`), disclosing hidden qubes' names, types, disk sizes, live running state, snapshot status, and total size. Missed by the 13 Dec Admin API audit (`dom0-core-and-xen-notes-2026-12-13.md:73`). Same code in `r43`.

### Medium Confidence (3)
3. **LEAD Q44-G-0092-03** (`qubes-core-admin/qubes/backup.py:128`, `SendWorker.run`) — **Not reported/fixed upstream (observed in `#1024` probe script only).** `if retcode >= 2:` (`backup.py:152`) ignores negative signal exit codes (`-13` `SIGPIPE` when `target_vm` closes stdin and exits 0, or `-9` `SIGKILL`), deleting chunks and reporting false backup success; also omits `final_proc.terminate()` on `CancelledError` (`backup.py:151`), leaking `tar` during `shutil.rmtree(self.tmpdir)`. Same code in `r43`.
4. **LEAD Q44-G-0092-04** (`qubes-core-admin/qubes/backup.py:199`, `launch_scrypt`) — **Partially known in tracker (`audit/phase1/core-admin.md` L3, unfixed upstream) + new extensions.** Writes `passphrase` (potentially from `passphrase_vm` via unbounded `qubes.BackupPassphrase`) to a blocking canonical-mode PTY without rejecting control bytes or bounding length: `0x15` (`VKILL`) erases the per-chunk `{backup_id}!{filename}!` domain-separation prefix, interior `0x0d` (`\r`) splits scrypt's two prompts via `ICRNL`, oversized passphrases risk unchecked partial `FileIO.write()` hangs or blocking `qubesd`'s event loop, and error paths leak `p`/PTY FDs. Same code in `r43`.
5. **LEAD Q44-G-0092-05** (`qubes-core-admin/qubes/backup.py:400`, `Backup.get_files_to_backup`) — **Partially reported (open PR `QubesOS/qubes-core-admin#1030`) + new event-loop DoS angle.** Runs synchronous `sudo chown -R` (`backup.py:465`) and synchronous recursive `get_disk_usage(home_dir)` (`backup.py:292, 467`) on `qubesd`'s main asyncio event loop even during read-only `admin.backup.Info` on dom0-included profiles (unlike `admin.backup.Dom0HomeSize` which uses `run_in_executor`), letting a scoped read-only caller mutate dom0 home ownership and stall `qubesd`. Same code in `r43`.

### Low Confidence (0)
- None.

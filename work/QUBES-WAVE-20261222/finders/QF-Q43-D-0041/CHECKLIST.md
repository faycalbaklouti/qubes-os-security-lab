# Bug-Class Sweep Checklist: Chunk Q43-D-0041 (`qubes-core-admin/qubes/backup.py:1-830`)

Tree: `r43` (`/srv/lanes/qubeswave/trees/r43/qubes-core-admin/qubes/backup.py`, lines 1-830, 22 functions).
Comparison tree: `r44` (`/srv/lanes/qubeswave/trees/r44/qubes-core-admin/qubes/backup.py`).

## a. C memory & integer safety
- **Applicability**: Pure Python module (`qubes/backup.py`). No C code, raw buffers, pointer arithmetic, or fixed-width integer truncation in this chunk.
- **Checked**:
  - Integer/size arithmetic in `Backup.VMToBackup.size` (`backup.py:334-336`), `Backup.get_files_to_backup` (`backup.py:481-483`), and `Backup._send_progress_update` (`backup.py:615-627`): Python arbitrary-precision ints with explicit zero-division guard (`if not self.total_backup_bytes: return`, line 616).
  - Return-code signedness in `SendWorker.run` (`backup.py:158-165`): `if retcode >= 2:` treats negative signal return codes (e.g., `-13` `SIGPIPE`, `-9` `SIGKILL`) as success. Recorded as **LEAD Q43-D-0041-04**.
  - Cross-boundary pipe/stderr interaction with C `qrexec-client` (`qubes-core-qrexec/libqrexec/remote.c:114-126` `write_all(2, buf, hdr.len)`): blocking write in `qrexec-client` deadlocks when `Backup._monitor_process` (`backup.py:797-815`) awaits `proc.wait()` before reading `proc.stderr`. Recorded as **LEAD Q43-D-0041-01**.

## b. Shared memory & double-fetch
- **Applicability**: No Xen grant rings, vchan shared memory, X11 SHM, or QubesDB/XenStore reads in this chunk.
- **Checked**:
  - `Backup.get_files_to_backup` (`backup.py:418-429`) stores `volume.export` / `volume.export_end` callbacks invoked later by `Backup._wrap_and_send_files` (`backup.py:719-720`, `782-785`).
  - Minor local reliability observation (not cross-boundary): in `Backup._wrap_and_send_files` (`backup.py:776-785`), on exception `tar_sparse.terminate()` is issued and `file_info.cleanup_func(path)` (`volume.export_end`) runs in `finally:` without `await tar_sparse.wait()` first, creating a brief window where `tar_sparse` may still hold the exported volume open during cleanup.

## c. Path, filename & filesystem safety
- **Checked**:
  - `BackupHeader.save` (`backup.py:114-123`): writes only `os.path.join(self.tmpdir, HEADER_FILENAME)` inside private dom0 `tempfile.mkdtemp()` (`0700`, created at `backup.py:849`).
  - `SendWorker.run` (`backup.py:150-169`): `filename` comes from `to_send` queue populated exclusively by `_prepare_backup_header` (`backup-header`, `backup-header.hmac`) and `_split_and_send` (`os.path.relpath(chunkfile, self.tmpdir)`). Missing `--` before `filename` in `tar -cO --posix -C self.base_dir filename` is hardened-by-construction because filenames start with `backup-header`, `qubes.xml`, `vm<qid>/`, or `dom0-home/`.
  - `Backup.FileToBackup.__init__` (`backup.py:297-313`): `subdir` is always passed explicitly by `get_files_to_backup` (`vm<qid>/`, `dom0-home/`) and `backup_do` (`""`).
  - `Backup.get_files_to_backup` (`backup.py:454-473`):
    - `Path(self.target_dir).is_relative_to(home_dir)` (`backup.py:463`) does not resolve symlinks or `..` or `~` subpaths (`~/backups`), though `target_dir` comes from dom0-owned profile YAML (`/etc/qubes/backup/*.conf`).
    - `subprocess.check_call(["sudo", "chown", "-R", local_user, home_dir])` (`backup.py:471`) mutates dom0 home file ownership and blocks the `qubesd` event loop even during read-only `admin.backup.Info`. Recorded as **LEAD Q43-D-0041-05** (already reported in `QubesOS/qubes-core-admin#1030`).
  - `Backup._wrap_and_send_files` (`backup.py:722-734`): omits `--dereference` when `file_info.subdir == "dom0-home/"` so dom0 home symlinks are preserved as links rather than dereferenced; VM files (`firewall.xml`, `notes.txt`, `/var/run/qubes/empty`, volume exports) are all dom0-owned paths.

## d. Protocol framing & escaping
- **Checked**:
  - `launch_proc_with_pty` (`backup.py:174-203`) and `launch_scrypt` (`backup.py:206-241`): clears only `ECHO` on the PTY slave (`termios_p[3] &= ~termios.ECHO`, line 190), leaving `ICANON`, `ISIG`, and `ICRNL` enabled. Passphrase bytes from `passphrase_vm` (`qubes/api/admin.py:1909-1914`, which only strips whitespace and checks `b"\n" not in passphrase`) are interpreted by the kernel TTY line discipline: `\x15` (`Ctrl-U` / `VKILL`) strips the `backup-header!` and `{backup_id}!{filename}!` domain-separation prefixes; `\r` (`ICRNL` -> `\n`), `\x1a` (`Ctrl-Z` / `SIGTSTP`), and >4095-byte lines hang `scrypt` indefinitely. Recorded as **LEAD Q43-D-0041-03**.
  - `Backup._monitor_process` (`backup.py:807-812`): sanitizes untrusted `target_vm` stderr to printable ASCII excluding `\r\n%{}` before concatenating into `QubesException`, preventing log/format-string injection, but omits the `MAX_STDERR_BYTES = 1024` length cap (`backup.py:59`) and reads stderr only after `proc.wait()`. Recorded as **LEAD Q43-D-0041-01**.
  - `Backup._wrap_and_send_files` (`backup.py:729-731`): `--xform=s:^%s:%s\0:` interpolates `os.path.basename(path)` and `file_info.subdir`; all inputs reaching the `tar` branch are dom0-controlled (`qubes.xml`, `firewall.xml`, `notes.txt`, `empty`, `private.img`/`root.img`, dom0 user home basename) with no untrusted guest control.

## e. Command & option injection (Shell/C/Python)
- **Checked**:
  - `SendWorker.run` (`backup.py:157`), `launch_proc_with_pty` (`backup.py:194`), `Backup.get_files_to_backup` (`backup.py:471`), `Backup._wrap_and_send_files` (`backup.py:765`): all subprocess invocations use `execve` array form (`create_subprocess_exec` / `subprocess.check_call`), never `shell=True`.
  - `Backup._wrap_and_send_files` (`backup.py:753-757`): `--use-compress-program=%s` passes `self.compression_filter` to GNU `tar` (which invokes `/bin/sh -c` on it) or `qubes.tarwriter` (which runs `subprocess.Popen([args.use_compress_program])` without shell). `self.compression_filter` originates solely from dom0-owned `/etc/qubes/backup/<profile>.conf` (`qubes/api/admin.py:1878,1957`); no untrusted guest controls it during backup creation. (Restore-side validation was QSB-051, handled in `qubes-core-admin-client`.)
  - `launch_scrypt` (`backup.py:218`): `["scrypt", action, input_name, output_name]` uses hardcoded `action="enc"` and paths inside dom0 `self.tmpdir` or `"-"`. No untrusted option injection.
  - `Backup.__init__` (`backup.py:380-384`): `for key, value in kwargs.items(): if hasattr(self, key): setattr(self, key, value)` — only called from `QubesAdminAPI._load_backup_profile` (`admin.py:1951-1961`) with hardcoded keys (`target_vm`, `target_dir`, `compressed`, `passphrase`, `compression_filter`).

## f. Policy, authorization & state machine
- **Checked**:
  - `Backup.get_backup_summary` (`backup.py:488-581`), called by `QubesAdminAPI.backup_info` (`qubes/api/admin.py:2030-2051`, `admin.backup.Info`, `scope="local"`, `read=True`): `admin.py:2039` computes `domains = self.fire_event_for_filter(self.app.domains)` using `AdminExtension.admin_vm_list` (`qubes/ext/admin.py:94-133`), but `Backup.get_backup_summary` applies `filtered_domains` ONLY to `vms_not_for_backup` (`backup.py:573-575`) and leaks every selected VM's name, class/type, disk size, running/snapshot state, and total backup size regardless of `filtered_domains`. Recorded as **LEAD Q43-D-0041-02**.
  - `Backup.get_files_to_backup` (`backup.py:471`): invoked inside `Backup.__init__` even for `read=True` `admin.backup.Info`, violating read-only semantics by running `sudo chown -R` on dom0 home. Recorded as **LEAD Q43-D-0041-05**.
  - `Backup.__init__` (`backup.py:395-399`): properly excludes non-`LocalVM` instances (e.g., `RemoteVM`).
  - `Backup._cancel_on_error` (`backup.py:817-830`): cancels `previous_task` only when `future` raises an exception; does not detect early zero-exit of `vmproc`, interacting with **LEAD Q43-D-0041-04**.

## g. Network & firewall
- **Applicability**: No network interfaces, routing, `nft`/`iptables` rules, DNS, or firewall enforcement logic in `qubes/backup.py`. (`get_files_to_backup` at `backup.py:435-437` merely archives each VM's dom0-stored `firewall.xml` file.)

## h. Error paths & resource exhaustion
- **Checked**:
  - `Backup._monitor_process` (`backup.py:797-815`): waiting on `proc.wait()` before reading `proc.stderr` causes permanent deadlock after ~150 KiB stderr from untrusted `target_vm`, stalling `SendWorker`, filling up to 10 queued 100 MiB chunks (~1 GiB) in dom0 `/tmp`, resisting `admin.backup.Cancel` (even with PR `#1024`), leaking `self.tmpdir`, and keeping `api_admin_running_backups[profile]` locked until `qubesd` restarts. Also reads unbounded `proc.stderr.read()`, ignoring `MAX_STDERR_BYTES = 1024` (`backup.py:59`). Recorded as **LEAD Q43-D-0041-01**.
  - `launch_scrypt` (`backup.py:206-241`) + `Backup._prepare_backup_header` (`backup.py:600-607`): crafted `passphrase_vm` output containing `\r`, `\x1a`, or >4095 bytes hangs `await scrypt.wait()` forever; `_prepare_backup_header` has no `try/except` to terminate `scrypt` on cancellation, and `launch_scrypt` leaks `p` un-terminated/un-reaped if `actual_prompt != prompt` (`backup.py:233-236`). Recorded as **LEAD Q43-D-0041-03**.
  - `SendWorker.run` (`backup.py:157-158`): no `try/except: final_proc.terminate()` around `await final_proc.wait()`, so task cancellation can leave `tar` running while `backup_do()` cleans up `self.tmpdir`. Noted under **LEAD Q43-D-0041-04**.
  - `Backup._split_and_send` (`backup.py:649-676`): on chunk `i >= 1`, `scrypt` holds the previous exited `Process` until `launch_scrypt` returns; if `launch_scrypt` raises, `except:` calls `scrypt.terminate()` on the already-exited prior process, raising `ProcessLookupError` and masking the real error. Local reliability defect (no independent guest trigger beyond cancellation during chunk transition).
  - `Backup.get_files_to_backup` (`backup.py:471-473`): synchronous `subprocess.check_call(["sudo", "chown", "-R", ...])` and `get_disk_usage(home_dir)` block `qubesd`'s single-threaded `asyncio` loop during `admin.backup.Info` / `admin.backup.Execute`. Recorded under **LEAD Q43-D-0041-05**.

## i. Historical QSB & duplicate check
- Checked `/srv/lanes/qubeswave/history.tsv` (635 entries) and `/srv/lanes/qubeswave/ref/tracker/`:
  - **QSB-051** (2019, backup compression filter validation on restore): applies to restore side (`qubes-core-admin-client/qubesadmin/backup/restore.py`), not backup creation in `qubes/backup.py` where `compression_filter` is dom0-configured.
  - **QubesOS/qubes-core-admin#1024** (open PR, `backup: don't hang on failure or cancellation`, `QubesOS/qubes-issues#9739`): modifies only `Backup.backup_do()` (`qubes/backup.py:955-968`, outside chunk `Q43-D-0041`). Does NOT fix `_monitor_process` stderr deadlock/unused `MAX_STDERR_BYTES` (**LEAD Q43-D-0041-01**) and does NOT fix `SendWorker.run`'s `retcode >= 2` ignoring `-13` `SIGPIPE` (**LEAD Q43-D-0041-04**, although PR #1024's proof folder contained a diagnostic `sigpipe_probe.py` observing the behavior without fixing it).
  - **QubesOS/qubes-core-admin#1030** (open PR, `backup: don't chown dom0 home before backup`): directly covers removing `subprocess.check_call(["sudo", "chown", "-R", local_user, home_dir])` at `backup.py:471` (**LEAD Q43-D-0041-05**, already reported).
  - **Prior audit note `tracker/docs/audits/dom0-core-and-xen-notes-2026-12-13.md:73`**: listed `admin.backup.Info` under "Checked and found clean" assuming `AdminExtension.admin_vm_list` filtered it per qube, missing the bypass in `Backup.get_backup_summary` (**LEAD Q43-D-0041-02**, new).
  - **No prior QSB, issue, PR, or advisory** covers **LEAD Q43-D-0041-01** (`_monitor_process` stderr deadlock + ignored `MAX_STDERR_BYTES`), **LEAD Q43-D-0041-02** (`get_backup_summary` `filtered_domains` bypass), or **LEAD Q43-D-0041-03** (`launch_scrypt` canonical/ISIG/ICRNL PTY hazards).

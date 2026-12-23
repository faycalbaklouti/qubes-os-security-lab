# Bug-Class Audit Checklist: Q44-G-0092 (`qubes-core-admin/qubes/backup.py:1-823`)

Target tree: `r44` (`/srv/lanes/qubeswave/trees/r44/qubes-core-admin/qubes/backup.py`, lines 1-823, 21 functions).
Comparison tree: `r43` (`/srv/lanes/qubeswave/trees/r43/qubes-core-admin/qubes/backup.py`).

## a. C memory & integer safety
- **Checked:** Pure Python module (no C/C++ buffers, pointers, or format-string memory corruption). Reviewed all byte-length, stream read/write, and numeric calculations across lines 1-823:
  - Constants at `backup.py:58-64` (`MAX_STDERR_BYTES = 1024`, `HEADER_QUBES_XML_MAX_SIZE`, `HMAC_MAX_SIZE`, `BLKSIZE`).
  - `launch_scrypt` (`backup.py:224-230`): `await p.stderr.read(len(prompt))` can return a short read (< `len(prompt)`) instead of using `readexactly`, and `pty.write(passphrase + b"\n")` uses unbuffered `io.FileIO.write` (`buffering=0` at `backup.py:196`) without checking the returned byte count for partial writes.
  - `Backup.VMToBackup.size` (`backup.py:327-329`), `Backup.get_files_to_backup` (`backup.py:476-478`), `Backup._send_progress_update` (`backup.py:608-620`), `Backup._add_vm_progress` (`backup.py:622-624`): Python arbitrary-precision integers; zero-division guarded at `backup.py:609`.
  - `Backup._monitor_process` (`backup.py:800`): `await proc.stderr.read()` ignores `MAX_STDERR_BYTES = 1024` (`backup.py:58`).
- **Found:** No C memory bugs. Unchecked partial `FileIO.write` on PTY master and short `stderr.read` in `launch_scrypt` (`LEAD Q44-G-0092-04`), and unused `MAX_STDERR_BYTES` cap in `Backup._monitor_process` (`LEAD Q44-G-0092-01`).

## b. Shared memory & double-fetch
- **Checked:** No Xen grant rings, vchan rings, X11 SHM, or QubesDB/XenStore reads in `backup.py:1-823`. Checked file/metadata TOCTOU windows:
  - `Backup.get_files_to_backup` (`backup.py:428-435`): `os.path.exists(firewall_conf)` and `os.path.exists(notes_file_path)` check dom0-owned files under `/var/lib/qubes/`; not guest-writable.
  - `Backup.FileToBackup.__init__` (`backup.py:291-292`) -> `qubes.utils.get_disk_usage` (`qubes/utils.py:301-324`): uses `os.lstat` and non-symlink-following `os.walk` on dom0 paths.
  - `Backup._wrap_and_send_files` (`backup.py:706-725`): resolves `volume.export()` (storage snapshot) before `os.stat(path)`; running VM snapshots prevent guest TOCTOU against exported volumes (non-snapshotting running VMs are blocked at `backup.py:833-839`).
- **Found:** Clean for cross-boundary shared-memory and double-fetch attacks.

## c. Path, filename & filesystem safety
- **Checked:**
  - `BackupHeader.save` (`backup.py:107-116`): writes `backup-header` inside dom0 `self.tmpdir` (`tempfile.mkdtemp()` with mode `0700` at `backup.py:842`).
  - `SendWorker.run` (`backup.py:140-162`): reads and `os.remove()`s `os.path.join(self.base_dir, filename)` where `filename` comes only from `header_files` (`backup-header`, `backup-header.hmac`) and `os.path.relpath(chunkfile, self.tmpdir)` in `_split_and_send` (`backup.py:684`).
  - `Backup.FileToBackup.__init__` (`backup.py:294-306`): validates `abs_base_dir` (`/var/lib/qubes/`) prefix when `subdir is None`.
  - `Backup.__del__` (`backup.py:396-398`): `shutil.rmtree(self.tmpdir)` operates only on root-owned `0700` dom0 `self.tmpdir`.
  - `Backup.get_files_to_backup` (`backup.py:454-466`):
    - `Path(self.target_dir).is_relative_to(home_dir)` does not call `.resolve()`, so `..` segments or symlinks in `target_dir` bypass the dom0-home-to-itself guard (dom0 profile config input only).
    - `subprocess.check_call(["sudo", "chown", "-R", local_user, home_dir])` (`backup.py:465`) mutates dom0 home file ownership even during read-only `admin.backup.Info`.
  - `Backup._wrap_and_send_files` (`backup.py:694-724`): `backup_tempfile` joins `self.tmpdir`, dom0-generated `subdir` (`vm<qid>/`, `dom0-home/`, `""`), and dom0-generated `name` (`<vol>.img`, `firewall.xml`, `notes.txt`, `empty`, `<user>`, `qubes.xml`). `--dereference` is explicitly omitted for `dom0-home/` (`backup.py:711-715`).
- **Found:** Read-only `admin.backup.Info` triggers `sudo chown -R` on dom0 home (`LEAD Q44-G-0092-05`, already open as PR `QubesOS/qubes-core-admin#1030`) and `Path.is_relative_to` omits `.resolve()` (minor dom0-config check). No guest-controlled path traversal or symlink escape.

## d. Protocol framing & escaping
- **Checked:**
  - `BackupHeader.save` (`backup.py:107-116`): writes `key=value\n` lines using ASCII encoding. Values come from constants (`version="4"`, `hmac_algorithm="scrypt"`, `encrypted=True`), timestamp+PID (`backup_id`), and dom0 profile `compression_filter` (not guest-controlled).
  - `launch_proc_with_pty` / `set_ctty` / `launch_scrypt` (`backup.py:167-234`) with `_prepare_backup_header` (`backup.py:589-592`) and `_split_and_send` (`backup.py:648-654`): `set_ctty` clears only `termios.ECHO`, leaving `ICANON`, `ISIG`, and `ICRNL` enabled. `qubes/api/admin.py:2452-2456` only strips outer whitespace and rejects `b"\n"` on `passphrase_vm` output. Control bytes in `passphrase` are interpreted by the kernel TTY line discipline: `0x15` (`VKILL`) erases the `{backup_id}!{filename}!` domain-separation prefix, `0x7f` (`VERASE`) deletes bytes, `0x03` (`VINTR`) sends `SIGINT`, `0x04` (`VEOF`) sends EOF, and interior `0x0d` (`\r`) is translated by `ICRNL` to `\n`, splitting the passphrase across scrypt's entry and confirmation prompts.
  - `Backup._wrap_and_send_files` (`backup.py:717-718`): `--xform=s:^%s:%s\0:` interpolates `os.path.basename(path)` and `file_info.subdir` into a sed regex, but both are dom0-controlled (`firewall.xml`, `notes.txt`, `empty`, `qubes.xml`, `<vol>.img`, `<dom0-user>`).
  - `Backup._monitor_process` (`backup.py:801-806`): decodes untrusted target VM stderr as ASCII (`errors="ignore"`) and strips characters not in `string.printable` or in `"\r\n%{}"`. (ASCII HTML entities such as `&#x202e;` still pass this filter; downstream Qt escaping in `qubes-manager` was tracked separately in tracker advisory 36 / `03-gemini-hostile-review-qubes-manager.md`.)
- **Found:** Canonical-mode PTY line-discipline interpretation of passphrase control bytes (`LEAD Q44-G-0092-04`).

## e. Command & option injection (Shell/C/Python)
- **Checked:**
  - `SendWorker.run` (`backup.py:140-150`): `asyncio.create_subprocess_exec("tar", "-cO", "--posix", "-C", self.base_dir, filename, ...)` — execv list without shell; omits `--` before `filename`, but `filename` is always dom0-generated (`backup-header`, `qubes.xml.000.enc`, `vm<qid>/...`, `dom0-home/...`), never starting with `-`.
  - `launch_proc_with_pty` / `launch_scrypt` (`backup.py:187, 211`): `create_subprocess_exec("scrypt", action, input_name, output_name, ...)` — execv list without shell; `action`, `input_name`, `output_name` are dom0-controlled (`"enc"`, `"-"`, or absolute `self.tmpdir` paths).
  - `Backup.get_files_to_backup` (`backup.py:465`): `subprocess.check_call(["sudo", "chown", "-R", local_user, home_dir])` — execv list without shell; `local_user` and `home_dir` come from dom0 `grp`/`pwd`.
  - `Backup._wrap_and_send_files` (`backup.py:709-757`): `create_subprocess_exec` for `tar` or `python3 -m qubes.tarwriter`; `--use-compress-program=%s` uses `self.compression_filter` from dom0 `/etc/qubes/backup/*.conf` (`root:qubes 770`, not guest-writable). Checked `qubes/tarwriter.py:165-185`: invokes `subprocess.Popen([args.use_compress_program])` without shell.
- **Found:** Clean for guest-triggered command or option injection.

## f. Policy, authorization & state machine
- **Checked:**
  - `Backup.get_backup_summary` (`backup.py:481-574`) called by `QubesAdminAPI.backup_info` (`qubes/api/admin.py:2573-2589`) with `AdminExtension.admin_vm_list` (`qubes/ext/admin.py:127-146`): `admin.backup.Info` is in `admin-global-ro` and registers `"admin-permission:admin.backup.Info"` so restricted callers (e.g., a limited GuiVM with `admin-global-permissions: ro`) see only domains allowed by `admin.vm.List`. `get_backup_summary(filtered_domains)` applies `filtered_domains` ONLY to `vms_not_for_backup` (`backup.py:566-568`) and completely omits filtering on `self._files_to_backup` (`backup.py:501-546`) and `self.total_backup_bytes` (`backup.py:554`).
  - `Backup.get_files_to_backup` (`backup.py:400-479`): called from `Backup.__init__` (`backup.py:394`) even during read-only (`read=True`) `admin.backup.Info`, running `sudo chown -R` (`backup.py:465`) on dom0 home when `dom0` is in the profile.
  - `Backup.__init__` (`backup.py:373-377`): `for key, value in kwargs.items(): if hasattr(self, key): setattr(self, key, value)` — only called with hardcoded keys in `qubes/api/admin.py:2492-2501`.
  - `Backup.backup_id` (`backup.py:369-371`): timestamp (1-second resolution) + `os.getpid()`; predictable and can collide if two different backup profiles start in the same second in `qubesd` (same PID), minor non-security collision.
- **Found:** `admin.backup.Info` domain-filter bypass leaking hidden qubes' metadata and live running state (`LEAD Q44-G-0092-02`) and read-only `admin.backup.Info` triggering write side-effect `chown -R` (`LEAD Q44-G-0092-05`).

## g. Network & firewall
- **Checked:** `qubes/backup.py:1-823` contains no networking, routing, nftables, DNS, or proxy logic. Its only firewall interaction is backing up each VM's dom0 `firewall.xml` (`backup.py:428-430`).
- **Found:** Clean / not applicable to network/firewall enforcement.

## h. Error paths & resource exhaustion
- **Checked:**
  - `Backup._monitor_process` (`backup.py:790-808`) with `qubes/backup.py:876-881, 929-934, 971-977` and `qubes-core-qrexec/libqrexec/remote.c:110-124`: awaits `proc.wait()` before reading `proc.stderr`. When untrusted `target_vm` writes >= ~192 KiB to stderr, CPython `StreamReader.feed_data()` pauses reading at `2 * 64 KiB` (128 KiB), the 64 KiB pipe fills, and dom0 `qrexec-client` blocks permanently in `write_all(2, buf, hdr.len)`. `proc.wait()` never returns, deadlocking `backup_do` permanently (even after PR `#1024`), keeping up to ~1.2 GB of chunks in dom0 `/tmp`, and leaving `api_admin_running_backups[profile]` locked. Also `proc.stderr.read()` ignores `MAX_STDERR_BYTES = 1024` (`backup.py:58`), allowing ~128-192 KiB untrusted error strings into `QubesException`.
  - `SendWorker.run` (`backup.py:128-164`): checks only `if retcode >= 2:` (`backup.py:152`), ignoring negative return codes (`-13` SIGPIPE when `target_vm` closes stdin and exits 0, or `-9` SIGKILL), deleting chunks and reporting false backup success; also lacks `try/except` around `await final_proc.wait()` (`backup.py:151`), leaving `tar` running orphaned during `shutil.rmtree(self.tmpdir)` when `send_task` is cancelled.
  - `launch_scrypt` (`backup.py:199-234`) & `launch_proc_with_pty` (`backup.py:167-196`): `passphrase_vm` output via `run_service_for_stdio` (`api/admin.py:2448`) is unbounded, and `pty.write(passphrase + b"\n")` (`backup.py:229`) writes synchronously to a blocking unbuffered PTY master FD on `qubesd`'s main event loop without size limits or short-write handling; prompt mismatch (`backup.py:225-228`) leaks child `p` and `pty`; `launch_proc_with_pty` (`backup.py:186-194`) leaks `pty_master` and `pty_slave` if `create_subprocess_exec` raises.
  - `Backup.get_files_to_backup` (`backup.py:465-467`): runs `subprocess.check_call(["sudo", "chown", "-R", ...])` and `qubes.utils.get_disk_usage(home_dir)` synchronously on `qubesd`'s main asyncio event loop (unlike `admin.backup.Dom0HomeSize` at `api/admin.py:2601` which uses `run_in_executor`), stalling all `qubesd` requests during `admin.backup.Info` and `admin.backup.Execute`.
  - `Backup._split_and_send` (`backup.py:637-670`): `scrypt` is not reset to `None` on each loop iteration, so if chunk `i >= 1` fails inside `launch_scrypt`, `scrypt.terminate()` targets the already-exited chunk `i - 1` process and raises `ProcessLookupError`, masking the original exception; also does not `await scrypt.wait()` after `terminate()` (minor dom0-internal reliability bug).
  - `Backup._wrap_and_send_files` (`backup.py:706-776`): if `os.stat(path)` (`backup.py:725`) or `create_subprocess_exec` (`backup.py:756`) raises after `path()` (`volume.export()`) succeeds, `file_info.cleanup_func(path)` (`volume.export_end`) in `finally:` (`backup.py:772-776`) is skipped, leaking the exported snapshot; also does not `await tar_sparse.wait()` after `terminate()` (minor dom0-internal reliability bug).
  - `Backup._cancel_on_error` (`backup.py:810-823`): helper itself behaves correctly; the full-queue deadlock when `send_task` is cancelled while `to_send` has 10 items sits in caller `Backup.backup_do` (`backup.py:958`, chunk `Q44-G-0093`, open PR `#1024`).
- **Found:** `LEAD Q44-G-0092-01` (`_monitor_process` stderr pipe deadlock + unused `MAX_STDERR_BYTES`), `LEAD Q44-G-0092-03` (`SendWorker.run` ignored negative exit codes + leaked `tar` on cancel), `LEAD Q44-G-0092-04` (`launch_scrypt` blocking `pty.write()` + error leaks), and `LEAD Q44-G-0092-05` (`get_files_to_backup` synchronous event-loop stall on `admin.backup.Info`).

## i. Historical QSB & duplicate check
- **Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:**
  - `QSB-051` (2019): backup compression filter validation on *restore* (not backup creation in `backup.py`; here `compression_filter` comes from dom0 `/etc/qubes/backup/*.conf`).
  - `ref/tracker/audit/phase1/core-admin.md` (`L3`, lines 99-106): previously recorded canonical-mode PTY control-byte editing (`0x15`, `0x7f`, `0x03`) in `qubes/backup.py` `launch_scrypt` (still unfixed in `r43` and `r44`, no upstream PR/issue in `history.tsv`). Our `LEAD Q44-G-0092-04` notes L3 and adds interior `\r` (`ICRNL`) prompt splitting, unbounded `passphrase_vm` blocking `pty.write()` / unchecked short write in `qubesd`, and child/FD leaks.
  - `QubesOS/qubes-core-admin#1024` (open PR): fixes `backup_do:955-968` full-queue hang and close-stdin-before-wait hang (`Q44-G-0093`). Its proof script `proofs/QubesOS__qubes-core-admin__1024/scripts/sender-return-codes.py` demonstrated `tar` returning `-13` (`SIGPIPE`) and `SendWorker.run` ignoring it (`retcode < 2`), but PR `#1024` did **not** patch `SendWorker.run` (`LEAD Q44-G-0092-03`) and did **not** notice or fix the `_monitor_process` stderr pipe deadlock (`LEAD Q44-G-0092-01`), which still hangs `backup_do` even with `#1024` applied.
  - `QubesOS/qubes-core-admin#1030` (open PR): removes `subprocess.check_call(["sudo", "chown", "-R", local_user, home_dir])` at `backup.py:465` (`LEAD Q44-G-0092-05`). Does not move `FileToBackup(home_dir, ...)` (`get_disk_usage(home_dir)`) off `qubesd`'s main event loop.
  - `ref/tracker/docs/audits/dom0-core-and-xen-notes-2026-12-13.md:73` and Advisory 89 (`89-LOW-OPTIN-limited-gui-domain-sees-names-and-activity-of-other-qubes.md`): explicitly marked `admin.backup.Info` as "Checked and found clean" ("filtered per qube by the admin extension") and missed the filter bypass in `Backup.get_backup_summary` (`LEAD Q44-G-0092-02`, completely new).
  - `ref/tracker/verification/verified-patches/frontiers/03-gemini-hostile-review-qubes-manager.md:45`: noted `_monitor_process` ASCII filtering (`backup.py:801-806`) in the context of Qt HTML escaping in `qubes-manager`; did not report the stderr pipe deadlock or unused `MAX_STDERR_BYTES` (`LEAD Q44-G-0092-01`, completely new).

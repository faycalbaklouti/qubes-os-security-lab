# Bug-Class Audit Checklist: Q44-G-0093

- **Chunk:** `Q44-G-0093` (`r44`, class `G`)
- **File & range:** `qubes-core-admin/qubes/backup.py:824-1031` (208 lines, 2 functions: `Backup.backup_do` 825-992, `handle_streams` 995-1028)
- **Threat-model boundary focus:** `USBVM -> dom0` (`sys-usb` as `target_vm`), `guest -> dom0` (untrusted AppVM as `target_vm` or backed-up guest volumes), and `admin.backup.Execute`/`admin.backup.Cancel` in `dom0` `qubesd`.

---

## a. C memory & integer safety
- **Checked:** `qubes-core-admin/qubes/backup.py:824-1031` (entire chunk is Python; no C pointers, manual buffers, or ctypes).
- **Integer / length math (`handle_streams`, `qubes/backup.py:1010-1028`):**
  - `buffer_size = 409600`, `bytes_copied = 0`, `to_copy = min(buffer_size, size_limit - bytes_copied)`, `if to_copy <= 0: return "size_limit"`. Partial reads (`len(buf) <= to_copy`) are accounted properly via `bytes_copied += len(buf)`.
  - **Minor non-security logic bug (`backup.py:1013`):** `if size_limit:` treats `size_limit == 0` as falsy and falls into the unlimited branch (`to_copy = buffer_size`), copying unbounded data instead of 0 bytes. Not reachable from the sole caller `Backup._split_and_send` (`backup.py:660`), which always passes `self.chunk_size = 100 * 1024 * 1024`.
- **Partial write (`Backup.backup_do`, `qubes/backup.py:883-888`):**
  - `os.write(write_fd, (self.target_dir.replace("\r", "").replace("\n", "") + "\n").encode())` ignores the return value. On a fresh Linux pipe, writes `<= PIPE_BUF` (4096 bytes) are atomic, and `self.target_dir` is dom0-controlled from `/etc/qubes/backup/<profile>.conf`.

## b. Shared memory & double-fetch
- **Checked:** `qubes/backup.py:825-1028` has no direct Xen grant ring, vchan ring, X11 SHM, QubesDB, or XenStore reads (`vmproc` uses `qrexec-client` as a subprocess).
- **TOCTOU checks:**
  - `backup.py:835-839` checks `vm_info.vm.is_running()` and `volume.snapshots_disabled` once before `backup_do()` copies `qubes.xml`, whereas `volume.export()` runs asynchronously later in `_wrap_and_send_files` (`backup.py:725`). Starting a halted VM during backup requires admin/policy permission, and `FileVolume.export()` enforces its own `_export_lock` (`qubes/storage/file.py:402-406`).
  - `backup.py:841-845` copies `self.app.store` (`qubes.xml`) into `self.tmpdir` (`0o700` root-owned) before loading `qubes.Qubes(qubes_xml, offline_mode=True)`.
  - `backup.py:907-912` checks `os.path.exists(backup_target)` before opening `backup_target` or `backup_target + ".in-progress"` (only reached when `self.target_vm is None`, i.e., dom0-local target).

## c. Path, filename & filesystem safety
- **Checked:**
  - `backup.py:842`: `self.tmpdir = tempfile.mkdtemp()` creates a `0o700` root-owned directory in `/tmp`; no predictable-name or symlink-creation race.
  - `backup.py:843-844`: `os.path.join(self.tmpdir, "qubes.xml")` uses a constant filename inside `self.tmpdir`.
  - `backup.py:891-913`, `982-983` (local dom0 target branch, `self.target_vm is None`): `self.target_dir` is from dom0 backup profile or dom0 CLI. Non-security quirks noted: `os.path.exists(os.path.dirname(self.target_dir))` (`900`) returns `False` for a bare relative filename (`dirname == ""`), `os.path.exists(backup_target)` (`907`) follows symlinks, and `open(in_progress, "wb")` (`912`) does not use `O_NOFOLLOW`. All dom0-local with no untrusted guest input.
  - `backup.py:980`: `shutil.rmtree(self.tmpdir)` operates only on the `0o700` `mkdtemp()` directory, **but is bypassed indefinitely when `backup_do()` deadlocks before or inside `finally:`** (see Leads `Q44-G-0093-01` and `Q44-G-0093-02`), leaving up to ~1.2 GiB of encrypted chunks and a copy of `qubes.xml` pinned in dom0 `/tmp` tmpfs.

## d. Protocol framing & escaping
- **Checked:**
  - `backup.py:883-888`: strips `\r` and `\n` from `self.target_dir` before writing the header line to `qubes.Backup` stdin. Direction is `dom0 -> target_vm` (`target_dir` is dom0-owned); `qubes-core-agent-linux/qubes-rpc/qubes.Backup:17-20` intentionally uses `eval` on dom0-provided `args` when not a directory so dom0 can pipe backups to commands in `target_vm`.
  - `backup.py:827-830`: encodes `self.passphrase` to UTF-8 `bytes` if needed; not logged in chunk. Note upstream caller `qubes/api/admin.py:2448-2456` only checks `b"\n" not in passphrase` on `passphrase_vm` output (not `\r` or PTY control bytes sent to `launch_scrypt` in chunk `Q44-G-0092`), though `passphrase_vm` is a trusted VaultVM supplying the passphrase.
  - `backup.py:850-865`: explicitly clears `backup-content = False` on all domains in `backup_app`, then sets `backup-content = True`, `backup-path`, and `backup-size` for `files_to_backup` entries and deletes `preload-dispvm*` except `preload-dispvm-max`. Verified `qubes/ext/core_features.py` does not allow untrusted guests to set `backup-*` or `preload-dispvm*` features via `qubes.FeaturesRequest`. (Minor dom0-only quirk: for `qid == 0`, lines `859-864` also delete `preload-dispvm-threshold` and `preload-dispvm-delay` from the backed-up `qubes.xml`.)
  - `handle_streams` (`backup.py:995-1028`): passes guest-archived volume bytes verbatim from `tar_sparse.stdout` to `scrypt.stdin` without parsing or interpreting content.

## e. Command & option injection (Shell/C/Python)
- **Checked:**
  - `backup.py:876-881`: invokes `self.target_vm.run_service("qubes.Backup", stdin=read_fd, stderr=subprocess.PIPE, stdout=subprocess.DEVNULL)`. Service name is a constant string; `QubesVM.run_service` (`qubes/vm/qubesvm.py:2316-2324`) uses `asyncio.create_subprocess_exec` with no shell.
  - No `shell=True`, `os.system`, `os.popen`, `eval`, or `exec` anywhere in `backup.py:824-1031`.

## f. Policy, authorization & state machine
- **Checked:**
  - Caller authorization (`qubes/api/admin.py:2510-2569`): `admin.backup.Execute` and `admin.backup.Cancel` require `dest_adminvm=True`, `scope="global"`, `"/" not in self.arg`, and `fire_event_for_permission()`. `self.cancellable` remains `False` (`qubes/api/__init__.py:227`), so client disconnect does not cancel `backup_task`; cancellation occurs exclusively via `admin.backup.Cancel` (`backup_task.cancel()`).
  - **FINDING (`LEAD Q44-G-0093-02`, `backup.py:954-981`):** The async task coordination state machine (`inner_archive_task`, `send_task`, `vmproc_task`, `to_send = asyncio.Queue(10)`) has three deadlock defects triggered by an untrusted `target_vm`:
    1. `await to_send.put(QUEUE_ERROR)` (`958`) deadlocks forever if `target_vm` stalls until `to_send` is full (10/10) and then exits non-zero (cancelling `send_task` before `put()` runs).
    2. `if vmproc_task: await vmproc_task` (`964-965`) awaits `vmproc` before `finally:` closes `backup_stdout` (`973`), deadlocking on any source error or `admin.backup.Cancel`.
    3. Neither `except:` (`957-967`) nor `finally:` (`971-980`) ever cancels `send_task` (or its blocked `tar` child holding a duplicated `write_fd`) or `vmproc_task` on `admin.backup.Cancel` (nor on cancellation at line `969`), leaving the backup permanently hung against a stalled/EOF-ignoring `target_vm` even after multiple `admin.backup.Cancel` calls. (Sub-defect 3 remains unfixed even by open PR `QubesOS/qubes-core-admin#1024`.)
  - Checked premature exit-0 from `target_vm`: because `SendWorker.run()` (`backup.py:148`, chunk `Q44-G-0092`) only fails on `retcode >= 2` and ignores `tar` death by `SIGPIPE` (`-13`), `backup_do()` (`985-992`) updates `backup_timestamp` and saves `qubes.xml` as if the backup succeeded. Assessed adversarially as a reliability bug rather than a security boundary escalation, since a malicious `target_vm` can already discard stdin to `/dev/null` and exit `0`.

## g. Network & firewall
- **Checked:** No network sockets, nftables/iptables rules, routing, DNS, or `vif+` firewall logic in `qubes/backup.py:824-1031` (`firewall.xml` is collected outside this chunk at `backup.py:434-436`). Clean for this class.

## h. Error paths & resource exhaustion
- **FINDING (`LEAD Q44-G-0093-01`, `backup.py:879` + `928-935`):** `vmproc` is spawned with `stderr=subprocess.PIPE` (`879`) and monitored by `_monitor_process()` (`793-810`), which awaits `proc.wait()` before ever reading `proc.stderr` (leaving `MAX_STDERR_BYTES = 1024` at `backup.py:55` unused). `qrexec-client` writes guest `MSG_DATA_STDERR` to blocking fd 2 via `write_all(2, ...)` (`libqrexec/remote.c:117`, `libqrexec/ioall.c:56-71`, `libqrexec/process_io.c:162-164`). Once `target_vm` emits >= ~192 KiB to stderr (128 KiB `asyncio.StreamReader` pause threshold + 64 KiB kernel pipe buffer), `qrexec-client` permanently blocks in `write(2, ...)`, never drains `stdin`, never reads `MSG_DATA_EXIT_CODE`, and never exits even if `target_vm` exits or is destroyed. Combined with `backup_do()`'s missing cancellation (Lead 02), this pins up to ~1.2 GiB in dom0 `/tmp` tmpfs and permanently locks `app.api_admin_running_backups[profile]` in `qubesd`.
- **FINDING (`LEAD Q44-G-0093-02`, `backup.py:922-981`):** Deadlocks in `except:`/`finally:` prevent `shutil.rmtree(self.tmpdir)` (`980`, pinning up to ~1.2 GiB in dom0 `/tmp`), prevent `os.close(backup_stdout)` (`973`), leave `SendWorker`'s `tar` and `qrexec-client` running, and prevent `del self.app.api_admin_running_backups[self.arg]` (`qubes/api/admin.py:2545`), causing persistent `BackupAlreadyRunningError` DoS for that profile.
- **Minor error-path resource leaks (non-security / low impact):**
  - `backup.py:875-888`: If `self.target_vm.run_service()` raises (e.g., `QubesVMNotRunningError`, `QubesVMError("qrexec not connected")`), raw `int` pipe FDs `read_fd` and `write_fd` leak permanently in `qubesd` (2 FDs per failed user backup attempt). If `os.write(write_fd, ...)` raises `BrokenPipeError`, `write_fd` leaks and `vmproc` is left unawaited.
  - `backup.py:842-953`: Exceptions raised between `self.tmpdir = tempfile.mkdtemp()` and the `try:` block at line `954` do not immediately delete `self.tmpdir`, deferring cleanup to `Backup.__del__` (`394-396`).
- **Missing stream backpressure (`handle_streams`, `backup.py:1026`):**
  - `stream_out.write(buf)` is called in a loop without `await stream_out.drain()`. When `tar_sparse` outpaces `scrypt` (e.g. fast storage or during `scrypt` KDF startup on an uncompressible guest disk), `qubesd` buffers up to `size_limit` = `self.chunk_size` (100 MiB) transiently in `_UnixWritePipeTransport._buffer` and delays broken-pipe detection until `scrypt.wait()`. Because `self.chunk_size` caps buffering to 100 MiB per chunk and `_split_and_send` awaits `scrypt.wait()` after every chunk, this does not allow unbounded memory exhaustion or persistent DoS; recorded as a non-security hardening/reliability defect (`clean` verdict for `handle_streams`).

## i. Historical QSB & duplicate check
- **Checked:** `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`.
  - `QSB-051` (2019): backup compression filter validation during restore; unrelated to `backup_do` / `handle_streams`.
  - `QubesOS/qubes-core-admin#1024` (open PR for `QubesOS/qubes-issues#9739`, tracker proof `proofs/QubesOS__qubes-core-admin__1024/`): covers sub-defects (1) and (2) of Lead `Q44-G-0093-02` (`to_send.put(QUEUE_ERROR)` full-queue hang on `send_task` failure and awaiting `vmproc_task` before closing `backup_stdout`); still unmerged in both `r44` and `r43`.
  - **New / not covered by PR #1024 or any prior advisory:**
    - `LEAD Q44-G-0093-01`: `stderr=subprocess.PIPE` blocking `write_all(2, ...)` deadlock in `qrexec-client` triggered by >= ~192 KiB of `target_vm` stderr (persisting even after `target_vm` exits or is killed).
    - `LEAD Q44-G-0093-02` (sub-defect 3): uncancellable `admin.backup.Cancel` hang against a stalled or EOF-ignoring `target_vm` (neither `except:` nor `finally:` cancels `send_task`/its `tar` subprocess or `vmproc_task`, and cancellation at line `969` hits the same `finally:` hang), which persists even with PR `#1024`'s two patches applied.
  - All other backup entries in `history.tsv` (`#1030` dom0 home `chown` at `backup.py:464`, `#1032`, `#1033`, `#543`, `#545`, `#11358`, `#11383`, `#11401`, `#11402`, `#11412`, `#11414`, `ADV:02/04/12/25/36/42/61/67/83/87`) affect restore, `get_files_to_backup`, or GUI components outside `backup.py:824-1031`.

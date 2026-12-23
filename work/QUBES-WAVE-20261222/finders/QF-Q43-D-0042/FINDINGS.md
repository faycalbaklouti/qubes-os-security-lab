# Security Audit Findings — Chunk `Q43-D-0042` (`r43`)

## LEAD Q43-D-0042-01 | qubes-core-admin/qubes/backup.py:883 | Untrusted backup target VM deadlocks dom0 backup and wedges qubesd profile via stderr pipe fill (and bypasses MAX_STDERR_BYTES)

- **Trust boundary**: `USBVM / backup AppVM -> dom0` (`target_vm` running `qubes.Backup` -> `qrexec-client` -> `qubesd` `Backup.backup_do`). In Qubes OS defaults, backups are routinely written to an external drive attached to `sys-usb` or an untrusted storage AppVM (`qvm-backup -d sys-usb ...`), which is explicitly untrusted by dom0 (hence backups are encrypted and integrity-protected in dom0 before leaving dom0).
- **Exact call chain**:
  1. `QubesAdminAPI.backup_execute` (`qubes-core-admin/qubes/api/admin.py:1969-2010`) creates `Backup` via `_load_backup_profile` (`:1856-1961`), stores `backup_task` in `self.app.api_admin_running_backups[self.arg]` (`:2004`), and awaits `backup.backup_do()` (`:2003-2006`).
  2. `Backup.backup_do` (`qubes-core-admin/qubes/backup.py:879-885`) starts `qrexec-client` for `self.target_vm` with `stderr=subprocess.PIPE` via `self.target_vm.run_service("qubes.Backup", ...)` (`qubes-core-admin/qubes/vm/qubesvm.py:1835-1909`).
  3. `Backup.backup_do` (`qubes-core-admin/qubes/backup.py:929-936`) wraps `vmproc` in `Backup._monitor_process` (`qubes-core-admin/qubes/backup.py:797-815`).
  4. `qrexec-client` (`qubes-core-qrexec/libqrexec/process_io.c:295-330` -> `libqrexec/remote.c:110-120` -> `libqrexec/ioall.c:55-68`) reads `MSG_DATA_STDERR` frames sent by `target_vm` over vchan and writes them synchronously to fd 2 using blocking `write_all(2, buf, hdr.len)`.
  5. `Backup._monitor_process` (`qubes-core-admin/qubes/backup.py:800,807`) awaits `proc.wait()` before ever calling `await proc.stderr.read()`.
- **Attacker-controlled input and vulnerable code**:
  The compromised `target_vm` controls the entire `stderr` stream of its `qubes.Backup` qrexec service (arbitrary bytes, arbitrary length, arbitrary timing).

  `qubes-core-admin/qubes/backup.py:879-893`:
  ```python
            read_fd, write_fd = os.pipe()
            vmproc = await self.target_vm.run_service(
                "qubes.Backup",
                stdin=read_fd,
                stderr=subprocess.PIPE,
                stdout=subprocess.DEVNULL,
            )
            os.close(read_fd)
            os.write(
                write_fd,
                (
                    self.target_dir.replace("\r", "").replace("\n", "") + "\n"
                ).encode(),
            )
            backup_stdout = write_fd
  ```

  `qubes-core-admin/qubes/backup.py:927-937`:
  ```python
        vmproc_task = None
        if vmproc is not None:
            vmproc_task = asyncio.ensure_future(
                self._monitor_process(
                    vmproc,
                    "Writing backup to VM {} failed".format(
                        self.target_vm.name
                    ),
                )
            )
            asyncio.ensure_future(self._cancel_on_error(vmproc_task, send_task))
  ```

  Callee `Backup._monitor_process` (`qubes-core-admin/qubes/backup.py:797-815`, immediately preceding chunk):
  ```python
    @staticmethod
    async def _monitor_process(proc, error_message):
        try:
            await proc.wait()
        except:
            proc.terminate()
            raise

        if proc.returncode:
            if proc.stderr is not None:
                proc_stderr = await proc.stderr.read()
                proc_stderr = proc_stderr.decode("ascii", errors="ignore")
                proc_stderr = "".join(
                    c
                    for c in proc_stderr
                    if c in string.printable and c not in "\r\n%{}"
                )
                error_message += ": " + proc_stderr
            raise qubes.exc.QubesException(error_message)
  ```

  `qubes-core-qrexec/libqrexec/remote.c:110-120`:
  ```c
            case MSG_DATA_STDERR:
                if (is_service) {
                    LOG(ERROR, "client sent MSG_DATA_STDERR");
                    continue;
                }

                if (replace_chars_stderr)
                    do_replace_chars(buf, hdr.len);
                /* stderr of remote service, log locally */
                if (!write_all(2, buf, hdr.len)) {
                    PERROR("write");
                    /* only log the error */
                }
                break;
  ```

- **What goes wrong**:
  1. **Cross-boundary pipe deadlock & `/tmp` exhaustion**: Because `backup_do()` connects `vmproc`'s stderr to `subprocess.PIPE` (`:883`) while `_monitor_process` waits for `proc.wait()` (`:800`) before reading `proc.stderr` (`:807`), `asyncio`'s `StreamReader` (`limit=65536`) pauses reading on the stderr pipe once ~128-192 KiB has been buffered. Once the 64 KiB Linux kernel pipe buffer also fills (~192-256 KiB total stderr from `target_vm`), `qrexec-client` in dom0 blocks indefinitely inside `write_all(2, buf, hdr.len)`. Because `qrexec-client` runs a single-threaded `ppoll` loop (`qrexec_process_io`), it stops reading the `backup_stdout` pipe and stops reading `MSG_DATA_EXIT_CODE` from vchan. Even if the guest service then exits with an error code, `qrexec-client` can never exit because it is blocked writing to fd 2, and `qubesd` will never read fd 2 until `qrexec-client` exits — a classic bidirectional deadlock.
  2. **Cascading dom0 impact**: While `qrexec-client` is wedged, `SendWorker`'s `tar -cO` blocks writing to `backup_stdout`, `to_send` fills to 10 × 100 MiB (~1 GiB of temp chunk files pinned in dom0 `/tmp` inside `self.tmpdir`), `inner_archive_task` blocks on `output_queue.put()`, `self.app.api_admin_running_backups[profile]` stays permanently occupied (blocking re-runs with `BackupAlreadyRunningError`), and a single `admin.backup.Cancel` (Ctrl-C in `qvm-backup` / Cancel in Qube Manager) fails to break the hang (see Lead `Q43-D-0042-02`).
  3. **Unbounded stderr read (`MAX_STDERR_BYTES` dead constant)**: `qubes/backup.py:59` defines `MAX_STDERR_BYTES = 1024`, but `_monitor_process:807` calls `await proc.stderr.read()` with no size argument. If `target_vm` writes just under the pause threshold (~180 KiB) and exits non-zero, `qubesd` reads, filters, formats, and returns the entire ~180 KiB attacker string in `QubesException` over the Admin API (and if stderr were drained concurrently without a cap, an attacker could trigger unbounded dom0 RAM growth in `qubesd`).
- **Preconditions under Qubes OS defaults & assumptions**:
  - Triggered under stock Qubes OS 4.3 defaults whenever a user backs up to an untrusted target qube (standard workflow: `qvm-backup -d sys-usb /mnt/disk` or Qube Manager Backup tool targeting `sys-usb` or an AppVM), and that target qube is compromised.
  - No special policy changes, non-default options, or dom0 misconfiguration required.
  - Verified locally in Python 3 `asyncio` that a subprocess writing 300 KiB to `stderr=subprocess.PIPE` deadlocks `await proc.wait()` immediately (`StreamReader._buffer` pauses at 196,608 bytes with `limit=65536`), whereas draining stderr unblocks it immediately. Live `qrexec-client` vchan interaction is inferred directly from `libqrexec/remote.c:119` (`write_all(2, ...)`) and `libqrexec/ioall.c:55-68` (blocking `write()` loop; `qrexec-client` never sets `O_NONBLOCK` on fd 2).
- **Decisive observation for a verification test**:
  Start a backup targeting a test qube whose `qubes.Backup` writes 300 KiB to stderr and then exits with status 1 (e.g., before or after reading the first line). Observe that: (a) before fix, `qvm-backup` / `backup_do()` never terminates, `qrexec-client` in dom0 sits blocked in `write(2, ...)`, `self.tmpdir` accumulates ~1 GiB of `.enc` chunks in dom0 `/tmp`, and `admin.backup.Cancel` does not terminate the backup; (b) after draining `vmproc.stderr` concurrently into a bounded buffer of `MAX_STDERR_BYTES` (1024 bytes, discarding excess bytes), `backup_do()` immediately reports `Writing backup to VM <name> failed: ...` truncated to `<= 1024` bytes, cleans up `self.tmpdir`, and releases `api_admin_running_backups`.
- **Duplicate check (`history.tsv` and `ref/tracker/`)**:
  **New**. Searched `history.tsv` and `ref/tracker/` for `MAX_STDERR_BYTES`, `_monitor_process`, `proc_stderr`, and `qubes.Backup`. `ADV:36-LOW` / `03-gemini-hostile-review-qubes-manager.md` checked HTML entity filtering in `qubes-manager` dialogs, and `QubesOS/qubes-core-admin#1024` addressed hang on source-error/cancel with a *healthy* target VM — neither identifies the `stderr=subprocess.PIPE` deadlock in `backup_do()`/`_monitor_process()` or the missing `MAX_STDERR_BYTES` cap.
- **Presence in `r44`**:
  **Yes** — identical vulnerable code in `/srv/lanes/qubeswave/trees/r44/qubes-core-admin/qubes/backup.py:873-880, 926-935` and `_monitor_process` at `:790-808` (`MAX_STDERR_BYTES = 1024` is still unused at `:58`).
- **Cross-repo variant check (`qubesidx.py`)**:
  - `qubesidx.py similar r43:qubes-core-admin/qubes/backup.py:Backup.backup_do` and `qubesidx.py query --tree r43 "create_subprocess_exec stderr PIPE await proc.wait before reading proc.stderr deadlock"` plus full-tree grep for `stderr=subprocess.PIPE` and `.stderr.read(` across `r43`:
    - `qubes/vm/qubesvm.py:1912-1941` (`run_service_for_stdio`), `:1960-1980` (`run_for_stdio`), `:2149` (`start_daemon`), `qubes/vm/adminvm.py:355-381`, `qubes/utils.py:314-322` (`run_program`), `qubes/storage/zfs.py:316`, `qubes/storage/lvm.py:308,328,1010`, `qubes/storage/callback.py:338`, `qubes-core-qrexec/qrexec/client.py:94` (`call_async`): all use `await p.communicate()`, which drains stderr concurrently (no deadlock; note `run_service_for_stdio` has no byte cap if called on untrusted VMs, outside this chunk).
    - `qubes/backup.py:219-236` (`launch_scrypt`) + `:611,687`: `stderr=subprocess.PIPE` on local trusted dom0 `scrypt` only, not an untrusted VM.
    - `Backup.backup_do` + `_monitor_process` is the **only** production site in `r43` that spawns a guest-facing `run_service(..., stderr=subprocess.PIPE)` and awaits `proc.wait()` before reading `proc.stderr`.
- **Confidence**: **high** — verified directly in source across `qubes/backup.py`, `qubes/vm/qubesvm.py`, `libqrexec/remote.c`, and `libqrexec/ioall.c`, and confirmed the exact Python `asyncio` `StreamReader` + pipe deadlock behavior locally.

---

## LEAD Q43-D-0042-02 | qubes-core-admin/qubes/backup.py:958 | Malicious target VM can wedge dom0 backup past admin.backup.Cancel, pin ~1 GiB in dom0 /tmp, and leak resources on early exit

- **Trust boundary**: `USBVM / backup AppVM -> dom0` (`target_vm` running `qubes.Backup` -> `qrexec-client` -> `qubesd` `Backup.backup_do`).
- **Exact call chain**:
  1. `QubesAdminAPI.backup_execute` (`qubes-core-admin/qubes/api/admin.py:2003-2010`) registers `backup_task = asyncio.ensure_future(backup.backup_do())` in `self.app.api_admin_running_backups[self.arg]` and awaits it.
  2. `Backup.backup_do` (`qubes-core-admin/qubes/backup.py:879-893`) creates `os.pipe()`, launches `vmproc = await self.target_vm.run_service("qubes.Backup", stdin=read_fd, ...)`, closes `read_fd`, and calls `os.write(write_fd, ...)` outside any `try/finally`.
  3. `Backup.backup_do` (`:923-953`) creates `to_send = asyncio.Queue(10)`, spawns `send_task` (`SendWorker.run`, `:135-171`, which spawns `tar -cO ...` inheriting `stdout=self.backup_stdout`), `vmproc_task` (`_monitor_process`), and `inner_archive_task` (`_wrap_and_send_files`).
  4. User attempts to abort the stalled backup via `qvm-backup` Ctrl-C or Qube Manager Cancel -> `QubesAdminAPI.backup_cancel` (`qubes-core-admin/qubes/api/admin.py:2012-2028`), which calls `self.app.api_admin_running_backups[self.arg].cancel()`.
  5. `Backup.backup_do` (`:955-981`) handles cancellation/errors in `except:` and `finally:`.
- **Attacker-controlled input and vulnerable code**:
  The compromised `target_vm` controls whether and when `qubes.Backup` reads stdin, ignores EOF on stdin, or exits immediately after startup.

  `qubes-core-admin/qubes/backup.py:879-893`:
  ```python
            read_fd, write_fd = os.pipe()
            vmproc = await self.target_vm.run_service(
                "qubes.Backup",
                stdin=read_fd,
                stderr=subprocess.PIPE,
                stdout=subprocess.DEVNULL,
            )
            os.close(read_fd)
            os.write(
                write_fd,
                (
                    self.target_dir.replace("\r", "").replace("\n", "") + "\n"
                ).encode(),
            )
            backup_stdout = write_fd
  ```

  `qubes-core-admin/qubes/backup.py:955-981`:
  ```python
        try:
            try:
                await inner_archive_task
            except:
                await to_send.put(QUEUE_ERROR)
                # in fact we may be handling CancelledError, induced by
                # exception in send_task or vmproc_task (and propagated by
                # self._cancel_on_error call above); in such a case this
                # await will raise exception, covering CancelledError -
                # this is intended behaviour
                if vmproc_task:
                    await vmproc_task
                await send_task
                raise

            await send_task

        finally:
            if isinstance(backup_stdout, int):
                os.close(backup_stdout)
            else:
                backup_stdout.close()
            try:
                if vmproc_task:
                    await vmproc_task
            finally:
                shutil.rmtree(self.tmpdir)
  ```

- **What goes wrong**:
  1. **Stalled stdin / non-exiting target defeats `admin.backup.Cancel` (even after open PR `#1024`)**:
     - If a compromised `target_vm` stops reading stdin (e.g., reads the target path or nothing, then sleeps forever), `SendWorker.run()`'s child `tar -cO` (`:153-156`) blocks writing to `backup_stdout`, and `to_send` fills to its capacity of 10 × 100 MiB (~1 GiB of encrypted chunk files sitting in dom0's `/tmp` under `self.tmpdir`).
     - When the user cancels the backup (`admin.backup.Cancel` -> `backup_task.cancel()`), `CancelledError` interrupts `await inner_archive_task` (`:957`) and enters `except:` (`:958`), where **four sequential blocking points** keep `backup_do()` wedged indefinitely:
       - `await to_send.put(QUEUE_ERROR)` (`:959`): blocks forever because `to_send` is full and `send_task` is blocked in `tar -cO` (unlike an errored target, `send_task` has not raised, so even PR `#1024` commit 2's `_cancel_on_error(send_task, put_task)` never cancels the put);
       - `if vmproc_task: await vmproc_task` (`:965-966`): blocks forever because `vmproc`'s stdin is still open and `vmproc_task` is not cancelled;
       - `await send_task` (`:967`): blocks forever because `send_task` is never cancelled and its `tar -cO` child is stuck writing to the full pipe (nor does `SendWorker.run` terminate `final_proc` on cancellation);
       - `finally:` (`:973-981`): `os.close(backup_stdout)` closes only `qubesd`'s fd (the blocked `tar` child still holds a write-end reference if still alive), and `await vmproc_task` (`:979`) STILL waits forever without cancelling/terminating `vmproc` if the malicious `target_vm` ignores stdin EOF and refuses to exit.
     - Consequently, `shutil.rmtree(self.tmpdir)` (`:981`) never runs, pinning up to ~1 GiB (10 queued chunks + 1 in-flight chunk + copied `qubes.xml`) in dom0 `/tmp`, `self.app.api_admin_running_backups[self.arg]` (`admin.py:2004-2010`) stays permanently locked against re-running the profile, and dom0 processes (`qrexec-client`, `tar`, `scrypt`) remain stuck. (Only `qvm-backup`'s `SIGINT` handler sending a *second* `admin.backup.Cancel` while stuck in `except`/`finally`, or killing `target_vm`, can unwind it — and Qube Manager's UI disables/closes cancel after the first request.)
  2. **Early target exit before `try/finally` leaks `self.tmpdir` (`qubes.xml`), `write_fd`, and `vmproc` (`:887-892`)**:
     - Between `self.tmpdir = tempfile.mkdtemp()` (`:849`) and entering `try:` (`:955`), there is no `try/finally`. If a malicious `target_vm` exits immediately upon `qubes.Backup` launch so vchan closes and `qrexec-client` closes stdin before `:887`, `os.write(write_fd, ...)` raises raw `BrokenPipeError` (not caught or translated to `QubesException` — `qubesd` treats non-`QubesException` errors as internal server errors), immediately leaking `write_fd`, leaving `vmproc` unwaited, and leaving `self.tmpdir` (containing dom0's full `qubes.xml`) on disk until garbage collection runs `Backup.__del__`.
     - Note also a secondary issue in `SendWorker.run` (`:156-162`, outside chunk but triggered by `backup_do`): when a target VM exits early causing `tar` to die with `SIGPIPE` (`returncode == -13`), `SendWorker`'s `if retcode >= 2:` treats `-13` as success and deletes the chunk file rather than raising.
- **Preconditions under Qubes OS defaults & assumptions**:
  - Standard Qubes OS 4.3 backup to an untrusted `target_vm` (e.g., `sys-usb` or backup AppVM).
  - Cancellation via standard `admin.backup.Cancel` (Ctrl-C once in `qvm-backup` or Cancel in Qube Manager), or immediate exit of `qubes.Backup` on startup.
  - Verified locally in Python 3 `asyncio` that: (a) a single `task.cancel()` against a non-exiting `vmproc` remains stuck indefinitely in both stock `backup_do` and PR `#1024`'s version (`finally: await vmproc_task`); (b) a blocked `tar -cO` child keeps the `backup_stdout` pipe open even after the parent closes its `backup_stdout` fd; (c) an immediate child exit before `os.write(write_fd, ...)` raises unhandled `BrokenPipeError`.
- **Decisive observation for a verification test**:
  1. Target a test qube whose `qubes.Backup` sleeps indefinitely without reading stdin (and ignores EOF). Wait until `to_send` fills (~10 chunks in `self.tmpdir`), then invoke `admin.backup.Cancel` once. Observe that `backup_do()` stays hung indefinitely, `self.tmpdir` (~1 GiB) is not removed, and `admin.backup.Execute` for the same profile raises `BackupAlreadyRunningError`. After fixing cancellation to cancel `send_task` (terminating its `tar` child), close `backup_stdout`, and cancel/terminate `vmproc_task` (or bound its shutdown grace period) on cancellation, a single `admin.backup.Cancel` terminates `backup_do()` within seconds, removes `self.tmpdir`, and releases the profile lock.
  2. Target a test qube whose `qubes.Backup` exits immediately before `os.write(write_fd, ...)` runs; observe unhandled `BrokenPipeError` and leaked `write_fd`/`self.tmpdir` before fix vs clean `QubesException` and immediate cleanup after wrapping setup in `try/finally`.
- **Duplicate check (`history.tsv` and `ref/tracker/`)**:
  **Partial overlap with open PR `QubesOS/qubes-core-admin#1024` (`QubesOS/qubes-issues#9739`, `#6537`), with distinct unfixed adversarial residual + new leak**:
  - `#1024` fixes source-error/cancel hangs for a *healthy* target VM that exits on stdin EOF, and full-queue hangs when `send_task` raises an error.
  - The tracker proof `proofs/QubesOS__qubes-core-admin__backup-target-vm-hang/README.md` explicitly records as **Not covered**: *"A target that stays alive but stops reading its stdin, for example a stalled USB disk as in qubes-issues#6537. The backup can still wait for such a target."*
  - Neither `#1024` nor `history.tsv` covers: (a) the adversarial `target_vm -> dom0` DoS where a malicious target blocks `tar`/`send_task` and ignores EOF to survive `admin.backup.Cancel` even with `#1024` applied (pinning ~1 GiB in dom0 `/tmp` and holding the profile lock), or (b) the pre-`try` `os.write` `BrokenPipeError` resource/FD/`qubes.xml` leak at `:887-892`.
- **Presence in `r44`**:
  **Yes** — `/srv/lanes/qubeswave/trees/r44/qubes-core-admin/qubes/backup.py:870-885, 954-980` has the exact same pre-`try` `os.write` and `except`/`finally` hang code (`r44` only moves `_prepare_backup_header()` earlier and adds `.in-progress` rename for local dom0 file targets).
- **Cross-repo variant check (`qubesidx.py`)**:
  - `qubesidx.py similar r43:qubes-core-admin/qubes/backup.py:Backup.backup_do` and `qubesidx.py query --tree r43 "run_service subprocess.PIPE monitor process wait cancel queue put deadlock"`:
    - Checked `qubes/api/admin.py:1969-2028` (`backup_execute` / `backup_cancel`): `backup_cancel` relies completely on `backup_task.cancel()` unwinding `backup_do()`.
    - Checked `qubes/backup.py:135-171` (`SendWorker.run`): does not wrap `await final_proc.wait()` in `try/except: final_proc.terminate(); raise` (unlike `_monitor_process:799-803` and `_wrap_and_send_files:771-784`), so cancelling `send_task` also leaks a live `tar -cO` child holding `backup_stdout` unless handled.
    - Checked `qubes/backup.py:633-692` (`_split_and_send`) and `:694-795` (`_wrap_and_send_files`): both terminate their child subprocesses (`scrypt`, `tar_sparse`) in `except:` blocks; no equivalent `os.pipe` + manual `os.write` pattern exists elsewhere in `qubes-core-admin`.
- **Confidence**: **high** — verified directly in `r43` and `r44` source code and confirmed every hang/leak step in local Python `asyncio` tests.

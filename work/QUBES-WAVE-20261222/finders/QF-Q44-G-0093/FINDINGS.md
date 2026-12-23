# Security Audit Findings: Q44-G-0093

Chunk: `Q44-G-0093` (`r44`, class `G`, `qubes-core-admin/qubes/backup.py:824-1031`, 2 functions).

---

## LEAD Q44-G-0093-01 | qubes-core-admin/qubes/backup.py:879 | Unread stderr PIPE in Backup.backup_do lets untrusted target_vm deadlock qrexec-client and backup_do

### Trust boundary and call chain
- **Trust boundary:** `USBVM -> dom0` (`sys-usb -> dom0 qubesd`) or `guest -> dom0` (compromised backup target AppVM -> `dom0 qubesd`).
- **Call chain:**
  1. `QubesAdminAPI.backup_execute()` (`qubes-core-admin/qubes/api/admin.py:2519-2545`) registers `self.app.api_admin_running_backups[self.arg] = backup_task` and runs `Backup.backup_do()` inside `dom0` `qubesd`.
  2. `Backup.backup_do()` (`qubes-core-admin/qubes/backup.py:874-888`) creates an OS pipe and starts `qubes.Backup` on the untrusted `self.target_vm` with `stderr=subprocess.PIPE`:
     `self.target_vm.run_service("qubes.Backup", stdin=read_fd, stderr=subprocess.PIPE, stdout=subprocess.DEVNULL)` -> `QubesVM.run_service()` (`qubes-core-admin/qubes/vm/qubesvm.py:2316-2324`) spawns `qrexec-client -d <target_vm> ...`.
  3. `Backup.backup_do()` (`qubes-core-admin/qubes/backup.py:928-935`) monitors `vmproc` via `Backup._monitor_process()` (`qubes-core-admin/qubes/backup.py:793-809`), which awaits `proc.wait()` before ever reading `proc.stderr`.
  4. In `qrexec-client`, `qrexec_process_io()` (`qubes-core-qrexec/libqrexec/process_io.c:162-164`, `daemon/qrexec-daemon-common.c:479`) leaves client `fd 2` in **blocking** mode (`req.stderr_fd = -1`), and `handle_remote_data_v2()` (`qubes-core-qrexec/libqrexec/remote.c:109-120`) forwards `MSG_DATA_STDERR` from `target_vm` via blocking `write_all(2, buf, hdr.len)` (`qubes-core-qrexec/libqrexec/ioall.c:56-71`).

### Attacker control, vulnerable code, and failure mechanism
- **Attacker-controlled input:** A compromised `target_vm` (e.g., `sys-usb` or any AppVM chosen as backup destination) controls the `qubes.Backup` service's stderr stream (`MSG_DATA_STDERR`) sent back over qrexec to `dom0` `qrexec-client`.
- **Vulnerable code (`qubes-core-admin/qubes/backup.py:874-888`, `928-936`):**
```python
        if self.target_vm is not None:
            # Prepare the backup target (Qubes service call)
            # If APPVM, STDOUT is a PIPE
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
  (Called helper `_monitor_process` at `qubes-core-admin/qubes/backup.py:793-803` awaits `await proc.wait()` before calling `proc_stderr = await proc.stderr.read()`, leaving `MAX_STDERR_BYTES = 1024` at `backup.py:55` unused.)
- **What goes wrong:**
  1. `asyncio.create_subprocess_exec(..., stderr=subprocess.PIPE)` creates a `StreamReader` with default `limit = 65536`. In `asyncio.StreamReader.feed_data()`, once `len(self._buffer) > 2 * self._limit` (128 KiB) with no active reader, Python calls `self._transport.pause_reading()` and stops reading from the stderr pipe.
  2. When `target_vm` emits >= ~192 KiB to stderr (128 KiB `StreamReader` pause buffer + 64 KiB Linux pipe buffer) before exiting, `qrexec-client` enters a permanent blocking `write(2, ...)` inside `write_all()` (`libqrexec/remote.c:117`, `libqrexec/ioall.c:61`).
  3. Because `qrexec-client` is stuck in a local `dom0` pipe write syscall, it never returns to its `ppoll()` loop: it stops reading `stdin` (`read_fd`), never reads `MSG_DATA_EXIT_CODE` from vchan, and **never exits even after the guest process exits or `target_vm` is shut down/killed**.
  4. `qubesd` (`_monitor_process`) will never read `vmproc.stderr` until `vmproc` exits (`await proc.wait()`), completing a classic pipe-buffer deadlock.
  5. Downstream in `backup_do()` (`backup.py:922-981`), `SendWorker`'s `tar` blocks on `write_fd`, `inner_archive_task` fills `to_send = asyncio.Queue(10)` (pinning up to ~1.2 GiB of encrypted chunks + `qubes.xml` in `dom0` `/tmp` tmpfs inside `self.tmpdir`), and because `backup_do()` never cancels `send_task` or `vmproc_task` on `admin.backup.Cancel` (Lead `Q44-G-0093-02`), the backup remains wedged, `self.tmpdir` is never removed, and `app.api_admin_running_backups[profile]` (`qubes/api/admin.py:2545`) remains permanently locked (`BackupAlreadyRunningError`) until `qubesd` is restarted or `qrexec-client` is killed manually in `dom0`.

### Preconditions and unverified assumptions
- **Preconditions under Qubes OS defaults:** The user initiates a backup targeting a compromised qube (`sys-usb` or an AppVM), which is the standard Qubes OS backup workflow. No special configuration or non-default policy is required.
- **Unverified assumptions:** Exact byte threshold depends on the Linux default pipe capacity in dom0 (64 KiB on standard x86_64 kernels with 4 KiB pages, plus 128 KiB in Python's `asyncio.StreamReader` with default 64 KiB limit = ~192 KiB).

### Decisive verification observation
- Run a backup targeting a test qube whose `qubes.Backup` writes 256 KiB to stderr and immediately exits with code `1`, then shut down or destroy the test qube.
- Observe in dom0 that: (1) `qrexec-client` remains alive and blocked in `write(2, ...)` even after the target qube exits/is destroyed; (2) `admin.backup.Execute` does not return; (3) `self.tmpdir` in `/tmp` accumulates queued chunks without being cleaned up; and (4) sending `admin.backup.Cancel` once (or twice) fails to terminate `qrexec-client` or release `api_admin_running_backups[profile]`.

### Duplicate check
- Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`: **NEW**.
- Open PR `QubesOS/qubes-core-admin#1024` (for `QubesOS/qubes-issues#9739`, proof in `tracker/proofs/QubesOS__qubes-core-admin__1024/`) only changes `backup_do()` lines `955-967` to avoid waiting on `vmproc_task` before closing stdin and to wrap `to_send.put(QUEUE_ERROR)`; it does **not** drain or bound `vmproc.stderr` while `vmproc` is running.

### Comparison with `r43`
- **Present in `r43`:** Yes. `/srv/lanes/qubeswave/trees/r43/qubes-core-admin/qubes/backup.py:883` (`stderr=subprocess.PIPE`) and `r43:926-933` (`_monitor_process` awaiting `proc.wait()` before `proc.stderr.read()`) contain the exact same vulnerable code.

### Cross-repo variant check
- `qubesidx.py similar -k 10 r44:qubes-core-admin/qubes/backup.py:Backup.backup_do` returned backup methods (`Backup._wrap_and_send_files`, `Backup.get_files_to_backup`, `QubesAdminAPI.backup_execute`, `Backup.__init__`, `SendWorker.run`, `Backup._split_and_send`, `Backup._prepare_backup_header`, `qubes.Backup`).
- `qubesidx.py query --tree r44 -k 10 "subprocess PIPE wait before stderr read deadlock qrexec run_service"` + grep for `stderr=subprocess.PIPE` checked:
  - `qubes-core-admin/qubes/vm/qubesvm.py:2327-2356` (`run_service_for_stdio`), `2375-2395` (`run_for_stdio`), `2561-2586` (`start_daemon`, called by `start_qrexec_daemon:2630`): all call `await p.communicate()`, which drains stderr concurrently (no pipe-fill deadlock, though unbounded memory on `communicate()` is a separate concern outside this chunk).
  - `qubes-core-admin/qubes/storage/callback.py:327-330`, `lvm.py:301-329`, `zfs.py:308-317`, `qubes-core-qrexec/qrexec/client.py:76-77`: all call `communicate()`.
  - `qubes-app-linux-split-gpg2/splitgpg2/__init__.py:339-347`: spawns local `gpg` exporter/importer with `stderr=subprocess.PIPE` in a `with` block without draining `stderr` before context-manager `wait()`; operates only on the vault's own keyring (no untrusted peer input), so not a cross-boundary variant.
  - `qubes-core-admin/qubes/backup.py:216` (`launch_scrypt`) reads prompts from `scrypt.stderr` and later awaits `scrypt.wait()` before `scrypt.stderr.read()` (`601`, `676`), but `scrypt` is a trusted local dom0 binary with short error output, not an untrusted guest.

### Confidence
- **High.** Every step is confirmed directly in source: blocking fd 2 in `libqrexec/process_io.c:162-164` and `daemon/qrexec-daemon-common.c:479`, blocking `write_all(2, ...)` in `libqrexec/remote.c:117` and `libqrexec/ioall.c:56-71`, `StreamReader.feed_data()` calling `pause_reading()` at `2 * 65536` bytes in Python stdlib, and `backup.py:879` + `backup.py:795-802` waiting for `proc.wait()` prior to reading `proc.stderr`.

---

## LEAD Q44-G-0093-02 | qubes-core-admin/qubes/backup.py:954 | Backup.backup_do error and cancel paths deadlock against stalled/failing target_vm, pinning dom0 /tmp and locking backup profile

### Trust boundary and call chain
- **Trust boundary:** `USBVM -> dom0` (`sys-usb -> dom0 qubesd`) or `guest -> dom0` (compromised backup target AppVM -> `dom0 qubesd`).
- **Call chain:**
  1. `QubesAdminAPI.backup_execute()` (`qubes-core-admin/qubes/api/admin.py:2519-2545`) stores `backup_task = asyncio.ensure_future(backup.backup_do())` in `self.app.api_admin_running_backups[self.arg]` and clears it only in `finally:` (`admin.py:2545`) after `backup_do()` returns/raises.
  2. `QubesAdminAPI.backup_cancel()` (`qubes-core-admin/qubes/api/admin.py:2549-2569`, invoked by `qvm-backup` on `SIGINT` or Qube Manager Cancel) calls `self.app.api_admin_running_backups[self.arg].cancel()`.
  3. `Backup.backup_do()` (`qubes-core-admin/qubes/backup.py:922-981`) coordinates `to_send = asyncio.Queue(10)`, `send_task = SendWorker(to_send, self.tmpdir, backup_stdout).run()`, `vmproc_task = self._monitor_process(vmproc, ...)`, and `inner_archive_task = self._wrap_and_send_files(...)`.

### Attacker control, vulnerable code, and failure mechanism
- **Attacker-controlled input:** A compromised `target_vm` (e.g., `sys-usb` or an untrusted AppVM receiving `qubes.Backup`) fully controls whether and when its `qubes.Backup` process reads stdin, reacts to stdin EOF, or exits (and its exit code).
- **Vulnerable code (`qubes-core-admin/qubes/backup.py:922-981`):**
```python
        # Setup worker to send encrypted data chunks to the backup_target
        to_send = asyncio.Queue(10)
        send_proc = SendWorker(to_send, self.tmpdir, backup_stdout)
        send_task = asyncio.ensure_future(send_proc.run())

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
        ...
        inner_archive_task = asyncio.ensure_future(
            self._wrap_and_send_files(
                itertools.chain([qubes_xml_info], files_to_backup.values()),
                to_send,
            )
        )
        asyncio.ensure_future(
            self._cancel_on_error(send_task, inner_archive_task)
        )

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
- **What goes wrong (three interlocking defects in `backup.py:954-981`):**
  1. **Full-queue deadlock on `target_vm` error (`backup.py:958`):** `target_vm` pauses reading stdin until `to_send = asyncio.Queue(10)` is full (up to 10 queued 100 MiB chunks + 2 in-flight chunks = ~1.2 GiB in `self.tmpdir` on dom0 `/tmp` tmpfs) and then exits non-zero. `vmproc_task` fails -> `_cancel_on_error` cancels `send_task` -> `_cancel_on_error` cancels `inner_archive_task`. `backup_do()` enters `except:` (`957`) and executes `await to_send.put(QUEUE_ERROR)` (`958`), which blocks forever because `to_send` is full and `send_task` is already cancelled.
  2. **Awaiting `vmproc_task` before closing `backup_stdout` (`backup.py:964-965` vs `973`):** On any `inner_archive_task` error or `admin.backup.Cancel`, lines `964-965` await `vmproc_task` before `finally:` closes `backup_stdout` (`write_fd`) at line `973`, so `qrexec-client` never receives stdin EOF and even an honest `target_vm` hangs indefinitely.
  3. **Uncancellable hang against a stalled or EOF-ignoring `target_vm` (`backup.py:957-980`, plus `969` — NOT fixed even by open PR `QubesOS/qubes-core-admin#1024`):** When a compromised `target_vm` stops reading stdin and never exits (ignoring EOF), `SendWorker`'s `tar` subprocess blocks writing to `write_fd` (holding a duplicated write-end FD) and `inner_archive_task` fills `self.tmpdir` with up to ~1.2 GiB in dom0 `/tmp` tmpfs. When the user cancels via `admin.backup.Cancel` (`backup_task.cancel()`):
     - First cancel injects `CancelledError` at `await inner_archive_task` (`956`), which is caught by bare `except:` (`957`). Neither `send_task` nor `vmproc_task` is cancelled. Execution hangs permanently at `await to_send.put(QUEUE_ERROR)` (`958`) (or, if `to_send` is not full, at `await vmproc_task` `965`, and even with PR `#1024`'s patch applied, at `await send_task` `966` because `SendWorker`'s `tar` is still blocked on the stalled pipe!).
     - Even a second `admin.backup.Cancel` jumps into `finally:` (`971-980`). `os.close(backup_stdout)` (`973`) closes only `qubesd`'s copy of `write_fd` while `SendWorker`'s uncancelled `tar` still holds `write_fd` open; more fundamentally, `finally:` runs `if vmproc_task: await vmproc_task` (`977-978`) **without cancelling `vmproc_task` or terminating `vmproc`**. Because `target_vm` ignores EOF (and `tar` holds `write_fd` open), `await vmproc_task` blocks forever.
     - Cancellation at line `969` (`await send_task`, outside the inner `try/except`) likewise leaves `SendWorker`'s `tar` child alive (`SendWorker.run` at `backup.py:128-164` does not terminate `final_proc` on `CancelledError`) and blocks forever at `finally:` line `978` (`await vmproc_task`).
  - **Cross-boundary impact:** Until `qubesd` is restarted (or the user manually kills `qrexec-client` and `tar` in dom0 / sends three repeated `admin.backup.Cancel` calls), `shutil.rmtree(self.tmpdir)` (`980`) never runs — pinning up to ~1.2 GiB of encrypted chunks + `qubes.xml` in dom0's RAM-backed `/tmp` tmpfs — and `del self.app.api_admin_running_backups[self.arg]` (`qubes/api/admin.py:2545`) never runs, permanently blocking subsequent backups under that profile with `BackupAlreadyRunningError`.

### Preconditions and unverified assumptions
- **Preconditions under Qubes OS defaults:** User runs `qvm-backup` (or Qube Manager backup) targeting an untrusted `target_vm` (`sys-usb` or an AppVM). No non-default settings are needed.
- **Unverified assumptions:** Total `/tmp` tmpfs footprint depends on backed-up VM size (up to `12 * 100 MiB = ~1.2 GiB` when backing up >= 1.2 GiB of compressed data; even a small backup still permanently locks `api_admin_running_backups[profile]` and leaks `self.tmpdir` containing `qubes.xml`).

### Decisive verification observation
- Run a backup to a test `target_vm` whose `qubes.Backup` never reads stdin and never exits (ignoring EOF), wait until `to_send` fills (or `SendWorker`'s `tar` blocks), then invoke `admin.backup.Cancel` (once, then a second time).
- Observe in dom0 that: (1) `admin.backup.Execute` does not exit after the first or second `admin.backup.Cancel`; (2) `self.tmpdir` in `/tmp` (holding queued chunks and `qubes.xml`) is not deleted; (3) `qrexec-client` and `tar` remain alive; and (4) starting another backup with the same profile fails with `BackupAlreadyRunningError`. Verify the same against `QubesOS/qubes-core-admin#1024`'s patched `backup.py` to confirm sub-defect (3) remains unfixed.

### Duplicate check
- Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - **Sub-defects (1) and (2): ALREADY REPORTED** in `QubesOS/qubes-issues#9739` and addressed by open (unmerged) PR `QubesOS/qubes-core-admin#1024` (`tracker/proofs/QubesOS__qubes-core-admin__1024/0001-...patch` and `0002-...patch`). Still present unfixed in both `r44` and `r43`.
  - **Sub-defect (3) (uncancellable hang against a stalled/EOF-ignoring `target_vm` in `except:`, line `969`, and `finally:`): NEW.** PR `#1024` still leaves `send_task`, `SendWorker`'s `tar`, and `vmproc_task` uncancelled on `admin.backup.Cancel` (its unit test `test_032_target_vm_cancel` only tested an honest `cat` target that drains stdin and exits on EOF).

### Comparison with `r43`
- **Present in `r43`:** Yes. `/srv/lanes/qubeswave/trees/r43/qubes-core-admin/qubes/backup.py:920-982` contains the exact same task/queue/`finally:` logic (lines `959`, `965`, `978`, `981`).

### Cross-repo variant check
- `qubesidx.py similar -k 10 r44:qubes-core-admin/qubes/backup.py:Backup.backup_do` checked `Backup._wrap_and_send_files` (properly terminates `tar_sparse` in `except:` and runs `cleanup_func` in `finally:`), `Backup._split_and_send` (properly terminates `scrypt` in `except:`), and `SendWorker.run` (`qubes/backup.py:128-164` — sibling defect outside this chunk: does NOT terminate `final_proc` (`tar`) when `send_task` is cancelled, leaving `tar` holding `write_fd` open!).
- `qubesidx.py query --tree r44 -k 10 "asyncio Queue put error cancel subprocess wait finally hang"` checked:
  - `qubes-core-admin/qubes/backup.py:790-808` (`Backup._monitor_process`): properly calls `proc.terminate()` on `except:` (which works ONLY if `vmproc_task` is actually cancelled, which `backup_do()` never does!).
  - `qubes-core-admin/qubes/backup.py:810-823` (`Backup._cancel_on_error`): only propagates cancellation upstream (`vmproc_task -> send_task -> inner_archive_task`), never downstream (`inner_archive_task` / `backup_do` cancel -> `send_task` -> `vmproc_task`).
  - `qubes-core-admin/qubes/api/__init__.py:314-317` (`AbstractQubesAPI.cancel`): only cancels when `self.cancellable` is `True` (not set on `backup_execute`).
  - `qubes-core-admin/qubes/vm/qubesvm.py:2375-2395` (`run_for_stdio`), `qubes-core-qrexec/qrexec/client.py:57-80` (`call_async`), `qubes-core-admin/qubes/storage/zfs.py:90-105` (`retry_async`): do not use bounded-queue producer/consumer `finally: await proc` patterns.

### Confidence
- **High.** All three deadlock paths (including why PR `#1024` still hangs on a stalled/EOF-ignoring `target_vm`) are verified directly line-by-line in `qubes/backup.py:922-981`, `SendWorker.run` (`qubes/backup.py:128-164`), `qubes/api/admin.py:2539-2569`, and PR `#1024`'s patches.

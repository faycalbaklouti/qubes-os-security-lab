# Security Audit Findings: Q44-G-0092 (`qubes-core-admin/qubes/backup.py:1-823`)

## LEAD Q44-G-0092-01 | qubes-core-admin/qubes/backup.py:790 | Backup._monitor_process deadlocks on target VM stderr >=192 KiB and ignores MAX_STDERR_BYTES

- **Trust boundary & call chain:** `target_vm (AppVM / sys-usb) -> dom0 (qubesd)`.
  1. `QubesAdminAPI.backup_execute` (`qubes-core-admin/qubes/api/admin.py:2511-2545`) registers `self.app.api_admin_running_backups[self.arg] = backup_task` and calls `backup.backup_do()`.
  2. `Backup.backup_do` (`qubes-core-admin/qubes/backup.py:876-881`) launches `vmproc = await self.target_vm.run_service("qubes.Backup", stdin=read_fd, stderr=subprocess.PIPE, stdout=subprocess.DEVNULL)`, which spawns `qrexec-client` in dom0 connected to `qubes.Backup` inside the untrusted `target_vm`.
  3. `Backup.backup_do` (`qubes-core-admin/qubes/backup.py:929-934`) schedules `vmproc_task = asyncio.ensure_future(self._monitor_process(vmproc, ...))` and awaits `vmproc_task` in `finally:` (`backup.py:975-977`) before removing `self.tmpdir` (`backup.py:979`).
  4. `Backup._monitor_process` (`qubes-core-admin/qubes/backup.py:790-808`) waits for `proc.wait()` before reading `proc.stderr`, while dom0 `qrexec-client` synchronously writes `MSG_DATA_STDERR` to fd 2 via blocking `write_all(2, buf, hdr.len)` (`qubes-core-qrexec/libqrexec/remote.c:110-124`).

- **Attacker control, vulnerable code, and failure mode:**
  The untrusted backup destination VM (such as `sys-usb` or an AppVM storing encrypted backups) fully controls the `qubes.Backup` service's stderr byte stream and exit status.

  ```python
  # qubes-core-admin/qubes/backup.py:57-58
  # Maximum size of error message get from process stderr (including VM process)
  MAX_STDERR_BYTES = 1024

  # qubes-core-admin/qubes/backup.py:790-808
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

  Two defects combine here:
  1. **Permanent pipe deadlock:** `Backup._monitor_process` calls `await proc.wait()` without draining `proc.stderr` concurrently. CPython's `asyncio.StreamReader.feed_data()` pauses reading on `stderr_transport` once `len(self._buffer) > 2 * self._limit` (128 KiB with the default 64 KiB limit). After another 64 KiB fills the kernel pipe buffer (~192 KiB total), `qrexec-client` in dom0 blocks permanently inside `write_all(2, buf, hdr.len)` (`qubes-core-qrexec/libqrexec/remote.c:120`). Because `qrexec-client`'s `qrexec_process_io` loop (`qubes-core-qrexec/libqrexec/process_io.c`) is single-threaded, blocking on stderr freezes `qrexec-client`: it stops reading `MSG_DATA_EXIT_CODE` from vchan (never exiting even if `qubes.Backup` exits) and stops draining `stdin` (`backup_stdout`), stalling `SendWorker` and filling the `to_send` queue (`asyncio.Queue(10)` at `backup.py:922`) with up to 10 x 100 MB queued chunks plus active chunks (~1.2 GB in dom0 `/tmp`). Even when `backup_do` fails locally or tries to shut down by closing `backup_stdout` in `finally:` (`backup.py:971-977`) — including with open PR `#1024` applied — closing `qrexec-client`'s stdin does not unblock `write_all(2, ...)`, so `await vmproc_task` hangs indefinitely, leaking `self.tmpdir` (~1.2 GB in dom0 `/tmp`) and leaving `self.app.api_admin_running_backups[profile]` permanently locked (`BackupAlreadyRunningError` for all subsequent runs of that profile).
  2. **Unused `MAX_STDERR_BYTES` cap:** `MAX_STDERR_BYTES = 1024` (`backup.py:58`) is never referenced anywhere in `qubes/backup.py`. If the untrusted target VM writes just under the deadlock threshold (e.g., 128-190 KiB) to stderr and exits non-zero, `await proc.stderr.read()` (`backup.py:800`) reads the entire buffer, filters it character by character in `qubesd`'s event loop, and returns the oversized untrusted error message inside `QubesException` over the Admin API.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  Occurs under default Qubes OS backup-to-VM usage whenever the user runs a backup targeting an untrusted qube (e.g., `sys-usb` or an AppVM), which is the standard Qubes backup trust model. Exact pipe deadlock threshold (~192 KiB: 128 KiB `StreamReader` high-water mark + 64 KiB default Linux `PIPE_BUF`/pipe capacity) assumes default Linux pipe capacity and default `asyncio.create_subprocess_exec` `limit=65536`; both should be confirmed on live dom0.

- **Decisive verification observation:**
  Run `admin.backup.Execute` (or `Backup.backup_do`) targeting a test qube whose `qubes.Backup` writes 256 KiB to stderr and then exits 1. Before a fix, `qrexec-client` remains alive blocked in `write(2, ...)`, `backup_do` never returns (even past timeout or after closing `backup_stdout`), `self.tmpdir` remains in `/tmp`, and a second `admin.backup.Execute` for the same profile fails with `BackupAlreadyRunningError`; for a 10 KiB stderr + exit 1 test, the returned `QubesException` message exceeds `MAX_STDERR_BYTES` (1024 bytes). After draining stderr concurrently with a `MAX_STDERR_BYTES` cap (reading and discarding excess bytes or capping before/during `wait()`), `backup_do` fails promptly, cleans up `self.tmpdir`, releases the profile lock, and truncates the error message to at most 1024 bytes.

- **Duplicate check:** **New.** Not listed in `/srv/lanes/qubeswave/history.tsv` or `/srv/lanes/qubeswave/ref/tracker/`. Open PR `QubesOS/qubes-core-admin#1024` (`ref/tracker/work/GITHUB-SNAPSHOT/QubesOS__qubes-core-admin__1024.diff`) only patches `backup_do:955-968` and does not touch `_monitor_process` or `MAX_STDERR_BYTES`; `ref/tracker/verification/verified-patches/frontiers/03-gemini-hostile-review-qubes-manager.md:45` only discusses ASCII/HTML filtering of `_monitor_process` output.

- **Other tree (`r43`):** Same vulnerable code in `r43` (`qubes-core-admin/qubes/backup.py:59, 798-816`).

- **Cross-repo variant check:**
  - `qubesidx.py similar r44:Backup._monitor_process -k 8`: checked `qubes-core-admin/qubes/utils.py:run_program` (uses `p.communicate()`, safe from pipe deadlock), `qubes-core-admin/qubes/vm/qubesvm.py:QubesVM.run_for_stdio` (uses `p.communicate()`, no deadlock, though unbounded stdout/stderr memory), `qubes-core-admin/qubes/storage/callback.py:CallbackPool._process_signals` (no subprocess wait), `qubes-core-admin/qubes/backup.py:SendWorker.run` (tracked in `LEAD Q44-G-0092-03`).
  - `qubesidx.py query --tree r44 -k 8 "wait subprocess before reading stderr pipe deadlock unbounded stderr read"` and grep for `stderr.read` across `r44`: `qubes/backup.py:604` and `680` call `await scrypt.stderr.read()` after `scrypt.wait()`, but those run local dom0 `scrypt` (not untrusted VM output); `qubes/vm/qubesvm.py:run_service_for_stdio` (`2349`) and `run_for_stdio` (`2388`) use `await p.communicate()` (drains concurrently, though without a byte cap — relevant to `passphrase_vm` in `LEAD Q44-G-0092-04`). No other non-test `wait()`-before-`stderr.read()` on untrusted VM output in `r44`.

- **Confidence:** **high** — every link in the chain (`StreamReader.feed_data()` pausing at `2 * limit`, `qrexec-client` calling blocking `write_all(2, ...)` in `remote.c:120`, and `_monitor_process` waiting for `proc.wait()` before `proc.stderr.read()`) is directly verified in the source code and affects default Qubes backup-to-VM workflows.

---

## LEAD Q44-G-0092-02 | qubes-core-admin/qubes/backup.py:481 | Backup.get_backup_summary bypasses admin.backup.Info domain filter and leaks hidden qubes

- **Trust boundary & call chain:** `scoped Admin API client / limited GuiVM -> dom0 (qubesd)`.
  1. A non-dom0 qube granted `admin.backup.Info` on `@adminvm` (e.g., `sys-gui` configured with `admin-global-permissions: ro`, which includes `admin.backup.Info *` via `include/admin-global-ro`) calls `admin.backup.Info+<profile>` on `dom0`.
  2. `QubesAdminAPI.backup_info` (`qubes-core-admin/qubes/api/admin.py:2573-2589`) runs `domains = self.fire_event_for_filter(self.app.domains)`, which invokes `AdminExtension.admin_vm_list` (`qubes-core-admin/qubes/ext/admin.py:127-146`, explicitly registered for `"admin-permission:admin.backup.Info"`) to restrict `domains` to VMs allowed by `admin.vm.List`.
  3. `backup_info` then calls `backup = await self._load_backup_profile(self.arg, skip_passphrase=True)` (`api/admin.py:2586`, which builds `Backup` using unfiltered `self.app.domains` at `api/admin.py:2470-2501` and `backup.py:384-394`) and returns `backup.get_backup_summary(filtered_domains=domains)` (`api/admin.py:2588`).

- **Attacker control, vulnerable code, and failure mode:**
  A compromised restricted Admin API caller (such as a limited GuiVM with `admin-global-permissions: ro`) selects any existing backup profile name (e.g., `qubes-backup`) and invokes `admin.backup.Info+<profile>`.

  ```python
  # qubes-core-admin/qubes/backup.py:499-574 (excerpt)
          files_to_backup = self._files_to_backup

          for qid, vm_info in files_to_backup.items():
              summary_line = ""
              fmt = "{{0:>{0}}} |".format(fields_to_display[0]["width"] + 1)
              summary_line += fmt.format(vm_info.vm.name)

              fmt = "{{0:>{0}}} |".format(fields_to_display[1]["width"] + 1)
              if qid == 0:
                  summary_line += fmt.format("User home")
              elif isinstance(vm_info.vm, qubes.vm.templatevm.TemplateVM):
                  summary_line += fmt.format("Template VM")
              else:
                  summary_line += fmt.format(
                      "VM" + (" + Sys" if vm_info.vm.updateable else "")
                  )

              vm_size = vm_info.size

              fmt = "{{0:>{0}}} |".format(fields_to_display[2]["width"] + 1)
              summary_line += fmt.format(size_to_human(vm_size))

              if qid != 0 and vm_info.vm.is_running():
                  if [
                      volume
                      for volume in vm_info.vm.volumes.values()
                      if volume.snapshots_disabled
                  ]:
                      summary_line += (
                          " <-- The VM is running and private volume snapshots "
                          "are disabled. Backup will fail!"
                      )
                  else:
                      summary_line += (
                          " <-- The VM is running, backup will "
                          "contain its state from before its start!"
                      )

              summary += summary_line + "\n"
          ...
          summary += fmt.format(size_to_human(self.total_backup_bytes))
          ...
          vms_not_for_backup = [
              vm.name for vm in filtered_domains if vm not in self.vms_for_backup
          ]
          summary += (
              "VMs not selected for backup:\n - "
              + "\n - ".join(sorted(vms_not_for_backup))
              + "\n"
          )
          return summary
  ```

  `Backup.get_backup_summary` only applies `filtered_domains` to the trailing `vms_not_for_backup` list (`backup.py:566-568`). It never checks `vm_info.vm in filtered_domains` in the `files_to_backup` table loop (`backup.py:501-546`) and never recomputes `total_backup_bytes` (`backup.py:554`) over only authorized domains. Every qube selected by the backup profile — even qubes outside `filtered_domains` that `admin.vm.List` hides from the caller (e.g., `vault`, `sys-net`, `dom0`) — has its name, VM type/updateability, exact disk usage size, live running state (`is_running()`), and snapshot state disclosed in the returned summary, along with the unfiltered total backup size.
  (Related note outside this chunk: `AdminExtension.admin_vm_list` at `qubes/ext/admin.py:142` checks `self.policy_allows(vm, "admin.vm.List", "+" + arg, dest_vm.name)`, forwarding the backup profile name `arg` as the argument to `admin.vm.List`; standard `admin-local-ro` rules match `*`, while `+`-only rules would drop `filtered_domains` completely yet `get_backup_summary` would still leak all profiled VMs.)

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  Requires an opt-in non-dom0 qube granted `admin.backup.Info` on `dom0` with a restricted `admin.vm.List` scope (for example, `sys-gui` with `admin-global-permissions: ro`, matching tracker Advisory 89's opt-in setup; default `sys-gui` pillar grants `admin-global-permissions: rwx`), plus at least one backup profile in `/etc/qubes/backup/*.conf` whose `include` covers qubes outside the caller's scope (e.g., `include: null` backing up all `include_in_backups=True` qubes).

- **Decisive verification observation:**
  From a non-dom0 qube allowed `admin.backup.Info * <caller> @adminvm allow` and allowed `admin.vm.List` only for one VM (`work`, denied for `vault`), invoke `admin.backup.Info+<profile>` for a profile that includes `work` and `vault` (with `vault` running). Before a fix, `admin.vm.List` omits `vault`, yet `admin.backup.Info` returns a table row showing `vault`, its VM type, its disk usage size, and `"<-- The VM is running..."`, plus a total including `vault`'s size. After filtering `files_to_backup` and total size by `filtered_domains` (or passing `filtered_domains` into `_load_backup_profile`/`Backup`), `vault` and its size/running status are omitted.

- **Duplicate check:** **New.** Not reported in `/srv/lanes/qubeswave/history.tsv` or `/srv/lanes/qubeswave/ref/tracker/`. In fact, `ref/tracker/docs/audits/dom0-core-and-xen-notes-2026-12-13.md:73` mistakenly listed `admin.backup.Info` under "Checked and found clean" ("filtered per qube by the admin extension"), and Advisory 89 (`89-LOW-OPTIN-limited-gui-domain-sees-names-and-activity-of-other-qubes.md`) reported only `admin.pool.volume.List` and `admin.vm.Stats`.

- **Other tree (`r43`):** Same vulnerable code in `r43` (`qubes-core-admin/qubes/backup.py:488-581`).

- **Cross-repo variant check:**
  - `qubesidx.py similar r44:Backup.get_backup_summary -k 8`: checked `qubes-core-admin/qubes/api/admin.py:QubesAdminAPI.vm_list` (`144-164`, properly iterates only `domains` returned by `fire_event_for_filter`) and `qubes-core-admin/qubes/api/admin.py:QubesAdminAPI.backup_info` (`2572-2588`, passes `filtered_domains=domains` into `get_backup_summary`).
  - `qubesidx.py query --tree r44 -k 8 "get_backup_summary filtered_domains admin-permission filter bypass list domains"` and grep for `fire_event_for_filter` across `r44`: all other `fire_event_for_filter` callers in `qubes/api/admin.py` directly consume the filtered sequence (except `admin.pool.volume.List` at `admin.py:1087`, which lacks a handler in `ext/admin.py` — already documented in Advisory 89). `Backup.get_backup_summary` is the only consumer that ignores its `filtered_domains` parameter on its primary output list.

- **Confidence:** **high** — unambiguous omission directly visible at `backup.py:499-568` contradicting the explicit `admin-permission:admin.backup.Info` handler in `ext/admin.py:129` and `filtered_domains` parameter passed by `api/admin.py:2588`.

---

## LEAD Q44-G-0092-03 | qubes-core-admin/qubes/backup.py:128 | SendWorker.run ignores signal-terminated tar (retcode < 0) and leaks running tar on cancellation

- **Trust boundary & call chain:** `target_vm (AppVM / sys-usb) -> dom0 (qubesd)`.
  1. `QubesAdminAPI.backup_execute` (`qubes/api/admin.py:2511-2545`) calls `Backup.backup_do()` (`qubes/backup.py:825-992`).
  2. `Backup.backup_do` (`backup.py:875-888, 923-924`) connects `backup_stdout` to the stdin pipe of `vmproc` (`qrexec-client` -> `qubes.Backup` in `target_vm`) and launches `send_task = asyncio.ensure_future(SendWorker(to_send, self.tmpdir, backup_stdout).run())`.
  3. When `vmproc_task` raises, `Backup._cancel_on_error(vmproc_task, send_task)` (`backup.py:810-823, 935`) cancels `send_task`.

- **Attacker control, vulnerable code, and failure mode:**
  The untrusted `target_vm` running `qubes.Backup` controls when stdin is closed and what exit code `qubes.Backup` returns.

  ```python
  # qubes-core-admin/qubes/backup.py:140-163
              tar_final_cmd = [
                  "tar",
                  "-cO",
                  "--posix",
                  "-C",
                  self.base_dir,
                  filename,
              ]
              final_proc = await asyncio.create_subprocess_exec(
                  *tar_final_cmd, stdout=self.backup_stdout
              )
              retcode = await final_proc.wait()
              if retcode >= 2:
                  # handle only exit code 2 (tar fatal error) or
                  # greater (call failed?)
                  raise qubes.exc.QubesException(
                      "ERROR: Failed to write the backup, out of disk space? "
                      "Check console output or ~/.xsession-errors for details."
                  )

              # Delete the file as we don't need it anymore
              self.log.debug("Removing file {}".format(filename))
              os.remove(os.path.join(self.base_dir, filename))
  ```

  Two defects affect error handling and cancellation:
  1. **Signal termination (`retcode < 0`) silently treated as success:** In Python `asyncio.subprocess`, a child killed by signal `N` returns `-N`. When `target_vm`'s `qubes.Backup` closes its stdin early and exits 0 (maliciously, or via a custom command in `target_dir` that exits 0 without consuming all stdin), `qrexec-client` closes the pipe read end and exits 0, so `_monitor_process` raises no error. Each `tar` spawned by `SendWorker.run` receives `SIGPIPE` (`retcode == -13`), which does not satisfy `retcode >= 2` (same for `SIGKILL` `-9` under dom0 OOM or `SIGTERM` `-15`). `SendWorker.run` silently ignores the failure, deletes each chunk (`os.remove`), drains the queue until `QUEUE_FINISHED`, and `backup_do` completes with exit 0 and updates `vm.backup_timestamp` on every VM (`backup.py:987-991`), falsely reporting backup success while data was dropped.
  2. **Orphaned `tar` subprocess on cancellation:** `await final_proc.wait()` (`backup.py:151`) has no `try/except` block terminating `final_proc` on `CancelledError`. When `target_vm` fails (non-zero exit) and `_cancel_on_error(vmproc_task, send_task)` cancels `send_task` while `tar` is running, `SendWorker.run` aborts without terminating `final_proc`, leaving `tar` running in dom0 while `backup_do`'s `finally:` runs `shutil.rmtree(self.tmpdir)` (`backup.py:979`).

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  Occurs under default Qubes backup-to-VM usage whenever `target_vm`'s `qubes.Backup` closes stdin early and exits 0 (or exits non-zero while `SendWorker.run` is mid-`tar`), or if dom0 `tar` is killed by a signal. Note that a compromised `target_vm` can already silently discard backup data by reading stdin to `/dev/null` and exiting 0, so the cross-boundary security impact is mainly the orphaned `tar` / `rmtree` cleanup hazard on target failure plus silent integrity/false-success failure on premature pipe closure or signal kill.

- **Decisive verification observation:**
  1. Run `Backup.backup_do` targeting a `qubes.Backup` stub that reads the target directory line, closes stdin, and exits 0. Before a fix, `tar` returns `-13`, `SendWorker.run` does not raise, `backup_do` succeeds, and `vm.backup_timestamp` is updated even though no backup archive data was transmitted. After checking `retcode < 0 or retcode >= 2` (or `retcode != 0`), `SendWorker.run` raises `QubesException` and `backup_timestamp` is not updated.
  2. Cancel `send_task` while `final_proc` (`tar`) is blocked writing to a full pipe. Before a fix, the `tar` child remains alive after `SendWorker.run` exits; after adding `try/except` terminating and awaiting `final_proc`, no `tar` process lingers.

- **Duplicate check:** **Partially observed in tracker, not reported or fixed upstream.** The proof script `ref/tracker/proofs/QubesOS__qubes-core-admin__1024/scripts/sender-return-codes.py` and output `sender-return-codes.txt` independently demonstrated `pipe without a reader: tar return code -13` -> `SendWorker on pipe: goes on to the next queue item (retcode < 2)`, but open PR `QubesOS/qubes-core-admin#1024` (`ref/tracker/work/GITHUB-SNAPSHOT/QubesOS__qubes-core-admin__1024.diff`) did **not** patch `SendWorker.run` (`backup.py:151-152`) and no separate issue or PR was filed for it.

- **Other tree (`r43`):** Same vulnerable code in `r43` (`qubes-core-admin/qubes/backup.py:135-171`).

- **Cross-repo variant check:**
  - `qubesidx.py similar r44:SendWorker.run -k 8`: checked `Backup._wrap_and_send_files` (`backup.py:779`, uses `if tar_sparse.returncode:` which properly catches negative return codes, and terminates `tar_sparse` in `except:` at `766`), `Backup._split_and_send` (`backup.py:674`, uses `if scrypt.returncode:`), and `Backup._monitor_process` (`backup.py:798`, uses `if proc.returncode:` and terminates `proc` on exception at `795`).
  - `qubesidx.py query --tree r44 -k 8 "subprocess wait check returncode >= 2 negative signal SIGPIPE ignored"` and grep for `ret(urn)?code\s*>` across `r44`: `qubes-core-admin/qubes/backup.py:152` is the sole site in `r44` using `retcode >= 2`.

- **Confidence:** **medium** — the bug (`retcode >= 2` ignoring `-13` and missing `final_proc.terminate()` on cancel) is 100% certain and corroborated by `sender-return-codes.txt`, rated medium as a cross-boundary security lead because a malicious `target_vm` could already fake success by draining stdin to `/dev/null`.

---

## LEAD Q44-G-0092-04 | qubes-core-admin/qubes/backup.py:199 | launch_scrypt writes passphrase to blocking canonical PTY, enabling prefix erasure and qubesd stall

- **Trust boundary & call chain:** `passphrase_vm (VaultVM / configured passphrase qube) -> dom0 (qubesd)` (and `target_vm` exploiting weakened per-chunk domain separation if passphrase contains `0x15`).
  1. `QubesAdminAPI._load_backup_profile` (`qubes-core-admin/qubes/api/admin.py:2443-2462`) executes `passphrase, _ = await passphrase_vm.run_service_for_stdio("qubes.BackupPassphrase+" + profile_name)` (unbounded stdout in `qubes/vm/qubesvm.py:2349`), runs `passphrase = passphrase.strip()`, and checks only `b"\n" not in passphrase`.
  2. `Backup._prepare_backup_header` (`backup.py:589-598`) and `Backup._split_and_send` (`backup.py:648-658`) prepend per-file/per-chunk domain separation (`backup-header!` or `{backup_id}!{filename}!`) to `self.passphrase` and pass the result to `launch_scrypt("enc", ..., scrypt_passphrase)`.
  3. `launch_scrypt` (`backup.py:199-234`) calls `launch_proc_with_pty` (`backup.py:167-196`), whose `set_ctty` (`backup.py:176-184`) clears only `termios.ECHO` and leaves `ICANON`, `ISIG`, and `ICRNL` enabled, returning a blocking unbuffered `FileIO` master FD (`open(pty_master, "wb+", buffering=0)`).

- **Attacker control, vulnerable code, and failure mode:**
  A compromised `passphrase_vm` (or any profile whose `passphrase_text` includes non-newline control bytes) controls the raw bytes and length of `self.passphrase` subject only to `b"\n" not in passphrase.strip()`.

  ```python
  # qubes-core-admin/qubes/backup.py:181-196
          if not echo:
              termios_p = termios.tcgetattr(ctty_fd)
              # termios_p.c_lflags
              termios_p[3] &= ~termios.ECHO
              termios.tcsetattr(ctty_fd, termios.TCSANOW, termios_p)
      ...
      return p, open(pty_master, "wb+", buffering=0)

  # qubes-core-admin/qubes/backup.py:223-234
      for prompt in prompts:
          actual_prompt = await p.stderr.read(len(prompt))
          if actual_prompt != prompt:
              raise qubes.exc.QubesException(
                  "Unexpected prompt from scrypt: {}".format(actual_prompt)
              )
          pty.write(passphrase + b"\n")
          pty.flush()
      # save it here, so garbage collector would not close it (which would kill
      #  the child)
      p.pty = pty
      return p
  ```

  What goes wrong:
  1. **TTY line-discipline editing breaks per-chunk domain separation and splits prompts:** Because `ICANON`, `ISIG`, and `ICRNL` remain active on the PTY:
     - Byte `0x15` (`VKILL` / Ctrl-U) in `self.passphrase` erases everything preceding it on the line — including the dom0-prepended `backup-header!` / `{backup_id}!{filename}!` domain-separation prefix — causing every backup chunk to be encrypted with the identical post-`0x15` passphrase and weakening cross-chunk/cross-backup substitution resistance.
     - Byte `0x7f` (`VERASE`) deletes preceding bytes; `0x03` (`VINTR`) sends `SIGINT` to `scrypt`; `0x04` (`VEOF`) sends EOF; interior `0x0d` (`\r`, not stripped by `.strip()` and not rejected by `b"\n" not in passphrase`) is converted to `\n` by `ICRNL`, splitting one `pty.write()` across scrypt's two passphrase prompts.
  2. **Synchronous blocking write / unchecked partial write DoS in `qubesd`:** `passphrase_vm.run_service_for_stdio` has no output size cap, and `pty.write(passphrase + b"\n")` executes synchronously on a blocking unbuffered `FileIO` FD (`buffering=0`) inside `qubesd`'s single-threaded asyncio event loop without checking the returned byte count. An oversized passphrase (exceeding Linux's 4096-byte canonical TTY line buffer `N_TTY_BUF_SIZE` or pipe/TTY buffer capacity) either suffers a silent short `write(2)` that drops the trailing `\n` (leaving `scrypt` and `backup_do` hung forever waiting for input) or blocks `pty.write()` synchronously inside `qubesd`'s event loop, stalling all dom0 management calls.
  3. **Resource leaks on error:** If `actual_prompt != prompt` (`backup.py:225-228`), `launch_scrypt` raises `QubesException` without terminating `p` or closing `pty`; in `launch_proc_with_pty` (`backup.py:186-194`), `pty_master` and `pty_slave` leak if `create_subprocess_exec` raises; and `p.stderr.read(len(prompt))` (`backup.py:224`) can spuriously fail on a partial pipe read instead of using `readexactly`.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  `passphrase_vm` is an opt-in backup profile setting in `/etc/qubes/backup/<profile>.conf` (commonly a vault qube, which is less trusted than dom0). For `passphrase_text`, control bytes require unusual user/profile input. Exact kernel behavior of `FileIO.write()` on a blocking canonical PTY master for >4096-byte payloads (partial write vs blocking in `n_tty` until reader wakes) should be confirmed on dom0's kernel and scrypt version (`MAXPASSLEN = 2048` in tarsnap `scrypt`).

- **Decisive verification observation:**
  1. Pass a passphrase containing `0x15` (e.g., `b"\x15secret"`) or interior `0x0d` (`b"a\rb"`) through `launch_scrypt`: before a fix, `0x15` erases the `backup_id!filename!` prefix so two different chunk filenames produce decryptable archives under the bare `"secret"` passphrase, and `b"a\rb"` fails/desynchronizes prompts; after rejecting control bytes `< 0x20` and `0x7f` (or passing the passphrase via non-TTY fd/file if supported), both are rejected cleanly with `QubesException`.
  2. Return a >8 KiB passphrase from `qubes.BackupPassphrase+<profile>`: before a fix, `admin.py` accepts it and `launch_scrypt` feeds it to the blocking canonical PTY, truncating/hanging `scrypt` or blocking `qubesd`; after enforcing a passphrase length bound (e.g., <= 2048 bytes) and bounded read on `qubes.BackupPassphrase`, oversized passphrases are rejected immediately before spawning `scrypt`.

- **Duplicate check:** **Partially known in tracker (unfixed upstream) + new extension.** Canonical-mode PTY control-byte editing (`0x15`, `0x7f`, `0x03`) was previously recorded in `/srv/lanes/qubeswave/ref/tracker/audit/phase1/core-admin.md:99-106` (`L3`), with no upstream PR/issue in `history.tsv` and still unfixed in `r43`/`r44`. Interior `\r` (`ICRNL`) prompt splitting, unbounded `passphrase_vm` blocking `pty.write()` / unchecked short write in `qubesd`, and child/FD leaks on error are new additions.

- **Other tree (`r43`):** Same vulnerable code in `r43` (`qubes-core-admin/qubes/backup.py:174-241`).

- **Cross-repo variant check:**
  - `qubesidx.py similar r44:launch_scrypt -k 8` and `qubesidx.py similar r44:launch_proc_with_pty -k 8`: checked `qubes-core-admin/qubes/utils.py:cryptsetup` (`361-374`, passes `stdin=subprocess.DEVNULL` and `--key-file=/dev/urandom`, no PTY), `qubes-core-admin/qubes/storage/__init__.py:Volume.start_encrypted` (`217-259`, uses `--key-file=/dev/urandom`), and `qubes-core-admin/qubes/vm/qubesvm.py:run_service_for_stdio` (`2327-2356`, unbounded stdout capture used by `api/admin.py:2448`).
  - `qubesidx.py query --tree r44 -k 8 "launch_proc_with_pty scrypt write passphrase canonical pty control character"` and grep for `openpty` across `r44`: `qubes/backup.py:186` is the only `os.openpty()` usage in `r44`.

- **Confidence:** **medium** — the canonical-mode PTY control-char bug is 100% certain (and `0x15`/`0x7f`/`0x03` was already reproduced in tracker `L3`), rated medium overall because the cross-boundary trigger relies on the opt-in `passphrase_vm` feature or control characters in `passphrase_text`.

---

## LEAD Q44-G-0092-05 | qubes-core-admin/qubes/backup.py:400 | Backup.get_files_to_backup runs synchronous chown -R and dom0 home walk on read-only admin.backup.Info

- **Trust boundary & call chain:** `scoped Admin API client / limited GuiVM -> dom0 (qubesd)`.
  1. A non-dom0 qube granted read-only `admin.backup.Info` (e.g., `sys-gui` with `admin-global-permissions: ro`) calls `admin.backup.Info+<profile>` on `dom0`.
  2. `QubesAdminAPI.backup_info` (`qubes-core-admin/qubes/api/admin.py:2573-2589`, declared `read=True`) calls `self._load_backup_profile(self.arg, skip_passphrase=True)` (`api/admin.py:2586`).
  3. `_load_backup_profile` instantiates `qubes.backup.Backup(...)` (`api/admin.py:2500`), whose `Backup.__init__` (`backup.py:394`) synchronously calls `self.get_files_to_backup()` (`backup.py:400-479`).

- **Attacker control, vulnerable code, and failure mode:**
  Any non-dom0 caller permitted `admin.backup.Info` can repeatedly invoke `admin.backup.Info+<profile>` on a backup profile that includes `dom0`.

  ```python
  # qubes-core-admin/qubes/backup.py:448-474
          # Dom0 user home
          if 0 in [vm.qid for vm in self.vms_for_backup]:
              local_user = grp.getgrnam("qubes").gr_mem[0]
              home_dir = pwd.getpwnam(local_user).pw_dir

              # Checking if target is not user home directory in dom0
              # (target_vm None means a local path in dom0)
              if self.target_vm in (None, self.app.domains[0]) and (
                  self.target_dir in ["", "~"]
                  or Path(self.target_dir).is_relative_to(home_dir)
              ):
                  raise qubes.exc.QubesException(
                      "Can not backup dom0 home directory to itself!"
                  )

              # Home dir should have only user-owned files, so fix it now
              # to prevent permissions problems - some root-owned files can
              # left after 'sudo bash' and similar commands
              subprocess.check_call(["sudo", "chown", "-R", local_user, home_dir])

              home_to_backup = [self.FileToBackup(home_dir, "dom0-home/")]
              vm_files = home_to_backup
  ```

  1. **Filesystem write side-effect from a `read=True` API:** Line 465 runs `sudo chown -R <local_user> <home_dir>` inside dom0 even when invoked via read-only `admin.backup.Info` (which also fails on any immutable `chattr +i` file in dom0 home and silently rewrites ownership of root-owned files in dom0 home).
  2. **Synchronous `qubesd` event-loop stall (persists even after PR `#1030`):** Both `subprocess.check_call(["sudo", "chown", "-R", ...])` (`backup.py:465`) and `self.FileToBackup(home_dir, "dom0-home/")` -> `qubes.utils.get_disk_usage(home_dir)` (`backup.py:292, 467`; recursive `os.walk` + `os.lstat` over the entire dom0 home tree) execute **synchronously on `qubesd`'s single-threaded asyncio event loop** (in contrast to `admin.backup.Dom0HomeSize` at `api/admin.py:2601`, which explicitly offloads `get_disk_usage(home_dir)` via `run_in_executor`). A restricted `admin.backup.Info` caller can call `admin.backup.Info+<profile>` in a tight loop to repeatedly stall `qubesd` for all qubes on the system (and even if `dom0` is hidden from `filtered_domains`, `get_files_to_backup` still walks `home_dir`!).
  3. **Minor path check gap (dom0 config only):** `Path(self.target_dir).is_relative_to(home_dir)` (`backup.py:456`) does not call `.resolve()`, so paths with `..` or symlinks bypass the dom0-home-to-itself check.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  Requires an opt-in non-dom0 caller granted `admin.backup.Info` (such as a limited `sys-gui` with `admin-global-permissions: ro`) and a backup profile in `/etc/qubes/backup/*.conf` that includes `dom0`.

- **Decisive verification observation:**
  With a backup profile including `dom0` and a large dom0 home tree (or a root-owned file in dom0 home), call `admin.backup.Info+<profile>` from a read-only `admin.backup.Info` client while timing concurrent `admin.vm.List` calls on `qubesd`. Before a fix, the root-owned file's UID changes to `local_user` on the read-only call, and concurrent `qubesd` requests stall for the full duration of `chown -R` and `os.walk(home_dir)`. After removing `chown -R` (PR `#1030`) and offloading `get_disk_usage(home_dir)` to an executor (and skipping `dom0` when excluded by `filtered_domains`), file ownership is untouched and `qubesd` remains responsive.

- **Duplicate check:** **Partially reported (open PR `#1030`) + new event-loop DoS angle.** The `sudo chown -R` at `backup.py:465` is already open in `QubesOS/qubes-core-admin#1030` (`ref/tracker/work/GITHUB-SNAPSHOT/QubesOS__qubes-core-admin__1030.diff`, unmerged in `r43`/`r44`). However, PR `#1030` does not address the synchronous `get_disk_usage(home_dir)` event-loop stall in `Backup.get_files_to_backup` / `FileToBackup` during `admin.backup.Info` (nor the `filtered_domains` omission in `LEAD Q44-G-0092-02`).

- **Other tree (`r43`):** Same vulnerable code in `r43` (`qubes-core-admin/qubes/backup.py:407-486`, using `qubes.storage.file.get_disk_usage`).

- **Cross-repo variant check:**
  - `qubesidx.py similar r44:Backup.get_files_to_backup -k 8`: checked `qubes-core-admin/qubes/api/admin.py:QubesAdminAPI.backup_dom0_home_size` (`2590-2606`), which properly runs `qubes.utils.get_disk_usage(home_dir)` in `loop.run_in_executor(None, ...)` rather than blocking the event loop.
  - `qubesidx.py query --tree r44 -k 8 "chown dom0 home directory backup get_files_to_backup"`: no other `admin.*` read handler calls `sudo chown -R` or synchronous `get_disk_usage(home_dir)` on `qubesd`'s event loop.

- **Confidence:** **medium** — the `chown -R` mutation and synchronous `os.walk` blocking are directly proven in source, rated medium as a cross-boundary security lead because triggering it from a non-dom0 qube requires opt-in `admin.backup.Info` policy and a `dom0`-including profile, and the `chown -R` portion is already open as PR `#1030`.

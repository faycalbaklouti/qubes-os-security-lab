# Findings: Chunk Q43-D-0041 (`qubes-core-admin/qubes/backup.py:1-830`)

## LEAD Q43-D-0041-01 | qubes-core-admin/qubes/backup.py:797 | `Backup._monitor_process` deadlocks `qrexec-client` and ignores `MAX_STDERR_BYTES` on untrusted `target_vm` stderr

- **Trust boundary**: `guest (target_vm, e.g., sys-usb or backup AppVM) -> dom0 (qubesd)`.
- **Call chain**:
  - `QubesAdminAPI.backup_execute` (`qubes-core-admin/qubes/api/admin.py:1976-2009`)
  - -> `Backup.backup_do` (`qubes-core-admin/qubes/backup.py:878-884`, `929-936`) spawns `vmproc = await self.target_vm.run_service("qubes.Backup", stdin=read_fd, stderr=subprocess.PIPE, stdout=subprocess.DEVNULL)` (`qubes-core-admin/qubes/vm/qubesvm.py:1902-1910`, invoking `qrexec-client -d <target_vm> ...`)
  - -> `Backup._monitor_process` (`qubes-core-admin/qubes/backup.py:797-815`).
- **Attacker-controlled input and vulnerable code**:
  The compromised `target_vm` controls the `qubes.Backup` service process and writes arbitrary bytes to `stderr`, forwarded over vchan as `MSG_DATA_STDERR`. In `dom0`, `qrexec-client` writes those bytes synchronously to fd 2 (`stderr=subprocess.PIPE`) via blocking `write_all(2, buf, hdr.len)` (`qubes-core-qrexec/libqrexec/remote.c:114-126`). Meanwhile `qubes/backup.py:58-59` declares `MAX_STDERR_BYTES = 1024`, which is never referenced anywhere in the file, and `Backup._monitor_process` (`qubes/backup.py:797-815`) awaits process exit before reading `proc.stderr`:
  ```python
  # Maximum size of error message get from process stderr (including VM process)
  MAX_STDERR_BYTES = 1024
  ```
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
- **What goes wrong**:
  1. **Permanent deadlock and un-cancellable profile lockout**: Because `proc.stderr` is never drained while `proc` is running, `qubesd`'s `asyncio.StreamReader` pauses reading once its internal buffer fills (default `limit = 64 KiB`, pause threshold `2 * limit = 128 KiB`), and the Linux pipe buffer (64 KiB) fills shortly after. Once `target_vm` writes ~150 KiB (empirically verified: 64 KiB exits, 150 KiB deadlocks) to `stderr`, `qrexec-client` blocks indefinitely inside `write_all(2, ...)`. Blocked on fd 2, `qrexec-client` stops reading `stdin` (`backup_stdout`) and stops processing vchan `MSG_DATA_EXIT_CODE`. `SendWorker`'s `tar` blocks writing to `backup_stdout`, `to_send` (`asyncio.Queue(10)`) fills with up to 10 encrypted 100 MiB chunks (~1 GiB) in `self.tmpdir` (`dom0` `/tmp`), `_split_and_send` blocks on `to_send.put()`, and `_monitor_process` waits forever on `proc.wait()`. Even calling `admin.backup.Cancel` (`qubes/api/admin.py:2013-2027`) cannot unblock the backup — even with open PR `#1024` applied — because `backup_do()`'s `finally:` block (`backup.py:979-980`) awaits `vmproc_task` without cancelling it, and closing `backup_stdout` does not unblock `qrexec-client` stuck in `write_all(2, ...)`. Consequently, `shutil.rmtree(self.tmpdir)` never runs (leaving up to ~1.1 GiB in dom0 `/tmp`) and `del self.app.api_admin_running_backups[self.arg]` (`admin.py:2009`) never runs, permanently locking out that backup profile (`BackupAlreadyRunningError`) until `qubesd` restarts.
  2. **Ignored `MAX_STDERR_BYTES` cap**: When `target_vm` writes slightly below the deadlock threshold (e.g., 64-128 KiB) and exits non-zero, `await proc.stderr.read()` reads the entire stream instead of capping at `MAX_STDERR_BYTES = 1024`, propagating ~100+ KiB of untrusted text through `QubesException` and Admin API responses. (Any naive fix that drains `proc.stderr` concurrently without bounding buffered bytes would escalate to unbounded dom0 `qubesd` memory exhaustion.)
- **Preconditions under Qubes OS defaults**:
  Default Qubes OS configuration whenever a user runs a backup targeting any qube (`target_vm` != `dom0`, such as `sys-usb` or a backup AppVM, which is the standard Qubes backup workflow) and that target qube is compromised. No extra privileges or opt-in policies are required.
- **Decisive observation for verification**:
  Run `Backup.backup_do()` (or `Backup._monitor_process()` directly) against a `target_vm` `qubes.Backup` service that writes 200 KiB to `stderr` and exits with status 1 (and also test 64 KiB + exit 1). Observe that: (a) with 200 KiB stderr, `backup_do()` hangs past timeout and still hangs after `admin.backup.Cancel` (leaving `qrexec-client` blocked in `write(2, ...)`, `self.tmpdir` unremoved, and the profile stuck in `api_admin_running_backups`); (b) with 64 KiB stderr + exit 1, the raised `QubesException` contains 65,536 bytes of stderr rather than being capped at `MAX_STDERR_BYTES` (1024).
- **Duplicate check**:
  **New.** Not present in `/srv/lanes/qubeswave/history.tsv` or `/srv/lanes/qubeswave/ref/tracker/`. Open PR `QubesOS/qubes-core-admin#1024` only modifies `Backup.backup_do()` (`backup.py:955-968`) and does not touch `_monitor_process` or `MAX_STDERR_BYTES`.
- **Other tree (`r44`)**:
  **Vulnerable** — identical code at `r44/qubes-core-admin/qubes/backup.py:58` (`MAX_STDERR_BYTES = 1024`, unused) and `r44/qubes-core-admin/qubes/backup.py:791-808` (`Backup._monitor_process`).
- **Cross-repo variant check**:
  - `qubesidx.py similar r43:qubes-core-admin/qubes/backup.py:Backup._monitor_process`: checked `qubes-core-admin/qubes/utils.py:run_program` (uses `await p.communicate()`, drains pipes concurrently, clean of deadlock), `qubes-core-admin/qubes/vm/qubesvm.py:QubesVM.run_service_for_stdio` and `run_for_stdio` (use `await p.communicate()`, no deadlock, though stdout/stderr buffering is unbounded), `qubes-core-admin/qubes/storage/callback.py:CallbackPool._process_signals` (dom0 callback string parser, clean), `qubes-core-admin/qubes/backup.py:SendWorker.run` (checked separately as LEAD-04).
  - `qubesidx.py query --tree r43 "await proc.wait before reading proc.stderr pipe deadlock unbounded stderr read"`: top hits matched `_monitor_process`, `launch_proc_with_pty`, `run_for_stdio`, `run_service_for_stdio`, `run_program`, and `qubes-core-admin-client/qubesadmin/backup/restore.py:1254` (shipped copy checked: `restore.py` actively enforces `error_pipe.read(MAX_STDERR_BYTES)`). Also noted `qubes-core-admin/qubes/utils.py:356` `sanitize_stderr_for_log()` enforces a 4096-byte cap, unlike `_monitor_process`.
- **Confidence**: `high` — directly verified both in source (`backup.py:797-815`, `libqrexec/remote.c:114-126`) and empirically on Linux Python `asyncio.subprocess` (64 KiB returns 65,536 bytes; 150 KiB deadlocks permanently), affecting default Qubes OS qube-targeted backups.

---

## LEAD Q43-D-0041-02 | qubes-core-admin/qubes/backup.py:488 | `Backup.get_backup_summary` ignores `filtered_domains` for selected VMs and total size, bypassing `admin.backup.Info` authorization filtering

- **Trust boundary**: `scoped management/GUI/admin qube -> dom0 (qubesd)`.
- **Call chain**:
  - Caller VM invokes qrexec service `admin.backup.Info+<profile_name>` targeting `dom0`
  - -> `QubesAdminAPI.backup_info` (`qubes-core-admin/qubes/api/admin.py:2030-2051`) calls `domains = self.fire_event_for_filter(self.app.domains)` (`admin.py:2039`), which invokes `AdminExtension.admin_vm_list` (`qubes-core-admin/qubes/ext/admin.py:94-133`) to restrict `domains` to VMs the caller is allowed to list via `admin.vm.List`
  - -> `QubesAdminAPI._load_backup_profile(self.arg, skip_passphrase=True)` (`admin.py:1856-1962`, instantiating `Backup` over unfiltered `self.app.domains`)
  - -> `Backup.get_backup_summary(filtered_domains=domains)` (`qubes-core-admin/qubes/backup.py:488-581`).
- **Attacker-controlled input and vulnerable code**:
  The caller controls the backup profile name (`self.arg`, e.g., an existing dom0 profile such as `qubes-manager-backup`) and receives the returned summary string. `Backup.get_backup_summary` receives `filtered_domains` specifically to hide VMs outside the caller's `admin.vm.List` scope, yet uses `filtered_domains` ONLY for `vms_not_for_backup` at line 574 and emits all selected VMs and `total_backup_bytes` unfiltered (`qubes/backup.py:513-579`):
  ```python
        files_to_backup = self._files_to_backup

        for qid, vm_info in files_to_backup.items():
            summary_line = ""
            fmt = "{{0:>{0}}} |".format(fields_to_display[0]["width"] + 1)
            summary_line += fmt.format(vm_info.vm.name)
            ...
            vm_size = vm_info.size
            ...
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
  ```
- **What goes wrong**:
  Every qube selected by the backup profile (by default every qube with `include_in_backups=True`, or any qube listed in the profile's `include` list, including `dom0`, `vault`, templates, and qubes belonging to other GUI domains) is disclosed to the caller even when `AdminExtension.admin_vm_list` explicitly excluded those qubes from `filtered_domains`. For every unauthorized selected qube, the response leaks:
  - exact qube name (`vm_info.vm.name`);
  - qube type (`User home`, `Template VM`, `VM`, `VM + Sys`);
  - disk usage (`vm_info.size`) and unfiltered aggregate size (`self.total_backup_bytes`);
  - live running state (`vm_info.vm.is_running()`) and whether `snapshots_disabled` is set on any volume.
- **Preconditions under Qubes OS defaults**:
  Requires (1) a non-dom0 qube granted permission to call `admin.backup.Info` targeting `dom0` (e.g., a limited GUI domain or scoped management/admin qube configured via `include/admin-local-ro` / custom policy, while its `admin.vm.List` policy is restricted to a subset of qubes — note that stock dom0-only installs ship an empty `include/admin-local-ro`, so this requires an opt-in delegated/GUI-domain policy), and (2) at least one existing backup profile in `/etc/qubes/backup/<name>.conf` whose `include` set (or default `include_in_backups=True`) covers qubes outside the caller's `admin.vm.List` scope. (Also note: `AdminExtension.admin_vm_list` at `qubes/ext/admin.py:118` evaluates `admin.vm.List` with `"+" + arg`, where `arg` is the profile name; with default `admin.vm.List *` rules this matches the caller's normal `admin.vm.List` scope, and with argument-restricted `admin.vm.List` rules it filters even more tightly, yet `get_backup_summary` still leaks all selected VMs.)
- **Decisive observation for verification**:
  Configure a non-dom0 caller VM allowed `admin.backup.Info * <caller> dom0 allow` and `admin.vm.List * <caller> allowed-vm allow` (denying `admin.vm.List` on `secret-vault` and `dom0`), with a backup profile including `allowed-vm` and `secret-vault`. Call `admin.backup.Info+<profile>` on `dom0` from `<caller>` and observe `secret-vault` (its name, type, size, and running state) and its bytes in `Total size:` appearing in the response even though `secret-vault` was excluded from `filtered_domains`.
- **Duplicate check**:
  **New.** Not present in `/srv/lanes/qubeswave/history.tsv` or `/srv/lanes/qubeswave/ref/tracker/`. Notably, the earlier Admin API audit note (`tracker/docs/audits/dom0-core-and-xen-notes-2026-12-13.md:73`) mistakenly listed `admin.backup.Info` as properly filtered per qube by the admin extension (and Advisory 89 covered only `admin.pool.volume.List` and `admin.vm.Stats`).
- **Other tree (`r44`)**:
  **Vulnerable** — identical code at `r44/qubes-core-admin/qubes/backup.py:481-574` (`Backup.get_backup_summary`).
- **Cross-repo variant check**:
  - `qubesidx.py similar r43:qubes-core-admin/qubes/backup.py:Backup.get_backup_summary` and `qubesidx.py query --tree r43 "fire_event_for_filter filtered_domains ignored admin.backup.Info leak unauthorized VMs"`: checked all other `fire_event_for_filter` callers in `qubes-core-admin/qubes/api/admin.py` (`vmclass_list` line 122, `vm_list` lines 136/138, `_property_list` line 164, `events` line 1035). All other `fire_event_for_filter` callers iterate exclusively over the filtered result; `Backup.get_backup_summary` is the only caller that applies `filtered_domains` to only half of its output.
- **Confidence**: `high` — unambiguous authorization-filter bypass visible directly in `backup.py:513-575` vs `admin.py:2039-2050` and `ext/admin.py:94-133`.

---

## LEAD Q43-D-0041-03 | qubes-core-admin/qubes/backup.py:206 | `launch_scrypt` feeds `passphrase` through a canonical/signal-enabled PTY, allowing `passphrase_vm` to strip chunk domain-separation prefixes or hang backups

- **Trust boundary**: `guest (passphrase_vm) -> dom0 (qubesd)` (and backup cryptographic domain-separation integrity when any passphrase contains TTY control bytes).
- **Call chain**:
  - `QubesAdminAPI.backup_execute` (`qubes-core-admin/qubes/api/admin.py:1976-2009`)
  - -> `QubesAdminAPI._load_backup_profile` (`qubes-core-admin/qubes/api/admin.py:1901-1915`) reads `passphrase` from `passphrase_vm` via `qubes.BackupPassphrase+<profile>`, checking only `passphrase = passphrase.strip()` and `self.enforce(b"\n" not in passphrase)`
  - -> `Backup.backup_do` (`qubes/backup.py:920, 947`) -> `Backup._prepare_backup_header` (`qubes/backup.py:597-607`) and `Backup._split_and_send` (`qubes/backup.py:654-667`)
  - -> `launch_scrypt` (`qubes/backup.py:206-241`) -> `launch_proc_with_pty` (`qubes/backup.py:174-203`).
- **Attacker-controlled input and vulnerable code**:
  When a backup profile uses `passphrase_vm`, the guest returns arbitrary bytes (subject only to `.strip()` and `b"\n" not in passphrase` in `admin.py:1913-1914`). `launch_proc_with_pty.set_ctty` (`qubes/backup.py:183-191`) clears only `termios.ECHO`, leaving `ICANON`, `ISIG`, and `ICRNL` enabled, and `launch_scrypt` (`qubes/backup.py:218-241`) writes the domain-separated passphrase verbatim to the PTY master:
  ```python
    def set_ctty(ctty_fd, master_fd):
        os.setsid()
        os.close(master_fd)
        fcntl.ioctl(ctty_fd, termios.TIOCSCTTY, 0)
        if not echo:
            termios_p = termios.tcgetattr(ctty_fd)
            # termios_p.c_lflags
            termios_p[3] &= ~termios.ECHO
            termios.tcsetattr(ctty_fd, termios.TCSANOW, termios_p)
  ```
  ```python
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
- **What goes wrong**:
  Empirically verified against `/usr/bin/scrypt` with the exact `launch_proc_with_pty` + `launch_scrypt` sequence:
  1. **Domain-separation prefix erasure (`\x15` / `Ctrl-U` `VKILL`)**: Because `ICANON` is enabled, writing `b"backup-header!" + passphrase` or `f"{backup_id}!{filename}!".encode() + passphrase` containing `\x15` causes the kernel TTY line discipline to erase the entire line before `\x15` — completely stripping the `backup-header!` and `{backup_id}!{filename}!` domain-separation prefixes! `scrypt` then encrypts `backup-header.hmac` and every chunk with the identical suffix after `\x15` (verified: encrypting with `b"backup-header!ignored\x15REAL"` decrypts cleanly with bare `b"REAL"`), breaking per-chunk key separation that prevents chunk swapping/reordering across files and backups. (Similarly `\x7f` `DEL` erases preceding bytes and `\x04` `Ctrl-D` terminates input early.)
  2. **Permanent backup hang & orphaned dom0 `scrypt` process (`\r`, `\x1a`, or >4095 bytes)**:
     - `\r` (`b"abc\rdef"`): passes `b"\n" not in passphrase`, is translated to `\n` by `ICRNL`, feeds mismatched passphrases to `scrypt`'s enter/confirm prompts, and causes `scrypt` to loop awaiting re-entry while `launch_scrypt` returns and `Backup._prepare_backup_header` (`backup.py:607`) hangs forever in `await scrypt.wait()`.
     - `\x1a` (`Ctrl-Z` / `VSUSP`): because `ISIG` is enabled, sends `SIGTSTP` to `scrypt`, stopping it indefinitely while `await scrypt.wait()` hangs forever.
     - Passphrase > 4095 bytes (tested at 131,072 bytes; `run_service_for_stdio` imposes no length cap): overflows Linux canonical TTY line buffer (`N_TTY_BUF_SIZE = 4096`) and hangs `await scrypt.wait()` indefinitely.
     - On cancellation (`admin.backup.Cancel`), `Backup._prepare_backup_header` (`backup.py:600-607`) has no `try/except` to terminate `scrypt`, leaking the stopped/waiting `scrypt` process in `dom0`. Also, if `actual_prompt != prompt` (`backup.py:233-236`), `launch_scrypt` raises without terminating or reaping `p`.
- **Preconditions under Qubes OS defaults**:
  Requires an opt-in backup profile configured with `passphrase_vm` (which is a supported Qubes backup profile feature where a guest VM supplies the passphrase via `qubes.BackupPassphrase+<profile>`, and `admin.py:1914` explicitly attempts to sanitize it for `dom0`), OR a user-supplied passphrase containing TTY control bytes (`\x15`, `\r`, `\x1a`, `\x03`, `\x7f`, `\x04`, or >4095 bytes). Note that if `passphrase_vm` is compromised it already knows the backup passphrase, so the primary `guest -> dom0` impact is hanging dom0 backup execution / leaking `scrypt` processes, while the `\x15` prefix-erasure bug also affects backup cryptographic integrity whenever a passphrase contains `\x15` (and note `scrypt` supports `--passphrase-fd` on modern versions, avoiding a PTY altogether).
- **Decisive observation for verification**:
  Invoke `launch_scrypt("enc", inp, out, b"backup-header!" + pw)` with: (a) `pw = b"ignored\x15REAL"` and verify `scrypt dec` decrypts `out` with bare passphrase `b"REAL"` (proving `backup-header!` was erased); (b) `pw = b"abc\rdef"`, `pw = b"abc\x1adef"`, and `pw = b"A" * 131072` and observe `await scrypt.wait()` hanging past timeout.
- **Duplicate check**:
  **New.** Not present in `/srv/lanes/qubeswave/history.tsv` or `/srv/lanes/qubeswave/ref/tracker/`.
- **Other tree (`r44`)**:
  **Vulnerable** — identical code at `r44/qubes-core-admin/qubes/backup.py:167-234`.
- **Cross-repo variant check**:
  - `qubesidx.py similar r43:qubes-core-admin/qubes/backup.py:launch_scrypt` and `qubesidx.py query --tree r43 "openpty scrypt passphrase canonical mode termios ECHO ICRNL ISIG"`: checked `qubes-core-admin/qubes/utils.py:cryptsetup` (`stdin=subprocess.DEVNULL`, no PTY, clean) and `qubes-core-admin/qubes/storage/__init__.py:Volume.start_encrypted` (uses random key file, clean).
  - **Direct sibling found in `qubes-core-admin-client`**: `qubesadmin/backup/restore.py:277-336` contains an identical copy of `launch_proc_with_pty` and `launch_scrypt`, so `qvm-backup-restore` exhibits the exact same PTY canonical/signal/ICRNL control-character handling on `scrypt dec`.
- **Confidence**: `medium` — all failure modes (`\x15` prefix erasure, `\r`/`\x1a`/oversize hangs) are empirically verified against `/usr/bin/scrypt`, with medium confidence due to the opt-in `passphrase_vm` precondition (and a compromised `passphrase_vm` already knowing the passphrase).

---

## LEAD Q43-D-0041-04 | qubes-core-admin/qubes/backup.py:135 | `SendWorker.run` ignores negative signal exit codes (`retcode >= 2`), silently discarding chunks on `SIGPIPE` when `target_vm` exits 0 early

- **Trust boundary**: `guest (target_vm) -> dom0 (qubesd)` backup integrity/availability (and dom0 `tar` signal termination such as OOM `SIGKILL`).
- **Call chain**:
  - `QubesAdminAPI.backup_execute` (`qubes-core-admin/qubes/api/admin.py:1976-2009`)
  - -> `Backup.backup_do` (`qubes-core-admin/qubes/backup.py:924-925`) starts `SendWorker(to_send, self.tmpdir, backup_stdout).run()`
  - -> `SendWorker.run` (`qubes-core-admin/qubes/backup.py:135-171`).
- **Attacker-controlled input and vulnerable code**:
  `self.backup_stdout` is the write end of the pipe connected to `qrexec-client` -> `target_vm`'s `qubes.Backup`. If `target_vm` closes its `stdin` and exits with status `0` early (before all chunks are transmitted), `vmproc` exits `0` (`Backup._monitor_process` returns without error and `_cancel_on_error` does not cancel `send_task`), `qrexec-client` closes the read end of `backup_stdout`, and every subsequent `tar` process spawned by `SendWorker.run` (`qubes/backup.py:150-169`) dies with `SIGPIPE` (`retcode == -13`):
  ```python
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
- **What goes wrong**:
  1. In Python `asyncio.subprocess`, signal-terminated children report negative return codes (`-signal.SIGPIPE == -13`, `-signal.SIGKILL == -9`). Because `-13 >= 2` evaluates to `False`, `SendWorker.run` treats fatal `SIGPIPE` write failures as success, deletes every encrypted chunk (`os.remove`), drains the entire backup queue, and finishes cleanly.
  2. `Backup.backup_do()` then reports complete backup success, sets `vm.backup_timestamp` to the current time on every backed-up qube (`backup.py:986-989`), and saves `qubes.xml`, even though zero or partial bytes reached the destination.
  3. The same check (`retcode >= 2`) silently drops a 100 MiB chunk from the middle of a local or VM backup if `tar` is killed by any signal (e.g., `SIGKILL` `-9` from OOM killer in `dom0`). Additionally, `SendWorker.run` lacks a `try/except` to terminate `final_proc` if `send_task` is cancelled while `tar` is writing.
- **Preconditions under Qubes OS defaults**:
  Default Qubes OS configuration when backing up to a `target_vm` whose `qubes.Backup` (or custom command passed via `target_dir`) closes `stdin` early and exits `0`, or whenever `tar` in `SendWorker.run` is killed by a signal. Threat-model caveat: a fully compromised `target_vm` already controls the destination storage and could alternatively read all bytes into `/dev/null` and exit `0` (which dom0 cannot distinguish without a separate verification pass); however, failing to detect `SIGPIPE` (`retcode < 0`) also masks broken pipes from remote-streaming backup commands (`qubes.Backup` `eval` command mode) and `SIGKILL` deaths in `dom0`.
- **Decisive observation for verification**:
  Run `Backup.backup_do()` with a `target_vm` `qubes.Backup` service that closes stdin immediately and exits `0`. Observe `final_proc.wait()` returning `-13`, `SendWorker.run()` deleting all queued chunks without raising, `backup_do()` exiting cleanly with no exception, and `vm.backup_timestamp` updated on backed-up qubes despite an empty/truncated backup.
- **Duplicate check**:
  **Not reported/not fixed.** Not in `/srv/lanes/qubeswave/history.tsv` or open PRs. During PR `QubesOS/qubes-core-admin#1024` testing, a diagnostic script (`work/RESUBMIT-CODE-core-admin-w2c/tools/sigpipe_probe.py`) documented that `tar` returns `-13` on a broken pipe and `SendWorker` continues, but PR `#1024` modified only `Backup.backup_do()` (`backup.py:955-968`) and did not fix `SendWorker.run` or file an issue for it.
- **Other tree (`r44`)**:
  **Vulnerable** — identical code at `r44/qubes-core-admin/qubes/backup.py:128-164` (`if retcode >= 2:` at line 152).
- **Cross-repo variant check**:
  - `qubesidx.py similar r43:qubes-core-admin/qubes/backup.py:SendWorker.run` and `qubesidx.py query --tree r43 "subprocess tar wait returncode >= 2 ignores negative signal SIGPIPE exit"`: checked `Backup._wrap_and_send_files` (`if tar_sparse.returncode:`, checks `!= 0`, safe), `Backup._split_and_send` (`if scrypt.returncode:`, checks `!= 0`, safe), `Backup._prepare_backup_header` (`if retcode:`, checks `!= 0`, safe), and `qubes-core-admin-client/qubesadmin/backup/restore.py:1582` (`if proc.returncode != 0:`, safe). `SendWorker.run` is the only subprocess wait in backup/restore checking `>= 2` instead of `!= 0` (or `not in (0, 1)`).
- **Confidence**: `medium` — the `-13` `SIGPIPE` bypass is empirically verified against GNU `tar` and `asyncio.subprocess`; confidence is rated `medium` for security severity because a malicious `target_vm` already controls the destination sink, making this primarily a silent data-loss / false-backup-completion defect.

---

## LEAD Q43-D-0041-05 | qubes-core-admin/qubes/backup.py:407 | `Backup.get_files_to_backup` runs blocking `sudo chown -R` on dom0 home directory during read-only `admin.backup.Info`

- **Trust boundary**: `scoped read-only admin/GUI qube (admin.backup.Info) -> dom0 (qubesd)`.
- **Call chain**:
  - Caller VM invokes `admin.backup.Info+<profile_name>` targeting `dom0` (`qubes-core-admin/qubes/api/admin.py:2030-2051`, decorated `scope="local", read=True`)
  - -> `QubesAdminAPI._load_backup_profile(self.arg, skip_passphrase=True)` (`admin.py:1959`)
  - -> `Backup.__init__` (`qubes/backup.py:401`) -> `Backup.get_files_to_backup` (`qubes/backup.py:407-486`, specifically lines 453-474).
- **Attacker-controlled input and vulnerable code**:
  When a backup profile includes `dom0` (`qid == 0`), calling the read-only `admin.backup.Info` method constructs `Backup` and immediately executes a synchronous recursive `chown` in `dom0` (`qubes/backup.py:453-474`):
  ```python
        # Dom0 user home
        if 0 in [vm.qid for vm in self.vms_for_backup]:
            local_user = grp.getgrnam("qubes").gr_mem[0]
            home_dir = pwd.getpwnam(local_user).pw_dir
            ...
            # Home dir should have only user-owned files, so fix it now
            # to prevent permissions problems - some root-owned files can
            # left after 'sudo bash' and similar commands
            subprocess.check_call(["sudo", "chown", "-R", local_user, home_dir])

            home_to_backup = [self.FileToBackup(home_dir, "dom0-home/")]
  ```
- **What goes wrong**:
  1. A caller permitted only read-only `admin.backup.Info` (`include/admin-local-ro`) causes `dom0` `qubesd` to perform a filesystem-mutating write (`chown -R` changing ownership of all root-owned files inside dom0's user home directory) — violating the `read=True` API contract.
  2. Both `subprocess.check_call(["sudo", "chown", "-R", ...])` and `qubes.storage.file.get_disk_usage(home_dir)` (invoked synchronously inside `FileToBackup.__init__`, `backup.py:295`) run synchronously inside `qubesd`'s single-threaded `asyncio` event loop, blocking all `qubesd` requests across dom0 for the duration of walking the entire dom0 home tree (and repeatable via back-to-back `admin.backup.Info` calls).
- **Preconditions under Qubes OS defaults**:
  Requires a non-dom0 VM granted `admin.backup.Info` on `dom0` (opt-in policy; `include/admin-local-ro` is empty in default dom0-only installs) and an existing backup profile that includes `dom0`.
- **Decisive observation for verification**:
  Place a root-owned file in dom0's user home directory, invoke `admin.backup.Info+<profile>` on a profile including `dom0` from a caller with read-only `admin.backup.Info` permission, and observe the root-owned file's owner silently changed to `local_user` while `qubesd` blocks during the recursive `chown` and disk-usage walk.
- **Duplicate check**:
  **Already reported.** Directly covered by open PR `QubesOS/qubes-core-admin#1030` (`backup: don't chown dom0 home before backup`, `[open/bug:mid]` in `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/work/TIGHTEN-COMMENTS/r19/pr-1030-live.diff`), which removes line 471 (`subprocess.check_call(["sudo", "chown", "-R", ...])`). Note that PR `#1030` does not make `get_disk_usage(home_dir)` asynchronous.
- **Other tree (`r44`)**:
  **Vulnerable** — identical code at `r44/qubes-core-admin/qubes/backup.py:465` (`subprocess.check_call(["sudo", "chown", "-R", local_user, home_dir])`).
- **Cross-repo variant check**:
  - `qubesidx.py similar r43:qubes-core-admin/qubes/backup.py:Backup.get_files_to_backup` and `qubesidx.py query --tree r43 "admin.backup.Info get_files_to_backup sudo chown dom0 home read-only"`: checked `QubesAdminAPI.backup_info` (`admin.py:2030-2050`), `QubesAdminAPI._load_backup_profile` (`admin.py:1856-1962`), and `QubesVM.clone_disk_files` (`qubesvm.py:2287`, write-only path); no other read-only Admin API method triggers `sudo chown -R`.
- **Confidence**: `low` — opt-in policy precondition for cross-boundary reachability, and the `chown -R` defect is already reported in open PR `QubesOS/qubes-core-admin#1030`.

> **Archived first-pass audit notes.** Written before the hostile reviews. Some claims and severity labels below were later lowered or refuted. Reviewed version: [Backup, disk tools and Salt](../../advisories/02-outside-threat-model-worth-fixing/12-LOW-backup-restore-gpt-and-salt-update-error-handling.md).

# Phase 2 — Admin client and Salt dom0 update

**Scope.** SSH review of `qubes-core-admin-client` at `5b0fa8514bfe7f8353abd6eec0156fde65234524` and `qubes-mgmt-salt-dom0-update` at `320420b88ee3da50b62e37408c65cb2aa8135a1b`, under `/srv/qubes-lab/repos/`. Findings are defensive reliability/boundary defects; no CRITICAL or HIGH issue confirmed. No live Qubes, package transaction, or hostile inputs used. Paths in findings are absolute; test and scanner paths are relative to their named repo.

## 1. Paranoid restore cleanup stops after the first cleanup error — MEDIUM · failure unwinding

`/srv/qubes-lab/repos/qubes-core-admin-client/qubesadmin/backup/dispvm.py:367-380`
```python
        finally:
            if self.dispvm is not None:
                # first revoke permission, then cleanup
                self.dispvm.tags.discard(self.dispvm_tag)
                # autocleanup removes the VM
                try:
                    self.dispvm.kill()
                except qubesadmin.exc.QubesVMNotStartedError:
                    # delete it manually
                    del self.app.domains[self.dispvm]
            if self.storage_access_proc is not None:
                self.invalidate_backup_access()
            self.finalize_tags()
            lock.release()
```

**Cause/impact.** A tag RPC exception skips VM termination, storage access invalidation, final tagging and explicit unlock; a later cleanup exception skips the remaining suffix. In `invalidate_backup_access` (221–227), a failed storage-tag removal also skips closing the pipe that revokes the registered backup access. The original restore error can be masked. The mock check confirmed all four later actions were skipped after an early tag error; lifetime of artifacts on real Qubes was not measured.

**Coverage/fix/test.** `qubesadmin/tests/backup/dispvm.py` tests 050, 060 and 100–103 cover ordinary cleanup and failed restores with successful cleanup. Use the lock as a context manager and attempt management tag removal, VM stop/delete, storage revocation and final tagging even if an earlier step fails. Invalidate the token by closing/reaping the registration process even on a storage-tag RPC error. Preserve a primary restore error and separately report cleanup errors; if the restore succeeded, surface cleanup failure. Inject a failure at each stage in turn and assert later independent cleanup and unlock still occur; assert the original restore error survives a second failure.

## 2. Salt reports failed cache expiration as success — MEDIUM · exit-status propagation

`/srv/qubes-lab/repos/qubes-mgmt-salt-dom0-update/update/dnf-cleancache:2-6`
```sh
if qubes-dom0-update --quiet --assumeyes --clean --action=clean expire-cache >/dev/null 2>&1; then
    echo "result=True comment='Cache cleaned'"
else
    echo "result=False comment='Could not clean cache'"
fi
```
`/srv/qubes-lab/repos/qubes-mgmt-salt-dom0-update/_modules/qubes_dom0_update.py:1227-1236`
```python
    ret = True
    check_update_ = kwargs.pop("check_update", True)
    options = _get_options(**kwargs)

    # QUBES-dom0 use --action for qubes_dom0_update
    clean_cmd = ["--quiet", "--assumeyes", "--clean", "--action=clean", "expire-cache"]
    clean_cmd.extend(options)
    _call_yum(clean_cmd, qubes_dom0_update=True, ignore_retcode=True)

    if check_update_:
```

**Cause/impact.** The script returns the status of `echo`, not the updater. [Salt’s `stateful` protocol](https://docs.saltproject.io/en/latest/ref/states/all/salt.states.cmd.html#using-the-stateful-argument) uses `changed` and `comment` for reporting; the process status determines success. `update/qubes-dom0.sls:15–21` disables refresh for `pkg.uptodate` and gives it no explicit dependency on the clean script. Independently, `refresh_db` discards the clean status and returns `True` without checking updates, or returns only the subsequent check status. A caller can be told cache expiration worked when it did not. With a stub returning 7, the script body returned 0 and `refresh_db(check_update=False)` returned `True`.

**Coverage/fix/test.** `tests/tests.top` and `tests/tests.sls:25–28` only wire a package-install smoke state; no failure tests. Preserve the clean exit status, emit a valid stateful message, and make `pkg.uptodate` explicitly require clean success when relying on it. In `refresh_db`, return the documented `False` on failed clean before checking updates. With a fake updater, assert success and nonzero failure statuses; render/apply the state with a stubbed package action and assert failure skips it. Mock `_call_yum` to verify no check after failed clean and preserve existing successful 0/100 check behavior.

## 3. Empty paranoid restore log bypasses normal error handling — LOW · missing-record handling

`/srv/qubes-lab/repos/qubes-core-admin-client/qubesadmin/backup/dispvm.py:326-333`
```python
            backup_log = self.extract_log()
            last_line = backup_log.splitlines()[-1]
            if not last_line.startswith(b'exit code:'):
                raise qubesadmin.exc.BackupRestoreError(
                    'qvm-backup-restore did not reported exit code',
                    backup_log=backup_log)
            try:
                exit_code = int(last_line.split()[-1])
```

**Cause/impact.** The last line is accessed before checking whether a record exists; an empty log raises `IndexError` in a mocked run rather than the error caught at `qubesadmin/tools/qvm_backup_restore.py:263–274`. The terminal pipeline's status is not a substitute for the child's exit record. The current prefix-only check also accepts extra text before the final number.

**Coverage/fix/test.** `qubesadmin/tests/backup/dispvm.py` tests 100–102 always supply a numeric footer; test 103 fails earlier. Require a final complete footer (literal prefix plus a decimal shell exit code), otherwise raise `BackupRestoreError` with the sanitized log, including empty logs. Mock empty, missing, malformed, zero and nonzero footers; assert the failure type, preserved log and cleanup calls.

## 4. Malformed Admin API error frames escape protocol handling — LOW · response framing

`/srv/qubes-lab/repos/qubes-core-admin-client/qubesadmin/base.py:125-131`
```python
        if response_data[0:2] == b'\x32\x00':
            (_, exc_type, _traceback, format_string, args) = \
                response_data.split(b'\x00', 4)
            # drop last field because of terminating '\x00'
            args = [arg.decode() for arg in args.split(b'\x00')[:-1]]
            format_string = format_string.decode('utf-8')
            exc_type = exc_type.decode('ascii')
```

**Cause/impact.** The shared local/remote parser assumes all fields and a terminating NUL. EOF mid-frame can produce raw `ValueError`, or silently drop the last argument if it lacks its terminator. Invalid field encoding likewise escapes as `UnicodeDecodeError`. Read-only probes confirmed truncation and dropped-argument behavior; this is not evidence that a VM controls genuine qubesd replies.

**Coverage/fix/test.** `qubesadmin/tests/errors.py:27–73` tests well-formed exceptions and completely empty replies; `qubesadmin/tests/app.py:972–988,1156–1195` checks valid transports. Check fixed field count and final terminator, catch decoding errors narrowly, and raise `QubesDaemonCommunicationError` for malformed frames. Preserve the distinct empty-response error and valid mapped exceptions. Add truncation, missing final delimiter, invalid encodings, valid zero-argument and valid multi-argument unit cases.

## 5. Notes editor splits a valid temporary pathname — LOW · shell argument quoting

`/srv/qubes-lab/repos/qubes-core-admin-client/qubesadmin/tools/qvm_notes.py:154-156`
```python
                    last_modified = os.path.getmtime(temp.name)
                    edit_cmd = "${VISUAL:-${EDITOR:-vi}} " + temp.name
                    subprocess.run(edit_cmd, shell=True, check=True)
```

**Cause/impact.** The user-selected editor and the generated filename are treated as one shell program. A legitimate temporary directory containing spaces breaks the single-file argument contract; notes are not saved to the intended file. No cross-user path influence was established.

**Coverage/fix/test.** `qubesadmin/tests/tools/qvm_notes.py:34–50` mocks the subprocess and doesn't check the filename argument. Preserve current editor selection/flags while passing the temporary pathname as a separate shell positional parameter expanded in double quotes (or quote just that pathname with `shlex.quote`). Use a benign fake editor and a temp parent with spaces, assert exactly one filename argument and round-trip the notes.

## 6. Template key allowlist checks spelling rather than location — LOW · path confinement

`/srv/qubes-lab/repos/qubes-core-admin-client/qubesadmin/tools/qvm_template.py:504-520`
```python
def _is_file_in_repo_templates_keys_dir(path: str) -> bool:
    """Check if the given path is a file located repo-template keys dir"""
    return os.path.isfile(path) and path.startswith(
        "/etc/qubes/repo-templates/keys/")

def _encode_key(path):
    """Base64-encoe a file to be placed in qvm-template payload"""
    if path.startswith("file://"):
        path = path[7:]

    if not _is_file_in_repo_templates_keys_dir(path):
        return ""

    encoded_key = "#" + path + "\n"
    with open(path, "rb") as key:
        encoded_key += f"#{base64.b64encode(key.read()).decode('ascii')}\n"
    return encoded_key
```

**Cause/impact.** `isfile` follows resolution; the prefix check does not. An operator-configured path that appears inside the directory can resolve elsewhere, and the file is read for the qrexec payload (528–549, 588–595). No untrusted path/config writer was established; this is an unintended-transfer boundary in local configuration, not a confirmed privilege escalation.

**Coverage/fix/test.** `qubesadmin/tests/tools/qvm_template.py:6186–6216` tests release substitution but mocks `_encode_key`. Resolve and enforce containment against the resolved key directory, then open the checked resolved pathname; that minimal check assumes administrator-owned, non-mutable ancestors. If that assumption changes, use a directory-relative open with no-follow constraints instead. Unit-test an in-directory file and an out-of-directory symlink with dummy marker data under a temporary tree; assert the latter is omitted from the payload.

## Static-analysis triage

**Admin client, saved Bandit exports:** 142 matching records in `.json` and `.txt`, reconciled by rule/path/line including duplicates. These dispositions account for all records:

| Rule / records | Disposition |
|---|---|
| B103 (1), `tests/app.py:1025` | Executable mock service fixture (0755), not deployed permissions. |
| B108 (1), `backup/dispvm.py:142` | Fixed log path is inside newly created DispVM, not a dom0 tempfile. Predictable in that guest; optional private per-run log dir. No host overwrite shown. |
| B108 (1), `tools/qvm_template.py:56` | Parent for private `TemporaryDirectory` instances at 1282 and 1734, not a fixed output file. |
| B108 (135), `tests/backup/dispvm.py` ×2; `tests/tools/qvm_backup.py` ×18; `tests/tools/qvm_template.py` ×115 | Fixture/mock paths, not production tempfile creation. |
| B324 (1), `tests/backup/__init__.py:225` | SHA-1 fixture comparison of restored volumes, not a production authenticity check. |
| B602 (1), `tools/qvm_notes.py:156` | Confirmed narrower filename quoting defect, finding 5. |
| B602 (1), `tools/qvm_run.py:296` | Intentional caller-provided `--localcmd`; peer I/O is connected as pipes, not interpolated into the command. |
| B604 (1), `tests/tools/qvm_run.py:540` | Mock expectation for intentional local shell mode. |

Above, `tests/`, `backup/` and `tools/` are under `qubesadmin/`. The saved metric footer also counts 269 LOW hits without details. A no-write Bandit rescan recovered the same severity totals; disposition by rule covers the entire low set: **B101 ×112** (106 runtime assertions, 6 test assertions; runtime invariants disappear under optimization, use explicit checks where input validation depends on them, e.g. validate restore input before the worker); **B404 ×28** (subprocess imports, not execution); **B603 ×70** (argv subprocess calls, not automatic shell expansion; argument contracts still matter); **B607 ×50** (PATH-resolved executables, dependent on trusted execution environment, no untrusted PATH source shown); **B602 ×2** (constant OpenSSL probe command strings, `backup/restore.py:836,861`); **B105 ×2** (CLI `-` stdin sentinel, not credentials); **B106 ×2 and B107 ×3** (test passphrase fixtures). These are screening dispositions, not a proof of every subprocess or assertion safe.

**Admin client `sinks.txt` (lines in that report):** 1–3 packaging install/move in staging; 4,6,24 VMExec argument encoding/dispatch, not shell interpretation; 5,21–23 argv event/GUI/audio launches; 7–9 template qrexec helper and fixed service callsites, independent payload file check in finding 6; 10–13 chroot detection/packaging guard, not an escape; 14–15 constant OpenSSL shell probes; 16–17 retrieval documentation/error text; 18 argv owner adjustment on the restore directory, no shell; 19 finding 5; 20 B108 DispVM disposition above; 25 intentional `--localcmd` as above.

**Salt:** both saved Bandit exports contain zero findings and no skipped files. `sinks.txt:1` is the randomized private directory in `update/dnf-makecache:2–4`; quoted use and cleanup, no fixed stderr file. `qubes-dom0-update` is called with argv and normal install/upgrade paths default to `skip_verify=False`; the wrapper’s dedicated `--nogpgcheck` flag is conditional on `skip_verify`. Its backend is out of scope, so no conclusion on end-to-end signature enforcement. Debian remediation checks version before and after the apt upgrade and propagates apt failures; no signature bypass was verified. Restore archive review distinguished private extraction directories, the external qfile unpacker, explicit tar member selection, and backup authentication; no archive escape was confirmed within this scope. No confirmed memory corruption or fixed-width integer overflow.

**Validation limits.** Existing Admin API error tests passed (5); the attempted DispVM/notes tests could not run successfully because installed `qubesadmin` package metadata was absent. Read-only mock/benign checks were used for findings 1–4. No regression fixes were applied or live Qubes/Salt integration tests run.

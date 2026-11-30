# Security hardening evidence: core-agent-linux, core-admin-client, mgmt-salt-dom0-update

> **Second review pass (30 November 2026):** this file describes the first-pass versions. `qubes-core-agent-linux.patch` was repaired: the first version added a DNS leak when a tunnel goes down and broke existing user firewall scripts ([second-pass evidence](../verification/adversarial-review/second-pass/patch-evidence/qubes-core-agent-linux/summary.md)). `qubes-core-admin-client.patch` was rebuilt and re-tested ([second-pass evidence](../verification/adversarial-review/second-pass/patch-evidence/qubes-core-admin-client/summary.md)). `qubes-mgmt-salt-dom0-update.patch` is unchanged in the second pass and was not re-tested in it; it still applies to current upstream with `git am` ([`git am` check](../verification/adversarial-review/second-pass/patch-evidence/git-am-check.log)).

Host: <redacted-ip> (Ubuntu, gcc, Python 3.12.3). All edits, builds and tests ran on this host.
Reports: `/srv/qubes-lab/reports/phase1/core-agent.md`, `/srv/qubes-lab/reports/phase2/admin-salt.md`.

## Commits (branch `fix/security-hardening`, author faycalbaklouti, trailer `Co-authored-by: sisyphus-dev-ai`)

| Repo | Base | Commit | Patch |
|---|---|---|---|
| qubes-core-agent-linux | 573c5c0 | 1dc2f83f7b09a8c1bba2997acbb37b34a552249e | /srv/qubes-lab/patches/qubes-core-agent-linux.patch |
| qubes-core-admin-client | 5b0fa85 | e602ba52048cee81d95efe5a179a520070664b1b | /srv/qubes-lab/patches/qubes-core-admin-client.patch |
| qubes-mgmt-salt-dom0-update | 320420b | 7cf56a0bdcb8317402b5265318f327ec27a6f65d | /srv/qubes-lab/patches/qubes-mgmt-salt-dom0-update.patch |

Each patch is `git diff HEAD~1 HEAD` of that single commit. All working trees were clean after the commit.

## Findings fixed

### qubes-core-agent-linux
- **F1 (tar2qfile.c):** `INVALID_HEADER` and `MEMORY_ALLOC_FAILED` from `ustar_rd()` now call `gui_fatal()`, so the process exits 1. Before, it silently stopped parsing and exited 0.
- **F3/F4 (tar2qfile.c):** `realloc` goes through temporaries. On allocation failure, a single `alloc_failed` label frees `path` and `dirbuf`. `n_dirs` is incremented only after both the table `realloc` and the entry `malloc` succeed, so a counted NULL slot is no longer possible.
- **F7 (tar2qfile.c):** a filter matches only at a path-component boundary: the next name byte is `'\0'` or `'/'`, or the filter ends in `/`. Empty filters are rejected in `main()` with exit 1. dom0's restore code only passes exact file names or VM directories, so it is compatible with this.
- **F5 (vm-file-editor.c):** `/tmp/mimeopen.log` is opened with `O_WRONLY|O_CREAT|O_APPEND|O_NOFOLLOW|O_CLOEXEC` and mode 0600, and the `dup2()` result is checked.
  - **Also fixed:** `cleanup_file()` leaked its two `strdup`'d paths. LeakSanitizer flagged this in the new harness, and the fix is to free them.
- **F10 (scripts):**
  - `qubes.GetImageRGBA`: an EXIT trap removes `/tmp/qimg-*` on every exit path.
  - `qubes.GetAppmenus`: `eval echo "~$user"` is replaced by `getent passwd -- "$user" | cut -d: -f6`.
  - `qvm-template-repo-query`: extracted key paths must stay under `$repodir/keys/` and contain no `..` component. Mirror URLs are split with `read -a` and shuffled with `readarray < <(shuf -e -- ...)`, so they are no longer glob-expanded. A reused variable (SC2178/SC2128) in the DNF4 branch is renamed, so shellcheck is clean.
- **Tests added:**
  - `qubes-rpc/tests/` (Makefile, `test-tar2qfile.c`, `test-vm-file-editor.c`), built with `-Wall -Wextra -Werror -fsanitize=address,undefined -fno-sanitize-recover=all`.
  - `qubesagent/test_rpc_scripts.py`.
  - A new case in `qubesagent/test_getimgrgba.py`.

### qubes-core-admin-client
- **F1 (backup/dispvm.py):** the new `cleanup()` attempts every step (management tag removal, DispVM kill/delete, storage access revocation, final tagging) even if an earlier one fails, and logs each failure. `lock.release()` runs in its own `finally`. A restore error stays the primary exception; if the restore succeeded, a cleanup failure is raised as `QubesException`. `invalidate_backup_access()` closes and reaps the registration pipe in `finally`, so access is revoked even when removing the storage tag fails.
- **F3 (backup/dispvm.py):** an empty restore log raises `BackupRestoreError` instead of `IndexError`.
- **F4 (base.py):** error frames with the wrong field count, a missing terminating NUL, or undecodable fields raise `QubesDaemonCommunicationError`.
- **F5 (tools/qvm_notes.py):** the temp file name is passed through `shlex.quote()`.
- **F6 (tools/qvm_template.py):** a new `REPO_TEMPLATES_KEYS_DIR` constant; the key path is resolved with `os.path.realpath()` and containment is enforced with `os.path.commonpath()`. The resolved path is the one opened.
- **Tests added:**
  - `tests/backup/dispvm.py`: 051, 110, 111, 112.
  - `tests/errors.py`: 020, with 6 subtests.
  - `tests/tools/qvm_notes.py`: 020.
  - `tests/tools/qvm_template.py`: `TC_10_EncodeKey`.

### qubes-mgmt-salt-dom0-update
- **F2:** `update/dnf-cleancache` now exits with the `qubes-dom0-update` status when the cache clean fails; it used to return echo's status. `refresh_db()` returns `False` when the clean fails and skips the update check.
- **Tests added:** `tests/test_dom0_update.py`. Salt itself is not needed: the module is imported with `salt.*` mocked and `_call_yum` patched, and the script is driven by a stub `qubes-dom0-update` in PATH.

## Test environment notes
- **core-agent C build:** `libqubes-rpc-filecopy` and `libqubes-pure` were built from `/srv/qubes-lab/repos/qubes-linux-utils` in a scratch copy at `/tmp/qlu`; that repo was not modified. Binaries were linked with RPATH to it, which let `test_tools` run its two tests instead of skipping them.
- **Packages installed on the host for tests:** shellcheck, graphicsmagick, librsvg2-bin, python3-gi, python3-xdg, python3-rpm, python3-tqdm, python3-xcffib, python3-xlib, xvfb, libnotify-bin.
- **core-agent `test_xdg`:** needs PyGObject, so it ran with `/usr/bin/python3 -m unittest`.
- **admin-client:**
  - Package metadata comes from `pip install --no-deps --target /tmp/acmeta .`, keeping only the dist-info. System modules are symlinked into `/tmp/acdeps`, and repo source comes first on `PYTHONPATH`.
  - The full suite runs under `xvfb-run` inside `script` (a pty), because `qvm_start_daemon` tests need an X display and `app.py` test_014 expects a TTY on stderr. Without them, 4 tests fail on both baseline and patched code: 813/822 passed, 4 failed.
  - **Known flake (pre-existing, not touched):** `tests/tools/qvm_start_daemon.py::TC_00_qvm_start_gui::test_013_common_args_guid_config` sometimes fails under xvfb with `Xlib.error.ConnectionClosedError`. It hit about 4 of 15 runs, and also once on the unpatched baseline.
- **F6 targeted reproduction:** a temporary `/etc/qubes/repo-templates/{keys/RPM-GPG-KEY-qlab, keys/qlab-link -> ../qlab-outside, qlab-outside}` tree was created and removed afterwards; `/etc/qubes` did not exist before.

## Pre-fix failures (unpatched code + new tests)

### qubes-core-agent-linux: C harnesses (ASan/UBSan)
```text
build_rc=0
PASS: valid archive is fully converted
FAIL: invalid header terminates with error: exit status 0 (expected 1), headers:
F a

  tar2qfile stderr: 
PASS: allocation failure #1 is fatal and leak-free
FAIL: allocation failure #2 is fatal and leak-free: exit status 0 (expected 1 from gui_fatal), headers:

  tar2qfile stderr: 
FAIL: allocation failure #3 is fatal and leak-free: exit status 42 (expected 1 from gui_fatal; memory leaked), headers:

  tar2qfile stderr: LEAK: 1 block(s) allocated by tar2qfile are unreachable

FAIL: allocation failure #4 is fatal and leak-free: exit status 42 (expected 1 from gui_fatal; memory leaked), headers:

  tar2qfile stderr: LEAK: 2 block(s) allocated by tar2qfile are unreachable

FAIL: allocation failure #5 is fatal and leak-free: exit status 42 (expected 1 from gui_fatal; memory leaked), headers:

  tar2qfile stderr: LEAK: 2 block(s) allocated by tar2qfile are unreachable

FAIL: allocation failure #6 is fatal and leak-free: exit status 42 (expected 1 from gui_fatal; memory leaked), headers:
D a

  tar2qfile stderr: LEAK: 2 block(s) allocated by tar2qfile are unreachable

FAIL: allocation failure #7 is fatal and leak-free: exit status 42 (expected 1 from gui_fatal; memory leaked), headers:
D a

  tar2qfile stderr: LEAK: 4 block(s) allocated by tar2qfile are unreachable

FAIL: allocation failure #8 is fatal and leak-free: exit status 42 (expected 1 from gui_fatal; memory leaked), headers:
D a

  tar2qfile stderr: LEAK: 2 block(s) allocated by tar2qfile are unreachable

FAIL: allocation failure #9 is fatal and leak-free: exit status 42 (expected 1 from gui_fatal; memory leaked), headers:
D a
D a/b

  tar2qfile stderr: LEAK: 2 block(s) allocated by tar2qfile are unreachable

FAIL: allocation failure #10 is fatal and leak-free: exit status 42 (expected 1 from gui_fatal; memory leaked), headers:
D a
D a/b

  tar2qfile stderr: LEAK: 5 block(s) allocated by tar2qfile are unreachable

FAIL: allocation failure #11 is fatal and leak-free: exit status 42 (expected 1 from gui_fatal; memory leaked), headers:
D a
D a/b

  tar2qfile stderr: LEAK: 2 block(s) allocated by tar2qfile are unreachable

FAIL: allocation failure #12 is fatal and leak-free: exit status 0 (expected 1 from gui_fatal), headers:
D a
D a/b
D a/b/c
F a/b/c/f

  tar2qfile stderr: 
FAIL: allocation failure #13 is fatal and leak-free: exit status 42 (expected 1 from gui_fatal; memory leaked), headers:
D a
D a/b
D a/b/c
F a/b/c/f

  tar2qfile stderr: LEAK: 1 block(s) allocated by tar2qfile are unreachable

FAIL: allocation failure #14 is fatal and leak-free: exit status 42 (expected 1 from gui_fatal; memory leaked), headers:
D a
D a/b
D a/b/c
F a/b/c/f

  tar2qfile stderr: LEAK: 2 block(s) allocated by tar2qfile are unreachable

FAIL: allocation failure #15 is fatal and leak-free: exit status 42 (expected 1 from gui_fatal; memory leaked), headers:
D a
D a/b
D a/b/c
F a/b/c/f

  tar2qfile stderr: LEAK: 2 block(s) allocated by tar2qfile are unreachable

FAIL: allocation failure #16 is fatal and leak-free: exit status 42 (expected 1 from gui_fatal; memory leaked), headers:
D a
D a/b
D a/b/c
F a/b/c/f

  tar2qfile stderr: LEAK: 6 block(s) allocated by tar2qfile are unreachable

FAIL: allocation failure #17 is fatal and leak-free: exit status 42 (expected 1 from gui_fatal; memory leaked), headers:
D a
D a/b
D a/b/c
F a/b/c/f

  tar2qfile stderr: LEAK: 2 block(s) allocated by tar2qfile are unreachable

FAIL: allocation failure #18 is fatal and leak-free: exit status 0 (expected 1 from gui_fatal), headers:
D a
D a/b
D a/b/c
F a/b/c/f
D a/b/d
F a/b/d/g

  tar2qfile stderr: 
FAIL: allocation failure #19 is fatal and leak-free: exit status 42 (expected 1 from gui_fatal; memory leaked), headers:
D a
D a/b
D a/b/c
F a/b/c/f
D a/b/d
F a/b/d/g

  tar2qfile stderr: LEAK: 1 block(s) allocated by tar2qfile are unreachable

PASS: archive converted when no allocation fails
FAIL: filter without slash matches whole component only: exit status 0 (expected 0), headers:
D vm10
F vm10/b
D vm1
F vm1/a
F vm1/c
  expected:
D vm1
F vm1/a
F vm1/c

  tar2qfile stderr: 
PASS: filter with trailing slash
PASS: filter naming a single file
FAIL: empty filter is rejected: exit status 0 (expected 1), headers:
D vm1
F vm1/a

  tar2qfile stderr: 
test-tar2qfile: 21 failure(s)
test-tar2qfile rc=1

=================================================================
==33143==ERROR: LeakSanitizer: detected memory leaks

Direct leak of 33 byte(s) in 1 object(s) allocated from:
    #0 0x7c04476f74e8 in strdup ../../../../src/libsanitizer/asan/asan_interceptors.cpp:578
    #1 0x5614de86b64a in copy_file_by_name ../vm-file-editor.c:140
    #2 0x5614de86b64a in vm_file_editor_main ../vm-file-editor.c:168

Direct leak of 20 byte(s) in 1 object(s) allocated from:
    #0 0x7c04476f74e8 in strdup ../../../../src/libsanitizer/asan/asan_interceptors.cpp:578
    #1 0x5614de86b092 in get_directory ../vm-file-editor.c:75
    #2 0x5614de86b092 in get_filename ../vm-file-editor.c:93
    #3 0x5614de86b092 in vm_file_editor_main ../vm-file-editor.c:165

SUMMARY: AddressSanitizer: 53 byte(s) leaked in 2 allocation(s).
FAIL: vm-file-editor exited with status 0x5600
FAIL: qubes-open output not logged: got "", expected "qubes-open-stub cloexec=1
"
FAIL: log created with mode 0666, expected 0600
test-vm-file-editor: 3 failure(s)
test-vm-file-editor rc=1
```

### qubes-core-agent-linux: script tests
```text
qubesagent/test_getimgrgba.py::TestGetImageRGBA::test_failed_conversion_removes_temp_files FAILED [ 12%]
qubesagent/test_getimgrgba.py::TestGetImageRGBA::test_nonexistent_file PASSED [ 25%]
qubesagent/test_getimgrgba.py::TestGetImageRGBA::test_svg_with_explicit_dimensions PASSED [ 37%]
qubesagent/test_getimgrgba.py::TestGetImageRGBA::test_svg_without_dimensions PASSED [ 50%]
qubesagent/test_rpc_scripts.py::TC_00_GetAppmenus::test_000_username_not_evaluated FAILED [ 62%]
qubesagent/test_rpc_scripts.py::TC_10_TemplateRepoQuery::test_000_key_extracted PASSED [ 75%]
qubesagent/test_rpc_scripts.py::TC_10_TemplateRepoQuery::test_010_key_outside_keys_dir_rejected PASSED [ 87%]
qubesagent/test_rpc_scripts.py::TC_10_TemplateRepoQuery::test_020_mirror_urls_not_globbed FAILED [100%]
__________ TestGetImageRGBA.test_failed_conversion_removes_temp_files __________
self = <qubesagent.test_getimgrgba.TestGetImageRGBA testMethod=test_failed_conversion_removes_temp_files>
    def test_failed_conversion_removes_temp_files(self):
E       AssertionError: Items in the first set but not the second:
E       '/tmp/qimg-W5Z3gdpb'
E       AssertionError: b'EVALUATED' unexpectedly found in b"EVALUATED\nstat: cannot statx '/rw': No such file or directory\n"
E               AssertionError: True is not false
E               AssertionError: True is not false
E                                AssertionError: Lists differ: ['mirror1', 'other'] != ['mirror?', 'other']
E                                
E                                First differing element 0:
E                                'mirror1'
E                                'mirror?'
E                                
E                                - ['mirror1', 'other']
E                                ?         ^
E                                
E                                + ['mirror?', 'other']
E                                ?         ^
FAILED qubesagent/test_getimgrgba.py::TestGetImageRGBA::test_failed_conversion_removes_temp_files
FAILED qubesagent/test_rpc_scripts.py::TC_00_GetAppmenus::test_000_username_not_evaluated
SUBFAILED(path='/etc/qubes/repo-templates/keys/../../escaped') qubesagent/test_rpc_scripts.py::TC_10_TemplateRepoQuery::test_010_key_outside_keys_dir_rejected
SUBFAILED(path='/tmp/tmpur8sz1lp/outside') qubesagent/test_rpc_scripts.py::TC_10_TemplateRepoQuery::test_010_key_outside_keys_dir_rejected
FAILED qubesagent/test_rpc_scripts.py::TC_10_TemplateRepoQuery::test_020_mirror_urls_not_globbed
========================= 5 failed, 5 passed in 0.18s ==========================
```

### qubes-core-admin-client: new regression tests
```text
qubesadmin/tests/backup/dispvm.py::TC_00_RestoreInDispVM::test_020_create_dispvm PASSED [ 10%]
qubesadmin/tests/backup/dispvm.py::TC_00_RestoreInDispVM::test_051_invalidate_backup_access_tag_error FAILED [ 20%]
qubesadmin/tests/backup/dispvm.py::TC_00_RestoreInDispVM::test_110_run_empty_log FAILED [ 30%]
qubesadmin/tests/backup/dispvm.py::TC_00_RestoreInDispVM::test_111_run_cleanup_after_tag_error FAILED [ 40%]
qubesadmin/tests/backup/dispvm.py::TC_00_RestoreInDispVM::test_112_run_cleanup_error_after_success FAILED [ 50%]
qubesadmin/tests/errors.py::TC_00_Errors::test_020_malformed_error_frame PASSED [ 60%]
qubesadmin/tests/tools/qvm_notes.py::TC_00_qvm_notes::test_020_edit_temp_path_with_spaces FAILED [ 70%]
qubesadmin/tests/tools/qvm_template.py::TC_10_EncodeKey::test_000_key_in_keys_dir FAILED [ 80%]
qubesadmin/tests/tools/qvm_template.py::TC_10_EncodeKey::test_001_symlink_out_of_keys_dir FAILED [ 90%]
qubesadmin/tests/tools/qvm_template.py::TC_10_EncodeKey::test_002_dotdot_out_of_keys_dir FAILED [100%]
             None)] = b'2\0QubesException\0\0tag removal failed\0'
E       AssertionError: [] != [call.stdin.close(), call.wait()]
E           IndexError: list index out of range
                    'qvm-backup-restore failed with {}'.format(exit_code),
E                   qubesadmin.exc.BackupRestoreError: qvm-backup-restore failed with 1
            qubesadmin.exc.QubesException('tag removal failed')
E               qubesadmin.exc.QubesException: tag removal failed
            qubesadmin.exc.QubesException('kill failed')
E           AssertionError: Expected 'mock' to be called once. Called 0 times.
E           ValueError: not enough values to unpack (expected 5, got 3)
E           ValueError: not enough values to unpack (expected 5, got 4)
E       TypeError: not enough arguments for format string
E           UnicodeDecodeError: 'utf-8' codec can't decode byte 0xff in position 9: invalid start byte
E           UnicodeDecodeError: 'utf-8' codec can't decode byte 0xff in position 0: invalid start byte
E           UnicodeDecodeError: 'ascii' codec can't decode byte 0xff in position 5: ordinal not in range(128)
E               subprocess.CalledProcessError: Command '${VISUAL:-${EDITOR:-vi}} /tmp/notes dir 2_8jlgzl/vm_qube_x0_7lj7j_notes.txt' returned non-zero exit status 3.
E           AttributeError: <module 'qubesadmin.tools.qvm_template' from '/srv/qubes-lab/repos/qubes-core-admin-client/qubesadmin/tools/qvm_template.py'> does not have the attribute 'REPO_TEMPLATES_KEYS_DIR'
E           AttributeError: <module 'qubesadmin.tools.qvm_template' from '/srv/qubes-lab/repos/qubes-core-admin-client/qubesadmin/tools/qvm_template.py'> does not have the attribute 'REPO_TEMPLATES_KEYS_DIR'
E           AttributeError: <module 'qubesadmin.tools.qvm_template' from '/srv/qubes-lab/repos/qubes-core-admin-client/qubesadmin/tools/qvm_template.py'> does not have the attribute 'REPO_TEMPLATES_KEYS_DIR'
FAILED qubesadmin/tests/backup/dispvm.py::TC_00_RestoreInDispVM::test_051_invalidate_backup_access_tag_error
FAILED qubesadmin/tests/backup/dispvm.py::TC_00_RestoreInDispVM::test_110_run_empty_log
FAILED qubesadmin/tests/backup/dispvm.py::TC_00_RestoreInDispVM::test_111_run_cleanup_after_tag_error
FAILED qubesadmin/tests/backup/dispvm.py::TC_00_RestoreInDispVM::test_112_run_cleanup_error_after_success
SUBFAILED[truncated] qubesadmin/tests/errors.py::TC_00_Errors::test_020_malformed_error_frame
SUBFAILED[unterminated format string] qubesadmin/tests/errors.py::TC_00_Errors::test_020_malformed_error_frame
SUBFAILED[unterminated argument] qubesadmin/tests/errors.py::TC_00_Errors::test_020_malformed_error_frame
SUBFAILED[invalid format string encoding] qubesadmin/tests/errors.py::TC_00_Errors::test_020_malformed_error_frame
SUBFAILED[invalid argument encoding] qubesadmin/tests/errors.py::TC_00_Errors::test_020_malformed_error_frame
SUBFAILED[invalid exception type encoding] qubesadmin/tests/errors.py::TC_00_Errors::test_020_malformed_error_frame
FAILED qubesadmin/tests/tools/qvm_notes.py::TC_00_qvm_notes::test_020_edit_temp_path_with_spaces
FAILED qubesadmin/tests/tools/qvm_template.py::TC_10_EncodeKey::test_000_key_in_keys_dir
FAILED qubesadmin/tests/tools/qvm_template.py::TC_10_EncodeKey::test_001_symlink_out_of_keys_dir
FAILED qubesadmin/tests/tools/qvm_template.py::TC_10_EncodeKey::test_002_dotdot_out_of_keys_dir
================= 14 failed, 2 passed, 30 deselected in 0.60s ==================
```

### qubes-core-admin-client: F6 targeted reproduction against /etc/qubes/repo-templates/keys
`qlab-link` is a symlink to `../qlab-outside` (content `marker-outside`, base64 `bWFya2VyLW91dHNpZGUK`):
```text
### F6 reproduction (pre-fix)
'/etc/qubes/repo-templates/keys/RPM-GPG-KEY-qlab' -> '#/etc/qubes/repo-templates/keys/RPM-GPG-KEY-qlab\n#a2V5Cg==\n'
'/etc/qubes/repo-templates/keys/qlab-link' -> '#/etc/qubes/repo-templates/keys/qlab-link\n#bWFya2VyLW91dHNpZGUK\n'
'/etc/qubes/repo-templates/keys/../qlab-outside' -> '#/etc/qubes/repo-templates/keys/../qlab-outside\n#bWFya2VyLW91dHNpZGUK\n'
```

### qubes-core-admin-client: unpatched full-suite baseline (xvfb + pty)
```text
### baseline full suite, unpatched (xvfb+pty)
Error: Failed to shut down: some-vm: Kill failed
Error: Failed to shut down: some-vm: Kill failed
....Error: Starting qube failed: some-vm: Domain is already running
........Error: Starting qube failed: some-vm: An error occurred
.Error: Starting qube failed: some-vm: An error occurred
858 passed, 25 skipped, 2 xfailed, 9 warnings, 77 subtests passed in 1.90s
```

### qubes-mgmt-salt-dom0-update
```text
### salt regression tests (pre-fix)
tests/test_dom0_update.py::TC_00_RefreshDb::test_000_clean_failed_without_check FAILED [ 14%]
tests/test_dom0_update.py::TC_00_RefreshDb::test_001_clean_failed_skips_check FAILED [ 28%]
tests/test_dom0_update.py::TC_00_RefreshDb::test_010_clean_without_check PASSED [ 42%]
tests/test_dom0_update.py::TC_00_RefreshDb::test_011_updates_available PASSED [ 57%]
tests/test_dom0_update.py::TC_00_RefreshDb::test_012_no_updates PASSED   [ 71%]
tests/test_dom0_update.py::TC_10_DnfCleancache::test_000_success PASSED  [ 85%]
tests/test_dom0_update.py::TC_10_DnfCleancache::test_001_failure_status_preserved FAILED [100%]
_____________ TC_00_RefreshDb.test_000_clean_failed_without_check ______________
self = <test_dom0_update.TC_00_RefreshDb testMethod=test_000_clean_failed_without_check>
    def test_000_clean_failed_without_check(self):
E       AssertionError: True is not False
______________ TC_00_RefreshDb.test_001_clean_failed_skips_check _______________
self = <test_dom0_update.TC_00_RefreshDb testMethod=test_001_clean_failed_skips_check>
    def test_001_clean_failed_skips_check(self):
E       AssertionError: True is not False
E       AssertionError: 0 != 7
FAILED tests/test_dom0_update.py::TC_00_RefreshDb::test_000_clean_failed_without_check
FAILED tests/test_dom0_update.py::TC_00_RefreshDb::test_001_clean_failed_skips_check
FAILED tests/test_dom0_update.py::TC_10_DnfCleancache::test_001_failure_status_preserved
========================= 3 failed, 4 passed in 0.05s ==========================
```

## Post-fix results

### qubes-core-agent-linux (final run on commit 1dc2f83)
```text
### C regression tests (gcc -Wall -Wextra -Werror -fsanitize=address,undefined)
build_rc=0
PASS: valid archive is fully converted
PASS: invalid header terminates with error
PASS: allocation failure #1 is fatal and leak-free
PASS: allocation failure #2 is fatal and leak-free
PASS: allocation failure #3 is fatal and leak-free
PASS: allocation failure #4 is fatal and leak-free
PASS: allocation failure #5 is fatal and leak-free
PASS: allocation failure #6 is fatal and leak-free
PASS: allocation failure #7 is fatal and leak-free
PASS: allocation failure #8 is fatal and leak-free
PASS: allocation failure #9 is fatal and leak-free
PASS: allocation failure #10 is fatal and leak-free
PASS: allocation failure #11 is fatal and leak-free
PASS: allocation failure #12 is fatal and leak-free
PASS: allocation failure #13 is fatal and leak-free
PASS: allocation failure #14 is fatal and leak-free
PASS: allocation failure #15 is fatal and leak-free
PASS: allocation failure #16 is fatal and leak-free
PASS: allocation failure #17 is fatal and leak-free
PASS: allocation failure #18 is fatal and leak-free
PASS: allocation failure #19 is fatal and leak-free
PASS: archive converted when no allocation fails
PASS: filter without slash matches whole component only
PASS: filter with trailing slash
PASS: filter naming a single file
PASS: empty filter is rejected
test-tar2qfile: 0 failure(s)
test-tar2qfile rc=0
PASS: vm-file-editor exited 0
PASS: qubes-open output reaches the log through a close-on-exec fd
PASS: log created with mode 0600
test-vm-file-editor: 0 failure(s)
test-vm-file-editor rc=0
### real qubes-rpc build (-Werror)
cc -g -O2 -Wall -Wextra -Werror -fPIC -pie  -I/tmp/qlu/qrexec-lib -I.  -c -o tar2qfile.o tar2qfile.c
cc -g -O2 -Wall -Wextra -Werror -fPIC -pie  -I/tmp/qlu/qrexec-lib -I.  -c -o gui-fatal.o gui-fatal.c
cc -g -O2 -Wall -Wextra -Werror -fPIC -pie  -I/tmp/qlu/qrexec-lib -I.  -c -o vm-file-editor.o vm-file-editor.c
cc -g -O2 -Wall -Wextra -Werror -fPIC -pie  -I/tmp/qlu/qrexec-lib -I.  -c -o qfile-agent.o qfile-agent.c
cc -g -O2 -Wall -Wextra -Werror -fPIC -pie  -I/tmp/qlu/qrexec-lib -I.  -c -o qfile-unpacker.o qfile-unpacker.c
cc -g -O2 -Wall -Wextra -Werror -fPIC -pie  -I/tmp/qlu/qrexec-lib -I.  -c -o qopen-in-vm.o qopen-in-vm.c
build_rc=0
### shellcheck / sh -n
shellcheck_rc=0
syntax_rc=0
### python suite (pytest) + test_xdg (unittest, system python for gi)
......................................                                 [100%]
38 passed, 2 subtests passed in 0.27s
Ran 2 tests in 0.001s

OK
tree_clean=0
```

### qubes-core-admin-client: new regression tests and F6 reproduction (post-fix)
```text
### new regression tests (post-fix)
qubesadmin/tests/backup/dispvm.py::TC_00_RestoreInDispVM::test_020_create_dispvm PASSED [ 10%]
qubesadmin/tests/backup/dispvm.py::TC_00_RestoreInDispVM::test_051_invalidate_backup_access_tag_error PASSED [ 20%]
qubesadmin/tests/backup/dispvm.py::TC_00_RestoreInDispVM::test_110_run_empty_log PASSED [ 30%]
qubesadmin/tests/backup/dispvm.py::TC_00_RestoreInDispVM::test_111_run_cleanup_after_tag_error PASSED [ 40%]
qubesadmin/tests/backup/dispvm.py::TC_00_RestoreInDispVM::test_112_run_cleanup_error_after_success PASSED [ 50%]
qubesadmin/tests/errors.py::TC_00_Errors::test_020_malformed_error_frame PASSED [ 60%]
qubesadmin/tests/tools/qvm_notes.py::TC_00_qvm_notes::test_020_edit_temp_path_with_spaces PASSED [ 70%]
qubesadmin/tests/tools/qvm_template.py::TC_10_EncodeKey::test_000_key_in_keys_dir PASSED [ 80%]
qubesadmin/tests/tools/qvm_template.py::TC_10_EncodeKey::test_001_symlink_out_of_keys_dir PASSED [ 90%]
qubesadmin/tests/tools/qvm_template.py::TC_10_EncodeKey::test_002_dotdot_out_of_keys_dir PASSED [100%]
============= 10 passed, 30 deselected, 6 subtests passed in 0.22s =============
### F6 reproduction (post-fix)
'/etc/qubes/repo-templates/keys/RPM-GPG-KEY-qlab' -> '#/etc/qubes/repo-templates/keys/RPM-GPG-KEY-qlab\n#a2V5Cg==\n'
'/etc/qubes/repo-templates/keys/qlab-link' -> ''
'/etc/qubes/repo-templates/keys/../qlab-outside' -> ''
```

### qubes-core-admin-client: full suite (final run on commit e602ba5)
```text
### full suite (pytest, xvfb + pty)
867 passed, 25 skipped, 2 xfailed, 9 warnings, 83 subtests passed in 1.84s
tree_clean=0
```

### qubes-mgmt-salt-dom0-update (final run on commit 7cf56a0)
```text
### salt regression tests (post-fix)
tests/test_dom0_update.py::TC_00_RefreshDb::test_000_clean_failed_without_check PASSED [ 14%]
tests/test_dom0_update.py::TC_00_RefreshDb::test_001_clean_failed_skips_check PASSED [ 28%]
tests/test_dom0_update.py::TC_00_RefreshDb::test_010_clean_without_check PASSED [ 42%]
tests/test_dom0_update.py::TC_00_RefreshDb::test_011_updates_available PASSED [ 57%]
tests/test_dom0_update.py::TC_00_RefreshDb::test_012_no_updates PASSED   [ 71%]
tests/test_dom0_update.py::TC_10_DnfCleancache::test_000_success PASSED  [ 85%]
tests/test_dom0_update.py::TC_10_DnfCleancache::test_001_failure_status_preserved PASSED [100%]
============================== 7 passed in 0.04s ===============================
### checks
sh_n_rc=0
shellcheck_rc=0
py_compile_rc=0
```

## Follow-ups (not in scope, not changed)
- **core-agent:** the report's F2, F6, F8, F9 and the `qubes.Restore` trap and log sanitising items remain open. `qubes-rpc/tests` is not wired into `run-tests`, because it needs libasan/libubsan on the CI image.
- **salt:** `update/qubes-dom0.sls` still lets `pkg.uptodate` run without a `require` on the clean step.
- **admin-client:** the stricter exit-code footer parsing suggested in finding 3 (literal prefix plus a decimal value) is not implemented. The fix only guards the empty log, as specified.

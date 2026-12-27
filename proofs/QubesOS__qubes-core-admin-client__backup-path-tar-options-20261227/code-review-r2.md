# Independent Cross-Family Security Code Review (Round 2): `backup-path-fix` (`QubesOS/qubes-core-admin-client`)

Verdict: `SHIP` for exact tree `9e70fcf994224ad8839f7a9436d7707e662a20f4`.

| Item | Value |
|---|---|
| Author | Claude Sonnet 5.6 |
| Reviewer | Gemini 4 Carbon (independent cross-family read-only review, round 2) |
| Repository | `QubesOS/qubes-core-admin-client` |
| Base commit | `e25f8150ed9631953c43d79fd1939bcd8ce3d510` |
| Fix commit | `88de8bb38e093eefef942ee54f4ddbf3699b54e6` (`Reject unsafe backup paths and tar options`, tree `608719b5a5a0d12ff1f91ab3719bc137d71f14ff`) |
| Test commit | `d9639bbdc66f23d012111fe2e51f67d9b8026676` (`tests: check backup-path validation and tar arguments`, tree `9e70fcf994224ad8839f7a9436d7707e662a20f4`) |
| Commit range | `e25f8150ed96..d9639bbdc66f` |
| Verified `HEAD^{tree}` | `9e70fcf994224ad8839f7a9436d7707e662a20f4` |

## Summary

Tree `9e70fcf994224ad8839f7a9436d7707e662a20f4` resolves the round-1 blocking defects and size remarks cleanly, with no new regressions or security issues found.

1. Tree and patch equivalence. `git rev-parse HEAD^{tree}` is `9e70fcf994224ad8839f7a9436d7707e662a20f4`. Applying `0001-fix.patch` and `0002-tests.patch` with `git am` onto base `e25f8150ed9631953c43d79fd1939bcd8ce3d510` in an isolated scratch clone reproduced commit 1 tree `608719b5a5a0d12ff1f91ab3719bc137d71f14ff` and `HEAD^{tree}` `9e70fcf994224ad8839f7a9436d7707e662a20f4` with an empty tree diff.
2. Compressed inner `tar` extraction. `ExtractWorker3.__run__()` (`qubesadmin/backup/restore.py:718-752`) builds `tar2_cmdline` without an early `--`, appends `--use-compress-program=<filter>` when `self.compressed` is true (without the old trailing space), and appends `['--', inner_name]` once at lines 751-752 (`if tar2_cmdline[0] == 'tar': tar2_cmdline.extend(['--', inner_name])`).
3. `backup-path` validation. `_subcomponent = r'[A-Za-z0-9_][A-Za-z0-9_.-]*'` (`qubesadmin/backup/__init__.py:34-37`) requires every component after `/` to begin with `[A-Za-z0-9_]`. All 37 hostile test values raised `QubesValueError`, including `dom0-home/..`, `appvms/..`, `servicevms/..`, `vm-templates/..`, `appvms/.`, `dom0-home/.`, `appvms/-dash`, `dom0-home/-dash`, `..`, `--totals`, `-x`, `/abs`, `/etc/passwd`, the empty string, `vm`, `vm-1`, `vm1/extra`, `vm1/..`, `dom0-home/user/extra`, `dom0-home/user/..`, `appvms/foo/bar`, `vm1\n`, `appvms/foo\n`, `vm1\x00`, `vm١`, `appvms/.hidden`, `dom0-home/.ssh`, `vm1//`, and `appvms//foo`. `None` and all 18 valid R2/R3/R4 layouts were accepted, including `vm0`, `vm1`, `vm123/`, `dom0-home`, `dom0-home/`, `dom0-home/user`, `dom0-home/user/`, `dom0-home/user_1.2-a`, `appvms/my-vm.1`, `appvms/my-vm.1/`, `appvms/work`, `appvms/_vm`, `servicevms/sys-net`, `servicevms/sys-firewall/`, `vm-templates/fedora-40-xfce`, and `vm-templates/debian-12.1/`, plus every domain in `v3-qubes.xml` and `v4-qubes.xml`.
4. `ExtractWorker3.handle_dir()`. `ExtractWorker3._open_dir()` (`qubesadmin/backup/restore.py:478-494`) walks every directory component from `self.base_dir` with `os.open(part, os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW, dir_fd=dir_fd)` and rejects `''`, `'.'`, `'..'`, symlinks, and non-directories. `handle_dir()` (`restore.py:496-546`) opens leaf files at `parent_fd` with `os.O_RDONLY | os.O_NOFOLLOW | os.O_NONBLOCK`, checks `stat.S_ISREG(os.fstat(fd).st_mode)` before `os.fdopen()`, clears `O_NONBLOCK` for regular files, unlinks via `os.unlink(leaf, dir_fd=parent_fd)` only after a successful import, re-checks `dirname` through `_open_dir()` before `shutil.rmtree(os.path.join(self.base_dir, dirname))`, and sets `self.extract_failed = True` (`exitcode == 1`) on every refused entry. End-to-end runs showed no outside read or unlink, no `IsADirectoryError`, no FIFO hang at an intermediate directory or leaf, no FD leaks (`/proc/self/fd` identical before and after), intact sibling VM isolation, and `exitcode == 1` on every refusal.

## Verification checks

### Tree and patch equivalence

- `git --no-optional-locks rev-parse HEAD` gives `d9639bbdc66f23d012111fe2e51f67d9b8026676`.
- `git --no-optional-locks rev-parse 'HEAD^{tree}'` gives `9e70fcf994224ad8839f7a9436d7707e662a20f4`.
- `git --no-optional-locks rev-parse 'HEAD~1^{tree}'` gives `608719b5a5a0d12ff1f91ab3719bc137d71f14ff` (commit `88de8bb38e093eefef942ee54f4ddbf3699b54e6`).
- `git am` of `0001-fix.patch` and `0002-tests.patch` onto `e25f8150ed9631953c43d79fd1939bcd8ce3d510` in an isolated scratch clone exited `0` and produced identical trees (`HEAD~1^{tree}` `608719b5a5a0d12ff1f91ab3719bc137d71f14ff`, `HEAD^{tree}` `9e70fcf994224ad8839f7a9436d7707e662a20f4`).
- Both commits are authored and committed by `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>` with no `Co-authored-by` trailer.

### Compressed inner `tar` extraction

- The whole-directory branch builds `['tar', '-x']` (or `'-t'`), appends `--use-compress-program=gzip` when `self.compressed` is true, then extends `['--', inner_name]`, giving `['tar', '-x', '--use-compress-program=gzip', '--', 'vm1/.']`.
- The single-file branch builds `['tar', '-xvvO']` (or `'-tvvO'`), appends `--use-compress-program=gzip` when compressed, then extends `['--', inner_name]`, giving `['tar', '-xvvO', '--use-compress-program=gzip', '--', 'vm1/notes.txt']`.
- The `dom0-home` branch uses `['cat']` when uncompressed and `[tar_compress_cmd, '-d']` when compressed. `tar2_cmdline[0] == 'tar'` is `False`, so `'--'` and `inner_name` are not appended to `cat` or `<compressor> -d`.
- Empirical runs of `ExtractWorker3(..., compressed=True, compression_filter='gzip')` covered a single file (`vm1/notes.txt.000`), a whole directory (`vm1/..000`), a multi-chunk whole directory (`vm1/..000` and `vm1/..001`), and `dom0-home/user.000` (compressed and uncompressed). Each exited `0` with exact extracted bytes and exact `file_size` propagation to keyword-only `file_size` handlers.
- All 11 non-2GB `ENABLE_SLOW_TESTS=1` tests in `qubesadmin.tests.backup.backupcompatibility` passed: `test_000_qubes_xml_r2`, `test_010_qubes_xml_r4`, `test_210_r2`, `test_220_r2_encrypted`, `test_230_r2_uncompressed`, `test_230_r4`, `test_230_r4_compressed`, `test_230_r4_custom_compression`, `test_230_r4_optional_compression`, `test_230_r4_uncommon_compression`, and `test_230_r4_uncommon_compression_forced`. The run reported `Ran 11 tests in 31.061s - OK`, matching `slow-tests.log`, where `test_300_r4_no_space` is the pre-existing 2 GiB disk-fill test.

### `backup-path` validation

- `_backup_path_re = re.compile(r'(?:vm[0-9]+|dom0-home(?:/' + _subcomponent + r')?|(?:appvms|servicevms|vm-templates)/' + _subcomponent + r')/?')` uses ASCII character classes and `fullmatch()`, and both `Core2Qubes.import_core2_vm()` and `Core3Qubes.import_core3_vm()` call it. This also stops whitespace and newline injection into `tar2qfile` stdin (`restore.py:1090-1091`).
- 37 invalid values were rejected with `QubesValueError` and 18 valid values were accepted, as listed in the summary above.

### `ExtractWorker3._open_dir()` and `handle_dir()`

1. Intermediate directory-component symlink (`appvms/./victim -> <outside_dir>` via real GNU `tar`): `ExtractWorker3` exited `1`, read `0` bytes into the handler, and left `<outside_dir>/notes.txt` intact.
2. Intermediate FIFO at a directory component (`appvms/./victim` is a FIFO): `os.open(..., O_RDONLY | O_DIRECTORY | O_NOFOLLOW, dir_fd=...)` returned `ENOTDIR` immediately without blocking, and the worker exited `1`.
3. Extracted directory at a leaf (`vm1/./notes.txt` is a directory, followed by valid `vm2/..000`): no `IsADirectoryError`, `vm2/notes.txt` was restored intact (`b'vm2-ok'`), and the worker exited `1`.
4. Extracted FIFO at a leaf (`vm1/./notes.txt` is a FIFO via real GNU `tar`): `O_RDONLY | O_NOFOLLOW | O_NONBLOCK` plus `stat.S_ISREG` refused the FIFO immediately without blocking, and the worker exited `1`.
5. Top-level `dirname` symlink (`vm_top -> <outside_dir>`): `_open_dir(['vm_top'])` failed with `ENOTDIR`, skipping both the leaf open and `shutil.rmtree`. The external file stayed intact and `extract_failed == True`.
6. In-process `/proc/self/fd` leak audit across leaf directory, leaf FIFO, leaf symlink, missing optional file, and valid regular file: `fds_before == fds_after` (`True`, zero leaked descriptors), `extract_failed == True`, and `vm_dir` was cleaned up.

## Scope and removal review

### Smallest change and diff scope

Commit 1 (`88de8bb38e`) touches 4 files with `+92/-19`, including 111 changed non-test code lines. It validates `backup-path` at the two `qubes.xml` parser entry points, terminates GNU `tar` options with `'--'` after all flags at both `tar` invocations (`tar1_command` and `tar2_cmdline`), and replaces path-based `open`/`unlink` in `ExtractWorker3.handle_dir()` with `_open_dir()` (`dir_fd` walk with `O_DIRECTORY | O_NOFOLLOW`) plus `O_NOFOLLOW | O_NONBLOCK` regular-file verification.

No smaller diff fixes all three vectors safely. Untrusted `backup-path` enters through two XML parsers (`core2.py` and `core3.py`), member arguments enter two separate `tar` command builders (`tar1_command` and `tar2_cmdline`), and closing intermediate-symlink, directory, and FIFO bugs in `handle_dir()` without fd leaks requires component-by-component `dir_fd` traversal with `O_DIRECTORY | O_NOFOLLOW`, plus `O_NOFOLLOW | O_NONBLOCK` and `fstat` before `fdopen`/`unlink` and before `shutil.rmtree`.

### State ownership and duplicate computation

- `backup-path` validation is owned once by `validate_backup_path()` and `_backup_path_re` in `qubesadmin/backup/__init__.py:34-47`, called at `qubesadmin/backup/core2.py:282-283` and `qubesadmin/backup/core3.py:156-157`.
- The symlink-free directory walk under `ExtractWorker3.base_dir` is owned once by `ExtractWorker3._open_dir()` in `qubesadmin/backup/restore.py:478-494`, called twice inside `handle_dir()` (`restore.py:509` for parent resolution and `restore.py:541` before `shutil.rmtree`).
- Leaf verification and removal live in `handle_dir()` (`qubesadmin/backup/restore.py:506-546`), with a single `os.unlink(leaf, dir_fd=parent_fd)` at `restore.py:529` (down from 3 in round 1).
- The `tar2_cmdline` `'--'` separator is owned once in `ExtractWorker3.__run__()` at `qubesadmin/backup/restore.py:751-752` (down from 2 in round 1).
- The `tar1_command` `'--'` separator is owned once in `BackupRestore._start_retrieval_process()` at `qubesadmin/backup/restore.py:1119`.

### Existing helpers and fixtures

The review searched `qubesadmin/backup/__init__.py`, `core2.py`, `core3.py`, `restore.py`, `dispvm.py`, `qubesadmin/utils.py`, `qubesadmin/exc.py`, `qubesadmin/tools/__init__.py`, and `qubesadmin/tests/backup/*.py`.

The patch reuses `qubesadmin.exc.QubesValueError` (`qubesadmin/backup/__init__.py:26, 46`). `_re_alphanum` (`restore.py:95`) is header-only and unsuitable for slash-delimited backup paths. New tests in `qubesadmin/tests/backup/restore.py:194-405` live inside the existing `TC_00_BackupRestore(qubesadmin.tests.QubesTestCase)`, reuse `self.restore.tmpdir`, `tar_archive()`, `ExtractWorker3`, and `QUEUE_FINISHED`, and factor shared helpers (`check_invalid_backup_paths`, `save_to`, `run_worker`, `run_handle_dir`). Commit 2 adds 235 test code lines in one file.

### Hunks, branches, and tests to delete

None. Every hunk in Commit 1 and every test (`test_040` to `test_049`) in Commit 2 is needed and verified by the before-and-after test check: `test_040`, `test_041`, `test_043`, `test_044`, both subTests of `test_045`, `test_046`, `test_047`, `test_048`, and `test_049` fail or error on base `e25f8150ed`, while `test_042` guards valid R2/R3/R4 backup paths. The round-1 redundant hunks and duplicated test loops are gone.

### Changes beyond the bug

None. There are no out-of-scope behavior changes, packaging or changelog edits, or formatting churn. The patch series is self-contained. If combined with other branches that add tests to `qubesadmin/tests/backup/restore.py`, only the `test_040_*` method numbers at the end of the file would need renumbering.

## Quality gates and read-only checks

`pylint` (`PYTHONDONTWRITEBYTECODE=1 PYTHONPATH=test-packages python3 -B -m pylint --extension-pkg-whitelist=rpm,lxml ...`):

- Touched files (`qubesadmin/backup/__init__.py`, `core2.py`, `core3.py`, `restore.py`, `qubesadmin/tests/backup/restore.py`): `10.00/10` (`0` errors, `0` warnings, `0` duplicated lines).
- Entire `qubesadmin/backup` package: `10.00/10` (`0` errors, `0` warnings).

Unit and compatibility suites:

- `qubesadmin/tests/backup/` (`unittest discover -s qubesadmin/tests/backup -p '*.py' -v`): `Ran 58 tests in 0.130s - OK (skipped=20)`. Commit 1 standalone also passes with `OK (skipped=20)`.
- `qubesadmin.tests.tools.qvm_backup_restore`: `Ran 9 tests in 0.010s - OK`.
- Base-commit check (`HEAD` `qubesadmin/tests/backup/restore.py` on `e25f8150ed` in a scratch clone): `FAILED (failures=9, errors=1)` across all 9 new negative and regression tests (`test_040`, `test_041`, `test_043`, `test_044`, `test_045` x2, `test_046`, `test_047`, `test_048`, `test_049`).
- `ENABLE_SLOW_TESTS=1` compatibility suite (11 R2/R4 XML and full `tar`, `gzip`, `openssl`, `scrypt` restore tests): `Ran 11 tests in 31.061s - OK`.

Target repository integrity:

- `git --no-optional-locks status --ignored --porcelain` is empty.
- `git --no-optional-locks rev-parse 'HEAD^{tree}'` is `9e70fcf994224ad8839f7a9436d7707e662a20f4`.

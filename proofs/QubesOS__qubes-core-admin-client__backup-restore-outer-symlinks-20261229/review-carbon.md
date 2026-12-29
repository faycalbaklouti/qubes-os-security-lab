# Cross-Family Review (Gemini 4 Carbon)

- **Target:** `QubesOS/qubes-core-admin-client#575` (`Fixes QubesOS/qubes-issues#11483`), addressing `@DemiMarie`'s review requesting `openat()` with `O_NOFOLLOW` and checks for `.`, `..`, and embedded `/`, matching the unpacker.
- **Reviewed artifact root:** `` (`repo/` and `out/` left strictly read-only).
- **Code Verdict:** **`SHIP`** (exact git tree `a80f84d53d40246d755c8a2c7f8747f2f5296bf9`; Commit 1 `2b6cd49cb9ce6a389837e1b7e4614dd65764b39d` tree `cca46640efa838a5575b1131282f1a1b291ade92`; Commit 2 `5615c1c2978c4549421176977b394fdaf54d2a96` tree `a80f84d53d40246d755c8a2c7f8747f2f5296bf9`).
- **Overall Submission Verdict:** **`CHANGES_NEEDED`** (prose-only updates required in `out/pr-body.md` and `out/reply-demimarie.md` to fold in `out/live-qubes-4.3.2-v2.log` and add `Gemini 4 Carbon` to the AI disclosures; zero changes to `repo/`).

---

## 1. Line-by-Line Code & Security Audit (`0001-Do-not-write-backup-chunks-through-outer-archive-sym.patch`)

### 1.1 `_open_in_tmpdir(self, name: str, flags: int) -> int` (`qubesadmin/backup/restore.py:1208-1232`)
- **Path splitting and component validation:**
  - `*dirs, leaf = name.split('/')` never fails unpacking (even `''.split('/')` yields `['']`, setting `dirs = []`, `leaf = ''`), guarantees no element of `dirs + [leaf]` can contain an embedded `'/'`, and `if any(part in ('', '.', '..') for part in dirs + [leaf]): raise QubesException(...)` rejects empty strings `""`, `"/"`, `"//"`, leading `'/'` (`'/notes.000.enc'`), trailing `'/'` (`'vm1/'`), consecutive slashes (`'vm1//notes.000.enc'`), `'.'`, and `'..'` at any position.
  - Empirically verified against 20 malformed path variants (`""`, `"/"`, `"//"`, `"/a"`, `"a/"`, `"a//b"`, `"a///b"`, `"."`, `"./a"`, `"a/."`, `"a/./b"`, `".."`, `"../a"`, `"a/.."`, `"a/../b"`, `"a/b/../../c"`, `"/."`, `"/.."`, `"./"`, `"../"`): every input raised `QubesException` before opening any descriptor.
- **`dir_fd` lifecycle and zero-leak invariant:**
  - `dir_fd = os.open(self.tmpdir, os.O_RDONLY | os.O_DIRECTORY)` opens the root temporary directory; if this fails, `try` is not entered and 0 descriptors are leaked.
  - Inside `try: ... finally: os.close(dir_fd)`:
    - **0 intermediate directories (`dirs == []`, e.g. `qubes.xml.000.enc`, `backup-header.hmac`):** loop does not execute; `os.open(leaf, flags | os.O_NOFOLLOW, 0o600, dir_fd=dir_fd)` runs against `self.tmpdir`, and `finally` closes `dir_fd` on both return and `OSError`.
    - **1, 2, or N intermediate directories:** at the start of each iteration, `dir_fd` is the sole open directory descriptor. If `next_fd = os.open(part, os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW, dir_fd=dir_fd)` raises `OSError` (`ENOENT`, `ENOTDIR` on a regular file or symlinked directory, `EACCES`), `next_fd` is not allocated and `finally` closes `dir_fd`. When `next_fd` succeeds, `os.close(dir_fd)` immediately closes the previous descriptor and `dir_fd = next_fd` restores the single-descriptor invariant before the next step or `os.open(leaf, ...)`.
  - Empirically verified by inspecting `/proc/self/fd` before, during, and after 0..3 directory depths and 9 `OSError` failure modes (missing depth-1/depth-2 dirs, file-as-dir, symlinked depth-1/depth-2 dirs, symlinked leaf with `O_RDONLY` and `O_CREAT|O_EXCL`, existing regular leaf with `O_CREAT|O_EXCL`, missing leaf): exact descriptor count preserved (`8 -> 8`, diff `set()`).

### 1.2 `_verify_and_decrypt` and Asynchronous `launch_scrypt` Descriptor Lifecycle (`restore.py:1261-1281`)
- **Parent `with` block closing `f_in`/`f_out` while `scrypt` runs asynchronously:**
  - `open(filename, 'rb', opener=self._open_in_tmpdir)` passes `O_RDONLY | O_CLOEXEC` and `open(output, 'xb', opener=self._open_in_tmpdir)` passes `O_CREAT | O_EXCL | O_WRONLY | O_CLOEXEC` (with mode `0o600` and `O_NOFOLLOW` enforced in `_open_in_tmpdir`).
  - If opening `f_out` raises `OSError` (e.g. `FileExistsError` on an existing file or symlink, including degenerate `vm1/.enc` where `os.path.splitext` returns `('vm1/.enc', '')`) or `QubesException`, Python unwinds `f_in.__exit__()` immediately, closing `f_in`.
  - Inside the `with` block, `launch_scrypt('dec', '-', '-', passphrase, stdin=f_in.fileno(), stdout=f_out.fileno())` invokes `launch_proc_with_pty` -> `subprocess.Popen`. In CPython, `_posixsubprocess.fork_exec` duplicates `stdin` onto child fd 0 and `stdout` onto child fd 1 (clearing `FD_CLOEXEC`) and blocks on `errpipe_read` until the child's `execve("scrypt", ...)` succeeds *before* `Popen.__init__` returns (`launch_scrypt` then also reads the passphrase prompt from `p.stderr` and writes the passphrase to `pty`).
  - Consequently, exiting the `with` block before `p.communicate()` closes **only** the parent's `f_in` and `f_out` descriptors while the running `scrypt` child keeps open fds 0 and 1 on those exact open file descriptions.
  - Empirically verified on a 256 KiB chunk: immediately after exiting `with` (while `p.poll() is None`), parent `f_in`/`f_out` fds were confirmed closed in `/proc/self/fd`, child `/proc/<pid>/fd/{0,1}` pointed to `async.000.enc` and `async.000`, decryption completed with `returncode == 0` and bit-identical plaintext, and `/proc/self/fd` after `p.communicate()` + `p.pty.close()` had zero leaked descriptors.

### 1.3 Other Paths in `restore.py` and All `launch_scrypt` Callers Across the Repo
- **v2/v3 and header paths:**
  - `_verify_hmac` with `algorithm == 'scrypt'` (`restore.py:1166-1176`, used for `backup-header.hmac`) delegates directly to `self._verify_and_decrypt(hmacfile, HEADER_FILENAME + '.dec')`, so header decryption now also uses `_open_in_tmpdir` + `'xb'` (`O_EXCL | O_NOFOLLOW`).
  - `_verify_hmac` with `algorithm != 'scrypt'` (`restore.py:1178-1205`, v2/v3 backups) opens `filename` and `hmacfile` read-only and runs `openssl dgst` to `stdout=subprocess.PIPE` without writing any file to `self.tmpdir`. Likewise, `ExtractWorker3` in v3 pipes `cat | openssl enc -d | tar` over pipes after HMAC verification.
  - Post-scrypt `os.unlink(fulloutput)` (on `p.returncode != 0`) and `os.unlink(fullname)` (on `p.returncode == 0`) execute only after `_open_in_tmpdir` verified every component of `filename` and `output` is free of `''`/`.`/`..` and every parent directory under `self.tmpdir` is a real directory (`O_DIRECTORY | O_NOFOLLOW`). Empirically verified on GNU `tar 1.35` with `-ixvk` that a concurrent/subsequent archive member cannot replace an existing directory with a symlink (`tar: vm1: Cannot open: File exists`, `rc=2`), cannot extract through a prior symlink (`tar: vm1/a.enc: Cannot open: Not a directory`, `rc=2`), and cannot create hardlinks escaping `-C tmpdir` (`Removing leading '/'` / `'../'`, `rc=2`). `os.unlink` itself never follows leaf symlinks.
- **Exhaustive `launch_scrypt` caller check across `qubes-core-admin-client`:**
  - Searched all 180 files in `qubes-core-admin-client`: `BackupRestore._verify_and_decrypt` (`qubesadmin/backup/restore.py:1266`) is the **only** caller of `launch_scrypt` in the repository.
  - Changing `launch_scrypt` to omit `output_name` on the CLI when `output_name == '-'` (`if output_name != '-': command_line.append(output_name)`) fixes a pre-existing bug for any pipe caller (`action == 'enc'` or `'dec'` with `output_name == '-'`), because the `scrypt` CLI treats a second `-` argument as a literal file path `./-` rather than `stdout`. Verified all 4 combinations (`enc` pipe, `dec` pipe, `enc`/`dec` file paths, `dec` explicit fds) against `/usr/bin/scrypt`: all succeeded with `rc == 0` and 0 FD leaks.

---

## 2. Removal-Only Shape Review (`style-check --kind shape` & 5 C5.5 Questions)

- **`style-check --kind shape` outputs:**
  - `base..commit1` (`tree: cca46640efa838a5575b1131282f1a1b291ade92`): `rc=0`, `0 failures, 1 warning` (`WARN size: 64 changed non-test code lines`).
  - `base..HEAD` (`tree: a80f84d53d40246d755c8a2c7f8747f2f5296bf9`): `rc=0`, `0 failures, 2 warnings` (`WARN size: 64 changed non-test code lines`; `WARN private: 6 added test lines use _private names`), `INFO test-ratio: 79 test code lines for 39 non-test lines` (~2.03:1, well within 3:1).
- **Commit separation & identity:**
  - Commit 1 (`2b6cd49cb9ce`): production code only (`qubesadmin/backup/restore.py`, `+52 -12`), author `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, no tool/model `Co-authored-by`.
  - Commit 2 (`5615c1c2978c`): tests only (`qubesadmin/tests/backup/restore.py`, `+96 -0`), same author, clean history.
- **Five C5.5 Shape Questions:**
  1. *Smallest change that fixes the symptom, and whether the diff does only that:* Yes. Implements `@DemiMarie`'s requested `openat()` (`dir_fd`) + `O_NOFOLLOW` component walk and `''`/`.`/`..` check, creates output exclusively (`'xb'`), passes descriptors to `scrypt` via `launch_scrypt` (fixing `output_name == '-'`), and adds `-k` to `tar`. (`WARN size` reason: 39 code lines + 25 docstring/comment lines are the minimum needed for the directory-walk opener and `launch_scrypt` fd parameters.)
  2. *Owner of the state and every place computing/filtering the same thing:* `BackupRestore` owns `self.tmpdir` and chunk verification/decryption (`restore.py:1234-1281`). Component validation and `openat` traversal live in one owner helper `BackupRestore._open_in_tmpdir` (`restore.py:1208-1232`), passed as `opener=self._open_in_tmpdir` for both input and output (`restore.py:1264-1265`). Duplicated logic count: 0 (`pylint` duplication `0.000%`, `style-check` `prod-copy`/`same-stmt`/`test-copy` = 0).
  3. *Existing helpers/fixtures searched and reused:* Searched `qubesadmin/backup/` and `qubesadmin/utils.py` (the C unpacker is in `qubes-core-agent-linux`, not Python `qubesadmin`). Reuses `QubesException`, `launch_scrypt`, `launch_proc_with_pty`, Python's `open(..., opener=...)` / `os.open(..., dir_fd=...)`, and `TC_00_BackupRestore` (`self.restore`, `tar_archive`, `BackupRestore._save_qubes_xml`). (`WARN private` reason: `qubesadmin/tests/backup/restore.py` already carries `# pylint: disable=missing-docstring,protected-access` and tests `_restore_vm_data` directly on `base`; calling `_verify_and_decrypt` directly in `test_042`/`test_043` is necessary because GNU `tar` itself will not extract directory-symlink traverses or `..` paths.)
  4. *Hunks, branches, or tests to delete:* None. Every hunk in `restore.py` and every test (`test_040`..`test_043`) earns its place.
  5. *Changes beyond the bug:* None.
- **Shape Verdict:** **`ship`** for tree `a80f84d53d40246d755c8a2c7f8747f2f5296bf9`.

---

## 3. Independent Test, Lint & Live-Evidence Verification

- **Commit 1 standalone (`2b6cd49cb9ce`):**
  - `pylint --rcfile .pylintrc --extension-pkg-whitelist=rpm,lxml qubesadmin/backup/restore.py`: **`10.00/10`** (`rc=0`, 0 messages).
  - `python3 -m unittest -v qubesadmin.tests.backup.restore`: **`Ran 9 tests in 0.042s — OK`** (`rc=0`).
- **Commit 2 / HEAD (`5615c1c2978c`):**
  - `pylint --rcfile .pylintrc --extension-pkg-whitelist=rpm,lxml qubesadmin/backup/restore.py qubesadmin/tests/backup/restore.py`: **`10.00/10`** (`rc=0`, 0 messages).
  - `python3 -m unittest -v qubesadmin.tests.backup.restore`: **`Ran 13 tests in 0.697s — OK`** (`rc=0`).
  - Full `qubesadmin/tests/backup` discovery: **`Ran 52 tests in 0.758s — OK (skipped=20)`** (`rc=0`).
- **Three-arm verification (`Commit 2` tests run on unmodified `base` `e25f8150ed96`):**
  - `test_040_local_archive` passes (`ok`), while `test_041_local_archive_symlink`, `test_042_local_archive_dir_symlink`, and all 5 subtests of `test_043_invalid_chunk_path` fail (`FAILED (failures=7)`, `rc=1`).
- **Live Qubes OS 4.3.2 `dom0` log inspection (`out/live-qubes-4.3.2-v2.log` vs `out/pr-body.md`):**
  - `out/live-qubes-4.3.2-v2.log` records a complete live Qubes OS 4.3.2 `dom0` test (`qubes-release-4.3-6.fc41`, `python3-qubesadmin-4.3.35-1.fc41`, `scrypt-1.3.3-1.fc41`, `tar-1.35-4.fc41`, KSM `0`) on **this exact directory-walk version**:
    - Before fix: `qvm-backup-restore --verify-only` overwrote the leaf-symlink target (`victim_bytes: 38472 OVERWRITTEN: True`), and `_verify_and_decrypt` traversed a symlinked directory (`dom0-home -> victim-dir`, `DIR_SYMLINK_RESULT=ALLOWED files=['user.000']`).
    - After fix: `qvm-backup-restore --verify-only` refused the leaf symlink (`[Errno 17] File exists: 'user.000'`, `OVERWRITTEN: False`, `b'ORIGINAL_DOM0_SECRET\n'`), `_verify_and_decrypt` refused the symlinked directory (`[Errno 20] Not a directory: 'dom0-home'`, `DIR_SYMLINK_RESULT=REFUSED`), and a clean real dom0 backup passed `qvm-backup-restore --verify-only --dom0-home` (`rc: 0`) before restoring stock `restore.py` (`SHA256 VERIFIED`).
  - **Mismatch in `out/pr-body.md` (blocking prose update):** `out/pr-body.md` was drafted before `live-qubes-4.3.2-v2.log` ran, so it still states *"The earlier live run in dom0 ... used the first version of this change ... It has not been repeated for the directory walk"* and only folds the v1 before-fix trace. A Claude Sonnet 5.6/5.5 writer step must update `out/pr-body.md` to report the v2 live `dom0` before/after/regression results, drop the v1 history diary (D2.9), and link the public tracker proof page.

---

## 4. Prose & Mechanical `style-check` Audit

- **`commit1-msg.txt` (`--kind commit-msg --repo QubesOS/qubes-core-admin-client`):** `rc=0`, **`0 failures, 0 warnings`** (57-char subject).
- **`commit2-msg.txt` (`--kind commit-msg --repo QubesOS/qubes-core-admin-client`):** `rc=0`, **`0 failures, 0 warnings`** (57-char subject).
- **`out/pr-body.md` (`--kind pr-body --repo QubesOS/qubes-core-admin-client --title "Do not write backup chunks through outer-archive symlinks [sec:low]"`):** `rc=0`, **`0 failures, 1 warning`**:
  - `WARN W11 identifier_density: [high] line 5` (3 backticked items in one sentence: `` `.` ``, `` `..` ``, `` `O_NOFOLLOW` ``).
  - **Blocking disclosure update:** `Written with AI assistance:` currently credits `Claude Sonnet 5.5` and `GPT 6.3 Astra` only; update to credit **`Gemini 4 Carbon`** alongside `GPT 6.3 Astra` (and add `Gemini 4 Carbon` to the proof page's per-step model table).
- **`out/reply-demimarie.md` (`--kind reply --repo QubesOS/qubes-core-admin-client`):** `rc=0`, **`0 failures, 1 warning`**:
  - `WARN W11 identifier_density: [high] line 1` (3 backticked items in one sentence: `` `O_NOFOLLOW` ``, `` `.` ``, `` `..` ``).
  - **Blocking disclosure update:** `Written with AI assistance (...)` currently credits `Claude Sonnet 5.5` and `GPT 6.3 Astra` only; update to credit **`Gemini 4 Carbon`** alongside `GPT 6.3 Astra`.
  - When Claude Sonnet 5.6/5.5 updates `pr-body.md` and `reply-demimarie.md`, split those two sentences so each carries at most two backticked tokens (clearing `W11`), then re-run `style-check`.

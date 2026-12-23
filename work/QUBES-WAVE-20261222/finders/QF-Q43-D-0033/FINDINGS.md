# Findings: Q43-D-0033 (`qubes-linux-utils/qrexec-lib/unpack.c:1-393`)

## LEAD Q43-D-0033-01 | qubes-linux-utils/qrexec-lib/unpack.c:148 | Unpacker preserves untrusted S_ISUID/S_ISGID/S_ISVTX mode bits via fchmod(fd, mode & 07777)

- **Trust boundary & call chain**:
  - `cross-qube RPC` (`compromised source AppVM -> target AppVM / DispVM / VaultVM`):
    `qubes.Filecopy` (`qubes-core-agent-linux/qubes-rpc/qubes.Filecopy:11`) -> `qfile-unpacker.c:main:232` -> `unpack.c:do_unpack_ext:381` -> `unpack.c:process_one_file:347,351` -> `unpack.c:process_one_file_reg:247` / `unpack.c:process_one_file_dir:283` -> `unpack.c:fix_times_and_perms:148`.
  - `guest -> dom0` (`compromised UpdateVM / BackupVM / AppVM -> dom0`):
    `qfile-dom0-unpacker` (`qubes-core-admin-linux`) -> `unpack.c:do_unpack_ext:381` -> `unpack.c:process_one_file:347,351` -> `unpack.c:process_one_file_reg:247` / `unpack.c:process_one_file_dir:283` -> `unpack.c:fix_times_and_perms:148`.

- **Attacker-controlled input, vulnerable code, and defect**:
  - The sending qube controls `untrusted_hdr->mode` (a 32-bit field in `struct file_header` read from stdin at `unpack.c:372`).
  - Vulnerable code (`qubes-linux-utils/qrexec-lib/unpack.c:146-151`):
    ```c
    /* Do not change the mode of symbolic links */
    if (!S_ISLNK(untrusted_hdr->mode) &&
            fchmod(fd, untrusted_hdr->mode & 07777))
        do_exit(errno, untrusted_name);
    if (futimens(fd, times))  /* as above */
        do_exit(errno, untrusted_name);
    ```
  - Masking with `07777` instead of `0777` (or stripping `07000`) allows an untrusted peer qube to set `S_ISUID` (`04000`), `S_ISGID` (`02000`), and `S_ISVTX` (`01000`) on any regular file or directory it unpacks, and `fchmod()` ignores `umask`. Because the unpacker process owns the newly created inode (`uid:gid`), Linux permits setting `S_ISUID` and `S_ISGID` even after dropping root privileges (`setuid(uid)` in `qfile-unpacker.c:227`). In contrast, `qubes-linux-utils/kernel-modules/genfs.c:308-311` in the same repository explicitly rejects `07000` bits.

- **Preconditions under Qubes OS defaults & unverified assumptions**:
  - Requires a user-approved `qubes.Filecopy` transfer (or a `qfile-dom0-unpacker` transfer from an untrusted VM/UpdateVM/BackupVM).
  - Under Qubes OS defaults, practical exploitation is strongly mitigated:
    1. In standard AppVMs/VaultVMs, `/rw`, `/home`, and `/tmp` are mounted `nosuid,nodev` (`qubes-core-agent-linux/filesystem/fstab:8`, `vm-systemd/home.mount:8`, `vm-systemd/tmp.mount.d/30_qubes.conf:4`), `~/QubesIncoming` and `~/QubesIncoming/<vm>` are created mode `0700` owned by `user`, and default templates have one interactive user with passwordless `sudo`.
    2. In dom0, `qubes.ReceiveUpdates` and `qvm-backup-restore` unpack into private `0700` temporary directories and never execute unpacked files; `qvm-copy-from-vm` unpacks into `0700` `~/QubesIncoming/<vm>`.
  - Security impact requires an additional non-default condition: (a) invoking `qfile-unpacker <uid> <dir>` or `qfile-dom0-unpacker <uid> <dir>` targeting a shared directory on a non-`nosuid` filesystem (e.g., `/var/tmp` or `/` in dom0 or an AppVM; note `qfile-unpacker.c:209` `MS_BIND | MS_NOSUID` without a separate `MS_REMOUNT` does not add `nosuid`), OR (b) the receiving user moving an unpacked `04755` file across filesystems onto a non-`nosuid` world-accessible directory (e.g., `mv` from `/home/user/QubesIncoming/<vm>/` to `/var/tmp/`, which preserves `S_ISUID` for owned files) inside a multi-user VM or VM with a compromised low-privilege service account.
  - Unverified assumption: whether any non-default Qubes tool or admin script invokes `qfile-unpacker` or `qfile-dom0-unpacker` directly on a non-`nosuid`, world-traversable directory.

- **Decisive verification observation**:
  - Feed `do_unpack_ext(COPY_ALLOW_DIRECTORIES | COPY_ALLOW_SYMLINKS)` a valid `struct file_header` for a regular file with `mode = S_IFREG | 04755` (and a directory pair with `mode = S_IFDIR | 02777`) and inspect `stat(2)` on the unpacked entries: before a fix, `st_mode & 07777` equals `04755` (`S_ISUID` set) and `02777` (`S_ISGID` set); after stripping `07000` (masking with `0777`), `st_mode & 07000 == 0`.

- **Duplicate check**:
  - Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`: **new** for `qubes-linux-utils` (`unpack.c`). Not previously reported or patched in `history.tsv` or `ref/tracker/` (an analogous `S_ISUID|S_ISGID|S_ISVTX` strip was only applied to community tool `wyng-backup` in Advisory 55).

- **Comparison with `r44`**:
  - **Same vulnerable code present in `r44`**: `trees/r44/qubes-linux-utils/qrexec-lib/unpack.c:155` still executes `fchmod(fd, untrusted_hdr->mode & 07777)`.

- **Cross-repo variant check**:
  - `qubesidx.py similar r43:qubes-linux-utils/qrexec-lib/unpack.c:fix_times_and_perms`: top hits are the sibling functions in `unpack.c` (`process_one_file_dir`, `process_one_file_reg`, `process_one_file_link`, `process_one_file`, `set_procfs_fd`, `validate_utime_nsec`, `do_unpack`, `do_unpack_ext`) and `qubes-core-qrexec/libqrexec/exec.c:fix_fds` (FD setup only, clean).
  - `qubesidx.py query --tree all "fchmod mode 07777 setuid setgid untrusted file permissions"` + `rg` for `fchmod`/`chmod` across `qubes-linux-utils` and `qubes-core-agent-linux`:
    - `r44:qubes-linux-utils/qrexec-lib/unpack.c:fix_times_and_perms:138-159` — **same defect** (line 155).
    - `r43:qubes-linux-utils/kernel-modules/genfs.c:308-311` — checked; explicitly errors on `inode.i_mode & 07000` (clean).
    - `r43:qubes-core-agent-linux/qubes-rpc/vm-file-editor.c:171` — checked; hardcoded `chmod(filename, 0400)` (clean).
    - `r44:qubes-core-admin/linux/aux-tools/fix-dir-perms.sh:2-18` — checked; static hardcoded dom0 directory permissions (clean).
    - `r43`/`r44:qubes-core-agent-linux/qubes-rpc/qfile-unpacker.c:prepare_creds_return_dir` — checked; drops UID/GID/fsuid only, no `fchmod` (clean).

- **Confidence**: `low` — the code defect is 100% confirmed, but security impact under Qubes OS defaults is low/hardening-only because `/home`, `/rw`, and `/tmp` are mounted `nosuid,nodev` and `QubesIncoming` is `0700`, requiring non-default destination paths or a cross-FS move in a multi-user VM to exploit `S_ISUID`/`S_ISGID`.

---

## LEAD Q43-D-0033-02 | qubes-linux-utils/qrexec-lib/unpack.c:272 | Per-directory heap memory leak (up to 16 KiB/dir) and unguarded close(AT_FDCWD) in process_one_file_dir

- **Trust boundary & call chain**:
  - `cross-qube RPC` (`compromised source AppVM -> target AppVM / DispVM / VaultVM`):
    `qubes.Filecopy` (`qubes-core-agent-linux/qubes-rpc/qubes.Filecopy:11`) -> `qfile-unpacker.c:main:232` -> `unpack.c:do_unpack_ext:381` -> `unpack.c:process_one_file:351` -> `unpack.c:process_one_file_dir:265-275`.
  - `guest -> dom0` (`compromised BackupVM / AppVM -> dom0` when `qfile-dom0-unpacker` is invoked without `--only-regular-files`):
    `qfile-dom0-unpacker` -> `unpack.c:do_unpack_ext:381` -> `unpack.c:process_one_file:351` -> `unpack.c:process_one_file_dir:265-275`.

- **Attacker-controlled input, vulnerable code, and defect**:
  - The sending qube controls the number of `S_IFDIR` headers and each directory path `untrusted_name` (up to `MAX_PATH_LENGTH - 1 = 16383` bytes).
  - Vulnerable code (`qubes-linux-utils/qrexec-lib/unpack.c:262-276`):
    ```c
    int rc = qubes_pure_validate_file_name_v2((const uint8_t *)untrusted_name, flags);
    if (rc != 0)
        do_exit(rc, untrusted_name); /* FIXME: better error message */
    if ((path_dup = strdup(untrusted_name)) == NULL)
        do_exit(ENOMEM, untrusted_name);
    safe_dirfd = opendir_safe(AT_FDCWD, path_dup, &last_segment);

    // fix perms only when the directory is sent for the second time
    // it allows to transfer r.x directory contents, as we create it rwx initially
    struct stat buf;
    if (!mkdirat(safe_dirfd, last_segment, 0700)) {
        close(safe_dirfd);
        return;
    }
    ```
  - On every newly created directory (`mkdirat` returns `0`), `process_one_file_dir` returns at line `274` without calling `free(path_dup)`, leaking `strlen(untrusted_name) + 1` bytes (up to 16 KiB) per directory until the unpacker exits.
  - Line `273` also calls `close(safe_dirfd)` unconditionally even when `safe_dirfd == AT_FDCWD` (`-100`, for top-level directories), producing a harmless `EBADF` (compare line `285`: `if (safe_dirfd != AT_FDCWD) close(safe_dirfd);`).
  - Separately at line `264`, `do_exit(rc, untrusted_name)` omits the unary minus on `rc` (which is negative errno from `qubes_pure_validate_file_name_v2`), unlike `process_one_file_reg:200` (`do_exit(-ret, ...)`) and `process_one_file_link:318` (`do_exit(-rc, ...)`), transmitting a negative errno wrapped to `uint32_t` over the wire (functional bug only).

- **Preconditions under Qubes OS defaults & unverified assumptions**:
  - In `qubes.Filecopy` (`qfile-unpacker`), `COPY_ALLOW_DIRECTORIES` is enabled by default (`qfile-unpacker.c:108`) and `set_size_limit()` is never called (`files_limit == 0`, unlimited). After the user approves a file copy from an untrusted qube, the sender can create a deep directory prefix (~16 KiB) and send tens of thousands of child directories to leak hundreds of MiB to GiB of heap RAM in the target qube's `qfile-unpacker` process until `ENOMEM` or OOM kill (memory is reclaimed once `qfile-unpacker` exits).
  - In dom0 (`qfile-dom0-unpacker`), `qubes.ReceiveUpdates` passes `--only-regular-files` (disabling `COPY_ALLOW_DIRECTORIES`), and default invocations bound header count with `UPDATES_MAX_FILES`; unbounded leakage in dom0 requires directories allowed and `UPDATES_MAX_FILES=0` (e.g., `qvm-backup-restore --ignore-size-limit`).

- **Decisive verification observation**:
  - Run `do_unpack_ext(COPY_ALLOW_DIRECTORIES | COPY_ALLOW_SYMLINKS)` under LeakSanitizer (`-fsanitize=address,leak`) on a qfile stream containing one top-level directory (`"newdir"`) and one nested directory (`"newdir/child"`): before a fix, LeakSanitizer reports direct leaks allocated at `unpack.c:265` (`strdup`) and `strace` shows `close(-100) = -1 EBADF`; after adding `if (safe_dirfd != AT_FDCWD) close(safe_dirfd); free(path_dup);` before `return;`, LeakSanitizer reports 0 leaks and 0 `close(-100)` calls.

- **Duplicate check**:
  - Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`: **already recorded in tracker, not yet reported/fixed upstream**.
    - Documented in `ADV:50-LOW-linux-utils-utf8-unpacker-qrexec-u2f-split-gpg2-and-rpm-oxide` (`ref/tracker/advisories/02-outside-threat-model-worth-fixing/50-LOW-linux-utils-utf8-unpacker-qrexec-u2f-split-gpg2-and-rpm-oxide.md:38`, rated `LOW` / outside QSB threat model because memory is freed when the unpacker exits).
    - Patched locally in `ref/tracker/patches/qubes-linux-utils.patch` and `ref/tracker/patches/verified/post-saturation/p5-ipc-userspace/`, with status "Not reported" upstream.

- **Comparison with `r44`**:
  - **Same vulnerable code present in `r44`**: `trees/r44/qubes-linux-utils/qrexec-lib/unpack.c:413-416` has the identical missing `free(path_dup)` and unguarded `close(safe_dirfd)`, and line `405` has the identical unnegated `do_exit(rc, untrusted_name)`.

- **Cross-repo variant check**:
  - `qubesidx.py similar r43:qubes-linux-utils/qrexec-lib/unpack.c:process_one_file_dir`: checked `unpack.c:process_one_file_reg:189-252` (clean: `if (safe_dirfd != AT_FDCWD) close(safe_dirfd); free(path_dup);`, and `r44` uses `goto out;` on skip too), `unpack.c:process_one_file_link:290-330` (clean: frees `path_dup` and guards `AT_FDCWD`), `pack.c:do_fs_walk:205-239` (clean: frees `newfile` after each recursive call), `qfile-unpacker.c:main` (one-shot startup allocations only).
  - `qubesidx.py query --tree all "strdup early return leak mkdirat early return without free path memory leak"`: checked `unpack.c:opendir_safe` (returns fd to caller, clean), `r44:unpack.c:create_one` / `create_entry` (no heap allocations, clean), `qopen-in-vm.c:recv_file_nowrite` (one-shot single-file allocation before exit, not loop-amplifiable, clean).

- **Confidence**: `low` (as a security vulnerability; `high` that the memory leak exists verbatim) — the leak is indisputable and reachable across `qubes.Filecopy` with no `files_limit`, but memory is confined to the unpacker process and freed on exit, matching Advisory 50's assessment as a low-severity non-QSB resource exhaustion / reliability defect rather than a persistent DoS or memory corruption.

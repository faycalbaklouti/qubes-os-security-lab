# Findings — Chunk Q44-G-0070

Target: `qubes-linux-utils/qrexec-lib/unpack.c:1-536` (`r44`, 23 functions)

No high-confidence QSB-grade cross-boundary compromise (code execution, privilege escalation, directory traversal, symlink escape, or confidentiality leak) was found in `unpack.c`. Two low-confidence / defense-in-depth resource-exhaustion and error-handling leads are recorded below.

---

## LEAD Q44-G-0070-01 | qubes-linux-utils/qrexec-lib/unpack.c:405 | Unbounded heap leak per created directory, close(AT_FDCWD), and un-negated errno in process_one_file_dir()

### Trust boundary and call chain
- **Trust boundary:**
  1. `cross-qube RPC`: Untrusted peer AppVM -> target AppVM / VaultVM (`qubes.Filecopy` -> `qubes-core-agent-linux/qubes-rpc/qfile-unpacker.c:main:305` -> `do_unpack_ext` (`unpack.c:503`) -> `process_one_file` (`unpack.c:473`) -> `process_one_file_dir` (`unpack.c:396`)).
  2. `guest -> dom0`: Compromised backup-storage qube or UpdateVM -> dom0 (`qvm-backup-restore` / `qubes-receive-updates` -> `qfile-dom0-unpacker.c:main:142` -> `do_unpack_ext` -> `process_one_file` -> `process_one_file_dir`).
- **Exact call chain:**
  - `do_unpack_ext()` (`qubes-linux-utils/qrexec-lib/unpack.c:522`) reads each `struct file_header` from stdin (`fd 0`) and invokes `process_one_file(&untrusted_hdr, flags)`.
  - `process_one_file()` (`unpack.c:484-492`) reads `untrusted_namebuf` (up to `MAX_PATH_LENGTH - 1` = `16383` bytes) and when `S_ISDIR(untrusted_hdr->mode) && (flags & COPY_ALLOW_DIRECTORIES)` calls `process_one_file_dir(untrusted_hdr, untrusted_namebuf, validate_flags)`.

### Attacker-controlled input, vulnerable code, and defect
The peer controls the stream of `S_ISDIR` headers and `untrusted_name` strings (up to 16,383 bytes each).

Verbatim vulnerable code (`qubes-linux-utils/qrexec-lib/unpack.c:403-416`):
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

Three defects occur in this function:
1. **Unbounded heap memory leak (`unpack.c:406, 413-416`):** Every time `mkdirat()` succeeds for a new directory (top-level or nested), `process_one_file_dir()` returns early without calling `free(path_dup)`. Each created directory leaks `strlen(untrusted_name) + 1` bytes (up to 16 KiB) until the unpacker exits. When `files_limit == 0` (always true in `qfile-unpacker`, and true in `qfile-dom0-unpacker` under `qvm-backup-restore --ignore-size-limit`), an untrusted sender can drive the unpacker process into arbitrary heap growth / OOM inside the receiving qube or dom0.
2. **Unconditional `close(AT_FDCWD)` (`unpack.c:414`):** For every top-level directory (`untrusted_name` containing no `/`), `opendir_safe()` returns `AT_FDCWD` (`-100`). Line `414` calls `close(safe_dirfd)` without the `if (safe_dirfd != AT_FDCWD)` guard used at line `426`, `process_one_file_reg:388`, and `process_one_file_link:468` (returns harmless `EBADF`).
3. **Un-negated negative errno passed to `do_exit()` (`unpack.c:405`):** `qubes_pure_validate_file_name_v2()` returns negative errno values (`-EILSEQ` = `-84`, `-EINVAL` = `-22`). Unlike `process_one_file_reg:342` and `process_one_file_link:459` (which pass `-rc`), line `405` passes `rc` directly to `do_exit(rc, untrusted_name)`, sending `0xffffffac` in `result_header.error_code` and exiting with `(-84 & 0xff) = 172` instead of `EILSEQ` (`84`).
4. **Related quota note (`unpack.c:422-423`):** On the second pass (`EEXIST`), `total_bytes += buf.st_size` does not check `bytes_limit` (acknowledged by the comment `/* size accumulated after the fact, so don't check limit here */`), though `files_limit` (`do_unpack_ext:520`) bounds directory entries when non-zero.

### Preconditions under Qubes OS defaults
- For `qubes.Filecopy` (`qfile-unpacker`): default policy (`90-default.policy:31`) is `ask`, so the user must approve a file copy from the untrusted peer qube. `files_limit` is `0` (unlimited) by default. Note that creating enough directories to exhaust RAM also consumes filesystem inodes inside `~/QubesIncoming/<vm>`, and memory is reclaimed as soon as `qfile-unpacker` exits.
- For `qfile-dom0-unpacker` in dom0: default `DEFAULT_MAX_UPDATES_FILES = 4096` caps the leak to at most `4096 * 16 KiB = 64 MiB` during normal dom0 updates/backup restores; unbounded growth requires `qvm-backup-restore --ignore-size-limit` (`UPDATES_MAX_FILES=0`), and `qubes-receive-updates` uses `--only-regular-files` (`flags = 0`, disabling `COPY_ALLOW_DIRECTORIES`).
- No unverified assumptions; all call paths and defaults were confirmed from source.

### Decisive verification observation
- Under LeakSanitizer (`-fsanitize=address,leak`), feeding `do_unpack_ext(COPY_ALLOW_DIRECTORIES)` a valid qfile stream containing one or more new `S_ISDIR` entries followed by the `namelen == 0` EOF marker reports a direct leak allocated at `strdup` in `process_one_file_dir` (`unpack.c:406`), proportional to the number of created directories times path length.
- Feeding `do_unpack_ext(COPY_ALLOW_DIRECTORIES)` an `S_ISDIR` entry with an invalid name (e.g., `../bad` or control byte `\x01`) yields `result_header.error_code == (uint32_t)-EILSEQ` (`0xffffffac`) instead of `EILSEQ` (`84`), unlike an `S_ISREG` entry with the same name.

### Duplicate check
- **Already known in tracker (not yet fixed upstream):** Recorded in `/srv/lanes/qubeswave/history.tsv` (`ADV:50-LOW-linux-utils-utf8-unpacker-qrexec-u2f-split-gpg2-and-rpm-oxide`) and `/srv/lanes/qubeswave/ref/tracker/advisories/02-outside-threat-model-worth-fixing/50-LOW-linux-utils-utf8-unpacker-qrexec-u2f-split-gpg2-and-rpm-oxide.md` (plus `verification/02-gemini-4-carbon-c-boundary-review.md` F6/F7) as **LOW / outside Qubes threat model (defense-in-depth)**, never reported upstream and still present unfixed in both `r44` and `r43`.

### Comparison with r43 tree
- **Present identically in `r43`:** `/srv/lanes/qubeswave/trees/r43/qubes-linux-utils/qrexec-lib/unpack.c:262-275` contains the exact same `do_exit(rc, untrusted_name)` (line `264`), missing `free(path_dup)` (lines `272-275`), and unguarded `close(safe_dirfd)` (line `273`).

### Cross-repo variant check
- `qubesidx.py similar r44:qubes-linux-utils/qrexec-lib/unpack.c:process_one_file_dir`: checked hits `process_one_file` (`unpack.c:473`, no `strdup`), `process_one_file_reg` (`unpack.c:331`, frees `path_dup` at `:392`, guards `safe_dirfd != AT_FDCWD` at `:388`, negates `-ret` at `:342`), `process_one_file_link` (`unpack.c:431`, frees `path_dup` at `:470`, guards `safe_dirfd != AT_FDCWD` at `:468`, negates `-rc` at `:459`), `ustar_rd` (`qubes-core-agent-linux/qubes-rpc/tar2qfile.c:419`, frees `path` and `dirbuf` at `:793-794`), and `do_unpack_ext` (`unpack.c:503`, no `strdup`).
- `qubesidx.py query --tree r44 "strdup path_dup mkdirat early return without free"`: checked hits `xstrdup` (`qrexec-client.c:49`), `memdupnul` (`libqrexec/exec.c:525`), `dup_over_fd` (`gpg-common.c:484`), `create_one` (`unpack.c:203`), `create_entry` (`unpack.c:262`), `copy_and_return_nonemptiness` (`qopen-in-vm.c:49`). None share this leak or negative-errno pattern.

### Confidence
- **Low** (as a Qubes security vulnerability; **high** as a confirmed code defect / defense-in-depth bug). The leak is strictly confined to the transient unpacker process's heap and reclaimed on exit, requires user approval for `qubes.Filecopy` or `--ignore-size-limit` in dom0, and does not break isolation or execute code.

---

## LEAD Q44-G-0070-02 | qubes-linux-utils/qrexec-lib/unpack.c:84 | Unbounded polling stall, f_bsize/f_frsize mismatch, and overflow in wait_for_space()

### Trust boundary and call chain
- **Trust boundary:** `guest -> dom0` (compromised backup-storage qube -> dom0 `qvm-backup-restore` via `qfile-dom0-unpacker ... -w 524288000`) and `cross-qube RPC` (untrusted sender -> local unpacker invoked with `-w <margin>`).
- **Exact call chain:**
  - `qvm-backup-restore` (referenced in `ref/tracker` review notes: `qubesadmin/backup/restore.py:1065-1069` invokes `/usr/libexec/qubes/qfile-dom0-unpacker <uid> <tmpdir> -v -w 524288000`) -> `qfile-dom0-unpacker.c:main:132` (`set_wait_for_space(space_margin)`) -> `do_unpack_ext()` (`unpack.c:503`) -> `process_one_file()` (`unpack.c:488`) -> `process_one_file_reg()` (`unpack.c:371-374`) -> `wait_for_space(fdout, untrusted_hdr->filelen + opt_wait_for_space_margin)` (`unpack.c:84-98`).
  - Also reachable whenever `qfile-unpacker` is invoked with `-w` / `--wait-for-space` (`qubes-core-agent-linux/qubes-rpc/qfile-unpacker.c:65, 147, 199`).

### Attacker-controlled input, vulnerable code, and defect
The untrusted sender controls `untrusted_hdr->filelen` (any value up to `bytes_limit` when set, or up to `LLONG_MAX` when `bytes_limit == 0`, e.g., `qvm-backup-restore --ignore-size-limit` or `qfile-unpacker -w`).

Verbatim vulnerable code (`qubes-linux-utils/qrexec-lib/unpack.c:84-98` and `371-374`):
```c
static int wait_for_space(int fd, unsigned long how_much) {
    int counter = 0;
    struct statvfs fs_space;
    do {
        if (fstatvfs(fd, &fs_space) == -1) {
            perror("fstatvfs");
            return -1;
        }
        // TODO: timeout?
        if (counter > 0)
            usleep(1000000);
        counter++;
    } while (fs_space.f_bsize * fs_space.f_bavail < how_much);
    return 0;
}
```
```c
    if (opt_wait_for_space_margin) {
        wait_for_space(fdout,
            untrusted_hdr->filelen + opt_wait_for_space_margin);
    }
```

Four related defects in `wait_for_space()` and its call site:
1. **Indefinite hang without timeout or peer-EOF check (`unpack.c:87-96`):** If the untrusted sender sends a single 32-byte `S_ISREG` header advertising `filelen` larger than `(available_space - opt_wait_for_space_margin)` — even if the sender immediately closes stdin or never sends any payload — `wait_for_space()` sleeps in a 1-second loop forever before reading a single byte of file data. In dom0 `qvm-backup-restore --ignore-size-limit` (where `bytes_limit == 0`, so `filelen` can be up to `LLONG_MAX` = 8 EiB), or whenever `bytes_limit` is `DEFAULT_MAX_UPDATES_BYTES` (4 GiB) or larger than free space minus 500 MiB, the dom0 unpacker hangs permanently (note the author's own `// TODO: timeout?` at line `92`).
2. **Wrong `statvfs` unit (`f_bsize` vs `f_frsize`, `unpack.c:96`):** POSIX specifies that `f_bavail` is measured in units of `f_frsize` (fundamental filesystem block size), not `f_bsize` (preferred I/O block size). On filesystems where `f_bsize > f_frsize` (e.g., certain FUSE/NFS/ZFS configurations), `f_bsize * f_bavail` overestimates available space and lets `copy_file` proceed into `ENOSPC` instead of waiting.
3. **Unchecked multiplication overflow (`unpack.c:96`) and caller addition wrap (`unpack.c:373`):** `fs_space.f_bsize * fs_space.f_bavail` has no overflow check (on 64-bit systems, large `f_bsize * f_bavail` would wrap only on huge/synthetic filesystems; on 32-bit architectures `unsigned long` wraps at 4 GiB, causing `wait_for_space()` to either hang or pass erratically). At `unpack.c:373`, if a caller passes `opt_wait_for_space_margin > (ULONG_MAX - LLONG_MAX)` (possible in `qfile-dom0-unpacker.c:125` which uses `strtoul` up to `ULONG_MAX`), `untrusted_hdr->filelen + opt_wait_for_space_margin` wraps in `unsigned long`, bypassing the wait-for-space margin entirely.
4. **Ignored error return (`unpack.c:372`) & signed `counter` overflow (`unpack.c:85, 95`):** `wait_for_space()` returns `-1` when `fstatvfs()` fails, but `process_one_file_reg:372` discards the return value and proceeds straight into `copy_file()`.

### Preconditions under Qubes OS defaults
- Stock `qubes.Filecopy` (`qubes-core-agent-linux/qubes-rpc/qubes.Filecopy:11`) invokes `/usr/lib/qubes/qfile-unpacker` **without** `-w`, so `opt_wait_for_space_margin == 0` and `wait_for_space()` is NOT reached during normal `qvm-copy`.
- `qvm-backup-restore` in dom0 DOES invoke `qfile-dom0-unpacker <uid> <tmpdir> -v -w 524288000` (500 MiB margin) when restoring a backup stored in an untrusted qube (and without `bytes_limit` when `--ignore-size-limit` is passed). However, the attacker is already the backup-storage qube supplying the stream to a user-initiated `qvm-backup-restore`, and a malicious sender could already stall `read()` simply by keeping stdin open without sending bytes — the main difference is that `wait_for_space()` stalls indefinitely even *after* the sender disconnects (EOF) or crashes, and leaves the dom0 `qfile-dom0-unpacker` process and backup restore job hung until manually killed.
- Assumption not directly verified in this tree: `qubes-core-admin-client/qubesadmin/backup/restore.py` is outside the `r44` snapshot directory; its `-w 524288000` invocation was confirmed from `/srv/lanes/qubeswave/ref/tracker/verification/verified-patches/saturation/reviews/10-opus-review-s5b-core-admin-builder.md:65`.

### Decisive verification observation
- Call `set_wait_for_space(524288000)` and `do_unpack_ext(0)` with a single `S_ISREG` header advertising `filelen = LLONG_MAX` (or any `filelen` exceeding current free space) followed immediately by EOF on stdin: `do_unpack_ext` never returns `LEGAL_EOF` and remains stuck in `wait_for_space` calling `fstatvfs` + `usleep(1000000)` indefinitely.
- Checking `statvfs` calculation: compare `f_frsize * f_bavail` vs `f_bsize * f_bavail` on a filesystem where `f_bsize != f_frsize`, and verify that `fstatvfs` failure (`-1`) is ignored by `process_one_file_reg:372`.

### Duplicate check
- **New (not in `history.tsv` or `ref/tracker`):** Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` for `wait_for_space`, `fstatvfs`, and `opt_wait_for_space_margin`; no prior advisory, QSB, or PR reports these `wait_for_space()` defects.

### Comparison with r43 tree
- **Present identically in `r43`:** `/srv/lanes/qubeswave/trees/r43/qubes-linux-utils/qrexec-lib/unpack.c:77-91` and `:227-230` contain the exact same `wait_for_space()` implementation and call site.

### Cross-repo variant check
- `qubesidx.py similar r44:qubes-linux-utils/qrexec-lib/unpack.c:wait_for_space`: checked hits `set_wait_for_space` (`unpack.c:68`), `set_wait_for_space_str` (`qfile-unpacker.c:54`), `copy_and_return_nonemptiness` (`qopen-in-vm.c:49`), and `libvchan_buffer_space` (`qubes-core-vchan-xen/vchan/io.c:454`, `windows/src/io.c:135`). None share this polling/statvfs pattern.
- `qubesidx.py query --tree r44 "fstatvfs f_bsize f_bavail loop wait for disk space without timeout"` and `rg statvfs|fstatvfs` across `r44`: checked `qubes-core-admin/qubes/storage/file.py:218-227` (`FilePool.size`/`usage` properly use `statvfs.f_frsize`, not `f_bsize`), `qubes-core-admin/qubes/storage/reflink.py:143`, and `qfile-dom0-unpacker.c:89` (outside `r44` tree, note that `qfile-dom0-unpacker.c:89` also uses `st.f_bfree * st.f_bsize * 0.90` instead of `f_frsize`).

### Confidence
- **Low** (as a security vulnerability; **medium** as a robustness/DoS bug). Not reachable under default `qubes.Filecopy` (which omits `-w`); during `qvm-backup-restore` from a qube it causes at most a transient hang of the single restore process (no persistent cross-qube DoS, memory corruption, or isolation break), and an active malicious backup-storage qube could already stall the restore by withholding bytes over qrexec.

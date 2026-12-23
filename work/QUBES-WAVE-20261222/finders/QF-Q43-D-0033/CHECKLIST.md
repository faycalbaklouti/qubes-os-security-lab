# Bug-Class Sweep Checklist: Q43-D-0033 (`qubes-linux-utils/qrexec-lib/unpack.c:1-393`)

Chunk: `Q43-D-0033` | Tree: `r43` | Class: `R43D` | 393 lines | 17 functions

## a. C memory & integer safety
- **Static & stack buffers (`unpack.c:22`, `294`, `335`, `345`, `299`, `307`)**:
  - `untrusted_namebuf[MAX_PATH_LENGTH]` (`16384` bytes): `process_one_file:335` rejects `untrusted_hdr->namelen > MAX_PATH_LENGTH - 1` (`ENAMETOOLONG`) before `read_all_with_crc(0, untrusted_namebuf, namelen)` (`343`) and `untrusted_namebuf[namelen] = 0` (`345`). No buffer overflow or off-by-one NUL write (also safe when `namelen == 0` because `do_unpack_ext:373` breaks on `namelen == 0` before calling `process_one_file`).
  - `untrusted_content[MAX_PATH_LENGTH]` (`294`): `process_one_file_link:299` rejects `untrusted_hdr->filelen > MAX_PATH_LENGTH - 1` before `read_all_with_crc` (`305`) and `untrusted_content[filelen] = 0` (`307`). Safe even when `filelen == 0` (`read_all` returns 1 immediately; `symlinkat("", ...)` fails with `ENOENT`).
  - `fd_str[11]` (`241-243`): `fdout >= 0` (`219`); max 32-bit signed `int` (`2147483647`) is 10 digits + NUL = 11 bytes, and `snprintf` return is checked against `sizeof(fd_str)` before `linkat`.
- **Integer overflow, truncation & signedness**:
  - `process_one_file_reg:223-226`: `untrusted_hdr->filelen > LLONG_MAX` bounds the `uint64_t -> long long` conversion passed to `copy_file` (`232`), and `bytes_limit && total_bytes > bytes_limit - untrusted_hdr->filelen` avoids addition overflow because `untrusted_hdr->filelen <= bytes_limit` is checked on line `223`.
  - `process_one_file_reg:227-230` & `wait_for_space:77-91`: on x86_64 (`unsigned long` is 64-bit), `filelen <= LLONG_MAX` plus `qfile-unpacker.c:59`'s `opt_wait_for_space_margin <= INT_MAX` cannot overflow `unsigned long` (`0x800000007ffffffeUL`). Minor non-security issues: `wait_for_space:89` multiplies `fs_space.f_bsize` (preferred I/O block size) instead of POSIX `f_frsize` (fundamental block size) by `f_bavail`; `counter++` (`88`) is signed `int` (only overflows after ~68 years of 1s sleeps); and direct library callers passing a margin `> LLONG_MAX` could wrap `how_much`.
  - `process_one_file_link:303-304`: `total_bytes += filelen` (`filelen <= 16383`) is added before `total_bytes > bytes_limit`; wrap requires `bytes_limit > ULLONG_MAX - 16383`, unreachable on real disks.
  - `process_one_file_dir:262-264`: **Defect (functional, non-security)**: `qubes_pure_validate_file_name_v2` returns negative errno (`-EILSEQ`, `-EINVAL`), but line `264` passes `rc` directly to `do_exit(rc, untrusted_name)` without negating it (unlike `process_one_file_reg:200` and `process_one_file_link:318`). Sends `(uint32_t)(-errno)` on the wire and exits `(-errno) & 0xff` (non-zero: `172`/`234`). Already patched in `ref/tracker/patches/qubes-linux-utils.patch`; still present in `r43` and `r44`.
  - `do_exit:48-53`: `exit(code)` truncates to `code & 0xff`. Checked every caller: Linux errnos (`1..133`), `LEGAL_EOF` (`31415926 & 0xff = 118`), and `-EILSEQ`/`-EINVAL` (`172`/`234`) are never congruent to `0 mod 256`, so errors cannot become exit `0`.
  - `validate_utime_nsec:123-129`: `uint32_t untrusted_nsec > 999999999L` rejects `UTIME_NOW`, `UTIME_OMIT`, and all invalid nanosecond values before casting to `long`. `atime`/`mtime` (`uint32_t`) widen cleanly to 64-bit `time_t`.
- **Format strings**:
  - Checked all `fprintf`/`snprintf`/`errx` calls: `127` (`"Invalid nanoseconds value %" PRIu32`), `177` (`"BUG: path component '%s' not rejected earlier!\n"`), `242` (`"%d"`), `355` (`"%s\n"`). All format strings are constant literals; zero `%n` or attacker-controlled format strings.
- **Uninitialized padding leaked across domains**:
  - `send_status_and_crc:102-121`: `struct result_header` (`libqubes-rpc-filecopy.h:47-51`, `__attribute__((packed))`, 16 bytes) initializes all three fields (`error_code`, `_pad = 0`, `crc32`); `struct result_header_ext` (`54-57`, `__attribute__((packed))`, 4 bytes) initializes `last_namelen`. No stack or struct padding bytes leak across domains.
  - `untrusted_namebuf` is static (BSS zero-initialized), so even if `do_unpack_ext` exits before reading any filename (`files_limit` or immediate EOF), `strlen(untrusted_namebuf) == 0`.
- **Heap memory safety, UAF, double-free, leaks**:
  - **LEAD (`Q43-D-0033-02`)**: `process_one_file_dir:265,272-275` allocates `path_dup = strdup(untrusted_name)` (up to 16 KiB) and returns early on line `274` when `mkdirat` succeeds without calling `free(path_dup)` (and calls `close(safe_dirfd)` without guarding `safe_dirfd != AT_FDCWD`). In `qfile-unpacker` (`qubes.Filecopy`), `files_limit == 0`, allowing an untrusted sender to leak unbounded heap memory in the receiving unpacker process. No UAF or double-free found in any function (`process_one_file_reg:251`, `process_one_file_dir:287`, and `process_one_file_link:329` each free `path_dup` once on their normal paths).
- **Partial read/write handling**:
  - `read_all_with_crc:94-100` calls `read_all` (`ioall.c:67-93`), which loops on short reads and `EINTR`, sets `errno = 0` on EOF, and returns `0` on EOF/error. `send_status_and_crc:111-118` calls `write_all` (`ioall.c:50-65`), which loops on short writes and `EINTR`. `copy_file` (`copy-file.c:12-37`) loops until `written == size` (returns `COPY_FILE_READ_ERROR` on `EINTR` -> fails closed via `do_exit(LEGAL_EOF, ...)`).

## b. Shared memory & double-fetch
- Not applicable to `unpack.c`: reads sequential bytes from stdin pipe/socket via `read()` (`ioall.c`, `copy-file.c`) into private buffers (`untrusted_hdr`, `untrusted_namebuf`, `untrusted_content`, `copy_file` stack `buf[4096]`). No Xen grant rings, vchan shared pages, or X11 SHM are directly accessed here, so no double-fetch TOCTOU is possible.

## c. Path, filename & filesystem safety
- **Path traversal & canonicalization (`unpack.c:160-187`, `198`, `262`, `314`, `340-342`)**:
  - `process_one_file:340-342` masks `validate_flags` to only `QUBES_PURE_ALLOW_UNSAFE_CHARACTERS | QUBES_PURE_ALLOW_UNSAFE_SYMLINKS | QUBES_PURE_ALLOW_NON_CANONICAL_SYMLINKS`, explicitly excluding `QUBES_PURE_ALLOW_NON_CANONICAL_PATHS` and `QUBES_PURE_ALLOW_TRAILING_SLASH` (bit shift `flags >> 2` matches `enum copy_flags` in `libqubes-rpc-filecopy.h:61-68` and `enum QubesFilenameValidationFlags` in `pure.h:293-304`).
  - Verified against `unicode.c:163-322`: `qubes_pure_validate_file_name_v2` and `qubes_pure_validate_symbolic_link_v2` reject empty paths, leading `/`, repeated `//`, trailing `/`, `.`, and `..` components on `untrusted_name` even when `--allow-all-names` (`QUBES_PURE_ALLOW_UNSAFE_CHARACTERS`) is active. Embedded NUL bytes truncate all C string operations consistently across validation and syscalls.
  - `opendir_safe:160-187` splits on `/`, re-checks empty/`.`/`..` segments (`174-179`), and opens every intermediate directory with `O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_NOCTTY | O_CLOEXEC` (`180`), closing the previous descriptor on each hop (`183-184`).
- **Symlink confinement (`unpack.c:290-330`, `unicode.c:290-322`)**:
  - Without `COPY_ALLOW_UNSAFE_SYMLINKS` (never passed by `qubes.Filecopy`), symlinks require path depth `>= 2` and target relative with at most `depth - 2` leading `..` components and zero non-leading `..` components. Combined with `O_NOFOLLOW | O_DIRECTORY` in `opendir_safe`, no symlink or chain of symlinks can resolve outside its immediate top-level subdirectory under `QubesIncoming/<vm>/`.
  - `process_one_file_link:318` passes `untrusted_content` instead of `untrusted_name` to `do_exit` on validation failure (minor diagnostic bug; already fixed in `r44` via merged PR `QubesOS/qubes-linux-utils#157`).
- **Atomic file creation & symlink/hardlink race protection (`unpack.c:206-220`, `240-246`, `272-280`, `324`)**:
  - Regular files use `O_TMPFILE` + `linkat(procdir_fd, fd_str, safe_dirfd, last_segment, AT_SYMLINK_FOLLOW)` (which follows the `/proc/<pid>/fd/N` magic link at oldpath and never follows symlinks or overwrites at newpath, failing with `EEXIST`) or fallback `O_CREAT | O_EXCL | O_NOFOLLOW`.
  - Directories use `mkdirat` then `openat(..., O_RDONLY | O_NOFOLLOW | O_CLOEXEC | O_DIRECTORY)` on `EEXIST`. Note: because `process_one_file_dir` does not track directories created in the current session, a second transfer from the same source qube can add new files inside an already-existing subdirectory of `QubesIncoming/<src_vm>/` and update that directory's permissions/timestamps (cannot overwrite existing regular files or symlinks, and stays inside the same source qube's `QubesIncoming/<src_vm>/`).
  - Symlinks use `symlinkat`, which never overwrites (`EEXIST`).
- **Permission/ownership handling (`unpack.c:131-152`, `207`, `244-247`)**:
  - **LEAD (`Q43-D-0033-01`)**: `fix_times_and_perms:148` calls `fchmod(fd, untrusted_hdr->mode & 07777)`, preserving `S_ISUID` (`04000`), `S_ISGID` (`02000`), and `S_ISVTX` (`01000`) from the untrusted peer's `file_header` and bypassing `umask`. Under Qubes OS VM defaults (`/home`, `/rw`, `/tmp` mounted `nosuid,nodev` and `QubesIncoming` mode `0700`), exploitation requires non-default non-`nosuid` destination mounts or a cross-FS move preserving mode bits in a multi-user environment, or invoking `qfile-dom0-unpacker` into a non-`nosuid` shared directory.
  - Also noted (non-security): in `process_one_file_reg:244-247`, `linkat` exposes the `O_TMPFILE` (created mode `0700` at line `207`) before `fix_times_and_perms` runs; if `validate_utime_nsec` rejects an invalid nsec via `errx(1, ...)`, the fully written file remains on disk at `0700` and `send_status_and_crc` is skipped (process exits `1`, and the sender could already request `0700` validly).
- **Unicode/control-character sanitization**:
  - Enforced by `qubes_pure_validate_file_name_v2` / `qubes_pure_validate_symbolic_link_v2` unless `COPY_ALLOW_UNSAFE_CHARACTERS` (`--allow-all-names`) is passed.
  - `process_one_file:354-355`: `if (verbose && !S_ISDIR(...)) fprintf(stderr, "%s\n", untrusted_namebuf);` prints raw names when `-v` is enabled. Safe under defaults: `qubes.Filecopy` never passes `-v`, and `qfile-dom0-unpacker` (used with `-v` by backup restore) does not pass `COPY_ALLOW_UNSAFE_CHARACTERS`, so control chars/newlines are rejected before line `355`. Manual invocation combining `-v` and `--allow-all-names` could emit raw control/newline bytes to stderr.

## d. Protocol framing & escaping
- Wire protocol (`libqubes-rpc-filecopy.h:35-58`, `unpack.c:372-391`): fixed 32-byte `struct file_header`, followed by `namelen` bytes of path, followed by `filelen` bytes of content (for `S_ISREG`/`S_ISLNK`; ignored for `S_ISDIR`). Terminated by `namelen == 0`.
- Premature EOF sets `errno = EREMOTEIO` (`383-384`) or exits `LEGAL_EOF` (`236`, `306`, `344`) and never reports success (`0`).
- No XML/desktop/shell/regex/Assuan escaping occurs in `unpack.c`. Outgoing `send_status_and_crc` frames binary `result_header` + `result_header_ext` + `last_namelen` raw bytes; sender-side sanitization (`pack.c:wait_for_result` / QSB-118) is outside this chunk.

## e. Command & option injection (Shell/C/Python)
- `unpack.c` executes zero external commands (`system`, `popen`, `exec*`), reads zero environment variables (`getenv`), and parses zero CLI options. Clean.

## f. Policy, authorization & state machine
- File-type dispatch (`process_one_file:346-353`): allows `S_ISREG`, `S_ISLNK` (only if `COPY_ALLOW_SYMLINKS`), and `S_ISDIR` (only if `COPY_ALLOW_DIRECTORIES`). Rejects `S_IFCHR`, `S_IFBLK`, `S_IFIFO`, `S_IFSOCK`, and invalid `S_IFMT` bits with `do_exit(EINVAL, untrusted_namebuf)`.
- Static state reset (`do_unpack_ext:369-371`): resets `total_bytes`, `total_files`, and `crc32_sum`. (`untrusted_namebuf[0]` is not cleared on entry, harmless since all real callers invoke `do_unpack_ext` once per process.)
- `bytes_limit` / `files_limit` state machine:
  - `do_unpack_ext:378-380` enforces `files_limit` across every header (regular, symlink, and both passes of directories).
  - `process_one_file_reg:223-226` enforces `bytes_limit` before `copy_file` (in `r43`, after `openat`, so when `!use_tmpfile` an over-quota file leaves a 0-byte `0000` file before `do_exit(EDQUOT)`).
  - `process_one_file_dir:272-275,281-282`: new directories return without charging `total_bytes`, and `EEXIST` directory updates add `buf.st_size` without checking `bytes_limit`; bounded by `files_limit` whenever `files_limit > 0` (and disabled by `--only-regular-files` in `qubes.ReceiveUpdates`).

## g. Network & firewall
- Not applicable: `unpack.c` performs no networking, socket, routing, DNS, or firewall operations.

## h. Error paths & resource exhaustion
- **Heap leak (`LEAD Q43-D-0033-02`)**: `process_one_file_dir:272-275` leaks `path_dup` (up to 16 KiB per created directory) and calls `close(AT_FDCWD)` on top-level directories. Unbounded in `qfile-unpacker` (`files_limit == 0`).
- **FD management**: `opendir_safe:183-184` closes each intermediate directory FD; `process_one_file_reg:248-250`, `process_one_file_dir:284-286`, and `process_one_file_link:327-328` close `safe_dirfd` (when `!= AT_FDCWD`) and file FDs. `do_unpack_ext:387-388` can leave `cwd_fd` open if `syncfs` fails right before process return (harmless, 1 FD).
- **Unbounded wait in `wait_for_space:77-91`**: when `-w` is enabled (`opt_wait_for_space_margin > 0`, not default in `qubes.Filecopy`), an untrusted sender claiming `filelen` larger than total filesystem capacity (up to `LLONG_MAX` if `bytes_limit == 0`) causes an infinite 1-second sleep loop with no timeout, no check against `f_blocks`, and no stdin EOF check — persisting even after the sender disconnects/dies, and `process_one_file_reg:228` ignores `wait_for_space`'s `-1` error return. Affects only the single `-w` transfer process (non-persistent, 0% CPU); recorded as a minor reliability issue rather than a cross-boundary security lead.
- **`syncfs` error preservation (`do_unpack_ext:386-392`)**: preserves non-zero `saved_errno` when `syncfs` succeeds and surfaces `open`/`syncfs`/`close` errors rather than masking them as success.
- **Deep path syscall amplification (`MAX_PATH_LENGTH = 16384` vs `PATH_MAX = 4096`)**: `opendir_safe` allows paths up to 16383 bytes (up to ~8191 directory levels), performing O(depth) `openat`+`close` syscalls per file, linearly bounded by sender wire bytes and active only during the approved transfer.

## i. Historical QSB & duplicate check
- Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/` (`qubes-secpack/QSBs/` and `tracker/`):
  - **`QSB-014` (`qsb-014-2015.txt`)**: `chroot()` race + partial-file exposure in `qfile-unpacker` / `unpack.c`, mitigated by bind-mount in `qfile-unpacker.c` and `O_TMPFILE` + `linkat` in `unpack.c:206-215,240-246`. Checked: `O_TMPFILE` staging holds (full content written via `copy_file` before `linkat`; only `fix_times_and_perms` runs after `linkat`).
  - **`QSB-118` (`qsb-118-2026.txt`)**: dom0 command injection in `qvm-copy-to-vm` error display (`pack.c` + `qfile-dom0-agent.c`), reverse direction from `unpack.c`.
  - **`ADV:50-LOW-linux-utils-utf8-unpacker-qrexec-u2f-split-gpg2-and-rpm-oxide`** & `ref/tracker/patches/qubes-linux-utils.patch`: already documented and patched (in tracker only, not yet submitted/merged upstream) the `process_one_file_dir:272-275` `path_dup` memory leak + `close(AT_FDCWD)` + line `264` negative-errno bug (`LEAD Q43-D-0033-02`). Still unfixed in both `r43` and `r44`.
  - **`QubesOS/qubes-linux-utils#157`** (merged PR `[bug:low]`): fixed `process_one_file_link:318` `do_exit(-rc, untrusted_content)` -> `untrusted_name` in `r44` (still unpatched in `r43`; non-security diagnostic bug).
  - **`QubesOS/qubes-linux-utils#150`** & `AUDIT:upstream-delta-2026-12-22` (R6): conflict-handler additions exist only in `r44`, not in `r43`.
  - **`LEAD Q43-D-0033-01`** (`fix_times_and_perms:148` `fchmod(..., untrusted_hdr->mode & 07777)` preserving `S_ISUID`/`S_ISGID`/`S_ISVTX`): **new** for `qubes-linux-utils` (not in `history.tsv` or `ref/tracker/`; an analogous fix was only made for `wyng-backup` in Advisory 55). Present in both `r43` and `r44`.

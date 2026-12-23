# Whole-Chunk Bug-Class Sweep — Q43-D-0032

Chunk: `Q43-D-0032` | tree `r43` | class `R43D` | 370 lines | 13 functions
Files:
- `qubes-linux-utils/qrexec-lib/libqubes-rpc-filecopy.h:1-118`
- `qubes-linux-utils/qrexec-lib/pack.c:1-252`

## (a) C Memory & Integer Safety

- **Struct layout & uninitialized padding (`libqubes-rpc-filecopy.h:35-55`, `pack.c:46,157-162,169,185,192`)**:
  - `struct file_header` (`libqubes-rpc-filecopy.h:35-43`) has fields `uint32_t namelen`, `uint32_t mode`, `uint64_t filelen`, `uint32_t atime`, `uint32_t atime_nsec`, `uint32_t mtime`, `uint32_t mtime_nsec`: total 32 bytes, naturally aligned with zero internal or trailing padding on both LP64 and ILP32.
  - `struct result_header` (`libqubes-rpc-filecopy.h:45-49`) and `struct result_header_ext` (`libqubes-rpc-filecopy.h:52-55`) are `__attribute__((packed))` with explicit `_pad`.
  - `notify_end_and_wait_for_result` (`pack.c:46`) zeroes `end_hdr` via `memset`; `single_file_processor` (`pack.c:157-162,169,185,192`) initializes all 7 fields before every `write_headers()` call. No uninitialized stack memory leaks across domains.
- **Buffer bounds & NUL termination (`pack.c:69,81-96`)**:
  - `wait_for_result` allocates `char last_filename[MAX_PATH_LENGTH + 1]` (`16385` bytes).
  - `hdr_ext.last_namelen` (`uint32_t`) is unsigned-clamped to `MAX_PATH_LENGTH` (`16384`) at `pack.c:85-88`.
  - Failed `read_all` on `hdr_ext` (`pack.c:81-84`) or `last_filename` (`pack.c:89-92`) resets `hdr_ext.last_namelen = 0`, and `pack.c:93` writes `last_filename[hdr_ext.last_namelen] = '\0'`. No off-by-one overflow, no `len == 0` underflow, and no uninitialized read on error or zero-length input.
- **Signedness & integer truncation (`libqubes-rpc-filecopy.h:89-90`, `pack.c:35-39,140,147-149,157,189-194`)**:
  - `write_all` / `read_all` (`libqubes-rpc-filecopy.h:89-90`) and `write_all_with_crc` (`pack.c:35-39`) take signed `int size`, which is widened to `size_t` in `Crc32_ComputeBuf`. A negative `size` would sign-extend to `~SIZE_MAX` and trigger an OOB read. Checked every call site:
    - `pack.c:49`, `pack.c:139`: `sizeof(struct file_header)` = `32`.
    - `pack.c:140`: `hdr->namelen` (`uint32_t`), bounded to `<= PATH_MAX` (`4096`) by `lstat` in `do_fs_walk` (`pack.c:212` -> `pack.c:157`), and to `<= 257` bytes (`TPFSZ + 1 + TNMSZ + 1`) in `tar2qfile.c:457-474,775-788`.
    - `pack.c:194`: `st->st_size` of a symlink after `readlink == st->st_size` (`pack.c:190`), bounded to `1..4095` on real Linux filesystems. (Note defensive weakness: VLA `char name[st->st_size + 1]` at `pack.c:189` lacks bounds checks; a corrupted/FUSE `st_size == -1` would make `readlink(..., 0)` return `-1 == st->st_size` and pass `-1` to `write_all_with_crc`, but this is unreachable across Qubes trust boundaries.)
  - `copy_file_with_crc` (`pack.c:147-149`) takes signed `long long size`; its only caller `tar2qfile.c:810` passes `uint64_t untrusted_hdr->filelen` parsed from 12 octal digits (`tar2qfile.c:486-491`), max `8^12 - 1` (~64 GiB) `<< LLONG_MAX`.
  - `pack.c:159,161`: `st->st_atim.tv_sec` / `st->st_mtim.tv_sec` truncated to `uint32_t` (pre-1970 / post-2106 timestamp wrap only, no security impact).
- **Format strings (`pack.c:22-33,105,108,111,118,128,133,168,174,191,213,221`)**:
  - All 11 calls to `call_error_handler` pass compile-time string literals with matching `%s` arguments. No format-string vulnerability.
- **Heap management (`pack.c:226-232`)**:
  - `asprintf(&newfile, ...)` return value checked (`>= 0`); `free(newfile)` called immediately after recursive `do_fs_walk`. No UAF or double-free.
- **Partial read/write (`ioall.c:52-92`, `copy-file.c:12-36`, `pack.c:72-92,139-144,171-181,194-198`)**:
  - `read_all` and `write_all` loop over partial I/O and retry `EINTR`. `copy_file` loops over partial `read` and calls `write_all` (does not retry `EINTR` on `read`, failing safely via `COPY_FILE_READ_ERROR`).
- **Result**: Clean for cross-boundary memory/integer safety.

## (b) Shared Memory & Double-Fetch

- Checked all lines of `libqubes-rpc-filecopy.h:1-118` and `pack.c:1-252`.
- No Xen grant rings, vchan shared memory, X11 SHM, QubesDB, or XenStore access in this chunk; all peer communication goes through qrexec stdin (`fd 0`) and stdout (`fd 1`).
- Local filesystem TOCTOU exists between `lstat(file, &st)` (`pack.c:212`) and `open(filename, O_RDONLY)` (`pack.c:166`), `readlink` (`pack.c:190`), `opendir(file)` (`pack.c:219`), and `copy_file` size (`pack.c:169-171`). Because `pack.c` walks only the sender's local filesystem (`dom0` or source VM), only a same-domain local process can race these calls (strictly intra-VM; `qfile-unpacker` links incoming files atomically via `O_TMPFILE`+`linkat`).
- **Result**: Clean (no cross-boundary shared-memory or double-fetch defect).

## (c) Path, Filename & Filesystem Safety

- `do_fs_walk` (`pack.c:205-239`) uses `lstat` (`pack.c:212`), skips `.` and `..` (`pack.c:224`), honors `ignore_symlinks` (`pack.c:214`), and recurses only on `S_ISDIR` (`pack.c:217`). It never creates or modifies files. Missing `O_NOFOLLOW` on `open` (`pack.c:166`) and `opendir` (`pack.c:219`) is intra-VM TOCTOU only.
- **Sanitization gap (`pack.c:55-63`, `pack.c:99-130`)**: `sanitize_remote_filename` strips control bytes (`< 0x20`), non-ASCII (`> 0x7e`), and `"` (`0x22`), but leaves `<`, `>`, `&`, `'`, `#`, `;`, and `=` intact (see **LEAD Q43-D-0032-01**).
- Note secondary path: `single_file_processor` (`pack.c:168,174,191`) and `do_fs_walk` (`pack.c:213,221`) pass raw local filenames to `call_error_handler` without sanitization; if a user forwards an unreadable (`mode 0000`) file previously received into `~/QubesIncoming/<untrusted>/` with markup characters via GUI `qvm-copy`, `open()` fails and passes the raw name to `gui-fatal.c:45-46` (`zenity` without `--no-markup` / `kdialog --sorry`).
- **Result**: 1 lead (`LEAD Q43-D-0032-01` in `sanitize_remote_filename`).

## (d) Protocol Framing & Escaping

- **Markup/entity injection (`pack.c:55-63`, `pack.c:99-130` -> `qfile-dom0-agent.c`, `gui-fatal.c:45-46`) — LEAD Q43-D-0032-01**:
  - `sanitize_remote_filename` removes only `"` and non-printable bytes while keeping `<`, `>`, `&`, `'`, `#`, `;`, `=`.
  - Both `dom0` (`qfile-dom0-agent.c`, post-QSB-118) and source VMs (`qubes-core-agent-linux/qubes-rpc/gui-fatal.c:45-46`) pass the formatted message to `zenity --warning/--error --text <msg>` without `--no-markup` and `kdialog --sorry <msg>` without HTML escaping.
  - An untrusted destination qube can inject single-quoted Pango tags (`<span foreground='red' size='xx-large'>`, `<a href='...'>`), XML character entities (`&#10;` / `&#x0a;`, bypassing `< ' '` newline filtering), Qt RichText HTML (`<html>`, `<a href='...'>`), unbalanced `<` (blanking out the error dialog), or Pango 1.56.3 `font_features` (`CVE-2026-147323` `SIGABRT` in dom0 `zenity`).
- **Embedded NULs (`pack.c:57,93,105-129`)**: `sanitize_remote_filename` and `%s` formatting both stop at the first `\0`, so trailing bytes after an embedded NUL cannot leak into dialogs or stderr.
- **Excess `last_namelen` (`pack.c:85-88`)**: if a remote sends `last_namelen > MAX_PATH_LENGTH` with `error_code == 0`, unread tail bytes remain on stdin; harmless because an attacker-controlled receiver already controls stdin framing.
- **Non-blocking mode clobber (`pack.c:72-80`, `ioall.c:86-89`)**: a premature mid-transfer `result_header` with `error_code == 0` and matching `crc32_sum` causes `read_all` to call `set_block(0)`, and `wait_for_result` returns without restoring `O_NONBLOCK`, making the next mid-transfer `wait_for_result()` block. Same availability impact as the receiver simply withholding output at `notify_end_and_wait_for_result()` or stalling stdout.
- **Result**: 1 lead (`LEAD Q43-D-0032-01`).

## (e) Command & Option Injection (Shell/C/Python)

- Checked all of `pack.c:1-252`: no `system()`, `popen()`, `exec*()`, or shell invocation in `pack.c`.
- Checked callers: post-`QSB-118`, `qfile-dom0-agent.c` (`qubes-core-dom0-linux` 4.3.22+) and `gui-fatal.c:45-46` invoke `execlp()` directly without a shell and prefix `dialog_msg` with `program_invocation_short_name` (`"qfile-dom0-agent: ..."` / `"qfile-agent: ..."`), preventing leading `-` option injection into `zenity`/`kdialog`.
- No environment variable parsing (`QREXEC_*`, `PATH`, `LD_*`) in `pack.c`.
- **Result**: Clean (shell injection from `QSB-118` is patched in `qfile-dom0-agent.c`; residual markup injection tracked in `(d)`).

## (f) Policy, Authorization & State Machine

- `pack.c` performs no qrexec policy or `qubesd` authorization checks.
- **Write-failure exit guarantee (`pack.c:141-143,177-179,195-197`)**: all write-failure paths call `wait_for_result()` and then unconditionally call `exit(1)`, preventing a malicious receiver from forging `error_code == 0` after closing `fd 1` mid-transfer.
- **`ignore_quota_error` (`pack.c:120-125,250-252`)**: only enabled by `tar2qfile.c:967` when streaming backups to higher-trust dom0 (`qfile-dom0-unpacker`); never enabled by `qfile-agent` or `qfile-dom0-agent`.
- **CRC32 verification (`pack.c:132-134`)**: integrity check against transport corruption; `r43` has no `FILECOPY_SKIPPED` case (the `r44`-only R6 bug where `FILECOPY_SKIPPED` hides CRC mismatch does not exist in `r43`).
- **Result**: Clean.

## (g) Network & Firewall

- Not applicable: `libqubes-rpc-filecopy.h` and `pack.c` contain no networking, routing, DNS, or nftables/firewall logic.
- **Result**: Clean (N/A).

## (h) Error Paths & Resource Exhaustion

- **Directory recursion FD/stack bounds (`pack.c:219-234`)**: `do_fs_walk` holds one `DIR*` FD per directory depth; bounded by `RLIMIT_NOFILE` (~1024) and `PATH_MAX` (4096), failing cleanly via `call_error_handler` on `EMFILE`. `wait_for_result`'s 16 KiB stack buffer (`pack.c:69`) is not live across recursive `do_fs_walk` calls (`single_file_processor` returns before recursion).
- **`notify_end_and_wait_for_result` unchecked write (`pack.c:49`)**: ignoring `write_all_with_crc` failure is intentional so `wait_for_result()` can read the receiver's error status packet (or exit 1 on EOF).
- **Unbounded blocking read (`pack.c:51-52,72-92`)**: a malicious receiver can stall `wait_for_result()` by holding `fd 0` open without replying; this blocks only that single user-initiated copy process and does not cause persistent DoS to dom0/qubesd/other qubes.
- **`readdir` error check (`pack.c:222`)**: does not distinguish `readdir` `EIO` from end-of-directory (local reliability issue only).
- **`strerror(hdr.error_code)` (`pack.c:129`)**: safe in glibc/musl for all `uint32_t` values including values that cast to negative `int`.
- **Result**: Clean (no cross-boundary persistent DoS or resource leak).

## (i) Historical QSB & Duplicate Check

- Searched `/srv/lanes/qubeswave/history.tsv`, `/srv/lanes/qubeswave/ref/qubes-secpack/QSBs/`, and `/srv/lanes/qubeswave/ref/tracker/`.
- **`QSB-014` (2015-01-20)**: receiver-side chroot race in `qfile-unpacker.c`/`unpack.c`; unrelated to `pack.c`.
- **`QSB-118` (2026-08-29)**: dom0 RCE via `pack.c:sanitize_remote_filename()` allowing shell metacharacters into `qfile-dom0-agent.c` `system()`. Upstream fixed `qfile-dom0-agent.c` (`qubes-core-dom0-linux` 4.3.22) without tightening `pack.c:sanitize_remote_filename()` or disabling markup parsing in `zenity`/`kdialog`.
- **Tracker duplicate check**: `LEAD Q43-D-0032-01` matches internal tracker Finding 03 (`ref/tracker/audit/tcb/historical-qsb-gap-components.md`), `04-cross-software-interactions.md` Chain C, and `proofs/QubesOS__dom0__pango-markup-stack-overflow/README.md` (with local unsubmitted patches in `patches/verified/post-saturation/pass2-unified/qubes-core-admin-linux-r43.patch` and `patches/qubes-core-agent-linux.patch`). Confirmed via `history.tsv` and `ref/tracker/docs/submissions.md` that **no upstream GitHub issue or PR has been filed for `pack.c`, `qfile-dom0-agent.c`, or `gui-fatal.c` markup injection** (only `qubes-issues#11384` / `qubes-desktop-linux-manager#366` for `qui-devices` were filed), and the defect remains unfixed in both `trees/r43` and `trees/r44`.
- **Result**: 1 unfixed post-`QSB-118` variant (`LEAD Q43-D-0032-01`), previously tracked internally only, not yet reported or fixed upstream.

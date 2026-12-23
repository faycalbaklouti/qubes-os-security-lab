# Bug-Class Sweep Checklist: Q44-G-0067

Chunk: `Q44-G-0067` (`r44`, class `G`, 698 lines, 25 functions)
Files:
- `qubes-linux-utils/qrexec-lib/copy-file.c:1-49`
- `qubes-linux-utils/qrexec-lib/crc32.c:1-106`
- `qubes-linux-utils/qrexec-lib/crc32.h:1-7`
- `qubes-linux-utils/qrexec-lib/ioall.c:1-117`
- `qubes-linux-utils/qrexec-lib/ioall.h:1-5`
- `qubes-linux-utils/qrexec-lib/libqubes-rpc-filecopy.h:1-159`
- `qubes-linux-utils/qrexec-lib/pack.c:1-255`

## a. C memory & integer safety
- **Buffer overflows / underflows:**
  - Checked `copy-file.c:14-36` (`copy_file`): fixed `char buf[4096]`, read count clamped to `<= sizeof(buf)` and `<= size - written`. Clean.
  - Checked `crc32.c:53-101` (`Crc32_ComputeBuf`): loop `size_t i < bufLen`, static 256-entry `crcTable` indexed via `& 0xFF`. Clean.
  - Checked `ioall.c:52-67` (`write_all`), `ioall.c:69-95` (`read_all`), `ioall.c:97-117` (`copy_fd_all`): pointer offsets bounded by `[0, size)` or `sizeof(buf)=4096`. Clean.
  - Checked `pack.c:69,85-93` (`wait_for_result`): `char last_filename[MAX_PATH_LENGTH + 1]` (`16385` bytes); `uint32_t hdr_ext.last_namelen` unsigned-clamped to `MAX_PATH_LENGTH` (`16384`) before `read_all` and NUL termination. Clean.
  - Checked `pack.c:192-197` (`single_file_processor`): VLA `char name[st->st_size + 1]` for local `S_ISLNK` entries; on Linux local filesystems symlink length is bounded by `PATH_MAX` (`4096`), and `readlink` return is checked against `st->st_size`. Local-only hardening note, no cross-boundary trigger.
- **Off-by-one NUL termination (`len == 0` / `len - 1`):**
  - Checked `pack.c:89-96`: `last_filename[hdr_ext.last_namelen] = '\0'` handles both `0` (including on `read_all` failure where `last_namelen` is reset to `0`) and `MAX_PATH_LENGTH` (`16384` in 16385-byte array). Clean.
  - Checked `pack.c:160` (`hdr.namelen = strlen(filename) + 1`) and `pack.c:197` (`write_all_with_crc(1, name, st->st_size)`): matches wire expectations of `unpack.c`. Clean.
- **Integer overflow / truncation / signedness:**
  - Checked `copy-file.c:12-36`: `long long size` is signed (negative `size` would silently return `COPY_FILE_OK`), verified all callers bound `size` to `[0, LLONG_MAX]` (`unpack.c:360` rejects `filelen > LLONG_MAX`, `pack.c:172` uses local `st_size`, `tar2qfile.c:499` parses 12-octal-digit size `<= 68 GiB`). `written += ret` cannot overflow. Clean.
  - Checked `ioall.c:52,69`: `int size` is signed (negative `size` would silently return `1`); verified every caller in `r44` passes bounded non-negative sizes (`sizeof`, `<=4096`, `<=MAX_PATH_LENGTH`, `<=257`, `<=PATH_MAX`). Clean.
  - Checked `crc32.c:50-102`: on LP64 `unsigned long` is 64-bit; `0xFFFFFFFF` is 32-bit zero-extended and all callers initialize `crc32_sum = 0` (`pack.c:245`, `unpack.c:100`), keeping upper 32 bits zero. Clean.
  - Checked `pack.c:57-62` (`sanitize_remote_filename`): handles both signed and unsigned `char` architectures identically for bytes outside `[0x20, 0x7E]`. Clean for signedness.
  - Checked `libqubes-rpc-filecopy.h:44-47` & `pack.c:162,164`: `uint32_t atime/mtime` Y2038 truncation is a functional protocol limitation, not a security defect.
- **Format strings:**
  - Checked `pack.c:22-33` (`call_error_handler`) and all 12 call sites (`pack.c:105,108,111,114,121,131,136,171,177,194,216,224`): every `fmt` is a compile-time string literal; untrusted `last_filename` and `strerror(hdr.error_code)` are only passed as `%s` arguments. Verified `gui-fatal.c:20-23` does single-pass `vsnprintf` + `asprintf`. Clean.
- **Uninitialized padding leaked across domains:**
  - Checked `libqubes-rpc-filecopy.h:40-60`: `struct file_header` is naturally aligned 32 bytes (4+4+8+4+4+4+4) with zero holes; `struct result_header` (`packed`, 16 bytes) has explicit `_pad`; `struct result_header_ext` (`packed`, 4 bytes + flexible array).
  - Checked `pack.c:46` (`memset(&end_hdr, 0, sizeof(end_hdr))`), `pack.c:156-196` (all fields written before `write_headers`; non-reg/dir/symlink entries skip `write_headers`), and `pack.c:197` (sends exact `st->st_size` bytes read by `readlink`). Clean.
- **Use-after-free / double-free:**
  - Checked `pack.c:222,229-237`: only heap/handle allocations (`opendir`/`closedir`, `asprintf`/`free`) are cleanly paired. Clean.
- **Partial read/write on vchan/sockets:**
  - Checked `ioall.c:52-95`: `write_all` and `read_all` loop until full length, retry `EINTR`, and fail closed on EOF/`ret<=0`.
  - Checked `copy-file.c:23-27`: `read()` does not retry `EINTR` (aborts fail-closed with `COPY_FILE_READ_ERROR`).
  - Checked `ioall.c:87-90`: `read_all` calls `set_block(fd)` on first byte received; a premature receiver reply mid-transfer leaves fd 0 blocking on subsequent polls, which can at most stall that single transfer (something the untrusted receiver can already do by withholding stdout EOF). Clean.

## b. Shared memory & double-fetch
- Checked all 7 files: chunk uses POSIX file descriptors (`read`, `write`, `fcntl`, `lstat`, `open`, `readlink`, `opendir`) over qrexec pipes; no Xen grant rings, vchan shared memory, or X11 SHM buffers.
- Local sender filesystem TOCTOU exists between `lstat` (`pack.c:215`) and `open`/`readlink`/`opendir` (`pack.c:169,193,222`), and the second `single_file_processor` (`pack.c:240`), but all paths belong to the local sending domain (intra-VM only). Clean across trust boundaries.

## c. Path, filename & filesystem safety
- Checked `pack.c:208-242` (`do_fs_walk`): uses `lstat` (does not traverse into symlinks) and skips `.` and `..`; honors `ignore_symlinks` (`pack.c:217`).
- **Lead found (`pack.c:55-63` `sanitize_remote_filename`, called from `pack.c:99` `wait_for_result`):** sanitizes receiver-supplied `last_filename` only by replacing `< 0x20`, `> 0x7E`, and `'"'` with `'_'`. While this blocks control/ANSI/BiDi sequences, it leaves `<`, `>`, `&`, and `'` intact (see section d and `FINDINGS.md`, `LEAD Q44-G-0067-01`).

## d. Protocol framing & escaping
- **Lead found (`LEAD Q44-G-0067-01`, `pack.c:55-63` + `pack.c:99-132`):** untrusted `last_filename` from the target qube retains `<`, `>`, `&`, and `'` after `sanitize_remote_filename()` and is interpolated into `call_error_handler()` strings passed to GUI error dialogs in higher-trust domains (`qubes-core-agent-linux/qubes-rpc/gui-fatal.c:45-46` and `qubes-core-admin-linux/file-copy-vm/qfile-dom0-agent.c:55-64`): `zenity --error/--warning --text` without `--no-markup` (Pango markup injection, supporting single-quoted attributes such as `<span ...>` and clickable `<a href='...'>` links) and `kdialog --sorry` (Qt rich-text HTML injection, where `kdialog` has no `--no-markup` flag).
- Checked `pack.c:72-96` wire framing: `result_header` (16 B), optional `result_header_ext` (4 B), and clamped `last_filename` (`<=16384` B) are parsed safely; `hdr_ext.last_namelen > MAX_PATH_LENGTH` leaves extra bytes unread only if `wait_for_result` returns without error, which cannot bypass error handling or corrupt memory.
- Checked `pack.c:107-109,135-137`: when receiver sends `FILECOPY_SKIPPED` (`ECANCELED`) with a mismatched CRC, `wait_for_result` reports the skip message instead of checksum mismatch (still exits `1`); known non-security functional issue (`R6` in `upstream-delta-2026-12-22.md`).

## e. Command & option injection (Shell/C/Python)
- Checked all 7 files: no `system()`, `popen()`, `exec*()`, or shell execution in `Q44-G-0067`.
- Verified historical QSB-118 (`qsb-118-2026.txt`) shell injection in `qfile-dom0-agent.c` was caused by `system()` plus `pack.c:sanitize_remote_filename()` allowing shell metacharacters; `qfile-dom0-agent.c` (post-QSB-118) and `gui-fatal.c:45-46` use `execlp()` directly, eliminating shell command injection, while leaving GUI markup injection open (`LEAD Q44-G-0067-01`).
- Checked option injection into `zenity`/`kdialog`: formatted `dialog_msg` always begins with `<program_invocation_short_name>: ...`, never `-`. Clean.

## f. Policy, authorization & state machine
- Checked `pack.c:123-129,246,253-255`: `ignore_quota_error` initializes to `0` in `qfile_pack_init` and is enabled (`1`) only in `tar2qfile.c:967` (where trusted dom0 intentionally aborts backup-header extraction with `EDQUOT`). Neither `qfile-agent` nor `qfile-dom0-agent` enables it, so an untrusted receiver cannot bypass `EDQUOT` or CRC verification.
- Checked `pack.c:72-137` with `qvm-move` (`qvm-copy` / `qvm-move-to-vm.gnome`): any non-zero `error_code` (including `FILECOPY_SKIPPED`), CRC mismatch, or EOF/read error exits `1`, preventing premature source deletion in `qvm-move`. Clean.

## g. Network & firewall
- Not applicable: no network sockets, interfaces, routing, DNS, or nftables/iptables rules exist in `Q44-G-0067`.

## h. Error paths & resource exhaustion
- Checked all error paths in `copy-file.c:24-32`, `ioall.c:58-62,76-86,104-114`, and `pack.c:22-33,72-80,102-137,142-147,170-184,193-201,215-235`: fail closed with error return or `exit(1)`.
- Checked memory/FD bounds: no attacker-controlled heap allocations; `last_filename` is bounded on stack at `16385` bytes (`pack.c:69`); `do_fs_walk` operates on local paths and fails closed on `EMFILE` before stack exhaustion.
- Unchecked `fcntl` returns (`ioall.c:38-49`) and unchecked `write_all_with_crc` return in `notify_end_and_wait_for_result` (`pack.c:49`, immediately followed by `set_block(0); wait_for_result()`) have no cross-boundary security impact. Clean.

## i. Historical QSB & duplicate check
- Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/`:
  - `QSB-014` (`qsb-014-2015.txt`): receiver-side `qfile-unpacker` race condition (`unpack.c`, outside this chunk).
  - `QSB-118` (`qsb-118-2026.txt`): dom0 RCE in `qfile-dom0-agent.c` (`system()`) triggered through `pack.c:sanitize_remote_filename()`; fixed in `qubes-core-dom0-linux 4.3.22` by replacing `system()` with `execlp()`, leaving `pack.c:sanitize_remote_filename()` unchanged.
  - Tracker prior work: `ref/tracker/patches/qubes-core-admin-linux.patch` (commit 2/2), `ref/tracker/patches/qubes-core-agent-linux.patch` (commit 09/13, noted in `ADV:12-LOW`), `02-opus-hostile-verdict-lanes-5-6.md` (`DOM0-04`), and `w2-5-dom0-c-binaries-result.json` previously noted the `zenity` Pango markup injection through `pack.c:sanitize_remote_filename()` and prepared local `--no-markup` patches for `zenity`. However, `submissions.md` shows those patches were never submitted upstream (`r44` and `r43` remain unpatched in `gui-fatal.c` and `pack.c`), and they did not fix `pack.c:sanitize_remote_filename()` or the `kdialog --sorry` Qt HTML path.
  - `AUDIT:upstream-delta-2026-12-22` (`R6`): documented non-security functional regression in `pack.c:107-109,135-137` (`FILECOPY_SKIPPED` masking CRC mismatch message).
  - `ADV:50-LOW`, `QubesOS/qubes-linux-utils#156`, `#157`: concern `unpack.c`/`unicode.c`/perf, not overlapping `LEAD Q44-G-0067-01`.

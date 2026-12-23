# Bug-Class Sweep Checklist: Q44-G-0155

Target: `qubes-core-agent-linux/qubes-rpc/tar2qfile.c:865-1017` (`tar_file_processor`, `main`), tree `r44` (identical to `r43`, `diff -u` empty).

Deployment context: `/usr/lib/qubes/tar2qfile` is packaged only in `qubes-core-agent` (`rpm_spec/core-agent.spec.in:1053`, `debian/qubes-core-agent.install:200`) and runs inside a backup storage Linux VM, invoked by `qubes-rpc/qubes.Restore:11,24` (from `dom0`) and `qubes-rpc/qubes.RestoreById:49,65` (from `@tag:backup-restore-mgmt` to `@tag:backup-restore-storage` per `qubes-core-admin/qubes-rpc-policy/85-admin-backup-restore.policy:29`).

## a. C memory & integer safety
- **Buffer bounds (`tar2qfile.c:876,881,943`):** `buf` has size `BLKMULT+1` (513 bytes). `read_all(fd, buf, BLKMULT)` reads 512 bytes; the non-seekable skip path `read_all(fd, &buf, MIN(to_skip, BLKMULT))` reads at most 512 bytes into `buf` (`&buf` decays to `void *` with the same address as `buf`). `tar_trail(buf, 1, &sync_count)` reads `buf[0..511]`. No buffer overflow or out-of-bounds read/write.
- **Integer overflow, truncation & signedness (`tar2qfile.c:914-925,942-948,987-996`):**
  - `to_skip = hdr.filelen` receives `sb->st_size = (off_t) asc_ul(hd->size, 12, OCT)` (`tar2qfile.c:225,498-502`). Twelve octal digits yield at most `2^36 - 1` (`0xFFFFFFFFF`). On 64-bit Qubes OS (`LP64`), `to_skip` rounded up to a 512-byte boundary is at most `2^36` (`0x1000000000`), which cannot overflow `size_t`, cannot turn negative when passed as `off_t` to `lseek(fd, to_skip, SEEK_CUR)` (`tar2qfile.c:925`), and cannot cause backwards seeking.
  - After lines 920-922, `to_skip` is a multiple of 512, so `MIN(to_skip, BLKMULT)` is always 512 (fits in `int` for `read_all`) and `to_skip -= MIN(to_skip, BLKMULT)` cannot underflow.
  - In `main` (`tar2qfile.c:987-996`), `filters.filters_count` is `argc - 2` when `argc > 2`, else `0`; `argc` is bounded by kernel `ARG_MAX` and `calloc` checks multiplication overflow and returns checked against `NULL`. (On glibc Linux, `calloc(0, sizeof(int))` returns non-NULL.)
- **Format strings (`tar2qfile.c:886,896,910,916-918,976,981,1001,1007`):** All `fprintf` calls use constant format strings. Debug-only `%ld`/`%lld` specifiers for `size_t`/`uint64_t` at lines 916-918 are inside `#ifdef DEBUG` (disabled in `Makefile`) and are non-security format-type mismatches. `main` does not register `qfile_gui_fatal` (`qfile_pack_init` sets `error_handler = NULL` at `qubes-linux-utils/qrexec-lib/pack.c:236`), so `wait_for_result` only logs constant-format messages to `stderr`.
- **Uninitialized memory (`tar2qfile.c:873-876`):** `struct file_header` (`qubes-linux-utils/qrexec-lib/libqubes-rpc-filecopy.h:40-48`) is 32 bytes with zero padding; `ustar_rd` initializes all 7 fields before `write_headers` (`tar2qfile.c:460-505,801`) and initializes `filelen` (`tar2qfile.c:502`) before returning `NEED_SKIP` or `NEED_SKIP_FILE`. `notify_end_and_wait_for_result` zeroes `end_hdr` via `memset` (`pack.c:42`).
- **Use-after-free / double-free / partial I/O (`tar2qfile.c:881,943,992,1013`):** `tar_file_processor` uses stack storage only; `filters.filters_matches` is allocated once in `main` and reclaimed on process exit. `read_all` (`qubes-linux-utils/qrexec-lib/ioall.c:58-82`) loops on short reads and `EINTR`. Note non-security error-handling issue: `read_all` returns `0` on both EOF and `read()` error, and line 881 exits the loop cleanly without checking `errno` (see item h).
- **Verdict:** Clean for cross-boundary security defects.

## b. Shared memory & double-fetch
- Checked `tar2qfile.c:865-1017`: no Xen grant rings, vchan shared memory, X11 SHM, or QubesDB/XenStore reads. Data arrives sequentially over regular file / FIFO `fd` and qrexec pipe `fd 0`/`fd 1`.
- **Verdict:** Clean (not applicable).

## c. Path, filename & filesystem safety
- Checked `tar2qfile.c:969-985`: `open(entry, O_RDONLY)` only opens `argv[1]`. In `qubes.Restore:11,24` and `qubes.RestoreById:49,65`, `argv[1]` is `"$TARGET"` (the backup file registered by `dom0` via `qubes.RegisterBackupLocation`) or `"$tmpdir/backup-data"` (a FIFO created by `mktemp -d`), never controlled by `@tag:backup-restore-mgmt`.
- `argv[2..argc-1]` (`untrusted_paths` in `qubes.RestoreById`) are never passed to `open()` or filesystem syscalls; they are used solely as prefix filter strings in `ustar_rd:674`.
- Minor non-security CLI quirk (`tar2qfile.c:970`): if `dom0` explicitly registered a literal path `"-"` matching a regular file named `"-"` in `$HOME`, `strcmp(argv[1], "-") == 0` would read from `stdin` instead of opening `./-`. Not attacker-controlled.
- **Verdict:** Clean.

## d. Protocol framing & escaping
- Checked `tar2qfile.c:881-953,1013` and `qubes-linux-utils/qrexec-lib/pack.c:35-136`:
  - Outbound qfile headers/data produced by `tar2qfile` are validated by the receiver (`qfile-unpacker` / `qubes-linux-utils/qrexec-lib/unpack.c`), and `tar2qfile` runs inside the untrusted storage VM relative to `dom0`.
  - Inbound qfile feedback read by `notify_end_and_wait_for_result()` (`tar2qfile.c:1013` -> `pack.c:60-136`) clamps `hdr_ext.last_namelen` to `MAX_PATH_LENGTH` (16384), NUL-terminates `last_filename[MAX_PATH_LENGTH + 1]`, sanitizes non-printable characters and `"` via `sanitize_remote_filename` (`pack.c:52-59`), and prints only to `stderr` (`error_handler == NULL`).
  - Non-security tar framing quirk (`tar2qfile.c:884`): `tar_trail(buf, 1, &sync_count)` hardcodes `in_resync = 1`, so POSIX two-zero-block EOF trailers never terminate parsing (`tar2qfile.c:274`); entries placed after two zero blocks are still read, whereas non-zero trailing bytes hit `INVALID_HEADER`. This does not cross a Qubes security boundary because outer backup tars are unauthenticated and inner files are individually encrypted/HMAC-checked by the restore client.
- **Verdict:** Clean for cross-boundary security defects.

## e. Command & option injection (Shell/C/Python)
- Checked `tar2qfile.c:957-1015` and callers `qubes.RestoreById:46-66`:
  - `main` performs no `getopt`/flag parsing on `argv[2..argc-1]`, confirming the comment at `qubes.RestoreById:46-48` that passing `untrusted_paths` directly cannot inject options.
  - Neither `tar_file_processor` nor `main` invokes `system()`, `popen()`, `exec*()`, or `gui_fatal` (`error_handler` remains `NULL`, avoiding the `qfile-agent` / `gui-fatal.c` zenity path).
  - No untrusted environment variables are read in `tar2qfile.c:865-1017`.
- **Verdict:** Clean.

## f. Policy, authorization & state machine
- Checked `85-admin-backup-restore.policy:29`, `qubes.RegisterBackupLocation`, `qubes.RestoreById`, and `tar2qfile.c:878-953`:
  - Under `qubes.RestoreById`, `@tag:backup-restore-mgmt` is already authorized by `dom0` to read the single registered backup archive; passing empty or crafted `untrusted_paths` cannot cause `tar2qfile` to open any file other than `argv[1]`.
  - Non-security state-machine defects noted in `tar_file_processor`:
    1. `tar2qfile.c:883-899`: `ustar_rd` error returns `INVALID_HEADER` (`tar2qfile.c:444`) and `MEMORY_ALLOC_FAILED` (`tar2qfile.c:698,722,729,766,770`) are unhandled; the loop drains all remaining 512-byte blocks to EOF, returns to `main`, calls `notify_end_and_wait_for_result()`, and exits `0`.
    2. `tar2qfile.c:900-913`: early return when `filters->filters_count == filters->matched_filters` on `NEED_SKIP_FILE` assumes sorted contiguous entries and interacts with the raw prefix check at `ustar_rd:674`.
    - Neither defect crosses a security boundary: `tar2qfile` runs inside the untrusted backup storage VM whose exit code `dom0` cannot trust (already resolved on the `dom0` side in `qubes-core-admin-client#545`), and an attacker controlling an untrusted archive gains no privilege, memory corruption, or info leak in the storage VM by causing silent truncation.
- **Verdict:** Clean for cross-boundary security defects (non-security state-machine reliability defects noted above).

## g. Network & firewall
- Checked `tar2qfile.c:865-1017`: no networking, sockets, nftables/iptables, DNS, or routing logic.
- **Verdict:** Clean (not applicable).

## h. Error paths & resource exhaustion
- Checked `tar2qfile.c:881-953,979-1014`:
  - `lseek` retry loop on `EAGAIN` (`tar2qfile.c:924-938`) is bounded to 4 attempts (`tries = 3`) before `exit(1)`; `ESPIPE` cleanly sets `use_seek = 0` and falls back to `read_all` (`tar2qfile.c:941-949`), which exits `1` on EOF/error (`ret <= 0`).
  - All loops in `tar_file_processor` guarantee forward progress on 64-bit Qubes OS (`to_skip >= 0`, `read_all` advances `fd` by 512 bytes per iteration).
  - In `qubes.RestoreById`, `untrusted_paths` count is capped by kernel `ARG_MAX` (~2 MB), bounding `calloc` memory (`tar2qfile.c:992`) and per-call scan time transiently within the storage VM only while `dom0` keeps `qubes.RegisterBackupLocation` open — no persistent DoS of `dom0`, `GuiVM`, `qrexec-daemon`, `qubesd`, or firewall.
  - Non-security error-path bug: `tar2qfile.c:881` treats `read_all` returning `0` on an I/O error (`errno != 0`) the same as clean EOF, exiting `0` (same reliability class as item f).
- **Verdict:** Clean for cross-boundary security defects.

## i. Historical QSB & duplicate check
- Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - **QSB-014** (`qubes-secpack/QSBs/qsb-014-2015.txt`, file-copy unpacker race): applies to `qfile-unpacker` / `unpack.c`, not `tar2qfile.c`.
  - **QSB-051** (`qubes-secpack/QSBs/qsb-051-2019.txt`, backup compression filter): applies to `qubes-core-admin` / restore client, not `tar2qfile.c`.
  - **QSB-118** (`qubes-secpack/QSBs/qsb-118-2026.txt`, `qvm-copy-to-vm` error reporting RCE via `pack.c` + `gui-fatal.c`): verified `tar2qfile.c:964` does **not** call `register_error_handler(qfile_gui_fatal)`, so `wait_for_result` in `pack.c` does not reach `gui-fatal.c` or `zenity`/`kdialog`.
  - **Tracker `ADV:12-LOW-backup-restore-gpt-and-salt-update-error-handling`** (`ref/tracker/audit/phase1/core-agent.md` F1/F7 and `ref/tracker/docs/not-sent-accounting-2026-12-12.md:86`): previously documented `tar2qfile.c:881-899` (`INVALID_HEADER`/`MEMORY_ALLOC_FAILED` silent exit `0`) and `tar2qfile.c:674,900-912` (prefix filter + early exit) and confirmed they do not cross a security boundary because `tar2qfile` runs in the untrusted backup qube; the real completeness fix landed upstream in `qubes-core-admin-client#545`.
  - **Debian changelog (`qubes-core-agent-linux/debian/changelog:525-528,1445,1821`):** prior fixes for `tar2qfile` integer overflow, off-by-one read, argument parser, and `qubes.Restore*` globbing are all present in both `r44` and `r43` (files are identical).
- **Cross-repo semantic/call-graph check (`qubesidx.py`):** checked `callers`/`callees`/`similar` for `tar_file_processor` and `main` plus `query` on tar/qfile/error-handling patterns; no sibling security defect found in chunk `Q44-G-0155`.

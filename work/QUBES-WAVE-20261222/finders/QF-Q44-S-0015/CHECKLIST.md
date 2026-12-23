# Bug-Class Sweep Checklist — Chunk Q44-S-0015

Scope:
- `qubes-linux-utils/kernel-modules/genfs.c:1-367` (installed as `/usr/lib/qubes/vm-modules-genfs`)
- `qubes-linux-utils/kernel-modules/qubes-prepare-vm-kernel:1-148` (installed as `/usr/sbin/qubes-prepare-vm-kernel`)
- Tree: `r44` (verified byte-for-byte identical to `r43` via `diff -u`)

Trust-boundary summary (verified across all 14 `r44` repos via `grep` and `qubesidx.py callers`):
- `qubes-prepare-vm-kernel` is invoked only during `kernel-qubes-vm` RPM builds (`rpm_spec/qubes-kernel-vm-support.spec.in:33-34`) or manually by dom0 root (`qubes-linux-utils#7` maintainer note). It invokes `/usr/lib/qubes/vm-modules-genfs` (`qubes-prepare-vm-kernel:54,58`).
- No qrexec service, `qubesd` Admin API endpoint, udev rule, stubdom handler, or guest-reachable daemon invokes either file or supplies untrusted inputs to them.
- The generated `modules.img` is attached strictly read-only to guest VMs (`qubes-core-admin/qubes/storage/kernels.py:41,134-140`, `LinuxModules.rw == False`).

---

## (a) C memory & integer safety

Checked `qubes-linux-utils/kernel-modules/genfs.c:1-367` and `qubes-linux-utils/kernel-modules/Makefile:1-27`:

- **Buffer bounds and NUL termination:**
  - `genfs.c:58-59` (`genfs_err_inode`): uses `%.*s` with `int dirent_namelen`; callers bound `name_len >= 0` (`genfs.c:115,151,184`) or pass literal `0` (`genfs.c:339,350`).
  - `genfs.c:116,186` (`root_iterate_callback`, `recursive_relabel`): `name_len <= 2 && !memcmp(dirent->name, "..", name_len)` bounds `memcmp` to at most 2 bytes (note: returns `0` on `name_len == 0` as well).
  - `genfs.c:118` (`root_iterate_callback`): checks `memchr(dirent->name, '\0', (size_t)name_len)` before comparing `dirent->name`.
  - `genfs.c:120,128,131-133` (`root_iterate_callback`): `strncmp(dirent->name, ..., (size_t)name_len)` cannot read past `name_len` bytes of `dirent->name`. **Non-security correctness note:** passing `name_len` to `strncmp` without checking exact length matches any non-empty prefix of `"firmware"`, `uname`, `"vmlinuz"`, `"lost+found"`, or `"initramfs"` (e.g., `"f"` matches `"firmware"`). Not reachable from any untrusted qube.
  - `genfs.c:151,184` (`dir_iterate_callback`, `recursive_relabel`): `assert(name_len >= 0 && name_len < EXT2_NAME_LEN)`. **Non-security reliability note:** `EXT2_NAME_LEN` is `255` (`/usr/include/ext2fs/ext2_fs.h:1015`), so `<` instead of `<=` aborts on a valid 255-byte filename. Not triggerable by an untrusted qube.
  - `genfs.c:62-70,205,274,286` (`qubes_write_inode_full`, `qubes_read_inode_full`, `process_dirent`, `real_main`): `real_main:274` verifies `fs->super->s_inode_size >= sizeof(struct ext2_inode_large)` (160 bytes) before any full-inode read/write.
  - `genfs.c:339-343` (`real_main`): **Non-security correctness note:** `set_label` (line 339) writes the `security.selinux` xattr and flushes the inode via `ext2fs_xattrs_close`, after which `qubes_write_inode_full(fs, ino, &inode)` (line 342) writes the stack `inode` copy read earlier at line 287. On standard 256-byte inodes (`i_extra_isize == 32`), inline xattrs sit at offset 160 (`>= sizeof(struct ext2_inode_large)`), so they survive, but if `set_label` ever altered `i_extra_isize`, `i_file_acl`, or `i_blocks` (external EA block spill), line 342 would overwrite those updates (`process_dirent:208-214` avoids this by calling `qubes_read_inode_full` after `set_label`). Not reachable from an untrusted qube.
  - `genfs.c:80-88` (`main`): checks `argc == 4` or `argc == 2`; when `argc == 2`, `argv[2]` is guaranteed `NULL` by the C standard (no OOB `argv` read).
- **Integer overflow, truncation, signedness:**
  - `genfs.c:245-259` (`real_main`): `SOURCE_DATE_EPOCH` rejects leading chars outside `'1'..'9'`, rejects trailing characters (`*endptr`), rejects `timestamp >= (1ULL << 34)` (also catching `strtoull` `ULLONG_MAX` overflow), and splits cleanly into 2-bit `epoch` (`0..3`) and 32-bit `global_timestamp`.
  - `Makefile:4-7`: compiled with `-fstack-protector-all -O2 -fwrapv -fno-delete-null-pointer-checks -fno-strict-aliasing -Wall -Wextra -Werror=format-security -pedantic-errors -Wformat=2 -Wmaybe-uninitialized -Wshadow`.
- **Format strings:**
  - `genfs.c:43-50` (`genfs_err`) is annotated `__attribute__((format(printf, 2, 3)))`; every call to `genfs_err` (`genfs.c:58,127,130,164,194,262,277,283,288,343,353,365`) and `errx` (`genfs.c:84,86,119,134,154,167,235,248,251,253,268,271,275,279,306,309,328`) passes a compile-time constant format string.
- **Uninitialized data, UAF, double-free:**
  - `genfs.c:224-237` (`set_label`): `handle` initialized to `NULL` and freed once via `ext2fs_xattrs_close(&handle)`.
  - `genfs.c:302-304,340-341` (`real_main`): zeroes `i_uid`/`i_uid_high`, `i_gid`/`i_gid_high`, `l_i_version`, `i_generation`, `i_version_hi`, `i_projid`, and timestamps (when `SOURCE_DATE_EPOCH` is set), avoiding leaking dom0 metadata into `modules.img`.

Result: **Clean** for cross-boundary security (three minor non-security correctness/reliability notes above).

---

## (b) Shared memory & double-fetch

Checked `genfs.c:1-367` and `qubes-prepare-vm-kernel:1-148`:
- Neither file maps Xen grant pages, vchan rings, X11 SHM, QubesDB keys, or XenStore entries.
- `qubes-prepare-vm-kernel:35-60` builds `modules.img` offline inside a private `mktemp -d -p /var/tmp` directory and moves it into `/var/lib/qubes/vm-kernels/<kver>/modules.img` before any VM mounts it read-only (`qubes-core-admin/qubes/storage/kernels.py:134-140`).

Result: **Clean**.

---

## (c) Path, filename & filesystem safety

Checked `genfs.c:1-367` and `qubes-prepare-vm-kernel:1-148`:
- `qubes-prepare-vm-kernel:35` (`build_modules_img`): creates staging directory with `mktemp -d -p /var/tmp` (mode `0700`), preventing predictable temp-path / symlink races in `/var/tmp`.
- `qubes-prepare-vm-kernel:108-112` (`<script-main>`): `output_dir="$basedir/$2"` (or `"$basedir/$kernel_version"`) does not reject `..` or `/` in CLI arguments, but `$1`/`$2` are supplied exclusively by dom0 root or `kernel.spec`.
- `qubes-prepare-vm-kernel:42` (`build_modules_img`): **Non-security reliability note:** `rm -f "$tmpdir/modules/$kver/build"` fails under `set -e` if `/lib/modules/$kver/build` is a directory rather than a symlink.
- `genfs.c:305-330` (`real_main`) and `genfs.c:234-235` (`set_label`): enforces strong filesystem hygiene on the generated `modules.img` — rejects setuid/setgid/sticky bits (`07000`), group- or world-writable non-symlinks, device nodes/FIFOs/sockets, and any inode with `xattr_count != 1` (preventing stray `security.capability` xattrs).
- `genfs.c:191-194` (`recursive_relabel`): **Non-security note:** recurses into `EXT2_FT_DIR` entries without a visited-inode or depth guard; safe in practice because `modules.img` is freshly built from trusted dom0 directories by `mkfs.ext3 -d`.

Result: **Clean** for cross-boundary security.

---

## (d) Protocol framing & escaping

Checked `genfs.c:1-367` and `qubes-prepare-vm-kernel:1-148`:
- Neither file parses or emits network/RPC/Assuan/X11/XML/desktop-file protocols or regexes.
- `genfs.c:118` rejects embedded NUL bytes in root directory names.

Result: **Clean**.

---

## (e) Command & option injection (Shell/C/Python)

Checked `qubes-prepare-vm-kernel:1-148` and `genfs.c:1-367`:
- `genfs.c`: performs no `system()`, `popen()`, or `exec*()` calls.
- `qubes-prepare-vm-kernel`:
  - **Non-security shell-hygiene notes (dom0/RPM-build-only inputs, no untrusted caller):**
    - Line 38 (`build_modules_img`): `cp -a -t "$tmpdir/modules" /lib/modules/$kver` leaves `$kver` unquoted (word splitting / globbing if `$1` contained spaces or glob chars).
    - Line 60 (`build_modules_img`): `mv "$tmpdir/modules.img" $output_file` leaves `$output_file` unquoted and lacks `--`.
    - Line 74 (`build_initramfs`): `dracut ... $output_file $kver` leaves `$output_file` and `$kver` unquoted and lacks `--`.
    - Lines 1, 28, 48, 64, 78: uses bashisms (`function`, deprecated `$[ "$size" * 120 / 100 ]`) under `#!/bin/sh` (Fedora dom0 `/bin/sh` is `bash`; Debian intentionally omits `qubes-prepare-vm-kernel` per `debian/changelog:431`).
  - Line 54, 58: invokes `/usr/lib/qubes/vm-modules-genfs` with absolute path and quoted arguments.
  - Line 55-57: passes `--` to `e2fsck` and `resize2fs`.
  - No `eval` or dynamic shell construction.

Result: **Clean** for cross-boundary security (no untrusted qube/peer controls argv or env).

---

## (f) Policy, authorization & state machine

Checked `genfs.c:1-367`, `qubes-prepare-vm-kernel:1-148`, and cross-boundary consumers (`qubes-core-admin/qubes/storage/kernels.py`, `qubes-linux-utils/dracut/simple/init.sh`):
- Neither file implements qrexec policy, `qubesd` Admin API authorization, GuiVM handling, or DispVM state transitions.
- **Dom0-to-guest isolation verification:**
  - `build_initramfs` (`qubes-prepare-vm-kernel:68-73`) passes `--nomdadmconf --nolvmconf --no-hostonly --no-early-microcode --conf /dev/null --confdir /var/empty` and explicit `--modules` / `--omit` lists, preventing dom0 host configuration or secrets from leaking into guest initramfs.
  - `modules.img` is created from a fresh file (`qubes-prepare-vm-kernel:52-53`) with deterministic ownership/timestamps/SELinux labels (`genfs.c:298-356`), `EXT2_IMMUTABLE_FL` on regular files except `modules.*` (`genfs.c:169,333-336`), and mounted strictly read-only in VMs (`kernels.py:41,134-140`).

Result: **Clean**.

---

## (g) Network & firewall

Checked `genfs.c:1-367` and `qubes-prepare-vm-kernel:1-148`:
- Neither file touches network interfaces, firewall rules, conntrack, routing, DNS, or proxies.

Result: **Clean** (not applicable).

---

## (h) Error paths & resource exhaustion

Checked `genfs.c:1-367` and `qubes-prepare-vm-kernel:1-148`:
- `genfs.c`: every libext2fs operation (`ext2fs_open`, `ext2fs_namei`, `ext2fs_open_inode_scan`, `ext2fs_get_next_inode_full`, `ext2fs_dir_iterate2`, `ext2fs_xattrs_*`, `ext2fs_read/write_inode_full`, `ext2fs_close`) checks its return code and exits non-zero on failure (`genfs_err` / `genfs_err_inode` / `errx`).
- `qubes-prepare-vm-kernel:24`: sets `set -e` so failures abort before `mv` overwrites `$output_file`.
- **Non-security reliability note (`qubes-prepare-vm-kernel:35,61`):** `build_modules_img` has no `EXIT` trap to remove `$tmpdir` on failure, leaking `/var/tmp/tmp.*` if a build step fails. Not triggerable by any untrusted qube.

Result: **Clean** for cross-boundary security.

---

## (i) Historical QSB & duplicate check

Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/` for `qubes-linux-utils`, `genfs`, `vm-modules-genfs`, `qubes-prepare-vm-kernel`, `kernel-modules`, `modules.img`, `vm-kernels`, `ext2fs`, and `selinux`:
- Historical QSBs affecting `qubes-linux-utils` (`QSB-014` in `qrexec-lib/unpack.c`, `QSB-118` in `qrexec-lib/pack.c`) and prior tracker advisories (`ADV:12`, `ADV:17`, `ADV:25`, `ADV:33`, `ADV:41`, `ADV:50`, `ADV:66`) cover `qrexec-lib`, `imgconverter`, `gptfixer`, `qmemman`, and `dracut/qubes-pciback`; none involve `kernel-modules/genfs.c` or `kernel-modules/qubes-prepare-vm-kernel`.
- Confirmed via `diff -u` that both `genfs.c` and `qubes-prepare-vm-kernel` are identical between `r43` and `r44`.

Result: **Clean** (no open regressions or unfixed QSB sibling variants in this chunk).

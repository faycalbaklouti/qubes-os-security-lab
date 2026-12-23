# Whole-Chunk Security Sweep Checklist — `Q44-G-0065`

**Target:** `qubes-linux-utils/not-script/not-script.c:1-551` (installed as `/etc/xen/scripts/qubes-block` via `qubes-linux-utils/not-script/Makefile:14`, packaged in `qubes-utils` for dom0 and guest VMs).
**Comparison tree (`r43`):** `qubes-linux-utils/not-script/not-script.c` is byte-for-byte identical between `r44` and `r43` (`diff -u` empty; confirmed in `r43-delta.tsv:121`).
**Build configuration:** `Makefile:2` compiles with `-g -O2 -Wall -Wextra -Werror -fPIE -D_GNU_SOURCE -Wmaybe-uninitialized`. All 9 functions are built into `/etc/xen/scripts/qubes-block`.

## Trust-Boundary & Reachability Summary

- **Invocation:** Executed as `root` by `libxl` (`libvirtd`) in `dom0` for dom0-backed disks (`qubes-core-admin/templates/libvirt/xen.xml:159`, `devices/block.xml:24`), or by `xl devd` inside a block backend driver domain (e.g. `sys-usb` or an AppVM exposing `/qubes-block-devices/*`) when `backend_domain != dom0` (`devices/block.xml:18-22`).
- **XenStore ACLs:** All XenStore keys read or written (`opened`, `params`, `mode`, `physical-device`, `physical-device-path`, `diskseq`) live directly under `$XENBUS_PATH` (`/local/domain/<backend_domid>/backend/vbd/<frontend_domid>/<vdev>`). Under Xen `libxl` (`libxl__device_generic_add`), this backend directory is owned by `backend_domid` and grants `frontend_domid` read-only (`XS_PERM_READ`) permission.
- **Boundary conclusion:**
  - `guest -> dom0` / `untrusted frontend -> trusted backend`: The frontend guest cannot write `params`, `mode`, `opened`, `physical-device`, `physical-device-path`, or `diskseq`, nor control `argv` or `XENBUS_PATH`, nor conflict XenStore transactions on those keys.
  - `untrusted backend (e.g. sys-usb) -> dom0 / peer qube`: When `sys-usb` is the `backend_domain`, `/etc/xen/scripts/qubes-block` runs inside `sys-usb` itself (intra-VM `root -> root`); `dom0` does not run `qubes-block` for a non-dom0 backend domain.

---

## Bug-Class Sweep (a–i)

### (a) C Memory & Integer Safety
- **Checked:**
  - `APPEND_TO_XENSTORE_PATH` (`not-script.c:39-47`) and allocation in `main` (`not-script.c:399-406`): `buffer_size = xs_path_len + sizeof("/physical-device-path")` (= `xs_path_len + 22`), leaving exact `sizeof("physical-device-path")` (= 21) bytes at `extra_path`. Compile-time `static_assert` enforces string-literal input and `sizeof(x) <= sizeof("physical-device-path")` on every call site (`not-script.c:264,286,313,317,415,419,433,483,502,506,517,530`).
  - `open_loop_dev` (`not-script.c:50-58`): `char buf[sizeof("/dev/loop") + 10]` (= 20 bytes) holds max `uint32_t` (`"/dev/loop4294967295\0"`, 20 bytes); `(unsigned)snprintf(...) >= sizeof buf` aborts on truncation or negative error. Same sizing in `main` (`not-script.c:487-495`).
  - `process_blk_dev` (`not-script.c:120,140-142`): `char buf[45]` holds max `"/sys/dev/block/<10d>:<10d>/dm/name\0"` (15 + 10 + 1 + 10 + 8 + 1 = 45 bytes); `(unsigned)snprintf(...) >= sizeof(buf)` exits on error.
  - `process_blk_dev` (`not-script.c:148-163`): `devname_len = strlen(devname)` (bounded by `XENSTORE_PAYLOAD_MAX = 4096`); `malloc(devname_len + 2)` cannot overflow; `read(sysfs_fd, cmp_ptr, devname_len + 2)` checks `read_res < 0`, `(size_t)read_res != devname_len + 1`, `memcmp`, and `cmp_ptr[devname_len] != '\n'` before accessing `cmp_ptr[devname_len]`.
  - `strict_strtoul_hex` (`not-script.c:207-228`) and callers (`not-script.c:276-281,298-302`): rejects empty strings, signs, whitespace, leading zeros, and `0x`; checks `out > max || errno` (`UINT32_MAX` for `_major`/`_minor`, `UINT64_MAX` for `diskseq`); enforces `**endp == expected` and `end == str + len` (preventing embedded NUL truncation).
  - `main` (`not-script.c:466-480,511-520`): `phys_dev[18]` holds `"%lx:%lx"` for 32-bit `major`/`minor` (8 + 1 + 8 + 1 = 18 bytes), checked `< 3 || >= 18`; `hex_diskseq[17]` holds `"%llx"` for 64-bit `uint64_t` (16 + 1 = 17 bytes), checked `< 1 || >= 17` and `< 1 || > 16`.
  - Format strings: every `err`, `errx`, `warn`, `warnx`, and `snprintf` uses a compile-time constant format literal.
  - Heap lifetimes: no double-free or use-after-free (`cmp_ptr:163`, `value:242`, `physdev:282`, `diskseq_str:303`, `params/physical_device_path:323-324`, `rw:454`, `watch_res:537`, `xenstore_path_buffer:410,550`).
  - Padding leaks: `struct loop_config` (`not-script.c:70-76`) is zero-initialized and sent only to the local kernel; XenStore writes (`not-script.c:503,507,518`) write formatted ASCII strings with explicit lengths.
- **Finding:** Clean (no cross-boundary memory or integer safety defects).
  - *Minor non-security nits noted:* `hex_diskseq`/`diskseq_len` formatted at `not-script.c:476-480` are shadowed and recomputed at `not-script.c:511-516`; `remove_device` early return at `not-script.c:321-322` does not free `params`/`physical_device_path` before process exit; experimental watch loop at `not-script.c:538-546` does not free `value`; `remove_device:333` uses `%lu` (matches `uint64_t` on LP64) and logs `"/dev/loop/%lu"` with an extra slash.

### (b) Shared Memory & Double-Fetch
- **Checked:**
  - No vchan, Xen grant ring, or X11 SHM access in this chunk.
  - XenStore reads/writes: `main` writes `physical-device`, `physical-device-path`, and `diskseq` inside a single atomic XenStore transaction (`not-script.c:497-527`). `remove_device` reads and removes `physical-device` (`not-script.c:264-274`) before `diskseq` (`not-script.c:286-296`) so `xen-blkback` sees removal first.
  - Device-mapper / loop TOCTOU checks:
    - For `/dev/mapper/<name>`, `main` keeps `fd` open (`not-script.c:462`) while `process_blk_dev` validates `/sys/dev/block/<maj>:<min>/dm/name` (`not-script.c:140-165`), preventing minor-number reallocation while `fd` is open.
    - For loop teardown, `remove_device` opens `/dev/loopN` with `O_EXCL` (`not-script.c:56,331`), verifies `fstat` `st_rdev == makedev(_major, _minor)` (`not-script.c:335-342`), and verifies `BLKGETDISKSEQ == expected_diskseq` (`not-script.c:344-348`) before calling `LOOP_CLR_FD` (`not-script.c:350`). Holding `O_EXCL` prevents a concurrent `setup_loop` (which also opens with `O_EXCL`) from reconfiguring `/dev/loopN` between the `diskseq` check and `LOOP_CLR_FD`.
- **Finding:** Clean (no exploitable shared-memory or TOCTOU defects).

### (c) Path, Filename & Filesystem Safety
- **Checked:**
  - `open_file` (`not-script.c:35`), `open_loop_dev` (`not-script.c:56`), `setup_loop` lock (`not-script.c:64`), and sysfs open (`not-script.c:144`) all pass `O_NOFOLLOW` and `O_NOCTTY`.
  - `process_blk_dev` (`not-script.c:127-138`) validates `/dev/mapper/<devname>` by rejecting `DM_CONTROL_NODE` (`"control"`), `"."`, `".."`, and any `'/'` in `devname`, then confirming exact match against `/sys/dev/block/<maj>:<min>/dm/name`.
  - `main` (`not-script.c:424-428`) rejects embedded NUL bytes and non-absolute `params`, and opens `data` with `O_NOCTTY | O_CLOEXEC | O_NONBLOCK` (`not-script.c:462`), avoiding blocking on FIFOs before the `S_ISBLK`/`S_ISREG` gate (`not-script.c:125,166,181-183`). Symlink following on `open(data, ...)` is intentional for `/dev/mapper/<name>` and LVM symlinks and is safe because `data` comes from dom0/backend-owned XenStore `params`.
  - `LOCK_FILE` (`not-script.c:32,64`): `/run/lock/qubes-script.lock` opened with `O_RDWR | O_CREAT | O_NOFOLLOW` (mode `0600`). In Fedora dom0, `/run/lock` is `0755 root:root`.
  - `redirect_stderr` (`not-script.c:195`): `/var/log/xen/xen-hotplug.log` resides in root-owned `/var/log/xen`.
- **Finding:** Clean across all Qubes OS trust boundaries.
  - *Intra-VM / local non-security notes:* On Debian backend VMs where `/run/lock` is `1777`, a local unprivileged user inside that same VM could pre-create `/run/lock/qubes-script.lock` (causing `EACCES`/`ELOOP` or `flock` contention), which is strictly intra-VM (not cross-qube, and backend VMs export block devices rather than regular files). If an admin manually attached a non-canonical path/symlink to an existing `/dev/loopN`, `remove_device:321` would not match `physical-device-path` (`"/dev/loopN"`) and would clear the loop device; unreachable from untrusted qubes.

### (d) Protocol Framing & Escaping
- **Checked:**
  - XenStore values read (`opened:237`, `physical-device:267`, `diskseq:289`, `physical-device-path:315`, `params:319,420`, `mode:435`): `libxenstore` (`xs_read`) returns an explicit byte length and NUL-terminates the buffer; every reader checks exact length (`value_len != 1`, `strlen(data) != path_len`, `len != 1`, `physdev_end != physdev + path_len`, `diskseq_end != diskseq_str + diskseq_len`, `params_len == dev_len && memcmp`).
  - XenStore values written (`not-script.c:503,507,518`): canonical hex `major:minor`, canonical `/dev/loopN` or NUL-free `params`, canonical hex `diskseq`, all written with exact lengths.
- **Finding:** Clean.

### (e) Command & Option Injection (Shell/C/Python)
- **Checked:**
  - `not-script.c` is pure C and never invokes `system()`, `popen()`, `exec*()`, or any shell/external binary (its purpose is to eliminate Xen's shell hotplug script).
  - Environment variables read: `XENBUS_PATH` (`not-script.c:378`, set by trusted `libxl`/`xl devd`) and `QUBES_EXPERIMENTAL_XENSTORE_UAPI` (`not-script.c:416`, boolean presence check only; unset by default).
  - `argv` check: `argc != 2` rejected; `argv[1]` compared strictly against `"add"` and `"remove"` (`not-script.c:380-392`).
- **Finding:** Clean.

### (f) Policy, Authorization & State Machine
- **Checked:**
  - Read-only enforcement (`not-script.c:432-456,462,74,55`): missing `mode` (`ENOENT`) defaults fail-closed to `writable = false`; any other `xs_read` error exits; any value other than 1-byte `"r"` or `"w"` (including `"w!"`) is rejected. When `writable == false`, the backing file is opened `O_RDONLY`, the loop device is opened `O_RDONLY`, and `LO_FLAGS_READ_ONLY` is set in `loop_config`.
  - Removal ordering (`not-script.c:260-304`): `physical-device` is removed before `diskseq` and before loop teardown.
  - Ownership check (`not-script.c:311-325`): `remove_device` skips `LOOP_CLR_FD` for non-`LOOP_MAJOR` devices (`not-script.c:307`) and for pre-existing loop devices where `params == physical-device-path`.
  - Interaction with `qubes-core-admin/qubes/ext/block.py` and `templates/libvirt/devices/block.xml`: `qubes-block` runs in `dom0` only for `dom0`-backed devices (`backend_domain == dom0`), and runs inside the backend domain when `backend_domain != dom0`.
  - `QUBES_EXPERIMENTAL_XENSTORE_UAPI` (`not-script.c:416-417,482-486,529-548`): opt-in experimental flag unset under Qubes OS defaults (note minor dead ternary `action == REMOVE ? '1' : '0'` at line 417 since line 408 already returned on `REMOVE`).
- **Finding:** Clean.

### (g) Network & Firewall
- **Checked:**
  - `not-script.c` performs zero network, socket, routing, netfilter/nftables, DNS, or VIF operations.
- **Finding:** Clean (not applicable to block hotplug helper).

### (h) Error Paths & Resource Exhaustion
- **Checked:**
  - Every `open`, `fstat`, `flock`, `ioctl`, `dup2`, `dup3`, `close`, `malloc`, `read`, `snprintf`, `xs_open`, `xs_read`, `xs_write`, `xs_rm`, `xs_watch`, `xs_read_watch`, `xs_transaction_start`, and `xs_transaction_end` checks its return value and exits non-zero on unexpected failure (releasing locks and FDs on exit).
  - `setup_loop` retry loop (`not-script.c:78-112`) is bounded by `retry_limit = 5`.
  - `main` XenStore transaction retry loop (`not-script.c:497-527`) retries only on `EAGAIN` (which an untrusted frontend with `XS_PERM_READ` cannot trigger).
  - `remove_device` (`not-script.c:331,350`): on default Qubes OS LVM-thin pools, writable disks are device-mapper devices (`_major != LOOP_MAJOR`) and `modules.img` is read-only (`xen-blkback` opens without `BLK_OPEN_EXCL`, so `open_loop_dev(_minor, false)` succeeds and `LOOP_CLR_FD` sets `LO_FLAGS_AUTOCLEAR` if still open). On `file`/`file-reflink` pools, `libxl` invokes `remove` after `xen-blkback` closes or after `xc_domain_destroy` kills the guest. No untrusted-guest persistent DoS or loop exhaustion path exists.
  - `redirect_stderr` (`not-script.c:195-204`): latent `if (redirect_fd == 2)` bug would close fd 2 if started with fd 2 closed, but `libxl`/`xl devd`/`udevd` always attach fds 0–2 and no untrusted guest can cause fd 2 to be closed.
  - `get_opened` (`not-script.c:240`): calls `err(1, ...)` instead of `errx(1, ...)` on value mismatch (prints stale `errno`, cosmetic only).
- **Finding:** Clean (no cross-boundary error-path or DoS defects).

### (i) Historical QSB & Duplicate Check
- **Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:**
  - No historical QSB targets `not-script.c` or `/etc/xen/scripts/qubes-block`.
  - `qubes-linux-utils` QSBs (`QSB-014`, `QSB-118`) concern `qrexec-lib` filecopy (`unpack.c`, `qfile-unpacker`, `qvm-copy-to-vm`), unrelated to `not-script.c`.
  - Prior tracker advisories/audits touching block devices (`ADV:01-HIGH-dom0-kernel-xen-blkback-uaf` / `XSA-544`, `QubesOS/qubes-core-admin#1021` required RO block assignment in `xen.xml`, `libxl-detach-desync-and-parsers`, `qubes-issue-9717-dev-xen-permissions-research.md`, and `qubes-linux-utils` PR #89 maintainer comments) contain no unresolved security issues in `not-script.c`.
  - Cross-repo semantic search (`qubesidx.py similar` on `process_blk_dev`, `remove_device`, `main` and `qubesidx.py query` on XenStore block hotplug/loop/diskseq) confirmed no cross-repo callers of internal functions and no sibling variants of defects in this chunk.
- **Finding:** Clean.

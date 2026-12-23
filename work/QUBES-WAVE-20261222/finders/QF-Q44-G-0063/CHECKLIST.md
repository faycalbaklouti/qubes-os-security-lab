# Whole-Chunk Bug-Class Sweep: Q44-G-0063

Chunk: `Q44-G-0063` (`qubes-linux-utils/gptfixer/gpt.c:868-1085`, tree `r44`, class `G`, 218 lines, 1 function: `main` at lines 875-1085, plus `static const struct option options[]` at lines 869-873).
Comparison tree `r43`: `qubes-linux-utils/gptfixer/gpt.c` is byte-for-byte identical to `r44` (`sha256: 9cbdf5aac18339fbd09c69f01a0bb82de24e2a6a6c34632cee67868675ea638d`).

## Reachability and Trust Boundary Context

All callers across `/srv/lanes/qubeswave/trees/r44` were traced via `rg` and `qubesidx.py`:
- `qubes-linux-utils/dracut/simple/init.sh:32`: `/usr/sbin/gptfix fix /dev/xvda` (installed in dom0-provided VM initramfs via `90qubes-vm-simple` / `qubes-prepare-vm-kernel`).
- `qubes-linux-utils/dracut/full-dmroot/qubes_cow_setup.sh:59`: `gptfix fix /dev/xvda` (installed in in-VM dracut `90qubes-vm`, Debian `initramfs-tools` `local-top/qubes_cow_setup`, and Arch `PKGBUILD-initcpio-hook.sh:8`).
- Packaging checks (`rpm_spec/qubes-kernel-vm-support.spec.in`, `dracut/full-dmroot/module-setup.sh:3-9`, `dracut/simple/module-setup.sh:3-5`, `initramfs-tools/qubes_vm:3-6`, `qubes_cow_setup.sh:45`) confirm `gptfix` runs only inside a guest VM initramfs on its own dom0-backed `/dev/xvda` root device. It is never invoked by dom0, `qubesd`, `qrexec`, `udev`, `sys-usb`, `sys-net`, or stubdom (`qubes-vmm-xen-stubdom-linux`).

## Bug-Class Checklist

### a. C memory & integer safety
- Checked `options[]` (`gpt.c:869-873`) and `getopt_long` loop (`gpt.c:886-927`): `argc - optind != 2` (`gpt.c:904`) guarantees `argv[optind]` and `argv[optind + 1]` are valid; `optind - lastind != 1 || lastind < 1` (`gpt.c:907`) guards `argv[lastind]` before `strcmp`.
- Checked `signed_sector_size` -> `sector_size` (`gpt.c:956-966`): negative `int` wraps to `>= 0x80000000` and is rejected by `sector_size != 512 && sector_size != 4096`.
- Checked `size` and `sectors` (`gpt.c:968-983`): `(off_t)size < 0 || (uint64_t)(off_t)size != size` constrains `size <= INT64_MAX`; `size % sector_size == 0` and `sectors >= 6` verified.
- Checked `malloc(sector_size)` and MBR zeroing (`gpt.c:990-995`): `sector_size` is 512 or 4096 and `sizeof(struct Mbr) == 512` (`static_assert` at `gpt.c:995`), so `sector_size - sizeof(struct Mbr)` is 0 or 3584 (no underflow, tail bytes zeroed before any later write).
  - Non-security defect: `gpt.c:990` omits a `NULL` check on `malloc(sector_size)` before `pread(fd, buffer, sector_size, 0)` (`gpt.c:991`); on OOM, `pread` fails with `EFAULT` and exits `EXIT_IO` without dereferencing `NULL` in userspace.
- Checked alternate sector-size math (`gpt.c:1007-1017`): when `sector_size == 4096`, `sectors <= INT64_MAX / 4096`, so `sectors << 3 == size / 512 <= INT64_MAX / 512` (no shift overflow, `old_sectors >= 48`). When `sector_size == 512`, `size % 4096 == 0` (`gpt.c:1007`), so `old_sectors = sectors >> 3 >= 1`.
  - Non-security defect (already tracked in `ADV:50-LOW` / `audit/phase1/linux-utils.md` #11): `gpt.c:1010-1013` does not check `old_sectors < 6`. On a 512-byte-sector device of 8, 12, 16, or 20 KiB (`old_sectors` in `{2, 3, 4, 5}`), `read_and_check_gpt(fd, 1, 4096, old_sectors, verbose)` passes its offset checks (`gpt.c:635,644`) and hits `assert(sectors >= 6)` (`gpt.c:493`), aborting with `SIGABRT`. No memory corruption and no cross-boundary trigger under Qubes defaults (dom0 sets `/dev/xvda` size to gigabytes).
- Checked `asprintf(&buf, "/proc/self/fd/%d", fd)` (`gpt.c:1025-1028`): `sizeof("/proc/self/fd/") == 15`, `fd >= 3`, so `r < 15` catches `-1` and truncation.
- Checked frees (`gpt.c:1039, 1058-1060`): `gpt` is guaranteed non-NULL by lines 1005 and 1018; `create_new_gpt` (`gpt.c:783-836`) allocates and frees only `new_gpt`/`entries`, never `gpt`/`gpt->entries`. No UAF or double-free.
- Checked format strings (`gpt.c:910, 932, 943, 947, 953, 958, 964, 970, 974, 978, 982, 987, 992, 998, 1008, 1019, 1025, 1027, 1031, 1034, 1037, 1041, 1050, 1064, 1071, 1076-1083`): all format strings are compile-time constants.

### b. Shared memory & double-fetch
- No vchan, Xen grant rings, X11 SHM, QubesDB, or XenStore reads/writes exist in this chunk.
- Path TOCTOU between read-only open and write reopen is avoided by reopening `/proc/self/fd/%d` (`gpt.c:1025-1029`) with `O_RDWR | O_SYNC | O_EXCL` on the already-open `fd`.
- Non-security local race defect: `gpt.c:952` takes `flock(fd, LOCK_EX)` to avoid racing with `systemd-udevd`, but `open("/proc/self/fd/%d", ...)` (`gpt.c:1029`) creates a new open file description without `flock`, and `dup3(new_fd, fd, O_CLOEXEC)` (`gpt.c:1033`) closes the original `fd`, releasing `LOCK_EX` right before `create_new_gpt()` writes (`gpt.c:1044-1047`) and `BLKRRPART` (`gpt.c:1063`). `O_EXCL` prevents mounting/exclusive opens but does not block `systemd-udevd`'s `flock(LOCK_SH)` probes. Strictly intra-VM (same initramfs root privilege domain), no cross-boundary impact.

### c. Path, filename & filesystem safety
- `dev` is hardcoded `/dev/xvda` in both initramfs callers (`dracut/simple/init.sh:32`, `dracut/full-dmroot/qubes_cow_setup.sh:59`).
- `gpt.c:930-950`: opens with `O_CLOEXEC | O_NOCTTY | O_RDONLY`, rejects `fd < 3` (`gpt.c:935-939`) before logging to avoid overwriting the block device if stdio FDs were closed, verifies `S_IFBLK` via `fstat(fd, ...)` (`gpt.c:942-948`), and verifies whole-disk via `check_whole_block_device(&statbuf)` (`gpt.c:950`, `lstat` on `/sys/dev/block/<maj>:<min>/partition`).
- Reopen (`gpt.c:1025-1029`) uses `/proc/self/fd/%d` rather than re-resolving `dev`. No temp files or symlink/traversal exposure.

### d. Protocol framing & escaping
- Not applicable. No wire protocol, Assuan, XML, desktop file, X11, regex, or glob processing.

### e. Command & option injection (Shell/C/Python)
- No `system()`, `popen()`, `exec*()`, or environment variable smuggling.
- `gpt.c:889` passes `"+"` to `getopt_long` (stops option scanning at first positional arg) and `gpt.c:907-913` rejects leading-`-` positional arguments unless preceded by `--`.
- Non-security CLI defect: `options[]` (`gpt.c:869-873`) omits `{ "help", no_argument, NULL, 'h' }`, making `case 'h':` (`gpt.c:899-901`) unreachable dead code and causing `--help` (advertised at `gpt.c:1083`) to print usage to `stderr` and exit `EXIT_FAILURE`.

### f. Policy, authorization & state machine
- No qrexec policy, `qubesd` admin API, or VM inheritance logic.
- `mode` (`gpt.c:879-883, 914-920`) is always initialized to `MODE_CHECK` or `MODE_FIX` before `okay:`. `MODE_CHECK` never reopens writable and exits `EXIT_NEEDS_FIX` when `try_changing` is true (`gpt.c:1048-1051`). `MODE_FIX` writes the unused GPT slot before the used one (`gpt.c:1044-1047`) and reloads the partition table (`gpt.c:1062-1066`).

### g. Network & firewall
- Not applicable. Offline initramfs block-device tool with no sockets, routing, or netfilter interaction.

### h. Error paths & resource exhaustion
- No unbounded loops or allocations in `main()` (`malloc(sector_size)` is at most 4096 bytes; at most 4 `read_and_check_gpt` and 2 `create_new_gpt` calls).
- Minor non-security diagnostic defect: `gpt.c:991-992` calls `err(EXIT_IO, ...)` on both `-1` and short read, which can format a stale `errno` on a short read; `gpt.c:1068` ignores `close(fd)` return value (writes already used `O_SYNC`).
- Out-of-chunk note: callee `read_and_check_gpt()` at `gpt.c:683` calls `err(EXIT_SUCCESS, ...)` on `pread64 == -1` (covered by chunk `Q44-G-0062` and already recorded in `ADV:12-LOW` and `ADV:50-LOW`).

### i. Historical QSB & duplicate check
- Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - No historical QSBs affect `gptfixer/gpt.c`.
  - Prior tracker records covering `gptfixer/gpt.c` (both rated outside Qubes OS threat model / LOW):
    - `ADV:12-LOW-backup-restore-gpt-and-salt-update-error-handling` (`gpt.c:683`, `gpt.c:706` — chunk `Q44-G-0062`).
    - `ADV:50-LOW-linux-utils-utf8-unpacker-qrexec-u2f-split-gpg2-and-rpm-oxide` and `audit/phase1/linux-utils.md` Finding 11 (`gpt.c:1010-1013` `old_sectors < 6` abort — this chunk `Q44-G-0063`, patched in `patches/verified/post-saturation/p5-ipc-userspace/qubes-linux-utils-{main,r43}.patch` commit 2/3 as a non-security robustness fix).
- Cross-repo semantic search (`qubesidx.py similar` and `qubesidx.py query`): all top `similar` hits are other functions inside `gptfixer/gpt.c`; top non-`gpt.c` block-device `query` hit (`qubes-linux-utils/not-script/not-script.c:process_blk_dev`) was inspected and does not share the `flock`+`dup3` or GPT geometry patterns.

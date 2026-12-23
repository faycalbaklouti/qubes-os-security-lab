No leads

## Why Each Bug-Class Sweep Came Back Clean

Chunk `Q44-G-0063` (`qubes-linux-utils/gptfixer/gpt.c:868-1085`, containing `options[]` and `main()`) has no security defects reachable across any Qubes OS trust boundary under Qubes OS defaults. `gptfix` is packaged only in `qubes-kernel-vm-support` and invoked solely inside a guest VM's own initramfs (`dracut/simple/init.sh:32`, `dracut/full-dmroot/qubes_cow_setup.sh:59`, plus Debian `initramfs-tools` and Arch `initcpio` equivalents) with hardcoded arguments `fix /dev/xvda` on the VM's own dom0-backed root disk. It is never invoked by dom0, stubdom, `udev`, `sys-usb`, `sys-net`, or any qrexec service.

- **a. C memory & integer safety:** Clean for cross-boundary security. `sector_size` is constrained to `{512, 4096}`, `size` is verified to fit positive `off_t` and be divisible by `sector_size`, `sectors << 3` cannot overflow when `sector_size == 4096`, `memset` tail bounds match `sizeof(struct Mbr) == 512`, `asprintf` return length is checked, all format strings are constant literals, and `buffer`/`gpt`/`gpt->entries` have no UAF or double-free.
- **b. Shared memory & double-fetch:** Clean for cross-boundary security. No vchan, Xen grant rings, X11 SHM, QubesDB, or XenStore access; write reopen uses `/proc/self/fd/%d` (`gpt.c:1025-1029`) with `O_RDWR | O_SYNC | O_EXCL` rather than re-opening `dev` by path.
- **c. Path, filename & filesystem safety:** Clean. Hardcoded `/dev/xvda` in initramfs devtmpfs; `fd < 3` guard (`gpt.c:935-939`), `fstat` `S_IFBLK` check (`gpt.c:942-948`), sysfs whole-device check on `st_rdev` (`gpt.c:950`), and `/proc/self/fd/%d` reopen eliminate path-swap TOCTOU.
- **d. Protocol framing & escaping:** Clean (not applicable; no wire protocol, XML, desktop-file, or escaping logic).
- **e. Command & option injection:** Clean. No shell or child process invocation; `getopt_long` uses `"+"` and enforces `--` before leading-`-` positional arguments (`gpt.c:907-913`).
- **f. Policy, authorization & state machine:** Clean. No qrexec/qubesd policy code; `mode` is always `MODE_CHECK` or `MODE_FIX` after parsing, `MODE_CHECK` never opens writable, and `MODE_FIX` writes the unused GPT slot before the used one (`gpt.c:1044-1047`).
- **g. Network & firewall:** Clean (not applicable; offline initramfs block-device utility).
- **h. Error paths & resource exhaustion:** Clean for cross-boundary security. Bounded `getopt_long` iteration, bounded 512/4096-byte buffer allocation, and at most four `read_and_check_gpt` / two `create_new_gpt` calls.
- **i. Historical QSB & duplicate check:** Clean. No historical QSBs touch `gptfixer/gpt.c`; `r43` and `r44` are byte-for-byte identical; prior tracker records (`ADV:12-LOW`, `ADV:50-LOW`, `audit/phase1/linux-utils.md`) already classify `gptfix` defects as outside the Qubes OS threat model.

## Non-Security Functional / Reliability Observations (Not Leads)

None of the following crosses a Qubes OS trust boundary under defaults; recorded for completeness only:

1. **Duplicate (already tracked in `ADV:50-LOW` / `audit/phase1/linux-utils.md` #11):** `gpt.c:1010-1013` computes `old_sectors = sectors >> 3` when `sector_size == 512` without checking `old_sectors < 6`, causing `assert(sectors >= 6)` (`gpt.c:493`) to abort (`SIGABRT`) on 8-20 KiB devices with a protective MBR and no 512B GPT.
2. **Local initramfs locking bug (`gpt.c:952, 1025-1039`):** `flock(fd, LOCK_EX)` is acquired on the initial `O_RDONLY` open file description to avoid racing with `systemd-udevd`, but `open("/proc/self/fd/%d", ...)` creates a new open file description without `flock` and `dup3(new_fd, fd, O_CLOEXEC)` (`gpt.c:1033`) closes the original `fd`, dropping `LOCK_EX` before writing the GPT (`gpt.c:1044-1047`) and calling `BLKRRPART` (`gpt.c:1063`). `O_EXCL` does not block `systemd-udevd`'s `flock(LOCK_SH)` probes; strictly intra-VM.
3. **Unchecked `malloc` and short-read `errno` (`gpt.c:990-993`):** `malloc(sector_size)` is not checked for `NULL` before `pread()` (exits `EXIT_IO` via `EFAULT` rather than userspace NULL dereference), and a short read calls `err()` with stale `errno`.
4. **Unreachable `--help` handler (`gpt.c:869-873, 899-901, 1083`):** `options[]` omits `"help"`, so `case 'h':` is unreachable and `--help` prints usage to `stderr` with exit status `EXIT_FAILURE`.

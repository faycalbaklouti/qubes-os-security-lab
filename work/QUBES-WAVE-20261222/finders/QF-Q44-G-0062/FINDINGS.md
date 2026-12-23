No leads

## Why chunk Q44-G-0062 has no cross-boundary security leads

`qubes-linux-utils/gptfixer/gpt.c` is built into `/usr/sbin/gptfix` and packaged exclusively in `qubes-kernel-vm-support` (`rpm_spec/qubes-kernel-vm-support.spec.in:72`, `debian/qubes-kernel-vm-support.install:10`, `archlinux/PKGBUILD.in:66`). Across the entire `r44` tree, it is invoked only inside a guest VM's own initramfs on its own root disk `/dev/xvda` (`dracut/simple/init.sh:32`, `dracut/full-dmroot/qubes_cow_setup.sh:59`). It never runs in `dom0`, `GuiVM`, `VaultVM`, `NetVM`/`ProxyVM`, `stubdom`, `udev`, or any cross-qube RPC handler under Qubes OS defaults. For AppVMs/DispVMs, `/dev/xvda` is the read-only TemplateVM root volume (already trusted because the VM boots `/sbin/init` from it); for TemplateVMs/StandaloneVMs, `/dev/xvda` is controlled only by root inside the same VM (intra-VM).

Additionally, exhaustive line-by-line review of all 19 functions in `gpt.c:1-867` confirmed zero memory-corruption vulnerabilities even if `gptfix` were manually run on an untrusted block device.

## Bug-class sweep summary

- **a. C memory & integer safety:** Clean for cross-boundary security. Every heap allocation (`sector_size <= 4096`, `needed <= 1 MiB`, `big_size == 4096`) is NULL-checked and every `memcpy`/`memcmp`/`memset`/`pread`/`pwrite` stays within bounds. `vlog` uses compile-time literal format strings at all 35 call sites; `create_new_gpt:798` zeroes `struct GPT` fields past offset 92 before writing to disk; no UAF or double-free exists. (See non-security intra-VM integer/assert parser bugs noted below.)
- **b. Shared memory & double-fetch:** Clean. No vchan, Xen grants, X11 SHM, QubesDB, or XenStore access; disk headers/entries are read once into private heap buffers before validation.
- **c. Path, filename & filesystem safety:** Clean. Only path built is `/sys/dev/block/%ju:%ju/partition` from kernel `fstat()` `st_rdev` integers in `check_whole_block_device` (`gpt.c:845-866`), checked via `lstat()`.
- **d. Protocol framing & escaping:** Clean. Binary MBR/GPT parser only; `print_gpts` (`gpt.c:731-767`) prints numeric/GUID fields only and omits `PartitionName`.
- **e. Command & option injection:** Clean. No `system()`, `popen()`, `exec*()`, or environment variable parsing in lines 1-867.
- **f. Policy, authorization & state machine:** Clean. No qrexec, `qubesd`, GuiVM, or DispVM state machine; strictly guest initramfs `/dev/xvda` setup.
- **g. Network & firewall:** Clean. No network or firewall code.
- **h. Error paths & resource exhaustion:** Clean for cross-boundary security. Memory and loop bounds are strictly capped (`<= 1 MiB`, `<= 8192` entries). (See intra-VM `err(EXIT_SUCCESS)` and `assert()` reliability bugs noted below.)
- **i. Historical QSB & duplicate check:** Clean. Zero QSBs in `/srv/lanes/qubeswave/history.tsv` affect `gptfixer/gpt.c`. All non-security parser defects below are already cataloged outside the Qubes security threat model in `/srv/lanes/qubeswave/ref/tracker/`.

## Non-security functional/reliability bugs noted (outside Qubes threat model)

These defects are purely intra-VM (guest initramfs on `/dev/xvda`, no memory corruption, no cross-boundary attacker under defaults) and are identical in `r43` (`diff -u` empty). All five are already recorded in `/srv/lanes/qubeswave/ref/tracker/` (`audit/phase1/linux-utils.md`, `advisories/02-outside-threat-model-worth-fixing/12-LOW-*`, `50-LOW-*`, and `verification/verified-patches/saturation/reviews/{11,12,13}-*.md`):

1. **Missing `return 0` on backup `MyLBA != sector_offset` (`gpt.c:512-514`):** `check_gpt_header` only logs `warnx` and continues, leaving backup `MyLBA`, `PartitionEntryLBA`, `LastUsableLBA`, and `FirstUsableLBA` unbounded above `sectors`. This breaks overflow assumptions at `gpt.c:606` (`partition_table_usable_space * sector_size`), `gpt.c:675` (`sector_size * header->PartitionEntryLBA` — which can wrap to an arbitrary sector or cast to negative `(off_t)`, deterministically triggering `pread64 == -1` -> `err(EXIT_SUCCESS)` at `gpt.c:683`), and `gpt_adjust_sectors` (`gpt.c:335-336,375,431,438,452,456,477-480`, causing LBA wraparound or `assert` `SIGABRT`). Already recorded as F3 / `S6-07a` (non-QSB).
2. **Exit status `0` on `pread64` error (`gpt.c:682-684`):** `read_and_check_gpt` calls `err(EXIT_SUCCESS, "Error reading partition table")` instead of `err(EXIT_IO, ...)`. Triggerable by I/O error or by defect #1 (`PartitionEntryLBA = (1ULL << 63) / sector_size` -> `EINVAL`), causing `init.sh:32-33` to take the success branch and wait indefinitely for `/dev/xvda1`. Already recorded in `ADV:12`, `ADV:50`, F1. Cross-repo `rg` confirmed no other `err(EXIT_SUCCESS)`/`errx(EXIT_SUCCESS)` exists in `r44`.
3. **Missing `StartingLBA > EndingLBA` check (`gpt.c:705-714`):** `read_and_check_gpt` accepts inverted partition extents within `[FirstUsableLBA, LastUsableLBA]`, which trigger `assert(first_start_byte_offset < last_end_byte_offset)` (`SIGABRT`) at `gpt_adjust_sectors:363` during sector-size conversion. Already recorded in `ADV:12`, `ADV:50`, F2.
4. **Unchecked `sectors < 6` in `read_and_check_gpt` (`gpt.c:631-650`, `493`):** On 8-20 KiB 512B-sector disks, `main:1012` passes `old_sectors = sectors >> 3 < 6` into `read_and_check_gpt` -> `check_gpt_header:493`, hitting `assert(sectors >= 6)` (`SIGABRT`). Already recorded in `ADV:50`, F11.
5. **Extended `HeaderSize > 92` CRC mismatch and 4096B->512B `assert` abort (`gpt.c:506,516-524,445,314,789`):** `check_gpt_header` allows `92 < HeaderSize <= sector_size` while computing `HeaderCRC32` over only 92 bytes (`sizeof(h)`). During 4096B->512B conversion, `gpt_adjust_sectors:445` copies `HeaderSize` verbatim; if `HeaderSize > 512`, `create_new_gpt:789` aborts via `assert(check_gpt_header(...) != 0)` (which is also wrapped in `assert()`, though no Qubes build defines `-DNDEBUG`). Already recorded in `audit/phase1/linux-utils.md` (F4, F10).

Cross-repo variant checks (`qubesidx.py similar` on `check_gpt_header`/`read_and_check_gpt`, `qubesidx.py query` on GPT parsing and `err(EXIT_SUCCESS)`, and `rg` across `r44`) found no other GPT parser or `err(EXIT_SUCCESS)` call site in `r44`.

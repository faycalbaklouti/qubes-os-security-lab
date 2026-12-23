# Bug-Class Sweep Checklist: Q44-G-0062 (`qubes-linux-utils/gptfixer/gpt.c:1-867`)

Chunk: `Q44-G-0062` | Tree: `r44` | File: `qubes-linux-utils/gptfixer/gpt.c:1-867` | Functions: 19 (`bool_ioctl` through `check_whole_block_device`) | Comparison tree `r43`: byte-for-byte identical (`diff -u` exit 0).

## Execution Context & Trust Boundary Summary

- Packaging: `gptfix` is built from `qubes-linux-utils/gptfixer/gpt.c` (`gptfixer/Makefile:1-11`) and installed **only** by `qubes-kernel-vm-support` (`rpm_spec/qubes-kernel-vm-support.spec.in:58,62,72`, `debian/qubes-kernel-vm-support.install:10`, `archlinux/PKGBUILD.in:66`). It is not packaged in `qubes-utils`.
- Runtime callers across `r44`: invoked exclusively inside a guest VM's initramfs on that VM's own root volume `/dev/xvda`:
  - `qubes-linux-utils/dracut/simple/init.sh:32`: `if /usr/sbin/gptfix fix /dev/xvda; then` (dom0-prepared VM initramfs running inside the guest VM)
  - `qubes-linux-utils/dracut/full-dmroot/qubes_cow_setup.sh:59`: `if gptfix fix /dev/xvda; then` (in-VM kernel initramfs running inside the guest VM)
- Not called in `dom0`, `GuiVM`, `VaultVM`, `NetVM`/`ProxyVM`, `stubdom`, `udev`, or any `qubes-rpc/*` handler.
- Trust boundary: Under Qubes OS defaults, `/dev/xvda` is backed by dom0 and contains either the VM's TemplateVM root filesystem (already trusted by derived AppVMs/DispVMs, which boot `/sbin/init` from it) or the TemplateVM/StandaloneVM's own writable root disk (intra-VM: root in that VM attacking its own next boot). No cross-boundary `attacker -> victim` path exists under defaults.

---

## Whole-Chunk Sweep by Bug Class

### a. C memory & integer safety
- **Checked:**
  - Struct layouts and packing: `struct Guid`, `struct GPTHeader` (`static_assert` == 92 bytes), `struct GPTPartitionEntry` (`static_assert` == 128 bytes), `struct MbrPartitionRecord` (16 bytes), `struct Mbr` (512 bytes) at `gpt.c:59-133`.
  - Buffer allocations and bounds:
    - `check_mbr` (`gpt.c:224-268`): bounded `memcmp` on `partition_record[1..3]`, 4-byte `memcpy` for `starting_lba`/`size_in_lba`, BPB scan over bytes `3..13` of 512-byte `struct Mbr`.
    - `unused_entry` (`gpt.c:270-273`): fixed 16-byte `memcmp` on `PartitionTypeGUID`.
    - `foreach_loop_helper_check` / `for_each_used_gpt_entry` (`gpt.c:275-289`), `gpt_entry_mut` (`gpt.c:292-296`), `gpt_entry` (`gpt.c:299-307`): 64-bit stride multiplication `(uint64_t)i * SizeOfPartitionEntry`, bounded by `used_entries <= NumberOfPartitionEntries` and `SizeOfPartitionEntry == 128` (`check_gpt_header:526-543`).
    - `fixup_gpt` (`gpt.c:309-316`): `partition_entry_bytes` capped at `<= 1 MiB <= UINT_MAX` by `check_gpt_header:620`; `memset` at `gpt.c:315` writes `bytes_required - partition_entry_bytes` strictly inside `malloc(bytes_required)` (`gpt_adjust_sectors:468`).
    - `gpt_adjust_sectors` (`gpt.c:318-488`): `new_gpt = malloc(sector_size)` (`512` or `4096 >= sizeof(struct GPT) == 112`), `new_gpt->entries = malloc(partition_table_bytes)` (`<= 1 MiB`), both NULL-checked (`gpt.c:423,469`); copy loop at `gpt.c:473-483` bounded by `new_entries = min(max_partition_entries, NumberOfPartitionEntries)`.
    - `read_and_check_gpt` (`gpt.c:631-729`): `header_buffer = malloc(sector_size)` (`gpt.c:651`), `memset` clears bytes `92..sector_size-1` (`gpt.c:670`), `entries_buffer = malloc(needed)` (`needed <= 1 MiB`, `gpt.c:677`), both NULL-checked; `fail:` frees both buffers cleanly (`gpt.c:725-727`).
    - `create_new_gpt` (`gpt.c:783-836`): clears `struct GPT` fields past offset 92 (`used_entries`, `entries` pointer, `sector_size`, `_padding`) via `memset` at `gpt.c:798` before `sync_pwrite(fd, new_gpt, sector_size, ...)` at `gpt.c:832`; zeroes `buf` (4096 bytes) at `gpt.c:803`; frees `buf`, `new_gpt`, `entries` once each at `gpt.c:833-835`.
  - Format strings: `vlog` (`gpt.c:177-186`) uses `__attribute__((format(printf, 1, 2)))`, prints `program_invocation_name` with `"%s: "`, and all 35 call sites (`gpt.c:338,377,381,465,626,666,733-765,998,1076-1083`) pass compile-time literal format strings matching integer argument types. `print_gpts` (`gpt.c:731-767`) never prints `PartitionName[72]`.
  - Integer arithmetic: `gpt_partition_table_bytes` (`gpt.c:188-191`) and `gpt_partition_table_required_bytes` (`gpt.c:213-222`) widen `uint32_t` factors to `uint64_t` before multiplication; `valid_sector_size` (`gpt.c:193-195`) ensures `sector_size >= 512` before `sector_size - 1`; `round_to_next_sector` (`gpt.c:205-211`) uses `__builtin_add_overflow`.
- **Findings:**
  - **Zero memory corruption** (no buffer overflow/underflow, no OOB read/write, no UAF/double-free, no format-string bug, no uninitialized memory/pointer leak to disk).
  - **Non-security intra-VM functional/reliability parser defects** (already tracked outside the Qubes security threat model):
    1. `check_gpt_header` (`gpt.c:512-514`): `if (header->MyLBA != sector_offset)` warns without `return 0;`. For a backup GPT (`sector_offset != 1`), `MyLBA`, `PartitionEntryLBA`, `LastUsableLBA`, and `FirstUsableLBA` remain unbounded above `sectors`, breaking the overflow-freedom invariants assumed at `check_gpt_header:605-606` (`partition_table_usable_space * sector_size`), `read_and_check_gpt:672-675` (`sector_size * header->PartitionEntryLBA`, which can wrap modulo `2^64` to an arbitrary sector or cast to negative `(off_t)` triggering `pread64 == -1` -> `err(EXIT_SUCCESS)` at `gpt.c:683`), and `gpt_adjust_sectors:335-336,375,431,438,452,456,477-480` (64-bit LBA wraparound or `assert` `SIGABRT` at `gpt.c:375` / `round_to_next_sector:209` / `create_new_gpt:789`).
    2. `read_and_check_gpt` (`gpt.c:705-714`): omits `entry->StartingLBA > entry->EndingLBA`, accepting inverted partition ranges on `check` and triggering `assert(first_start_byte_offset < last_end_byte_offset)` (`SIGABRT`) at `gpt_adjust_sectors:363` (or writing inverted extents if another partition spans wider).
    3. `read_and_check_gpt` (`gpt.c:631-650`) / `check_gpt_header` (`gpt.c:493`): `read_and_check_gpt` does not check `sectors < 6`, allowing `main:1012` (`old_sectors = sectors >> 3`) on an 8-20 KiB 512B-sector disk to hit `assert(sectors >= 6)` (`SIGABRT`) at `gpt.c:493`.
    4. `check_gpt_header` (`gpt.c:506,516-524`) + `gpt_adjust_sectors` (`gpt.c:445`) + `fixup_gpt` (`gpt.c:314`) + `create_new_gpt` (`gpt.c:789`): accepts `HeaderSize > 92` (up to `sector_size`) while checking/computing `HeaderCRC32` over only `sizeof(struct GPTHeader)` (92 bytes); during 4096B->512B conversion with `HeaderSize > 512`, `gpt_adjust_sectors:445` preserves `HeaderSize` verbatim and `create_new_gpt:789` aborts via `assert(check_gpt_header(...) != 0)`.

### b. Shared memory & double-fetch
- **Checked:** Whole chunk `gpt.c:1-867`. No vchan, Xen grant rings, X11 SHM, QubesDB, or XenStore reads/writes. All on-disk MBR/GPT structures are read once into private heap buffers (`pread`/`pread64` at `gpt.c:656,681`) under `flock(fd, LOCK_EX)` (`main:952`) and validated entirely in private memory.
- **Findings:** Clean.

### c. Path, filename & filesystem safety
- **Checked:** Only path construction in lines 1-867 is `check_whole_block_device` (`gpt.c:841-867`): builds `/sys/dev/block/%ju:%ju/partition` from kernel `fstat()` `st_rdev` major/minor integers via `asprintf`, checks return length, calls `lstat()`, rejects `S_IFREG` (partition) and non-regular files, permits only `ENOENT`, and frees `buffer`.
- **Findings:** Clean (no `..` traversal, untrusted path input, symlink/hardlink race, or temp files).

### d. Protocol framing & escaping
- **Checked:** Whole chunk `gpt.c:1-867`. Binary MBR/GPT structs only; no text protocol, Assuan, XML, desktop file, X11, regex, or glob parsing. `print_gpts` (`gpt.c:731-767`) formats only numeric/GUID fields and omits `PartitionName[72]`.
- **Findings:** Clean.

### e. Command & option injection (Shell/C/Python)
- **Checked:** Whole chunk `gpt.c:1-867`. Zero `system()`, `popen()`, `exec*()`, or `getenv()` calls. Option parsing lives in `main` (`Q44-G-0063`).
- **Findings:** Clean.

### f. Policy, authorization & state machine
- **Checked:** Whole chunk `gpt.c:1-867` plus caller scripts (`dracut/simple/init.sh`, `dracut/full-dmroot/qubes_cow_setup.sh`). No qrexec policy, `qubesd` Admin API, GuiVM, or DispVM state transitions. Runs solely in guest initramfs on `/dev/xvda`.
- **Findings:** Clean.

### g. Network & firewall
- **Checked:** Whole chunk `gpt.c:1-867`. No sockets, netlink, nftables/iptables, DNS, or network code.
- **Findings:** Clean.

### h. Error paths & resource exhaustion
- **Checked:**
  - Allocation bounds: `sector_size` <= 4096 (`main:954`), `partition_table_bytes` <= 1 MiB (`check_gpt_header:620`), `needed` <= 1 MiB (`read_and_check_gpt:676`), `big_size` == 4096 (`create_new_gpt:799`). All `malloc()` calls checked for `NULL`. Loops bounded by 4 (MBR) or `<= 8192` entries (`1 MiB / 128`).
  - I/O error paths: `bool_ioctl` (`gpt.c:164-174`), `vlog` (`gpt.c:181-184`), `read_and_check_gpt:656,686`, `sync_pwrite:776-780`.
- **Findings:**
  - **Non-security error-handling defects (guest initramfs `/dev/xvda` only):**
    - `read_and_check_gpt` (`gpt.c:682-684`): `if (read == -1) err(EXIT_SUCCESS, "Error reading partition table");` exits with status `0` instead of `EXIT_IO` (`2`) on `pread64` error (triggerable either by I/O error or deterministically via negative `(off_t)` from the `MyLBA != sector_offset` bug above; causes `init.sh:32-33` to take the success branch and wait for `/dev/xvda1`).
    - `create_new_gpt` (`gpt.c:789`): post-conversion `check_gpt_header()` check is placed inside `assert()` (active in all current Qubes builds because neither `gptfixer/Makefile`, `rpm_spec/qubes-kernel-vm-support.spec.in`, nor `debian/rules` sets `-DNDEBUG`, though would be elided if built with `-DNDEBUG`).
    - Minor diagnostic typos: `read_and_check_gpt:653` prints `sector_size * 2` on `malloc(sector_size)` failure; `read_and_check_gpt:687` prints `partition_table_bytes` instead of `needed` on short read.

### i. Historical QSB, duplicate, `r43` parity & cross-repo variant check
- **Historical QSBs (`/srv/lanes/qubeswave/history.tsv`):** Zero QSBs affect `gptfixer/gpt.c` (QSB-014 and QSB-118 in `qubes-linux-utils` cover `qrexec-lib/*` only).
- **Prior audits & tracker (`/srv/lanes/qubeswave/ref/tracker/`):** All five non-security parser/error-handling defects above are already recorded as outside the Qubes threat model (non-QSB guest initramfs robustness bugs) in:
  - `advisories/02-outside-threat-model-worth-fixing/12-LOW-backup-restore-gpt-and-salt-update-error-handling.md` (`gpt.c:683,706`)
  - `advisories/02-outside-threat-model-worth-fixing/50-LOW-linux-utils-utf8-unpacker-qrexec-u2f-split-gpg2-and-rpm-oxide.md` (`sectors < 6`, `StartingLBA > EndingLBA`, `pread64` `EXIT_SUCCESS`)
  - `audit/phase1/linux-utils.md` (F1 `gpt.c:681-684`, F2 `gpt.c:706-716`, F3 `gpt.c:512-514`, F4 `gpt.c:789`, F10 `gpt.c:508-511`, F11 `gpt.c:1010-1013`)
  - `verification/verified-patches/saturation/reviews/{11,12,13}-*.md` (explicitly refuted earlier `dom0`/storage-domain claim for `S6-07a` because `gptfix` runs only inside the guest VM's own initramfs on `/dev/xvda`)
  - Unmerged local patches exist in `patches/qubes-linux-utils.patch` and `patches/verified/post-saturation/p5-ipc-userspace/qubes-linux-utils-main.patch` (not submitted upstream).
- **`r43` parity:** `diff -u trees/r43/qubes-linux-utils/gptfixer/gpt.c trees/r44/qubes-linux-utils/gptfixer/gpt.c` returned exit 0 (byte-for-byte identical).
- **Cross-repo variant check (`qubesidx.py` & `rg`):**
  - `qubesidx.py similar` on `check_gpt_header` and `read_and_check_gpt` and `qubesidx.py query` for GPT header parsing returned only functions inside `qubes-linux-utils/gptfixer/gpt.c` (no other GPT parser in `r44`).
  - `rg -n '\berrx?\s*\(\s*(EXIT_SUCCESS|0)\b' /srv/lanes/qubeswave/trees/r44` matched only `qubes-linux-utils/gptfixer/gpt.c:683` (zero sibling `err(EXIT_SUCCESS, ...)` bugs across `r44`).

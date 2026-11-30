> **Archived first-pass audit notes.** Written before the hostile reviews. Some claims and severity labels below were later lowered or refuted. Reviewed version: [Backup, disk tools and Salt](../../advisories/02-outside-threat-model-worth-fixing/12-LOW-backup-restore-gpt-and-salt-update-error-handling.md).

# qubes-linux-utils — defensive boundary review

Checkout: `a760ba7cd959279a9644a47e62c958d10375d600`. Paths below are relative to `/srv/qubes-lab/repos/qubes-linux-utils/`. No critical/high findings confirmed. Findings are source-traced unless otherwise noted; proposed tests were not run. No source changes.

Coverage shorthand: **GPT suite** = `gptfixer/test.sh:18-38`, a successful 512→4096→512 loop-device round trip, no negative fixtures. **Validator suite** = `qrexec-lib/validator-test.c:218-348`, pure string/number/path/individual symlink assertions; `qrexec-lib/Makefile:15-23` does not link or exercise unpacking. **Image suite** = `imgconverter/qubesimgconverter/test.py:34-95`, sync/async valid, truncated, oversize and async long-header cases; `imgconverter/qubesimgconverter/test_integ.py:72-94` covers normal conversion and filenames with spaces. No genfs, kernel preparation or qmemman test target or dedicated test found in the checkout.

## Confirmed defects

### 1. Partition-table I/O error exits successfully — MEDIUM · error propagation

`gptfixer/gpt.c:681-684`
```c
    ssize_t read = pread64(fd, entries_buffer, needed, (off_t)partition_table_offset);
    if (read == -1) {
        err(EXIT_SUCCESS, "Error reading partition table");
    }
```
A valid header followed by a failed table read exits 0 before validation or repair. Both boot callers then take the success branch; the simple init script can wait for a partition that never appears (`dracut/simple/init.sh:32-46`, `dracut/full-dmroot/qubes_cow_setup.sh:59-73`). **Coverage/fix/test:** GPT suite misses device errors. Use `EXIT_IO`, as for short reads. Stub the table read to return `-1`/`EIO` after a valid header; assert status 2 and no writes.

### 2. GPT accepts reversed partition extents — MEDIUM · geometry validation

`gptfixer/gpt.c:706-716`
```c
        if (entry->StartingLBA < header->FirstUsableLBA) {
            warnx("Starting LBA %" PRIu64 " less than first usable LBA %" PRIu64, entry->StartingLBA,
                  header->FirstUsableLBA);
            goto fail;
        }
        if (entry->EndingLBA > header->LastUsableLBA) {
            warnx("Ending LBA %" PRIu64 " greater than last usable LBA %" PRIu64, entry->EndingLBA,
                  header->LastUsableLBA);
            goto fail;
        }
        used_entries = i + 1;
```
CRC-valid used entries reach this loop. Opposite endpoints are never compared, so a reversed range inside the usable interval can be reported as valid. Conversion relies on ordered extents (`gptfixer/gpt.c:334-363`). **Coverage/fix/test:** GPT suite covers ordered extents only. Reject `StartingLBA > EndingLBA` before counting a used entry. Test rejection of reversed bounds and acceptance of an inclusive single-sector extent.

### 3. Backup GPT placement trusts the header’s self-reported location — MEDIUM · boundary validation

`gptfixer/gpt.c:512-514`
```c
    if (header->MyLBA != sector_offset) {
        warnx("Header at wrong offset: %" PRIu64 " != %" PRIu64, header->MyLBA, sector_offset);
    }
```
A readable backup header with a mismatched location keeps passing checks. Backup placement and available-space arithmetic then use the on-disk `MyLBA`, not the sector actually read (`gptfixer/gpt.c:564-576`, `gptfixer/gpt.c:603-609`), so the claimed geometry does not prove the entry array is before the real backup header and inside the device. **Coverage/fix/test:** GPT suite has no mismatched backup. Validate backup placement against the actual read sector; reject mismatched backup locations rather than deriving bounds from them. Test matching and mismatching self-location with a stub reader; assert rejection before requesting entries. Preserve normal primary/backup fallback.

### 4. Generated GPT is checked only when assertions are enabled — LOW · release validation

`gptfixer/gpt.c:789`
```c
    assert(check_gpt_header(&new_gpt->header, sector_to_write, sector_size, sectors, false) != 0);
```
The generated header derives from disk metadata and target geometry. With `NDEBUG`, this pre-write check does not run. Confirmed build-dependent validation, not evidence by itself of an invalid output from valid input. **Coverage/fix/test:** GPT suite checks one normal layout, not rejection before writes. Evaluate unconditionally and exit `EXIT_CONSTRAINT` on a zero result before the first write. Inject a generated-header validation failure with a stub writer; assert nonzero status and no writes in both builds.

### 5. Incomplete meminfo can walk beyond its buffer — MEDIUM · parser progress / undefined behavior

`qmemman/meminfo-writer.c:43-49`
```c
	while (nitems != (1<<6)-1 || !*ptr) {
		ret = sscanf(ptr, "%*s %lld kB\n%n", &val, &len);
		if (ret < 1 || len < (int)sizeof (unsigned long long)) {
			ptr += len;
			continue;
		}
		key = *(unsigned long long *) ptr;
```
The updater passes a NUL-terminated snapshot from a bounded read (`qmemman/meminfo-writer.c:138-172`). If a field is missing or the snapshot is empty/truncated, the loop still enters at NUL. Failed conversions can leave `len` unset or stale, and the typed load has no alignment/aliasing guarantee. This is a local kernel-input robustness issue, not a XenStore injection claim. **Coverage/fix/test:** No suite. Iterate bounded lines, match exact keys as bytes, require successful numeric/unit parsing, and skip publishing incomplete samples. Test complete, empty, missing-field and truncated snapshots; assert no publish on incomplete samples and unchanged totals on valid input.

### 6. Directory creation leaks one path buffer per new directory — LOW · resource lifecycle

`qrexec-lib/unpack.c:272-275`
```c
    if (!mkdirat(safe_dirfd, last_segment, 0700)) {
        close(safe_dirfd);
        return;
    }
```
A normal directory frame allocates `path_dup` before this branch (`qrexec-lib/unpack.c:262-267`). The first creation returns before freeing it and also tries to close `AT_FDCWD` for a top-level directory. The leak accumulates within the receiving process. **Coverage/fix/test:** Validator suite has no extraction. Free the path on this return and close only real directory FDs. Use a receiver lifecycle test with top-level and nested directories, asserting balanced path allocations and descriptor ownership.

### 7. Invalid directory names send negative errno over an unsigned status field — LOW · protocol status

`qrexec-lib/unpack.c:262-264`
```c
    int rc = qubes_pure_validate_file_name_v2((const uint8_t *)untrusted_name, flags);
    if (rc != 0)
        do_exit(rc, untrusted_name); /* FIXME: better error message */
```
Validation returns negative errno (`qrexec-lib/unicode.c:251-260`). The result field is unsigned (`qrexec-lib/libqubes-rpc-filecopy.h:47-51`), and the sender dispatches on positive `EILSEQ` (`qrexec-lib/pack.c:101-112`). The receiver rejects the directory but the sender misses the intended diagnostic. **Coverage/fix/test:** Validator suite checks return codes, not wire status. Use `do_exit(-rc, ...)` as in the regular-file path. Assert the same `EILSEQ` response for an invalid name in directory and regular-file cases.

### 8. Kernel preparation splits path arguments — LOW · shell quoting

`kernel-modules/qubes-prepare-vm-kernel:60`
```sh
    mv "$tmpdir/modules.img" $output_file
```
The administrator-supplied display version becomes the destination directory (`kernel-modules/qubes-prepare-vm-kernel:107-112`). Unquoted expansion splits or glob-expands it at `mv`; `dracut` and the modules copy have similar unquoted operands (`kernel-modules/qubes-prepare-vm-kernel:38`, `kernel-modules/qubes-prepare-vm-kernel:68-75`). **Coverage/fix/test:** No suite. Quote each pathname/version operand, leaving intentional argument lists alone. Stub the commands and verify the exact argument vector with a display version containing a space. Separately, the script declares `/bin/sh` but uses Bash syntax: `dash -n` rejects line 28 and `bash -n` passes. Declare Bash explicitly if retaining that syntax.

### 9. GraphicsMagick load ignores failed child processes — LOW · result validation

`imgconverter/qubesimgconverter/__init__.py:172-178`
```python
        p = subprocess.Popen(['gm', 'convert', filename, '-depth', '8', 'rgba:-'],
            stdout=subprocess.PIPE)
        rgba = p.stdout.read()
        p.stdout.close()
        p.wait()

        return cls(rgba=rgba, size=size)
```
If identification supplies dimensions but conversion fails after emitting empty/partial output, the trusted-local-file API still returns an inconsistent `Image`. The identify exit code is also ignored (`imgconverter/qubesimgconverter/__init__.py:166-170`). **Coverage/fix/test:** Image suite does not exercise this wrapper’s subprocess failures. Check both return codes and verify exactly two positive dimensions and `width * height * 4` bytes before returning. Mock successful identification plus failed/short conversion; assert rejection, with a valid conversion as control.

### 10. GPT checksum length disagrees with accepted header size — LOW · format validation

`gptfixer/gpt.c:508-511`
```c
    if (header->HeaderCRC32 != crc32(0UL, (const unsigned char *)&h, sizeof(h))) {
        warnx("Partition table at sector offset 0x%" PRIX64 " has bad CRC", header->MyLBA);
        return 0;
    }
```
The parser accepts `HeaderSize` larger than the fixed structure (`gptfixer/gpt.c:516-524`), but checks only the fixed prefix. Conversion preserves the larger size while zeroing bytes after that prefix and generating a fixed-length checksum (`gptfixer/gpt.c:309-315`, `gptfixer/gpt.c:441-447`, `gptfixer/gpt.c:796-798`). **Coverage/fix/test:** GPT suite covers the fixed-size header. Reject unsupported extended headers explicitly before checksum/repair; test fixed-size acceptance and extended-size rejection before writes.

### 11. Alternate sector search violates minimum geometry — LOW · boundary rejection

`gptfixer/gpt.c:1010-1013`
```c
        uint32_t old_sector_size = (sector_size == 4096) ? 512 : 4096;
        uint64_t old_sectors = (sector_size == 4096) ? (sectors << 3) : (sectors >> 3);
        bool used_primary = true;
        gpt = read_and_check_gpt(fd, 1, old_sector_size, old_sectors, verbose);
```
A small device can meet the minimum at 512 bytes but fall below six sectors in the alternate view. If native probes miss, a readable alternate header reaches the six-sector assertion (`gptfixer/gpt.c:491-494`, `gptfixer/gpt.c:655-663`). **Coverage/fix/test:** GPT suite uses a large disk. Skip alternate probing when `old_sectors < 6` and return a documented failure; assert normal exit and no alternate reads on undersized geometry, with a six-sector boundary control.

### 12. Kernel image root-name checks accept prefixes — LOW · input validation

`kernel-modules/genfs.c:131-135`
```c
    } else if (strncmp(dirent->name, "vmlinuz", (size_t)name_len) &&
               strncmp(dirent->name, "lost+found", (size_t)name_len) &&
               strncmp(dirent->name, "initramfs", (size_t)name_len)) {
        errx(1, "Unexpected inode %.*s found in root of file system", name_len, dirent->name);
    }
```
A shortened basename in the input filesystem compares equal because only the entry length is compared. The same pattern selects firmware/UNAME handlers (`kernel-modules/genfs.c:120-130`). This relaxes an image-build invariant; no remote caller is shown. **Coverage/fix/test:** No suite. Require equal lengths before byte comparison at each root-name check; test exact names and rejected proper prefixes with synthetic directory entries.

## Static-analysis triage

**cppcheck** (all five):
- `gptfixer/gpt.c:209` `literalWithCharPtrCompare`: dismiss; intentional assertion failure with diagnostic text, not a string comparison. The two 32-bit factors plus at most a 32-bit rounding term fit in 64 bits; other callers round the capped table length or offsets bounded by validated device size. No reachable overflow confirmed here.
- `gptfixer/gpt.c:789` `assertWithSideEffect`: confirm loss of the validation call under `NDEBUG` (finding 4); the call does not mutate the GPT.
- `kernel-modules/genfs.c:227` `legacyUninitvar`: dismiss; the first operand of `||` assigns `err` from `ext2fs_xattrs_open` before checking `!handle`.
- `kernel-modules/genfs.c:262` `legacyUninitvar`: dismiss; same sequencing with `ext2fs_open` and `!fs`. Both error helpers terminate even if the return code is zero and a handle is absent.
- `qrexec-lib/unicode-allowlist-table.c:1` `syntaxError`: dismiss; generated `case` labels are included inside a switch (`qrexec-lib/unicode.c:11-19`); compiling the real translation unit with `cc -fsyntax-only` passed.

**Bandit:** Both saved reports expose zero result rows but count seven low/high-confidence notices. Unfiltered Bandit 1.9.4 recovered seven, all in `imgconverter/qubesimgconverter/__init__.py`:
- `imgconverter/qubesimgconverter/__init__.py:30` B404: dismiss; importing `subprocess` does not execute anything.
- `imgconverter/qubesimgconverter/__init__.py:64` B603: dismiss shell injection; argv list, no shell, destination is caller-selected (not set by RGBA stream).
- `imgconverter/qubesimgconverter/__init__.py:166` B603 and `imgconverter/qubesimgconverter/__init__.py:172` B603: dismiss shell injection at both sites; argv lists, no shell, trusted-file API. This does not certify arbitrary GraphicsMagick operands as safe; untrusted RGBA does not supply these argv values.
- `imgconverter/qubesimgconverter/__init__.py:64` B607, `imgconverter/qubesimgconverter/__init__.py:166` B607, `imgconverter/qubesimgconverter/__init__.py:172` B607: confirm bare executable lookup via inherited PATH at each site; dismiss as standalone boundary defects absent evidence of untrusted service PATH. Finding 9 is independent of these notices.

**Scope/checks:** Direct extraction validates canonical names, uses no-follow ancestor opens and exclusive file creation. Sender checks CRC; CRC is not authentication. GPT and Unicode syntax checks passed. Image unit tests could not start (Pillow missing). No device or service tests were run.

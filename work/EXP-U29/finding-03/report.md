# Finding 03: Out-of-Bounds Read (`memcmp`) and Signed Shift UB in `device_virtdisk_matches()` / `libxl__device_disk_dev_number()`

## Summary
`device_virtdisk_matches()` (`tools/libs/light/libxl_device.c:577-604` in 4.19.6; `558-604` in `staging`) has two memory-safety/UB defects in Xen's virtual disk name parser:
1. Line 586 (`staging:567`): calls `memcmp(virtpath, devtype, tl)` where `tl = strlen(devtype)` (3 for `"xvd"`, 2 for `"hd"`/`"sd"`), reading up to 2 bytes past the end of `virtpath` whenever `strlen(virtpath) < tl` (such as `""`, `"x"`, `"xv"`).
2. Lines 591-603 (`staging:572-593`): initializes `*index_r = -1`, loops over `[a-z]` drive letters, and returns `1` without checking `*index_r < 0`. For `virtpath = "xvd"`, `*index_r` stays `-1`, causing `libxl__device_disk_dev_number()` (`line 643` / `staging:624`) to evaluate `(-1) << 4` (signed left shift UB) and return `-16` instead of `-1`.

- Component / Version: Xen `libxl` (`tools/libs/light/libxl_device.c`); present in `xen-libs-4.19.6-7.fc41` and `xen.git` `staging` `fd1959f8f6f5`.
- Attacker / Boundary: Toolstack-supplied `vdev` strings (not untrusted guest input in Qubes, except when chained with Finding-01 where a guest supplies `<frontend>/dev` to `libxl_evenable_disk_eject` -> `libxl_cdrom_insert`).
- Severity: Low (upstream toolstack parser bug; non-security under the Qubes threat model).
- Evidence Tier: Real ASan/UBSan build of `libxenlight.a` (`poc/asan-memcmp-oob.log`, `poc/ubsan-shift-and-parsers.log`).

## Verbatim Sanitizer Proof
- ASan (`poc/asan-memcmp-oob.log`):
  `ERROR: AddressSanitizer: global-buffer-overflow ... READ of size 3` in `memcmp` <- `device_virtdisk_matches` (`libxl_device.c:586`) <- `libxl__device_disk_dev_number` (`libxl_device.c:637`) on `""`.
- UBSan (`poc/ubsan-shift-and-parsers.log`):
  `libxl_device.c:643:39: runtime error: left shift of negative value -1` in `libxl__device_disk_dev_number`, returning `devid=-16 (disk=-1 part=0)` for `"xvd"`.

## Patch & Disposition
Minimal 3-line patch in `patch/0001-libxl-fix-memcmp-OOB-read-and-empty-drive-name-in-de.patch` (replaces `memcmp` with `strncmp` and adds `if (*index_r < 0) return 0;`; verified `git apply --check --whitespace=error-all` on `xen-staging` `fd1959f8f6f5`). Marked `tracker-only`.

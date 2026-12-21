# Findings for X44-0349 (`xen/common/efi/boot.c:1-1428`)

All 41 functions in this chunk are `__init` boot-only code (`BOOT` class). No guest, stub domain, or driver domain can reach them. The three items below are boot-only memory-safety `code-note` leads (not security issues under the Qubes threat model).

## LEAD X44-0349-01 | xen/common/efi/boot.c:364 | code-note: get_argv() omits size -= *offset on pass 2 for EFI_LOAD_OPTION

- **Classification:** `code-note` (boot only, not security).
- **Path:** UEFI firmware entry `efi_start()` (`xen/arch/x86/xen.lds.S:22` -> `xen/common/efi/boot.c:1431`) -> `get_argv()` (`xen/common/efi/boot.c:1472`, pass 1; `xen/common/efi/boot.c:1479`, pass 2) -> `xen/common/efi/boot.c:364,407`.
- **Defect:** On pass 1 (`argc == 0`) for an `EFI_LOAD_OPTION` buffer, `get_argv()` computes `*offset` past `Description` and `FilePathList` and reduces `size` via `(size -= *offset)` (`boot.c:394`) before counting tokens in `OptionalData` (`boot.c:407`). On pass 2 (`argc > 0`), `efi_start()` passes the full `loaded_image->LoadOptionsSize` again (`boot.c:1480`), and `get_argv()` advances `cmdline = data + *offset` (`boot.c:364`) without subtracting `*offset` from `size`:
  ```c
  if ( argc )
  {
      argc = 0;
      cmdline = data + *offset;
      /* EFI_LOAD_OPTION does not supply an image name as first component. */
      if ( *offset )
          argv[argc++] = NULL;
  }
  ```
  Unlike plain EFI shell command lines (checked with `wmemchr` at `boot.c:370`), `EFI_LOAD_OPTION` `OptionalData` is not verified to be NUL-terminated. When `OptionalData` lacks a trailing NUL, pass 2 scans up to `*offset` bytes past the end of `loaded_image->LoadOptions`, and if whitespace-separated non-zero `CHAR16` words follow in adjacent memory, pass 2 writes extra `argv[argc++]` entries past the `argc + 1` pointer slots allocated at `boot.c:1475-1477`.
- **Preconditions:** Direct UEFI `xen.efi` boot (`use_cfg_file` true) with an `EFI_LOAD_OPTION` whose `OptionalData` is not NUL-terminated. Under Qubes OS defaults, Xen boots via GRUB2 Multiboot2 (`efi_multiboot2()`), which does not call `get_argv()`, and firmware/NVRAM boot options are trusted.
- **Duplicate search:** Still present in newest upstream `/srv/qubes-lab/repos/xen` (`dev-qubes` HEAD, unchanged since `5280eeef4e`) and in `r43` (`boot.c:329-336`). Not in `xsa-history.tsv` (only XSA-273 `b03a57c9383b` touched `boot.c`) and no match in `/srv/qubes-lab/tracker`.
- **Ratings:**
  - `defect: medium` — concrete out-of-bounds read and potential `argv[]`/pool overflow on valid non-NUL-terminated `EFI_LOAD_OPTION` `OptionalData`.
  - `trigger under Qubes defaults: low` — requires direct `xen.efi` boot with a non-NUL-terminated `EFI_LOAD_OPTION` from trusted firmware/boot configuration; Qubes defaults to GRUB2 Multiboot2.

## LEAD X44-0349-02 | xen/common/efi/boot.c:517 | code-note: get_parent_handle() unsigned underflow bypasses BUFFERSIZE guard before memcpy

- **Classification:** `code-note` (boot only, not security).
- **Path:** UEFI firmware entry `efi_start()` (`xen/common/efi/boot.c:1431`) -> `ensure_dir_handle()` (`boot.c:1551,1589,1608,1623,1634` or `xen/arch/x86/efi/efi-boot.h:313`) -> `get_parent_handle()` (`boot.c:557`) -> `xen/common/efi/boot.c:517-520`.
- **Defect:** While copying each `MEDIA_FILEPATH_DP` node from `loaded_image->FilePath` into `static CHAR16 buffer[512]` (`BUFFERSIZE = 1024`), `get_parent_handle()` checks:
  ```c
  if ( BUFFERSIZE < DevicePathNodeLength(dp) -
                    sizeof(*dp) + sizeof(*buffer) )
      blexit(L"Increase BUFFERSIZE");
  memcpy(buffer, fp->PathName, DevicePathNodeLength(dp) - sizeof(*dp));
  ```
  Because `sizeof(*dp)` (`4`) and `sizeof(*buffer)` (`2`) have unsigned type `size_t`, a malformed device path node with `DevicePathNodeLength(dp)` equal to `2` or `3` underflows `DevicePathNodeLength(dp) - sizeof(*dp)` to `(size_t)-2` or `(size_t)-1`, and adding `+ sizeof(*buffer)` wraps modulo `2^64` to `0` or `1`, bypassing `BUFFERSIZE < ...` and passing `(size_t)-2` or `(size_t)-1` to `memcpy()`. (Related boot-only hardening notes in the same function: `loaded_image->FilePath` is dereferenced at `boot.c:485` without a NULL check, and `buffer[512]` reserves room for only one NUL `CHAR16`, leaving no headroom when `efi_start()` at `boot.c:1559` calls `wstrcpy(tail, L".cfg")` on `*leaf`.)
- **Preconditions:** Direct UEFI `xen.efi` boot loading external files from ESP with a malformed `FILEPATH_DEVICE_PATH` node of length 2 or 3 from firmware/bootloader. Under Qubes OS defaults, Xen boots via GRUB2 Multiboot2 (`efi_multiboot2()` does not call `get_parent_handle()`) and firmware is trusted.
- **Duplicate search:** Still present in newest upstream `/srv/qubes-lab/repos/xen` (`dev-qubes` HEAD, unchanged since `201f261e85`) and in `r43` (`boot.c:465-468`). Not in `xsa-history.tsv` and no match in `/srv/qubes-lab/tracker`.
- **Ratings:**
  - `defect: medium` — unsigned integer wraparound completely bypasses the `BUFFERSIZE` check before `memcpy()`.
  - `trigger under Qubes defaults: low` — requires malformed firmware/bootloader `EFI_LOADED_IMAGE->FilePath` during direct `xen.efi` boot; Qubes defaults to GRUB2 Multiboot2 and firmware is trusted.

## LEAD X44-0349-03 | xen/common/efi/boot.c:933 | code-note: read_section() passes uninitialized addr to AllocatePages(AllocateMaxAddress)

- **Classification:** `code-note` (boot only, not security; already fixed upstream in 4.23-unstable).
- **Path:** UEFI firmware entry `efi_start()` (`xen/common/efi/boot.c:1547`) -> `read_section(loaded_image, L"config", &cfg, NULL)` (`xen/common/efi/boot.c:918`) -> `xen/common/efi/boot.c:933-936`.
- **Defect:** When a PE `.config` section in `xen.efi` does not end with a control character, `read_section()` allocates a copy with an extra NUL byte using `AllocateMaxAddress`, but leaves the input/output `addr` variable uninitialized:
  ```c
  if ( file == &cfg && file->size && !iscntrl(file->str[file->size - 1]) )
  {
      EFI_PHYSICAL_ADDRESS addr;
      EFI_STATUS ret = efi_bs->AllocatePages(AllocateMaxAddress,
                                             EfiLoaderData,
                                             PFN_UP(file->size + 1), &addr);
  ```
  Under UEFI `AllocatePages()`, `AllocateMaxAddress` reads `*Memory` (`addr`) as the maximum acceptable physical address. Passing uninitialized stack contents is undefined behavior and can cause spurious allocation failure or unexpected placement.
- **Preconditions:** Direct UEFI `xen.efi` boot using a PE-embedded `.config` section whose last byte is not a control character (e.g., no trailing newline). Under Qubes OS defaults, Xen boots via GRUB2 Multiboot2 (`efi_multiboot2()` does not call `read_section()`).
- **Duplicate search:** Fixed in newest upstream `/srv/qubes-lab/repos/xen` (`dev-qubes` HEAD) by commit `cf76c4b8c79f` ("EFI: refine cfgfile buffer allocation", 2026-10-06, changing `AllocateMaxAddress` to `AllocateAnyPages`), fixing `df75f77092c1`. Present in `r44` (`RELEASE-4.22.0`); not present in `r43` (which predates `df75f77092c1`). Not in `xsa-history.tsv` or `/srv/qubes-lab/tracker`.
- **Ratings:**
  - `defect: medium` — definite uninitialized stack read passed into firmware `AllocatePages()`, confirmed and fixed upstream in `cf76c4b8c79f`.
  - `trigger under Qubes defaults: low` — requires direct `xen.efi` boot with a built-in `.config` PE section lacking a trailing control byte; Qubes defaults to GRUB2 Multiboot2.

# Findings — X44-0350

Chunk `X44-0350` (`xen/common/efi/boot.c:1429-2097`, tree `r44`, 6 functions, class `BOOT`).

No guest-reachable security vulnerabilities were found in this chunk: all 6 functions are `__init` boot-only routines freed in `init_done()` (`xen/arch/x86/setup.c:853-872`) before any untrusted domain exists, and all runtime consumers of state populated by `efi_init_memory()` (`efi_l4_mfn`, `efi_memmap`) are gated behind `xsm_platform_op(XSM_PRIV, op->cmd)` (`xen/arch/x86/platform_hypercall.c:254`).

Two clear boot-only memory-safety defects in `efi_start()` are recorded below as `code-note` leads (not security issues under the Qubes OS threat model).

## LEAD X44-0350-01 | xen/common/efi/boot.c:1588 | code-note: efi_start() frees cfg pages via free_cfg() before s2w(&name) and subsequent section.s lookups read them

- **Classification:** `code-note` (clear memory-safety bug / use-after-free in `BOOT` code; not a security issue under the Qubes OS threat model because `efi_start()` runs only at UEFI boot on trusted firmware and ESP configuration files).
- **Path:**
  - UEFI PE/COFF entry point `ENTRY(efi_start)` (`xen/arch/x86/xen.lds.S:22`) -> `efi_start()` (`xen/common/efi/boot.c:1431`).
  - `read_file(dir_handle, ..., &cfg, NULL)` (`boot.c:1560` or `1570`) or `read_section(loaded_image, L"config", &cfg, NULL)` without a trailing control character (`boot.c:1548`, `931-943`) allocates `EfiLoaderData` pages via `efi_bs->AllocatePages()` and sets `cfg.need_to_free = true`.
  - `boot.c:1578`: when no section name was passed on the EFI command line (`!section.w`), `section.s = get_value(&cfg, "global", "default");` sets `section.s` to point directly into `cfg.str`.
  - `boot.c:1585`: inside the `chain` loop, `name.s = get_value(&cfg, "global", "chain");` sets `name.s` to point directly into `cfg.str`.
  - `boot.c:1588`: `free_cfg()` calls `efi_bs->FreePages(cfg.addr, PFN_UP(cfg.size + 1))` (`boot.c:792-800`), freeing the pages backing both `name.s` and `section.s`.
  - `boot.c:1589-1590`: `ensure_dir_handle()` may invoke UEFI boot services (`HandleProtocol`, `OpenVolume`, `Open`), and then `s2w(&name)` (`boot.c:257-273`) calls `strlen(name.s)`, calls `efi_bs->AllocatePool(EfiLoaderData, (strlen(s) + 1) * sizeof(*w), &ptr)`, and copies `*s++` from the freed `cfg` pages.
  - `boot.c:1582,1601,1620,1631,1640,1643,1649,1657,1672`: after `read_file(..., &cfg, NULL)` allocates and populates the chained config buffer (potentially reusing the same physical pages just freed by `free_cfg()`) and `pre_parse(&cfg)` mutates it, subsequent `get_value(&cfg, section.s, ...)` and `efi_arch_cfg_file_{early,late}(..., section.s)` calls continue dereferencing the dangling `section.s` pointer.
- **Defect in code:**
  ```c
  // xen/common/efi/boot.c:1575-1599 (r44)
          if ( section.w )
              w2s(&section);
          else
              section.s = get_value(&cfg, "global", "default");

          for ( ; ; )
          {
              name.s = get_value(&cfg, section.s, "kernel");
              if ( name.s )
                  break;
              name.s = get_value(&cfg, "global", "chain");
              if ( !name.s )
                  break;
              free_cfg();
              ensure_dir_handle(loaded_image, &dir_handle, &file_name);
              if ( !read_file(dir_handle, s2w(&name), &cfg, NULL) )
  ```
  `name.s` is converted to UTF-16 (`s2w(&name)`) only after `free_cfg()` has already returned `cfg`'s pages to UEFI Boot Services. Because `s2w()` invokes `efi_bs->AllocatePool()` between `strlen(s)` and the copy loop, UEFI firmware that poisons freed pages or reuses the freed page for the pool allocation can corrupt the filename or cause the copy loop to overrun the newly allocated pool buffer if the NUL terminator was overwritten. Independently, when `section.s` came from `[global] default=`, it stays dangling across `free_cfg()` and the chained `read_file()` for the remainder of `efi_start()`. Converting `s2w(&name)` (and duplicating `section.s` when it points into `cfg`) before calling `free_cfg()` avoids both use-after-frees.
- **Preconditions (with Qubes defaults):**
  - Xen must be booted directly as a PE/COFF EFI binary (`efi_start()`), not via GRUB2 Multiboot2 (`efi_multiboot2()`), which is the default boot path on standard Qubes OS UEFI installs.
  - The initial config file must have `cfg.need_to_free == true` (true for every external `.cfg` file loaded by `read_file()`, and for builtin PE `"config"` sections without a trailing control byte) and contain a `[global]` `chain=<file>` directive without a `kernel=` entry in the selected section.
  - No untrusted domain (HVM/PVH qube, PV stub domain, or driver domain) exists or can supply input at this boot stage.
- **Duplicate search:**
  - Newest upstream (`ssh aws`, `/srv/qubes-lab/repos/xen` `HEAD` `119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd`, `4.23-dev-636-g119f9b8f47`): still present at `xen/common/efi/boot.c:1583,1590,1593-1595`; `git log -L 1570,1605:xen/common/efi/boot.c` shows commits `4ff927133e` ("EFI: adjust cfg file buffer freeing") and `880e40b187` ("xen/efi: Fix boot from a device without a file system") preserved the pre-existing `free_cfg()`-before-`s2w(&name)` order.
  - `xsa-history.tsv`: `xen/common/efi/boot.c` lists only `XSA-273` (`b03a57c9383b`, L1TF heuristic in `efi_init_memory()`); not covered by any XSA.
  - Tracker (`/srv/qubes-lab/tracker`): grep for `efi_start` and `free_cfg` found no existing lead or advisory.
  - Other tree (`r43`, Xen 4.19.6 + `release4.3` rel 9): identical defect present at `xen/common/efi/boot.c:1416,1423,1428,1431` (`efi_bs->FreePages(cfg.addr, PFN_UP(cfg.size))` before `s2w(&name)` and remaining `section.s` uses).
  - Variants (`xenidx.py similar r44:xen/common/efi/boot.c:efi_start`, `xenidx.py query` for freed config buffers, and grep for `free_cfg` in `xen/common/efi/`): the other two `free_cfg()` callers (`blexit()` at `boot.c:811` and end of config parsing at `boot.c:1674`) do not read `cfg` pointers afterwards.
- **Ratings:**
  - `defect: medium` — Deterministic use-after-free of freed UEFI `EfiLoaderData` pages on every `chain=` hop (`name.s` unconditionally, `section.s` whenever `[global] default=` selects the section), with potential pool overrun if UEFI reuses or poisons freed pages before `s2w()` finishes copying.
  - `trigger under Qubes defaults: low` — Boot-only (`code-note`, unreachable by any untrusted domain), and Qubes OS UEFI installs use GRUB2 Multiboot2 (`efi_multiboot2()`) by default and do not configure `xen.cfg` `chain=` entries.

## LEAD X44-0350-02 | xen/common/efi/boot.c:1559 | code-note: efi_start() wstrcpy(tail, L".cfg") can write up to 6 bytes past get_parent_handle() static buffer[512]

- **Classification:** `code-note` (clear memory-safety bug / out-of-bounds write in `.init.data` in `BOOT` code; not a security issue under the Qubes OS threat model because `efi_start()` runs only at UEFI boot on trusted firmware and ESP paths).
- **Path:**
  - `ENTRY(efi_start)` (`xen/arch/x86/xen.lds.S:22`) -> `efi_start()` (`xen/common/efi/boot.c:1431`).
  - When no builtin PE `"config"` section exists and `-cfg=` was not passed, `boot.c:1551` calls `ensure_dir_handle(loaded_image, &dir_handle, &file_name)` -> `get_parent_handle(loaded_image, &file_name)` (`boot.c:447-549`).
  - `get_parent_handle()` copies `fp->PathName` into `static CHAR16 __initdata buffer[512]` (`boot.c:450`, `BUFFERSIZE = 1024` bytes) after checking only `BUFFERSIZE < DevicePathNodeLength(dp) - sizeof(*dp) + sizeof(*buffer)` (`boot.c:516-518`), allowing up to 511 `CHAR16`s plus the NUL written at `buffer[511]` (`boot.c:519`), and returns `*leaf` (`file_name`) pointing into `buffer`.
  - `boot.c:1557-1559`: `tail = point_tail(file_name)` returns a pointer to the last `'.'`, `'-'`, or `'_'` inside `file_name`, and `wstrcpy(tail, L".cfg")` writes 5 `CHAR16`s (`'.'`, `'c'`, `'f'`, `'g'`, `0`) at `tail[0..4]` without checking remaining space in `buffer[512]`.
- **Defect in code:**
  ```c
  // xen/common/efi/boot.c:1557-1563 (r44)
                  while ( (tail = point_tail(file_name)) != NULL )
                  {
                      wstrcpy(tail, L".cfg");
                      if ( read_file(dir_handle, file_name, &cfg, NULL) )
                          break;
                      *tail = 0;
                  }
  ```
  `get_parent_handle()` reserves only 1 `CHAR16` for NUL termination (`+ sizeof(*buffer)`), not the extra `CHAR16`s required when `efi_start()` replaces a 1-to-3-character tail (for example `".e"`, `"."`, `"-"`, or `"_"`) with the 4-character `".cfg"` extension plus NUL. If `tail` lands at `&buffer[508]`, `&buffer[509]`, or `&buffer[510]`, `wstrcpy(tail, L".cfg")` writes 1, 2, or 3 `CHAR16`s (2 to 6 bytes) past the end of `buffer[512]` into adjacent `.init.data`.
- **Preconditions (with Qubes defaults):**
  - Xen must be booted directly via `efi_start()` without a builtin `"config"` section and without `-cfg=<file>`.
  - The UEFI `FILEPATH_DEVICE_PATH` leaf component for the Xen EFI binary must be 509-511 `CHAR16`s long with its last `'.'`, `'-'`, or `'_'` at index 508, 509, or 510 in `buffer[512]`.
  - No untrusted domain exists or controls the UEFI device path at boot.
- **Duplicate search:**
  - Newest upstream (`/srv/qubes-lab/repos/xen` `HEAD` `119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd`): still present at `xen/common/efi/boot.c:1564` (and `get_parent_handle()` at `boot.c:450,516-519`).
  - `xsa-history.tsv`: no XSA covers this path (only `XSA-273` touches `boot.c`).
  - Tracker (`/srv/qubes-lab/tracker`): grep for `efi_start` and `wstrcpy` found no existing lead or advisory.
  - Other tree (`r43`): identical defect present at `xen/common/efi/boot.c:1398` (with `buffer[512]` in `get_parent_handle()`).
  - Variants (`xenidx.py query` for `wstrcpy` and grep in `xen/common/efi/` + `xen/arch/x86/efi/`): the only other `wstrcpy` caller (`efi_arch_handle_module()` at `efi-boot.h:727`) allocates `(wstrlen(name) + 1) * sizeof(*name)` right before copying, so it is bounded.
- **Ratings:**
  - `defect: low` — Clear 2-to-6-byte out-of-bounds write past static `.init.data` `buffer[512]`, but requires a near-512-character UEFI file path ending in a short separator tail.
  - `trigger under Qubes defaults: low` — Boot-only (`code-note`, unreachable by any untrusted domain), and Qubes OS installs use GRUB2 Multiboot2 (`efi_multiboot2()`) with short standard ESP filenames (`xen-*.efi`).

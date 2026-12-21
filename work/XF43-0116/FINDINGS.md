# Findings - X43-0116 (`xen/common/efi/boot.c:1261-1936`, tree `r43`)

Security leads: 0. All 6 functions in this chunk are `__init` boot-only routines that run before dom0 userspace or any untrusted HVM/PVH qube, stub domain, or driver domain exists, and none take attacker-controlled input under the Qubes OS threat model.

Code-note leads (boot-only memory-safety defects): 2, both in `efi_start()`.

---

## LEAD X43-0116-01 | xen/common/efi/boot.c:1428 | code-note: use-after-free of cfg pages in efi_start() chained config loop

- **Classification:** `code-note` (not security under the Qubes OS threat model; boot-only `__init` code reading trusted ESP configuration files).
- **Path:** UEFI firmware / bootloader PE/COFF entry (`ENTRY(efi_start)` in `xen/arch/x86/xen.lds.S:19`) -> `efi_start()` (`xen/common/efi/boot.c:1263`) -> `read_file()` (`boot.c:1399` or `1409`, sets `cfg.need_to_free = true`) -> `section.s = get_value(&cfg, "global", "default")` (`boot.c:1416`) -> `name.s = get_value(&cfg, "global", "chain")` (`boot.c:1423`) -> `efi_bs->FreePages(cfg.addr, PFN_UP(cfg.size))` (`boot.c:1428`) -> `s2w(&name)` (`boot.c:1431` -> `boot.c:248-264`) and subsequent `section.s` lookups (`boot.c:1420,1442,1455,1465,1473,1476,1482,1490,1505`).
- **Defect:** `get_value()` (`boot.c:534-568`) returns pointers directly into `cfg.str` (the pages backed by `cfg.addr`). When a disk-loaded configuration file (`cfg.need_to_free == true`) lacks a `kernel=` entry in the selected section and specifies `[global] chain=<next-file>`, `efi_start()` frees `cfg.addr` before converting `name.s` to UTF-16 and before later reads of `section.s`:
  ```c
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
            if ( cfg.need_to_free )
            {
                efi_bs->FreePages(cfg.addr, PFN_UP(cfg.size));
                cfg.need_to_free = false;
            }
            if ( !read_file(dir_handle, s2w(&name), &cfg, NULL) )
            {
                PrintStr(L"Chained configuration file '");
                PrintStr(name.w);
                efi_bs->FreePool(name.w);
                blexit(L"'not found.");
            }
            pre_parse(&cfg);
            efi_bs->FreePool(name.w);
        }
  ```
  Two use-after-free paths result:
  1. `name.s` points into the freed `cfg` pages when `s2w(&name)` runs at line `1431`. Inside `s2w()` (`boot.c:254-261`), `strlen(s)` reads the freed pages, `efi_bs->AllocatePool()` may immediately reuse or overwrite them, and the copy loop `*w = *s++` reads from them again.
  2. Unless overridden on the EFI command line (`section.w != NULL`), `section.s` (set at line `1416`) points into the freed first `cfg` buffer. After `read_file()` allocates pages for the chained file (often reusing the freed range) and `pre_parse(&cfg)` rewrites control/whitespace bytes to NUL, `section.s` is dereferenced again at line `1420` on the next loop iteration and throughout the remainder of `efi_start()` (`1442, 1455, 1465, 1473, 1476, 1482, 1490, 1505`).
- **Preconditions:** Direct UEFI `xen.efi` boot (`efi_arch_use_config_file()` returns `true` on x86) using an external config file on the ESP (`cfg.need_to_free == true`) containing `[global] chain=<file>` without `kernel=` in the active section. Under Qubes OS 4.3 defaults, Xen boots via GRUB2 Multiboot2 (`efi_multiboot2()` in `xen/arch/x86/efi/efi-boot.h:820`, which does not call `efi_start()` or parse `xen.cfg`), stock configs do not use `chain=`, and firmware/ESP files are trusted under the Qubes threat model (`CONFIG_XSM` is disabled, `CONFIG_EFI_SET_VIRTUAL_ADDRESS_MAP=y`).
- **Duplicate search:**
  - Upstream newest tree (`/srv/qubes-lab/repos/xen`, `dev-qubes` commit `119f9b8f47`): still unfixed at `xen/common/efi/boot.c:1593-1595`, where `free_cfg()` and `ensure_dir_handle()` execute before `s2w(&name)` (`git log -L 1580,1605:xen/common/efi/boot.c` shows `4ff927133e` and `880e40b187` refactored the cleanup without fixing the lifetime bug).
  - `r44` tree (`xen/common/efi/boot.c:1588-1590`): same defect present.
  - `xsa-history.tsv`: only `XSA-273` (`b03a57c9383b`, L1TF `l1tf_safe_maddr`) touched `xen/common/efi/boot.c`; unrelated.
  - Public tracker (`/srv/qubes-lab/tracker`): corresponding `r44` finding already logged in `/srv/qubes-lab/tracker/work/XF44-0350/FINDINGS.md` as `X44-0350-01`.
- **Variant check:** Ran `xenidx.py similar r43:xen/common/efi/boot.c:efi_start -k 10`, `xenidx.py query --tree r43 "FreePages called on buffer before string pointer into that buffer is read" -k 10`, and grepped all `FreePages` calls in `xen/common/efi/` and `xen/arch/x86/efi/` (`boot.c:715-721` in `blexit()`, `boot.c:1509` after all `get_value(&cfg, ...)` and `place_string()` copies complete, and `efi-boot.h:771` in `efi_arch_blexit()`). None of the other `FreePages` sites leave live string pointers into freed pages.
- **Ratings:**
  - `defect: medium` — deterministic use-after-free of freed UEFI loader pages (`name.s` before `s2w()` and `section.s` across subsequent config lookups) whenever config chaining runs from disk; causes corrupted lookups or boot failure on firmware that poisons or reuses freed pages.
  - `trigger under Qubes defaults: low` — boot-only `__init` code unreachable by guests, stub domains, or driver domains; Qubes defaults boot via GRUB2 Multiboot2 (`efi_multiboot2()`) rather than `efi_start()` and do not use `[global] chain=`.

---

## LEAD X43-0116-02 | xen/common/efi/boot.c:1398 | code-note: out-of-bounds write into static buffer[512] via wstrcpy(tail, L".cfg") in efi_start()

- **Classification:** `code-note` (not security under the Qubes OS threat model; boot-only `__init` code processing the UEFI `LoadedImage->FilePath`).
- **Path:** UEFI firmware / bootloader PE/COFF entry (`ENTRY(efi_start)` in `xen/arch/x86/xen.lds.S:19`) -> `efi_start()` (`xen/common/efi/boot.c:1263`) -> `get_parent_handle(loaded_image, &file_name)` (`boot.c:1387` -> `boot.c:415-498`) -> `point_tail(file_name)` (`boot.c:1396` -> `boot.c:500-515`) -> `wstrcpy(tail, L".cfg")` (`boot.c:1398`).
- **Defect:** `get_parent_handle()` (`boot.c:418, 464-469`) stores the final `FILEPATH_DEVICE_PATH` node in `static CHAR16 __initdata buffer[512]` (`BUFFERSIZE = 1024` bytes) and checks only for 1 `CHAR16` of trailing NUL space:
  ```c
        if ( BUFFERSIZE < DevicePathNodeLength(dp) -
                          sizeof(*dp) + sizeof(*buffer) )
            blexit(L"Increase BUFFERSIZE");
        memcpy(buffer, fp->PathName, DevicePathNodeLength(dp) - sizeof(*dp));
        buffer[(DevicePathNodeLength(dp) - sizeof(*dp)) / sizeof(*buffer)] = 0;
  ```
  This allows up to 511 `CHAR16` characters in `buffer[0..510]` plus a NUL at `buffer[511]`, and returns `file_name` pointing inside `buffer`. In `efi_start()` (`boot.c:1394-1402`), when no embedded `config` PE section and no `-cfg` option are provided:
  ```c
            while ( (tail = point_tail(file_name)) != NULL )
            {
                wstrcpy(tail, L".cfg");
                if ( read_file(dir_handle, file_name, &cfg, NULL) )
                    break;
                *tail = 0;
            }
  ```
  `point_tail()` returns the last `L'.'`, `L'-'`, or `L'_'` in `file_name`, and `wstrcpy(tail, L".cfg")` unconditionally writes 5 `CHAR16`s (`L".cfg\0"`, 10 bytes) starting at `tail` without verifying that `tail + 5 <= buffer + ARRAY_SIZE(buffer)`. If `tail` falls at `buffer[508]`, `buffer[509]`, or `buffer[510]` (a 509-511 `CHAR16` path ending in a short delimiter suffix such as `.ef`, `.e`, or `.`), `wstrcpy()` writes 1 to 3 `CHAR16`s (2 to 6 bytes) past `buffer[511]` into adjacent `.init.data`.
- **Preconditions:** Direct UEFI `xen.efi` boot without a builtin `config` PE section and without `-cfg=<file>`, where the last `MEDIA_FILEPATH_DP` device-path component fills 509-511 `CHAR16`s with its final `.`, `-`, or `_` at index 508-510 of `buffer`. Under Qubes OS 4.3 defaults, Xen boots via GRUB2 Multiboot2 (`efi_multiboot2()`), ESP paths are short and trusted, and `efi_start()` is unreachable by untrusted domains.
- **Duplicate search:**
  - Upstream newest tree (`/srv/qubes-lab/repos/xen`, `dev-qubes` commit `119f9b8f47`): still unfixed at `xen/common/efi/boot.c:1564` (`git log -L 1560,1570:xen/common/efi/boot.c` shows `880e40b187` and `2c141a997f` reindented the loop without adding a bounds check).
  - `r44` tree (`xen/common/efi/boot.c:1559`): same defect present.
  - `xsa-history.tsv`: only `XSA-273` (`b03a57c9383b`), unrelated.
  - Public tracker (`/srv/qubes-lab/tracker`): corresponding `r44` finding already logged in `/srv/qubes-lab/tracker/work/XF44-0350/FINDINGS.md` as `X44-0350-02`.
- **Variant check:** Ran `xenidx.py query --tree r43 "wstrcpy writes extension suffix into fixed size static buffer without checking remaining space" -k 10` and grepped every `wstrcpy` call in `xen/common/efi/` and `xen/arch/x86/efi/`. The only other call is `xen/arch/x86/efi/efi-boot.h:723` (`efi_arch_handle_module()`), which allocates `(wstrlen(name) + 1) * sizeof(*name)` right before calling `wstrcpy(local_name.w, name)` and is properly bounded.
- **Ratings:**
  - `defect: low` — bounded 2-to-6-byte static buffer overflow in `.init.data` triggered only by an unusually long (509-511 `CHAR16`) UEFI image path whose last delimiter sits within 3 `CHAR16`s of `buffer[511]`.
  - `trigger under Qubes defaults: low` — boot-only `__init` code unreachable by guests, stub domains, or driver domains; Qubes defaults boot via GRUB2 Multiboot2 (`efi_multiboot2()`) and use short standard ESP file paths.

---

## Non-memory-safety and cross-chunk notes (not leads in X43-0116)

1. **`copy_mapping()` alignment assumption (`xen/common/efi/boot.c:1627-1632` and `1851-1854`):** `copy_mapping()` steps by `next = mfn + (1UL << (L3_PAGETABLE_SHIFT - PAGE_SHIFT))` and only unmaps `l3dst`/`l3src` when `mfn`/`va` is 512 GiB aligned. While `boot.c:1838` passes `mfn = 0`, `boot.c:1851` passes arbitrary page-aligned `PFN_DOWN(desc->PhysicalStart)`. A runtime descriptor crossing a 1 GiB boundary with size <= 1 GiB skips copying the upper L3 slot, and one spanning > 1 GiB across a 512 GiB boundary reuses the prior L4 slot's `l3dst`/`l3src` pointers. Because `l4_table_offset()` and `l3_table_offset()` mask indices to `0..511`, there is no C buffer OOB or UAF, so this is recorded as a boot-only page-table mapping logic note rather than a memory-safety lead.
2. **`efi_init_memory()` descriptor validation and `map_res` (`xen/common/efi/boot.c:1705-1723, 1841-1855`):**
   - `l1tf_safe_maddr` is updated (`1705-1713`) before the `if ( len == 0 ) continue;` check (`1716`) added by Qubes patch `0620`, and after `init_speculation_mitigations()` (`xen/arch/x86/setup.c:1923` vs `1937`) has already logged its value (though `__ro_after_init` stays writable until `init_done()` at `setup.c:775-777`).
   - The second loop (`1841-1855`) computes `desc->NumberOfPages << EFI_PAGE_SHIFT` without re-calling `efi_memory_descriptor_len()` and does not check `map_res` (`EfiReservedMemoryType` from Qubes patch `0201`). Under Qubes defaults (`CONFIG_EFI_SET_VIRTUAL_ADDRESS_MAP=y`), `efi_exit_boot()` initializes `desc->VirtualStart` to `desc->PhysicalStart` or `INVALID_VIRTUAL_ADDRESS`, preventing `len == 0` descriptors skipped by loop 1 from entering `copy_mapping()` in loop 2.
3. **Cross-chunk defects in `X43-0115` (`xen/common/efi/boot.c:1-1260`) observed via `efi_start()` callers:**
   - `get_argv()` (`boot.c:322-413`, invoked from `efi_start:1303,1310`) reduces `size -= *offset` on pass 1 (`360`) for `EFI_LOAD_OPTION`, but omits `size -= *offset` on pass 2 (`330-336`), allowing OOB reads past `LoadOptions` and `argv[]` overflow if `OptionalData` is not NUL-terminated (owned by chunk `X43-0115`; recorded for `r44` as `X44-0349-01`).
   - In `r43`, `read_file()` / `pre_parse()` / `get_value()` (`boot.c:534-568, 745-853`) lack upstream commit `df75f77092` ("EFI: avoid OOB config file reads") when a config file omits a trailing newline (owned by chunk `X43-0115`).

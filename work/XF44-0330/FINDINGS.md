# Findings - X44-0330

Chunk `X44-0330` (`tree r44`, `class BOOT`, 1,014 lines, 27 functions across `xen/arch/x86/efi/efi-boot.h:1-930`, `xen/arch/x86/efi/mbi2.c:1-66`, `xen/arch/x86/efi/relocs-dummy.S:1-10`, and `xen/arch/x86/efi/relocs-empty.S:1-8`) contains **0 guest-reachable security vulnerabilities**. All 27 functions are `__init` early-boot routines reachable solely from UEFI firmware (`efi_start()`) or a Multiboot2 bootloader (`head.S:__efi64_mb2_start` -> `efi_multiboot2_prelude()` -> `efi_multiboot2()`), and are discarded before any domain runs.

Two clear memory-safety defects in `xen/arch/x86/efi/efi-boot.h` (both boot/firmware-only and **not** security issues under the Qubes OS threat model) are recorded below as `code-note` leads.

---

## LEAD X44-0330-01 | xen/arch/x86/efi/efi-boot.h:33 | code-note: edd_put_string() post-decrement wraps n to SIZE_MAX on exact-fit strings (latent OOB write) and drops final padding space

- **Classification:** `code-note` (memory-safety defect; **not** a security issue under the Qubes OS threat model because `edd_put_string()` runs only during early EFI boot on hardcoded string literals).

- **Path:**
  1. Direct UEFI boot: UEFI firmware -> `efi_start()` (`xen/common/efi/boot.c:1431,1706`) -> `efi_arch_edd()` (`xen/arch/x86/efi/efi-boot.h:344`).
  2. Multiboot2 UEFI boot: bootloader -> `__efi64_mb2_start` (`xen/arch/x86/boot/head.S:275`) -> `efi_multiboot2_prelude()` (`xen/arch/x86/efi/mbi2.c:10,63`) -> `efi_multiboot2()` (`xen/arch/x86/efi/efi-boot.h:824,905`) -> `efi_arch_edd()` (`efi-boot.h:344`).
  3. Inside `efi_arch_edd()`, `edd_put_string()` is invoked at lines `422, 433, 440, 445, 450, 455, 458` via `#define edd_put_string(d, s) edd_put_string(d, ARRAY_SIZE(d), s)`.

- **Defect description (`xen/arch/x86/efi/efi-boot.h:31-41`):**
  ```c
  static void __init edd_put_string(u8 *dst, size_t n, const char *src)
  {
      while ( n-- && *src )
         *dst++ = *src++;
      if ( *src )
         PrintErrMesg(L"Internal error populating EDD info",
                      EFI_BUFFER_TOO_SMALL);
      while ( n-- )
         *dst++ = ' ';
  }
  #define edd_put_string(d, s) edd_put_string(d, ARRAY_SIZE(d), s)
  ```
  In `while ( n-- && *src )`, the post-decrement `n--` runs on the loop-terminating check as well:
  - When `strlen(src) == n`: after copying `n` characters, `n == 0` and `*src == '\0'`. The next condition check evaluates `n--` as false (terminating the loop) and wraps `n` from `0` to `SIZE_MAX` (`(size_t)-1`). Because `*src == '\0'`, `if ( *src )` does not call `PrintErrMesg()`. The subsequent padding loop `while ( n-- ) *dst++ = ' ';` then writes `SIZE_MAX` space bytes out of bounds past `dst`.
  - When `strlen(src) < n` (all seven current callers): on the terminating check where `*src == '\0'`, `n--` decrements `n` one extra time, so the padding loop writes one space too few and leaves the final byte of `dst` zero (from `.bss`) rather than `' '`.

- **Preconditions (with Qubes defaults):**
  - Requires UEFI boot (`XEN_BUILD_EFI=y`, Qubes default on UEFI hosts).
  - All seven current callers in `efi_arch_edd()` pass constant literals strictly shorter than the destination (`"PCI"` of length 3 into `u8 host_bus_type[4]`, and `"ATAPI"`/`"FIBRE"` length 5, `"SCSI"`/`"1394"` length 4, `"USB"`/`"I2O"` length 3 into `u8 interface_type[8]`). Thus the out-of-bounds write is latent unless a future caller passes an exact-fit string (4 bytes for `host_bus_type` or 8 bytes for `interface_type`), whereas the 1-byte missing space padding executes on every EFI boot with PCI storage.
  - No HVM/PVH qube, stub domain, or driver domain can reach `edd_put_string()` or supply `src`.

- **Duplicate search and tree comparison:**
  - **Newest upstream (`ssh aws /srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`, 4.23-unstable):** **Already fixed** in commit `a6bc1a68b0` (`x86/EFI: fix padding of EDD strings`, 2026-11-10, `Reviewed-by: Marek Marczykowski-Gorecki`), which changes the copy loop to `for ( ; n && *src; --n )` and notes both the missing space padding and the `SIZE_MAX` wrap on exact-fit strings.
  - **`xsa-history.tsv`:** No XSAs listed for `xen/arch/x86/efi/efi-boot.h` (`-`).
  - **Tracker (`/srv/qubes-lab/tracker`):** Not previously reported.
  - **`r43` (Xen 4.19.6):** Identical buggy code at `xen/arch/x86/efi/efi-boot.h:23-32`.

- **Variant check (`xenidx.py similar r44:xen/arch/x86/efi/efi-boot.h:edd_put_string`):**
  Checked top hits (`place_string`, `wstrcpy`, `reloc.c:copy_string`, `s2w`, `PrintStr`, `PrintErr`, `PrintErrMesg`, `blexit`); none use the `while (n-- && *src)` followed by `while (n--)` pattern.

- **Ratings:**
  - `defect: low` — Unbounded `SIZE_MAX` out-of-bounds write on exact-fit input plus off-by-one missing space padding, but latent across all current callers and already fixed upstream in `a6bc1a68b0`.
  - `trigger under Qubes defaults: low` — Boot-only helper called exclusively with short constant literals; no current call triggers the out-of-bounds write, and no untrusted domain can reach it.

---

## LEAD X44-0330-02 | xen/arch/x86/efi/efi-boot.h:387 | code-note: efi_arch_edd() unconditionally increments u8 boot_edd_info_nr, wrapping 255 to 0 and writing ~20.4 KB out of bounds past boot_edd_info[6]

- **Classification:** `code-note` (clear memory-safety defect; **not** a security issue under the Qubes OS threat model because `efi_arch_edd()` runs only during early EFI boot on UEFI firmware `BLOCK_IO_PROTOCOL` / `DEVICE_PATH_PROTOCOL` handles, before any domain exists).

- **Path:**
  1. Direct UEFI boot: UEFI firmware -> `efi_start()` (`xen/common/efi/boot.c:1431,1706`) -> `efi_arch_edd()` (`xen/arch/x86/efi/efi-boot.h:344`).
  2. Multiboot2 UEFI boot: bootloader -> `__efi64_mb2_start` (`xen/arch/x86/boot/head.S:275`) -> `efi_multiboot2_prelude()` (`xen/arch/x86/efi/mbi2.c:10,63`) -> `efi_multiboot2()` (`xen/arch/x86/efi/efi-boot.h:824,905`) -> `efi_arch_edd()` (`efi-boot.h:344`).

- **Defect description (`xen/arch/x86/efi/efi-boot.h:366-493`):**
  `boot_edd_info` holds `EDD_INFO_MAX` (`6`) entries of `struct edd_info` (`EDDEXTSIZE + EDDPARMSIZE = 8 + 74 = 82` bytes each; 492 bytes total, defined in `xen/arch/x86/boot/edd.S:172` inside the boot trampoline), and `boot_edd_info_nr` has type `u8` (`xen/arch/x86/include/asm/edd.h:150`, `.byte 0` at `edd.S:166`):
  ```c
      for ( i = 0; i < size / sizeof(*handles); ++i )
      {
          EFI_BLOCK_IO *bio;
          EFI_DEV_PATH_PTR devp;
          struct edd_info *info = boot_edd_info + boot_edd_info_nr;
          struct edd_device_params *params = &info->edd_device_params;
          enum { root, acpi, pci, ctrlr } state = root;

          status = efi_bs->HandleProtocol(handles[i], &bio_guid, (void **)&bio);
          if ( EFI_ERROR(status) ||
               bio->Media->RemovableMedia ||
               bio->Media->LogicalPartition )
              continue;
          if ( boot_edd_info_nr < EDD_INFO_MAX )
          {
              ...
          }
          ++boot_edd_info_nr;
          status = efi_bs->HandleProtocol(handles[i], &devp_guid,
                                          (void **)&devp);
          if ( EFI_ERROR(status) )
              continue;
          for ( ; !IsDevicePathEnd(devp.DevPath);
                devp.DevPath = NextDevicePathNode(devp.DevPath) )
          {
              switch ( DevicePathType(devp.DevPath) )
              {
                  const u8 *p;

              case ACPI_DEVICE_PATH:
                  if ( state != root || boot_edd_info_nr > EDD_INFO_MAX )
                      break;
                  ...
                  params->interface_path.pci.bus = devp.Acpi->UID;
                  state = acpi;
                  break;
              case HARDWARE_DEVICE_PATH:
                  if ( state != acpi ||
                       DevicePathSubType(devp.DevPath) != HW_PCI_DP ||
                       boot_edd_info_nr > EDD_INFO_MAX )
                      break;
                  state = pci;
                  edd_put_string(params->host_bus_type, "PCI");
                  params->interface_path.pci.slot = devp.Pci->Device;
                  params->interface_path.pci.function = devp.Pci->Function;
                  break;
              case MESSAGING_DEVICE_PATH:
                  if ( state != pci || boot_edd_info_nr > EDD_INFO_MAX )
                      break;
                  ...
  ```
  `++boot_edd_info_nr` at line 387 runs unconditionally for every non-removable, non-partition `EFI_BLOCK_IO` handle, even after `boot_edd_info_nr` exceeds `EDD_INFO_MAX` (6):
  1. On handles 7 through 255 (`boot_edd_info_nr` = 6..254 on entry), `info` and `params` are formed out of bounds, but `++boot_edd_info_nr` yields 7..255, so the `boot_edd_info_nr > EDD_INFO_MAX` guards at lines 400, 419, and 427 prevent dereferencing them.
  2. On the 256th non-removable, non-partition handle (`boot_edd_info_nr == 255` on entry):
     - Line 369 sets `info = boot_edd_info + 255` (byte offset `255 * 82 = 20,910` from `&boot_edd_info[0]`, which is `20,418` bytes past the end of `boot_edd_info[6]`).
     - Line 370 sets `params = &info->edd_device_params` (`20,426` bytes past the end of `boot_edd_info[6]`).
     - Line 378 (`255 < 6`) is skipped.
     - Line 387 increments `u8 boot_edd_info_nr` from `255`, wrapping it to `0`.
     - Lines 400, 419, and 427 test `boot_edd_info_nr > EDD_INFO_MAX` (`0 > 6`), which evaluates to **false**.
     - The `ACPI_DEVICE_PATH` (line 408), `HARDWARE_DEVICE_PATH` (lines 422-424), and `MESSAGING_DEVICE_PATH` (lines 433-471) branches then write directly through the out-of-bounds `info` and `params` pointers at `boot_edd_info + 255` (corrupting Xen boot/init memory ~20.4 KB past `boot_edd_info[]`, well beyond the boot trampoline).
  3. On handles 257..261 (`boot_edd_info_nr == 0..4`), `efi_arch_edd()` overwrites `boot_edd_info[0..4]`, and if the total count is an exact multiple of 256 (leaving `boot_edd_info_nr == 0`), the final clamp at line 492 (`if ( boot_edd_info_nr > EDD_INFO_MAX ) boot_edd_info_nr = EDD_INFO_MAX;`) leaves `boot_edd_info_nr == 0`, discarding all recorded EDD entries.
  4. (Secondary non-memory-safety quirk in the same function: `sig->device = 0x80 + boot_edd_info_nr` at line 481 uses the already-incremented `boot_edd_info_nr`, making it off by +1 relative to `info->device = 0x80 + boot_edd_info_nr` at line 380.)

- **Preconditions (with Qubes defaults):**
  - Requires UEFI boot (`XEN_BUILD_EFI=y`, default on UEFI Qubes hosts) and UEFI firmware presenting at least 256 non-removable, non-partition `EFI_BLOCK_IO_PROTOCOL` handles (for example, a server attached to a large Fibre Channel / iSCSI / NVMe-oF multipath storage fabric).
  - No HVM/PVH qube, stub domain, or driver domain can reach `efi_arch_edd()` or supply EFI handles.

- **Duplicate search and tree comparison:**
  - **Newest upstream (`ssh aws /srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`, 4.23-unstable):** **Not fixed** — identical code at `xen/arch/x86/efi/efi-boot.h:372-496` (unchanged since commit `b4bfea5532` "EFI: move x86 specific disk probing code").
  - **`xsa-history.tsv`:** No XSAs listed for `xen/arch/x86/efi/efi-boot.h` (`-`).
  - **Tracker (`/srv/qubes-lab/tracker`):** Not previously reported.
  - **`r43` (Xen 4.19.6):** Identical buggy code at `xen/arch/x86/efi/efi-boot.h:365-489`.

- **Variant check (`xenidx.py similar r44:xen/arch/x86/efi/efi-boot.h:efi_arch_edd` and `xenidx.py query`):**
  - Legacy BIOS `xen/arch/x86/boot/edd.S:59,100-101` checks `cmpb $EDD_INFO_MAX, bootsym(boot_edd_info_nr); jb edd_check_ext` and stops after 6 drives; it does not have this wraparound bug.
  - `boot_mbr_signature_nr` in `efi_arch_edd()` (`efi-boot.h:476-484`) increments only inside `if ( ... && boot_mbr_signature_nr < EDD_MBR_SIG_MAX )`, so it cannot wrap.
  - `efi_arch_edid()`, `copy_edid()`, and `setup_efi_pci()` (`xen/common/efi/boot.c:1180-1265`) do not use a fixed-size array indexed by a `u8` counter.

- **Ratings:**
  - `defect: medium` — Clear `u8` integer wraparound bypassing bounds checks and producing a ~20.4 KB out-of-bounds write into Xen boot memory; unfixed in `r43`, `r44`, and upstream `4.23-unstable`.
  - `trigger under Qubes defaults: low` — Requires >= 256 non-removable, non-partition UEFI block handles at boot (rare on typical Qubes OS desktop/laptop hardware) and is unreachable by any untrusted domain.

---

## Bug-Class Pass Summary and Non-Lead Observations

All 1,014 lines and 27 functions of chunk `X44-0330` were reviewed in source order against the full bug-class checklist (items a-l of `XEN-FINDER.template.md`):

- **a. Sizes, counts, indices:** Found `LEAD X44-0330-01` (`edd_put_string()` `n--` underflow to `SIZE_MAX`) and `LEAD X44-0330-02` (`efi_arch_edd()` `u8 boot_edd_info_nr` wraparound causing OOB write at `boot_edd_info + 255`). Also noted (non-memory-safety): `efi_arch_handle_module()` (`efi-boot.h:740`) silently truncates 64-bit `file->size` into 32-bit `module_t.mod_end` for >= 4 GiB boot modules (fixed upstream in commit `f19e7f471e`); `mb_modules[5]` has no inline bounds check in `efi_arch_handle_module()`, but all callers in `boot.c` + `efi-boot.h` invoke `handle_file_info()` for non-`&cfg` files at most 4 times (`kernel`, `ramdisk`, `xsm`, `ucode`). `efi_arch_process_memory_map()` uses Qubes patch 618 (`efi_memory_descriptor_len()`) to prevent descriptor address/size overflows and caps entries at `ARRAY_SIZE(e820_raw.map)`. `efi_multiboot2_prelude()` bounds-checks tag headers and `tag->size` against `mbi->total_size` (minor note: trusts the Multiboot2 bootloader that `EFI64`/`EFI64_IH` tags have `tag->size >= 16` and `CMDLINE` strings are NUL-terminated).
- **b. Speculative array indexing (`array_index_nospec`):** Not applicable; zero guest-controlled inputs reach any function in this chunk, and all 27 functions run single-threaded at boot before any domain exists.
- **c. Guest memory access / double fetch:** None; no `copy_from_guest`, `copy_to_guest`, or guest handles exist in this chunk.
- **d. Locking / concurrency / teardown:** None; runs single-CPU in UEFI physical/identity-mapped mode before AP bringup and before domain creation.
- **e. Reference counts:** None; no domain/page/grant reference counting.
- **f. Error paths / half-updated state:** Fatal EFI boot errors route through `blexit()` / `PrintErrMesg()`, which frees loaded files via `efi_arch_blexit()` or halts via `efi_arch_halt()`. Noted minor non-memory-safety logic quirks: `place_string()` (`efi-boot.h:126,145`) resets `*addr` to `0` if called with an empty string `""` (dropping prior EFI load options if `xen.cfg` has `options=`); `efi_arch_cfg_file_late()` (`efi-boot.h:300-302`) skips `microcode_set_module(mbi.mods_count)` when `ucode` is loaded via `read_section()` instead of `read_file()`; `efi_arch_handle_cmdline()` and `efi_arch_handle_module()` ignore NULL returns from `w2s()` (still safely NUL-terminated by the original UTF-16 terminator within the buffer).
- **g. Hypercall continuations / preemption:** None; not reachable from any hypercall.
- **h. `ASSERT` / `BUG_ON` / `panic`:** No guest-reachable crash paths; `BUILD_BUG_ON` checks only compile-time invariants (`efi-boot.h:355-356,676-677`).
- **i. Uninitialized copies to guests:** None; outputs (`boot_edd_info`, `boot_mbr_signature`, `boot_edid_info`, `vga_console_info`) are read only at boot (`setup.c`) or by dom0 via `XSM_PRIV`-gated `do_platform_op()` (`xen/arch/x86/platform_hypercall.c:248,386-468,921-933`).
- **j. 32-bit compat / PV vs HVM vs PVH:** None; runs before any guest mode exists.
- **k. XSM:** None; no hypercalls enter this chunk, and downstream consumers in `platform_hypercall.c` are gated by `xsm_platform_op(XSM_PRIV, op->cmd)`.
- **l. XSA history:** `xsa-history.tsv` records 0 XSAs for all four files in this chunk (`efi-boot.h`, `mbi2.c`, `relocs-dummy.S`, `relocs-empty.S`).

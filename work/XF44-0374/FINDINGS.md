# Findings — Chunk X44-0374 (`xen/drivers/acpi/tables/tbxfroot.c:1-272`)

No guest-, stub-domain-, or driver-domain-reachable security vulnerabilities were found in chunk `X44-0374` (`xen/drivers/acpi/tables/tbxfroot.c:1-272`, tree `r44`, 3 functions). All 3 functions remain class `BOOT` (`0` class changes; see `CLASS.md`): they are compiled into `drivers/acpi/tables/tbxfroot.init.o` (`xen/drivers/acpi/tables/Makefile:5`), run only during legacy-BIOS host ACPI initialization and PVH dom0 construction before `init_done()` (`xen/arch/x86/setup.c:832-870`) zeroes, unmaps, and frees `.init` memory, and read only trusted host BIOS memory.

One boot/firmware-only buffer over-read in `acpi_tb_scan_memory_for_rsdp()` is recorded below as a `code-note` lead (not a security issue under the Qubes OS threat model).

## LEAD X44-0374-01 | xen/drivers/acpi/tables/tbxfroot.c:245 | code-note: acpi_tb_scan_memory_for_rsdp() omits remaining-length bounds for 20-byte and 36-byte RSDP checksum reads, reading 4 to 20 bytes past end_address

- **Classification:** `code-note` (boot and firmware only; not a security issue under the Qubes OS threat model because host firmware is trusted and no guest, stub domain, or driver domain reaches `tbxfroot.c`).
- **Path:**
  1. Host early ACPI table init: `__start_xen()` (`xen/arch/x86/setup.c:1708,1902`) -> `acpi_boot_table_init()` (`xen/arch/x86/acpi/boot.c:714,728`) -> `acpi_table_init()` (`xen/drivers/acpi/tables.c:463,467`) -> `acpi_initialize_tables()` (`xen/drivers/acpi/tables/tbxface.c:103,138`) -> `acpi_os_get_root_pointer()` (`xen/drivers/acpi/osl.c:50,68`).
  2. PVH dom0 ACPI setup: `__start_xen()` (`xen/arch/x86/setup.c:2212`) -> `create_dom0()` (`setup.c:1122`) -> `construct_dom0()` (`xen/arch/x86/dom0_build.c:643`) -> `dom0_construct_pvh()` (`xen/arch/x86/hvm/dom0_build.c:1334,1396`) -> `pvh_setup_acpi()` (`hvm/dom0_build.c:1185,1251,1256`) and `pvh_setup_acpi_xsdt()` (`hvm/dom0_build.c:1062,1105`) -> `acpi_os_get_root_pointer()` (`xen/drivers/acpi/osl.c:68`).
  3. Inside `acpi_os_get_root_pointer()` (`osl.c:52-69`), when `!rsdp_hint && !efi_enabled(EFI_BOOT) && IS_ENABLED(CONFIG_ACPI_LEGACY_TABLES_LOOKUP)`:
     - `acpi_find_root_pointer(&pa)` (`xen/drivers/acpi/tables/tbxfroot.c:120`) maps `(physical_address, ACPI_EBDA_WINDOW_SIZE)` (`1024` bytes, `:155`) and calls `acpi_tb_scan_memory_for_rsdp(table_ptr, ACPI_EBDA_WINDOW_SIZE)` (`:167`), then maps `(ACPI_HI_RSDP_WINDOW_BASE, ACPI_HI_RSDP_WINDOW_SIZE)` (`0xE0000`, `0x20000` bytes, `:186`) and calls `acpi_tb_scan_memory_for_rsdp(table_ptr, ACPI_HI_RSDP_WINDOW_SIZE)` (`:200`).
     - `acpi_tb_scan_memory_for_rsdp()` (`tbxfroot.c:233-272`) -> `acpi_tb_validate_rsdp()` (`tbxfroot.c:66-98`) -> `acpi_tb_checksum()` (`xen/drivers/acpi/tables/tbutils.c:216-226`).
- **Defect in code terms:**
  `acpi_tb_scan_memory_for_rsdp()` steps `mem_rover` by `ACPI_RSDP_SCAN_STEP` (`16` bytes, `xen/include/acpi/acconfig.h:171`) up to `end_address = start_address + length`, without checking that a 20-byte ACPI 1.0 RSDP (`ACPI_RSDP_CHECKSUM_LENGTH = 20`, `acconfig.h:188`) or a 36-byte ACPI 2.0+ RSDP (`ACPI_RSDP_XCHECKSUM_LENGTH = 36`, `acconfig.h:189`, `sizeof(struct acpi_table_rsdp)`) fits before `end_address`:

  ```c
  /* xen/drivers/acpi/tables/tbxfroot.c:76-97 */
  	if (ACPI_STRNCMP((char *)rsdp, ACPI_SIG_RSDP, sizeof(ACPI_SIG_RSDP) - 1)
  	    != 0) {
  		return (AE_BAD_SIGNATURE);
  	}
  	if (acpi_tb_checksum((u8 *) rsdp, ACPI_RSDP_CHECKSUM_LENGTH) != 0) {
  		return (AE_BAD_CHECKSUM);
  	}
  	if ((rsdp->revision >= 2) &&
  	    (acpi_tb_checksum((u8 *) rsdp, ACPI_RSDP_XCHECKSUM_LENGTH) != 0)) {
  		return (AE_BAD_CHECKSUM);
  	}

  /* xen/drivers/acpi/tables/tbxfroot.c:241-253 */
  	end_address = start_address + length;

  	/* Search from given start address for the requested length */

  	for (mem_rover = start_address; mem_rover < end_address;
  	     mem_rover += ACPI_RSDP_SCAN_STEP) {

  		/* The RSDP signature and checksum must both be correct */

  		status =
  		    acpi_tb_validate_rsdp(ACPI_CAST_PTR
  					  (struct acpi_table_rsdp, mem_rover));
  ```

  At the final two 16-byte steps of both callers (`length = 1024` and `length = 0x20000`):
  - When `mem_rover == end_address - 32` (`32` bytes remain in `[start_address, end_address)`), if `[mem_rover, mem_rover + 8)` matches `"RSD PTR "`, the 20-byte checksum is `0`, and `rsdp->revision >= 2` (offset `15`), `acpi_tb_checksum((u8 *)rsdp, 36)` reads **4 bytes past `end_address`** (`[end_address, end_address + 4)`).
  - When `mem_rover == end_address - 16` (`16` bytes remain in `[start_address, end_address)`), if `[mem_rover, mem_rover + 8)` matches `"RSD PTR "`, `acpi_tb_checksum((u8 *)rsdp, 20)` unconditionally reads **4 bytes past `end_address`**, and if that 20-byte sum is `0` and `rsdp->revision >= 2` (offset `15`), `acpi_tb_checksum((u8 *)rsdp, 36)` reads **20 bytes past `end_address`** (`[end_address, end_address + 20)`).
  - If the checksum(s) pass, `acpi_tb_scan_memory_for_rsdp()` also returns `mem_rover` (`end_address - 16` or `end_address - 32`), accepting an RSDP structure that extends outside the scanned window. For a standard PC BIOS EBDA at `0x9FC00..0x9FFFF` (`length = 1024`), `end_address` is `__va(0xA0000)`, so those 4 to 20 out-of-bounds bytes cross out of conventional RAM into the legacy VGA MMIO aperture (`0xA0000..0xBFFFF`, mapped `UC-` in `l1_directmap` at `xen/arch/x86/boot/x86_64.S:118-120`); for the `0xE0000..0xFFFFF` BIOS window, they cross `0x100000` into system RAM above 1 MiB. (For a general caller passing `length < 20` or unaligned `length`, even the 8-byte `ACPI_STRNCMP` could read past `end_address`.)
- **Preconditions (with Qubes OS defaults):**
  - `CONFIG_ACPI=y` and `CONFIG_ACPI_LEGACY_TABLES_LOOKUP=y`: **enabled by default** in Qubes OS `xen/.config`.
  - Non-UEFI Legacy BIOS host boot (`!efi_enabled(EFI_BOOT)` in `osl.c:55`) and non-PVH-guest Xen boot (`rsdp_hint == 0` in `osl.c:52`; Qubes OS supports both UEFI and Legacy BIOS hardware, though UEFI systems return `efi.acpi20`/`efi.acpi` early and skip `acpi_find_root_pointer()`).
  - No valid RSDP earlier in the scanned window, and host BIOS memory at `end_address - 16` (`0x9FFF0` or `0xFFFF0`) or `end_address - 32` (`0x9FFE0` or `0xFFFE0` with `revision >= 2` and zero 20-byte sum) starts with the 8-byte signature `"RSD PTR "`.
  - On x86_64 Xen, `l1_directmap` (`xen/arch/x86/boot/x86_64.S:114-125`) statically maps `[0, 2 MiB)`, and any `physical_address` in `[0xFFC10, 0xFFFF0]` mapped via `__acpi_map_table()` / `__vmap()` maps page `0x100000` with `>= 0xC10` trailing bytes, so the 4..20 byte over-read does not fault (`#PF`) on x86_64.
- **Duplicate and history search:**
  - **Newest upstream Xen (`aws:/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd`):** `xen/drivers/acpi/tables/tbxfroot.c` is byte-identical to `r44`; `git log -L 233,272:xen/drivers/acpi/tables/tbxfroot.c` shows `acpi_tb_scan_memory_for_rsdp()` has not changed since initial import `c30c55b1bc1a` (Linux 2.6.26-rc4, Jun 2008) other than adding `__init` in `331fc9de533d` (Sep 2008). Not fixed upstream.
  - **`r43` comparison (`/srv/lanes/xenwave/trees/r43/xen/drivers/acpi/tables/tbxfroot.c`):** byte-identical (`0.0%` diff in `r43-delta.tsv`).
  - **`xsa-history.tsv`:** no XSAs recorded for `xen/drivers/acpi/tables/tbxfroot.c` (or any file under `xen/drivers/acpi/tables/`).
  - **Tracker (`/srv/qubes-lab/tracker`):** grep for `tbxfroot`, `acpi_find_root_pointer`, `acpi_tb_scan_memory_for_rsdp`, and `acpi_tb_validate_rsdp` returns only build logs and wave setup metadata; no prior finding or submission covers this defect.
  - **Variant check (`xenidx.py similar` and `query`):** checked `smp_scan_config()` (`xen/arch/x86/mpparse.c:665-711`, clean for its actual callers `0x0/0x400`, `0x9FC00/0x400`, `0xF0000/0x10000`, and `(ebda, 0x400)` because `sizeof(struct intel_mp_floating) == 16` matches the 16-byte step and `length` is a multiple of 16) and `dmi_table()` (`xen/arch/x86/dmi_scan.c:156-206`, explicitly checks `data - buf + sizeof(struct dmi_header) <= len` before header access).
- **Ratings:**
  - `defect: low` — genuine 4-to-20-byte buffer over-read past `start_address + length` (crossing into `0xA0000` `UC-` VGA MMIO after a `0x9FC00` EBDA window or `0x100000` RAM after `0xE0000..0xFFFFF`), gated by an in-bounds 8-byte `"RSD PTR "` signature match at the last one or two 16-byte steps and landing in mapped `l1_directmap` pages on x86_64 rather than unmapped memory.
  - `trigger under Qubes defaults: low` — unreachable by any guest, stub domain, or driver domain; skipped entirely on UEFI boots (`efi_enabled(EFI_BOOT)`), and on Legacy BIOS boots (`CONFIG_ACPI_LEGACY_TABLES_LOOKUP=y`) requires trusted system firmware to place `"RSD PTR "` at `end_address - 16` or `end_address - 32` with no earlier valid RSDP.

## Bug-Class Checklist Summary (`XEN-FINDER.template.md` Step 4, Items a-l)

- **a. Sizes, counts, indices, overflow/bounds:**
  - `acpi_find_root_pointer()` (`tbxfroot.c:141-145`): `ACPI_MOVE_16_TO_32(&physical_address, table_ptr)` zero-extends the 16-bit BDA segment (`0..0xFFFF`) into `u32 physical_address`, and `physical_address <<= 4` produces `0..0xFFFF0` with no 32-bit overflow. Pointer offsets `ACPI_PTR_DIFF(mem_rover, table_ptr)` (`tbxfroot.c:176,209`) are bounded by `0..0x3F0` and `0..0x1FFF0`, so `physical_address + offset` (`<= 0x1003E0`) and `0xE0000 + offset` (`<= 0xFFFF0`) never overflow `u32`.
  - `acpi_tb_scan_memory_for_rsdp()` (`tbxfroot.c:241-253`): lacks remaining-size bounds for the 20-byte and 36-byte reads in `acpi_tb_validate_rsdp()` -> recorded as `LEAD X44-0374-01`.
- **b. Speculative array indexing (`array_index_nospec`):** not applicable; no array indexing and code is freed in `init_done()` before any untrusted domain runs.
- **c. Guest memory / double fetch / `copy_from_guest`:** none; operates solely on host physical memory below 1 MiB during `__init` boot.
- **d. Locking, RCU, teardown races, UAF:** runs single-threaded on the BSP during `__start_xen()` (`acpi_boot_table_init()` and `dom0_construct_pvh()`). In `acpi_find_root_pointer()` (`tbxfroot.c:169-176,201-209`), `ACPI_PTR_DIFF(mem_rover, table_ptr)` runs after `acpi_os_unmap_memory()`, computing pure integer address subtraction (`(u8 *)mem_rover - (u8 *)table_ptr`) without dereferencing `mem_rover` or `table_ptr`.
- **e. Reference counts:** every successful `acpi_os_map_memory()` (`tbxfroot.c:130,155,186`) has a matching `acpi_os_unmap_memory()` (`tbxfroot.c:146,169,201`) with identical base pointer and length on all control paths.
- **f. Error paths and partial state:** `*table_address` is modified only immediately before `return_ACPI_STATUS(AE_OK)` (`tbxfroot.c:178,211`); caller `acpi_os_get_root_pointer()` (`osl.c:66`) initializes `acpi_physical_address pa = 0` before calling `acpi_find_root_pointer(&pa)`.
- **g. Hypercall continuations / preemption:** not reachable from any hypercall; bounded loops (`1024 / 16 = 64` and `131072 / 16 = 8192` steps).
- **h. `ASSERT` / `BUG` / `panic`:** none in `tbxfroot.c`. Verified `__acpi_unmap_table()`'s `ASSERT(!((__pa(ptr) + size - 1) >> 20))` (`xen/arch/x86/acpi/lib.c:82`): holds for `0x40E + 2`, for `0xE0000 + 0x20000`, and for every EBDA `physical_address <= 0xFFC00` (while `physical_address >= 0xFFC10` uses fixmap/`__vmap` outside `DIRECTMAP_VIRT_START..END`, bypassing that `ASSERT`).
- **i. Uninitialized data copied to guest:** none (`pvh_setup_acpi()` zero-initializes its crafted `struct acpi_table_rsdp rsdp` and copies only `oem_id[6]` after `acpi_os_map_memory()` succeeds).
- **j. 32-bit compat / PV vs HVM vs PVH:** `acpi_native_uint` and `acpi_physical_address` are both 64-bit unsigned (`uint64_t` / `u64`) on x86_64 (`xen/include/acpi/platform/aclinux.h:70`, `actypes.h:151-155`), so passing `&pa` (`acpi_physical_address *`) to `acpi_find_root_pointer(acpi_native_uint *)` in `osl.c:68` writes the full 64-bit `pa` cleanly.
- **k. XSM:** not applicable (`__init` boot-only code, no hypercall path).
- **l. XSA history:** `xsa-history.tsv` records zero XSAs for `xen/drivers/acpi/tables/tbxfroot.c` and sibling `xen/drivers/acpi/tables/*.c` files.

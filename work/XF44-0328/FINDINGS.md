# Findings for X44-0328

No guest-reachable security vulnerabilities were found in chunk `X44-0328` (`xen/arch/x86/desc.c:1-108`, 0 functions; `xen/arch/x86/dmi_scan.c:1-807`, 19 functions). All 19 functions are compiled into `arch/x86/dmi_scan.init.o` (`__init`, with build-time `objdump` verification that `.text`/`.data`/`.bss` sizes are zero) and are zeroed and unmapped by `init_done()` (`xen/arch/x86/setup.c:832-860`) before dom0 unpauses or any guest domain exists.

Two clear boot/firmware-only memory-safety defects in `xen/arch/x86/dmi_scan.c` are recorded below as `code-note` leads (not security issues under the Qubes OS threat model, where firmware and dom0 are trusted).

## LEAD X44-0328-01 | xen/arch/x86/dmi_scan.c:123 | code-note: bt_ioremap() 32-bit offs + len overflow before PFN_UP under-maps SMBIOSv3 tables and len == 0 maps zero pages

- **Category:** `code-note` (memory-safety defect in `BOOT` firmware-parsing code; not a security issue under the Qubes OS threat model because firmware is trusted and `dmi_scan_machine()` runs once during `__init` boot before dom0 or any guest runs).
- **Path:**
  - `__start_xen()` (`xen/arch/x86/setup.c:1961`) -> `dmi_scan_machine()` (`xen/arch/x86/dmi_scan.c:691-692`)
  - -> `dmi_iterate()` (`dmi_scan.c:389`) or `dmi_efi_iterate()` (`dmi_scan.c:417`) -> `_dmi_iterate()` (`dmi_scan.c:334-335,357`, passing `u32 len = smbios.v3->max_size` and `paddr_t base = smbios.v3->address`)
  - -> `dmi_table()` (`dmi_scan.c:165`) -> `bt_ioremap(base, len)` (`dmi_scan.c:111-127`).
- **Defect details:**
  ```c
  static const void *__init bt_ioremap(paddr_t addr, unsigned int len)
  {
      mfn_t mfn = _mfn(PFN_DOWN(addr));
      unsigned int offs = PAGE_OFFSET(addr);
      void *va;

      if ( addr + len <= MB(1) )
          return __va(addr);

      if ( system_state < SYS_STATE_boot )
          return __acpi_map_table(addr, len);

      va = __vmap(&mfn, PFN_UP(offs + len), 1, 1, PAGE_HYPERVISOR_RO,
                  VMAP_DEFAULT);

      return va ? va + offs : NULL;
  }
  ```
  1. **32-bit unsigned overflow in `offs + len`:** Both `offs` (`0..4095`) and `len` (`unsigned int`, populated from 32-bit `smbios3_eps.max_size`) are 32-bit `unsigned int`. In `PFN_UP(offs + len)` (`(((x) + PAGE_SIZE - 1) >> PAGE_SHIFT)` in `xen/include/xen/pfn.h:7`), the subexpression `offs + len` is evaluated in 32-bit `unsigned int` before promotion to `long` via `PAGE_SIZE`. If a malformed SMBIOSv3 entry point supplies `offs > 0` and `len > UINT32_MAX - offs`, `offs + len` wraps modulo `2^32` to `[0, offs - 1]`, so `PFN_UP(offs + len)` computes `0` or `1`. `__vmap()` then maps 0 or 1 page and returns a non-NULL pointer, after which `dmi_table()` (`dmi_scan.c:176-186`) walks up to `len` (~4 GiB) bytes past the mapping into the unmapped vmap guard page / adjacent mappings. (By contrast, `ioremap()` in `xen/arch/x86/mm.c:6236` and `acpi_os_map_memory()` in `xen/drivers/acpi/osl.c:76` take 64-bit `size_t` / `acpi_size` lengths.)
  2. **Zero-page `__vmap()` when `PFN_UP(offs + len) == 0`:** When `len == 0` with page-aligned `addr > MB(1)` (or when `offs + len` wraps to `0`), `PFN_UP(offs + len)` is `0`. `__vmap(&mfn, 0, 1, ...)` calls `vm_alloc(0, 1, VMAP_DEFAULT)` (sets zero bits in `vm_bitmap`, returns non-NULL `va`) and `map_pages_to_xen(cur, *mfn, 0, flags)` (`xen/arch/x86/mm.c:5486,5838`), which skips the loop and returns `0`. `bt_ioremap()` returns a non-NULL unmapped pointer; for `offs + len` wrapping to `0`, `dmi_table()` immediately faults on read, and for `len == 0`, `bt_iounmap()` calls `vunmap(va)` -> `vm_free(va)` hitting `WARN_ON(va != NULL)` (`xen/common/vmap.c:207`).
  3. **64-bit wrap in `addr + len <= MB(1)`:** If `addr` is near `UINT64_MAX`, `addr + len` wraps in 64-bit `paddr_t` to `<= MB(1)` and returns `__va(addr)` outside the valid low 1 MiB directmap.
- **Preconditions (and Qubes defaults):**
  - Requires malformed/corrupt firmware SMBIOSv3 entry point with valid 8-bit `_SM3_` checksum and either `max_size > UINT32_MAX - PAGE_OFFSET(address)`, `max_size == 0` with page-aligned `address > 1 MiB`, or `address + max_size` wrapping 64 bits.
  - Runs unconditionally at boot on x86 under Qubes OS defaults (`dmi_scan_machine()` in `__start_xen()`), before dom0 or any guest starts. No guest, stub domain, or driver domain can reach or influence it.
- **Duplicate search:**
  - Upstream `QubesOS/xen` `dev-qubes` (`/srv/qubes-lab/repos/xen`, `HEAD` `119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd`, `4.23-dev-636-g119f9b8f47`): `xen/arch/x86/dmi_scan.c` is byte-identical to `r44`; last change to `bt_ioremap()` was commit `9a6f2c52f7` ("x86/ioremap: prevent additions against the NULL pointer", Mar 2025), which did not widen `len` or guard overflow/zero length.
  - `r43` (`/srv/lanes/xenwave/trees/r43/xen/arch/x86/dmi_scan.c:112-128`): identical code.
  - `xsa-history.tsv`: no XSAs touch `xen/arch/x86/dmi_scan.c`.
  - Tracker (`/srv/qubes-lab/tracker`): no prior advisory, issue, or lead mentions this defect in `bt_ioremap`.
- **Variant check (`xenidx.py`):**
  - Checked `xenidx.py similar r44:xen/arch/x86/dmi_scan.c:bt_ioremap` and `query "32-bit unsigned addition overflow before PFN_UP in vmap ioremap"`.
  - `xen/arch/x86/mm.c:ioremap` (`6236-6257`), `ioremap_wc` (`6259-6271`), and `xen/drivers/acpi/osl.c:acpi_os_map_memory` (`76-95`) use 64-bit `size_t` / `acpi_size` lengths so `offs + len` is 64-bit; `xen/arch/x86/x86_64/mmconfig_64.c:mcfg_ioremap` (`116-134`) uses `unsigned long` and checks `virt + size < virt`. `bt_ioremap()` is unique in narrowing `len` to 32-bit `unsigned int` before `PFN_UP(offs + len)`.
- **Ratings:**
  - `defect: low` — Real integer overflow / zero-page vmap memory-safety bug, but read-only boot-time failure affecting only malformed firmware tables with extreme `max_size` or `address` values.
  - `trigger under Qubes defaults: low` — Boot/firmware only (`code-note`); unreachable by any untrusted domain, and compliant BIOS/UEFI firmware does not emit multi-gigabyte or wraparound SMBIOSv3 tables.

## LEAD X44-0328-02 | xen/arch/x86/dmi_scan.c:461 | code-note: dmi_save_ident() indexes d[string] without checking dm->length > string, allowing OOB read past mapped SMBIOS table

- **Category:** `code-note` (memory-safety defect in `BOOT` firmware-parsing code; not a security issue under the Qubes OS threat model because firmware is trusted and `dmi_scan_machine()` runs once during `__init` boot before dom0 or any guest runs).
- **Path:**
  - `__start_xen()` (`xen/arch/x86/setup.c:1961`) -> `dmi_scan_machine()` (`xen/arch/x86/dmi_scan.c:691-692`)
  - -> `dmi_iterate()` / `dmi_efi_iterate()` -> `_dmi_iterate()` (`dmi_scan.c:357`)
  - -> `dmi_table()` (`dmi_scan.c:176-188`) -> `dmi_decode()` (`dmi_scan.c:643-687`)
  - -> `dmi_save_ident()` (`dmi_scan.c:458-461`).
- **Defect details:**
  In `dmi_table()` (`dmi_scan.c:176-188`):
  ```c
  while((num < 0 || i < num) && data-buf+sizeof(struct dmi_header)<=len)
  {
      dm=(struct dmi_header *)data;
      data+=dm->length;
      while(data-buf<len-1 && (data[0] || data[1]))
          data++;
      if(data-buf<len-1)
          decode(dm);
  ```
  In `dmi_save_ident()` (`dmi_scan.c:458-462`):
  ```c
  static void __init dmi_save_ident(const struct dmi_header *dm, int slot, int string)
  {
      const char *d = (const void *)dm;
      const char *p = dmi_string(dm, d[string]);
  ```
  `dmi_table()` checks only `data - buf + sizeof(struct dmi_header) <= len` (4 bytes) and that a double-NUL exists at or after `dm + dm->length` strictly before `buf + len`; it does not reject `dm->length < sizeof(struct dmi_header)`. Neither `dmi_decode()` nor `dmi_save_ident()` verifies `dm->length > string` before reading `d[string]` at fixed offsets `4`, `5`, `8` (`DMI_ENTRY_BIOS`) and `4`, `5`, `6` (`DMI_ENTRY_SYSTEM`, `DMI_ENTRY_BASEBOARD`).
  For example, if a firmware SMBIOS table ends with a truncated Type 0 (`DMI_ENTRY_BIOS`) record with `dm->length == 4` and two trailing NUL bytes (`len == (dm - buf) + 6`), `dmi_table()` enters `dmi_decode(dm)` and `dmi_save_ident(dm, DMI_BIOS_DATE, 8)` reads `d[8]`, which is 3 bytes past `buf + len`. With `dm->length == 0` (`len == (dm - buf) + 4`, `{0, 0, 0, 0}`), `d[4]`, `d[5]`, and `d[8]` read up to 5 bytes past `buf + len`. When the table is mapped above 1 MiB via `__vmap()` (`bt_ioremap()`) and ends on a page boundary, `buf + len` borders an unmapped vmap guard page (`xen/common/vmap.c:86-88`), causing a hypervisor page fault during boot. Even when `buf + len` does not end immediately after the record, `dm->length <= string` reads out of the formatted structure into the string area or following structure.
  (Linux `drivers/firmware/dmi_scan.c`, from which Xen derived this file, fixed this class of bug by checking `if (dm->length < sizeof(*dm)) break;` in the table walker and `if (dm->length <= index) return;` in `dmi_save_ident()`.)
- **Preconditions (and Qubes defaults):**
  - Requires a malformed/truncated firmware SMBIOS Type 0 (`dm->length <= 8`), Type 1 (`dm->length <= 6`), or Type 2 (`dm->length <= 6`) structure inside a checksum-valid DMI/SMBIOS table.
  - Runs unconditionally at boot on x86 under Qubes OS defaults (`dmi_scan_machine()` in `__start_xen()`), before dom0 or any guest starts. No guest, stub domain, or driver domain can reach or influence it.
- **Duplicate search:**
  - Upstream `QubesOS/xen` `dev-qubes` (`/srv/qubes-lab/repos/xen`, `HEAD` `119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd`, `4.23-dev-636-g119f9b8f47`): `xen/arch/x86/dmi_scan.c` is byte-identical to `r44`; `dmi_save_ident()` has had no bounds check added since its original BitKeeper import (`f390941a92` only constified pointers).
  - `r43` (`/srv/lanes/xenwave/trees/r43/xen/arch/x86/dmi_scan.c:159-206,459-473`): identical code.
  - `xsa-history.tsv`: no XSAs touch `xen/arch/x86/dmi_scan.c`.
  - Tracker (`/srv/qubes-lab/tracker`): no prior advisory, issue, or lead mentions this defect in `dmi_save_ident` or `dmi_table`.
- **Variant check (`xenidx.py`):**
  - Checked `xenidx.py similar r44:xen/arch/x86/dmi_scan.c:dmi_save_ident` and `query "firmware table structure length field not validated before indexing entry bytes"`.
  - Within `dmi_scan.c`, `dmi_decode()` lines 653-683 also read `data[4..8]` directly inside `dmi_printk(...)`, which is compiled out because `#undef DMI_DEBUG` at line 102; if enabled, those reads share the same missing `dm->length` check. `dmi_string()` itself stays within `buf + len` because `dmi_table()` guarantees a double-NUL strictly before `buf + len` at or after `dm + dm->length`.
- **Ratings:**
  - `defect: low` — Clear out-of-bounds read (up to 5 bytes past the mapped table, capable of hitting an unmapped vmap guard page at boot), but read-only and restricted to malformed firmware SMBIOS records.
  - `trigger under Qubes defaults: low` — Boot/firmware only (`code-note`); unreachable by any untrusted domain, and spec-compliant BIOS/UEFI Type 0/1/2 structures always have formatted lengths >= 0x12 / 0x08.

## Non-memory-safety observations (no lead filed)

- `xen/arch/x86/dmi_scan.c:247` (`dmi_efi_get_table`): `efi_smbios_address = (u32)(long)eps;` truncates a 64-bit EFI SMBIOS 2.x EPS address if firmware ever places it above 4 GiB (only affects `reserve_e820_ram()` reservation, not memory safety).
- `xen/arch/x86/dmi_scan.c:755,770,780,787` (`dmi_get_date`): `field` is signed `int` checked only against `< DMI_STRING_MAX` (both callers pass enum constant `DMI_BIOS_DATE = 3`), and `simple_strtoul()` results are assigned to signed `int` `year`/`month`/`day` without rejecting negative values after 64->32 truncation on malformed firmware date strings.
- `xen/arch/x86/dmi_scan.c:806` (`dmi_end_boot`): calls `xfree(dmi_ident[i])` without zeroing `dmi_ident[i]`; safe today because `dmi_end_boot()` runs at `setup.c:2225` after `do_initcalls()` (`setup.c:2173`) and immediately before `init_done()` discards `.init`.
- `xen/arch/x86/desc.c:1-108` (0 functions): defines `boot_gdt`, `#ifdef CONFIG_PV32` `boot_compat_gdt` (not built under Qubes `# CONFIG_PV32 is not set`), and `const struct desc_ptr boot_gdtr`. Verified all segment descriptor bits (`__HYPERVISOR_CS` 0xe008 DPL=0 L=1, `__HYPERVISOR_DS32` 0xe010 DPL=0, `FLAT_RING3_CS32` 0xe023 DPL=3, `FLAT_RING3_DS32` 0xe02b DPL=3, `FLAT_RING3_CS64` 0xe033 DPL=3 L=1, `PER_CPU_SELECTOR` 0xe060 DPL=0 so Ring 3 cannot `LSL` it), `XEN_MSR_STAR` SYSCALL/SYSRET alignment, and supervisor-only mapping (`__PAGE_HYPERVISOR_RW`) into slot 14 of PV guest full GDTs (`domain.c:2069`). No defects found.

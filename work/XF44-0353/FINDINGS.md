# Findings for X44-0353 (`xen/common/libelf/libelf-dominfo.c`, `xen/common/libelf/libelf-loader.c`)

All 20 functions in this chunk remain class `BOOT` (0 security leads reachable by a qube, stub domain, or driver domain under Qubes OS defaults). Three clear memory-safety bugs were found in `xen/common/libelf/libelf-loader.c` and are recorded below as `code-note` leads (not security).

## LEAD X44-0353-01 | xen/common/libelf/libelf-loader.c:323 | [code-note] 32-bit elf_load_bsdsyms places symtab_base 68 B past elf_parse_bsdsyms reservation

- **Classification**: `code-note` (not security under Qubes OS threat model; boot-only in Xen `.init.text` and dom0-only in `libxenguest` under Qubes defaults).
- **Path**:
  - Hypervisor boot (`__XEN__`): `__start_xen` -> `create_dom0` (`xen/arch/x86/setup.c:1122`) -> `construct_dom0` (`xen/arch/x86/dom0_build.c:630`) -> `dom0_construct_pvh` / `dom0_construct_pv` -> `pvh_load_kernel` (`xen/arch/x86/hvm/dom0_build.c:681,706`) or `dom0_construct` (`xen/arch/x86/pv/dom0_build.c:439,840`) -> `elf_xen_parse` (`libelf-dominfo.c:660`) -> `elf_xen_addr_calc_check` (`libelf-dominfo.c:523`) -> `elf_parse_bsdsyms` (`libelf-loader.c:190-234`), followed by `elf_load_binary` (`libelf-loader.c:550`) -> `elf_load_bsdsyms` (`libelf-loader.c:323,379,413`).
  - Dom0 tools (`!__XEN__`): `tools/libs/guest/xg_dom_elfloader.c:169,218` (`xc_dom_parse_elf_kernel` -> `elf_xen_parse` -> `elf_parse_bsdsyms`; `xc_dom_load_elf_kernel` -> `elf_load_binary` -> `elf_load_bsdsyms`).
- **Defect in code terms**:
  `struct elf_sym_header` (`libelf-loader.c:28-34`) is a packed struct containing `uint32_t size` (4 B), `elf_ehdr header` (`union { Elf32_Ehdr; Elf64_Ehdr; }`, 64 B), and `elf_shdr section[3]` (`union { Elf32_Shdr; Elf64_Shdr; }[3]`, 3 * 64 = 192 B), so `offsetof(struct elf_sym_header, elf_header.section)` is 68 B and `sizeof(struct elf_sym_header)` is 260 B.

  In `elf_parse_bsdsyms` (`libelf-loader.c:203-210`):
  ```c
    /* Space to store the size of the elf image */
    sz = sizeof(uint32_t);

    /* Space for the ELF header and section headers */
    sz += offsetof(struct elf_sym_header, elf_header.section) +
          ELF_BSDSYM_SECTIONS * (elf_64bit(elf) ? sizeof(Elf64_Shdr) :
                                                  sizeof(Elf32_Shdr));
    sz = elf_round_up(elf, sz);
  ```
  For a 32-bit ELF (`sizeof(Elf32_Shdr) == 40`), `elf_parse_bsdsyms` reserves `4 + 68 + 3 * 40 = 192` B for the header block (note that `sizeof(uint32_t)` is also double-counted because `offsetof(..., elf_header.section)` already includes `size`; on 64-bit ELFs that accidental +4 turns `260` into `264`, which happens to equal `elf_round_up(elf, 260)`). Thus `bsd_symtab_pend - bsd_symtab_pstart` is `192 + align4(symtab_sz) + align4(strtab_sz)`.

  In `elf_load_bsdsyms` (`libelf-loader.c:320-323,379,396-397,413,431-456`), the headers written at lines 432 and 448 occupy `68 + 3 * 40 = 188` B, matching the 32-bit reservation, but line 323 still places `symtab_base` using the union-sized `sizeof(header)` (260 B):
  ```c
    header_base = elf_get_ptr(elf, elf->bsd_symtab_pstart);
    elf_header_base = elf_get_ptr(elf, elf->bsd_symtab_pstart) +
                      sizeof(uint32_t);
    symtab_base = elf_round_up(elf, header_base + sizeof(header));
  ```
  Because `header_base + sizeof(header)` is `header_base + 260` instead of `header_base + 188`, `symtab` and `strtab` are shifted forward by 68 B relative to `elf_parse_bsdsyms`'s reservation (leaving `[188, 260)` as a 72 B unwritten gap) and end at `header_base + 260 + align4(symtab_sz) + strtab_sz`, which exceeds `bsd_symtab_pend` (and `parms->virt_kend`) by 65 to 68 bytes for any valid 32-bit ELF with `BSD_SYMTAB`.

  Under `__XEN__`, `elf_load_image` (`libelf-loader.c:170-186`) performs no bounds check against `elf->dest_size` (`pvh_load_kernel` sets `elf.dest_size = parms.virt_kend - parms.virt_kstart` directly; `dom0_construct` rounds `vkern_end` to `PAGE_SIZE`). Whenever `parms->virt_kend` is within 68 bytes of a page boundary (or immediately followed by another region in `pvh_load_kernel`), `elf_load_bsdsyms` writes up to 68 bytes past the reserved kernel area into adjacent guest memory or unmapped pages. Under `!__XEN__` (`libxenguest`), `elf_memcpy_safe` catches the out-of-range write via `elf_access_ok` when `elf->dest_size` (page-rounded in `xg_dom_elfloader.c:216`) has fewer than 68 bytes of slack, marking the ELF broken and silently omitting `strtab` while `elf_load_binary` still returns `0`.
- **Preconditions and Qubes defaults**:
  - Requires loading a 32-bit ELF kernel (`ELFCLASS32`) carrying `XEN_ELFNOTE_BSD_SYMTAB="yes"` (or legacy `__xen_guest` `BSD_SYMTAB`).
  - Qubes defaults: `CONFIG_PV32` is not set (`# CONFIG_PV32 is not set` in `xen/.config`); dom0 runs a 64-bit Linux kernel without `BSD_SYMTAB`; AppVMs and stubdoms use dom0-supplied 64-bit Linux or `pvgrub2-pvh` / `hvmloader` binaries without `BSD_SYMTAB`. (Only a non-default 32-bit BSD PVH dom0 or 32-bit BSD guest kernel loaded by dom0 hits this path.)
- **Duplicate search**:
  - Newest upstream `/srv/qubes-lab/repos/xen`: byte-identical to `r44` (`diff` empty). Introduced by commit `e5745b86e6` ("libelf: fix symtab/strtab loading for 32bit domains", 2016-11-23), which shrunk `elf_parse_bsdsyms` and the section-header copy loop to `sizeof(Elf32_Shdr)` without updating `symtab_base = elf_round_up(elf, header_base + sizeof(header))` on line 323.
  - `xsa-history.tsv`: XSA-164 (`fb08f7d009`, one day before `e5745b86e6`) zeroed `struct elf_sym_header` to prevent a 32-bit stack leak; neither XSA-55 nor XSA-164 fixed this 68 B overrun introduced in `e5745b86e6`.
  - Tracker `/srv/qubes-lab/tracker`: no prior finding for `elf_load_bsdsyms` or `elf_parse_bsdsyms`.
  - Other tree (`r43`): identical (`diff` empty).
- **Variants checked**:
  - `xenidx.py similar r44:xen/common/libelf/libelf-loader.c:elf_load_bsdsyms` checked `elf_parse_bsdsyms`, `elf_load_binary`, `elf_init`, `elf_load_image`, `elf_parse_binary`; no other function uses `struct elf_sym_header` or copies union-sized headers per bitness.
- **Ratings**:
  - `defect: high` - deterministic up-to-68-byte out-of-bounds write in `__XEN__` (or silent `strtab` corruption in `!__XEN__`) triggered by a completely valid 32-bit ELF kernel with `BSD_SYMTAB`.
  - `trigger under Qubes defaults: low` - not reachable by any guest/stubdom/driver domain, `CONFIG_PV32` is off, and Qubes ships only 64-bit Linux/GRUB/hvmloader kernels without `BSD_SYMTAB`.

## LEAD X44-0353-02 | xen/common/libelf/libelf-loader.c:44 | [code-note] elf_init invokes elf_err before zeroing *elf, calling uninitialized log_callback in !__XEN__ builds

- **Classification**: `code-note` (not security under Qubes OS threat model; `__XEN__` `elf_err` maps to `printk` and ignores `elf`, and `!__XEN__` tools callers under Qubes defaults only parse dom0-owned files).
- **Path**:
  - Dom0 tools (`!__XEN__`): `tools/xcutils/readnotes.c:181` declares uninitialized stack `struct elf_binary elf;` -> `tools/xcutils/readnotes.c:260` calls `elf_init(&elf, image, size)` (before `xc_elf_set_logfile` at line 265 and without pre-calling `elf_is_elfbinary`) -> `xen/common/libelf/libelf-loader.c:42-44` `elf_err(elf, "ELF: not an ELF binary\n")` -> `libelf-private.h:83` `elf_call_log_callback(elf, 1, ...)` (`libelf-loader.c:112-124`) -> calls `elf->log_callback(elf, elf->log_caller_data, iserr, fmt, al)`.
- **Defect in code terms**:
  In `elf_init` (`libelf-loader.c:42-48`):
  ```c
    if ( !elf_is_elfbinary(image_input, size) )
    {
        elf_err(elf, "ELF: not an ELF binary\n");
        return -1;
    }

    elf_memset_unchecked(elf, 0, sizeof(*elf));
  ```
  `elf_init` is the initializer for `struct elf_binary`, yet it calls `elf_err(elf, ...)` on line 44 before `elf_memset_unchecked(elf, 0, sizeof(*elf))` on line 48. In `!__XEN__` builds (`libxenguest`), `elf_err` expands to `elf_call_log_callback(elf, 1, ...)`, which checks `if (!elf->log_callback) return;` and otherwise performs an indirect function call through the uninitialized pointer `elf->log_callback` passing uninitialized `elf->log_caller_data`. (Under `__XEN__`, `elf_err` expands to `printk` and does not read `elf`.)

  In `tools/xcutils/readnotes.c:181,260`, `struct elf_binary elf;` is an uninitialized local variable passed directly to `elf_init(&elf, image, size)`. Any non-ELF input file takes the `!elf_is_elfbinary` branch and jumps through uninitialized stack memory. (`xg_dom_elfloader.c` and `xg_dom_hvmloader.c` avoid this branch only because `check_elf_kernel` calls `elf_is_elfbinary` beforehand; `tools/fuzz/libelf/libelf-fuzzer.c:15` works around it with an explicit `memset(elf, 0, sizeof(*elf))`.)
- **Preconditions and Qubes defaults**:
  - Requires `!__XEN__` build (`tools/libs/guest/` `libxenguest`), a caller passing an uninitialized `struct elf_binary` to `elf_init` without first checking `elf_is_elfbinary`, and a non-ELF input (directly true for `tools/xcutils/readnotes`).
  - Qubes defaults: `readnotes` is a manual dom0 utility and is not invoked on guest/stubdom/driver-domain data; `xg_dom_elfloader` and `xg_dom_hvmloader` call `check_elf_kernel` (`elf_is_elfbinary`) before `elf_init` and only read dom0-owned kernels. Not triggered in the Xen hypervisor (`__XEN__` `elf_err` is `printk`).
- **Duplicate search**:
  - Newest upstream `/srv/qubes-lab/repos/xen`: byte-identical to `r44` (`diff` empty). Present since before `b2405fed19` (2016) and unchanged through current HEAD.
  - `xsa-history.tsv`: XSA-55 and XSA-164 touched `elf_init` without moving `elf_memset_unchecked` ahead of `elf_err`.
  - Tracker `/srv/qubes-lab/tracker`: no prior finding for `elf_init` or `elf_call_log_callback`.
  - Other tree (`r43`): identical (`diff` empty).
- **Variants checked**:
  - Checked all other `elf_err`/`elf_msg` calls in `elf_init` (lines 60, 69): both occur after line 48 `elf_memset_unchecked`, where `elf->log_callback` is `NULL`.
  - `xenidx.py similar r44:xen/common/libelf/libelf-loader.c:elf_init` and grep of all `elf_init(` call sites in `r44`: `pvh_load_kernel` and `dom0_construct` (`__XEN__`), `xg_dom_elfloader.c` and `xg_dom_hvmloader.c` (pre-checked by `check_elf_kernel`), `libelf-fuzzer.c` (pre-zeroed), and `readnotes.c:260` (affected).
- **Ratings**:
  - `defect: high` - direct indirect call through an uninitialized stack function pointer in `!__XEN__` builds on any non-ELF input to `readnotes` (or any uninitialized caller of `elf_init`).
  - `trigger under Qubes defaults: low` - not present in the hypervisor (`__XEN__`), not reachable by any qube/stubdom/driver domain, and domain-builder callers in dom0 pre-check `elf_is_elfbinary`.

## LEAD X44-0353-03 | xen/common/libelf/libelf-loader.c:386 | [code-note] elf_load_bsdsyms skips elf_set_xdest(elf, NULL, 0) on five error returns, leaving dangling stack pointer

- **Classification**: `code-note` (not security under Qubes OS threat model; boot-only in Xen `.init.text` and dom0-only in `libxenguest` under Qubes defaults).
- **Path**:
  - Hypervisor boot (`__XEN__`): `pvh_load_kernel` (`xen/arch/x86/hvm/dom0_build.c:706`) / `dom0_construct` (`xen/arch/x86/pv/dom0_build.c:840`) -> `elf_load_binary` (`libelf-loader.c:550`) -> `elf_load_bsdsyms` (`libelf-loader.c:311` sets `xdest`, lines `386,409,420,437,455` return early without clearing it).
  - Dom0 tools (`!__XEN__`): `xg_dom_elfloader.c:218` / `xg_dom_hvmloader.c:212` -> `elf_load_binary` -> `elf_load_bsdsyms`.
- **Defect in code terms**:
  In `elf_load_bsdsyms` (`libelf-loader.c:285,311,383-387,406-410,417-421,434-438,451-456,460`):
  ```c
    struct elf_sym_header header;
    ...
    /* Allow elf_memcpy_safe to write to header. */
    elf_set_xdest(elf, &header, sizeof(header));
    ...
    if ( rc != 0 )
    {
        elf_mark_broken(elf, "unable to load symtab into guest memory");
        return;
    }
    ...
    /* Remove permissions from elf_memcpy_safe. */
    elf_set_xdest(elf, NULL, 0);
  ```
  Line 311 registers the address of the stack-local variable `header` (260 B) in `elf->xdest_base`/`elf->xdest_size`, which `elf_access_ok` (`libelf-tools.c:62`) treats as a trusted read/write region. All five error return paths (lines 386, 409, 420, 437, and 455) return without calling `elf_set_xdest(elf, NULL, 0)` (line 460), leaving `elf->xdest_base` pointing to the popped stack frame of `elf_load_bsdsyms`. Because `elf_load_bsdsyms` returns `void` and `elf_load_binary` returns `0` unconditionally on line 551, callers receive a success return code while `elf->xdest_base` holds a dangling stack pointer, directly violating `xen/include/xen/libelf.h:501-505` ("the values provided are trusted and must be valid so long as the struct elf_binary is in use or until elf_set_xdest(,0,0) is called").
- **Preconditions and Qubes defaults**:
  - Requires `elf->bsd_symtab_pstart != 0` (`XEN_ELFNOTE_BSD_SYMTAB="yes"` or `BSD_SYMTAB`) and one of the five failure conditions inside `elf_load_bsdsyms` (e.g., `elf_load_image` failure or `sh_type != SHT_STRTAB` at line 406), plus a subsequent `elf_access_ok`-checked operation on `elf`.
  - Current callers: `pvh_load_kernel`, `dom0_construct`, and `xg_dom_elfloader.c` do not call `elf_access_ok` / `elf_uval` on `elf` after `elf_load_binary` returns; `xg_dom_hvmloader.c:228` calls `elf_uval(elf, elf->ehdr, e_entry)` after `elf_load_binary`, though `elf->ehdr` matches `image_base` first and `hvmloader` does not set `bsd_symtab`.
  - Qubes defaults: Qubes kernels do not use `BSD_SYMTAB`, and neither Xen boot nor dom0 tools parse attacker-controlled ELFs.
- **Duplicate search**:
  - Newest upstream `/srv/qubes-lab/repos/xen`: byte-identical to `r44` (`diff` empty). Present since `ed04ca9598` ("libelf: rewrite symtab/strtab loading") and preserved by XSA-164 (`fb08f7d009`) and `e5745b86e6`.
  - `xsa-history.tsv`: XSA-164 (`fb08f7d009`) introduced `elf_set_xdest` at lines 311 and 460 but did not add cleanup on the error returns.
  - Tracker `/srv/qubes-lab/tracker`: no prior finding for `elf_set_xdest` or `elf_load_bsdsyms`.
  - Other tree (`r43`): identical (`diff` empty).
- **Variants checked**:
  - Grep for `elf_set_xdest` and `xdest_base` across the entire `r44` tree and `xenidx.py query --tree r44 "elf_set_xdest"`: `elf_load_bsdsyms` is the sole caller of `elf_set_xdest` in the entire tree.
- **Ratings**:
  - `defect: medium` - clear dangling-stack-pointer / lifetime-contract bug on five error paths, though no current caller performs an out-of-image `elf_access_ok` write/read on `elf` after `elf_load_binary` returns.
  - `trigger under Qubes defaults: low` - not guest-reachable under Qubes defaults, requires `BSD_SYMTAB`, and no current Qubes boot path exercises `elf_access_ok` on `xdest_base` after `elf_load_binary`.

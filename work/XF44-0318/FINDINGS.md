# Findings for X44-0318

Chunk `X44-0318` (tree `r44`, class `BOOT`, 33 functions across 6 files in `xen/arch/x86/boot/`) has no guest-reachable functions and no security leads under the Qubes OS threat model. One boot-only memory-safety defect (`code-note`) was found in `xen/arch/x86/boot/cmdline.c:vga_parse()`.

## LEAD X44-0318-01 | xen/arch/x86/boot/cmdline.c:305 | [code-note] vga_parse() reads past the NUL terminator of cmdline on truncated vga=gfx- arguments

- **Classification:** `code-note` (not a security issue under the Qubes OS threat model; boot-only code parsing the trusted Xen command line before any domain exists, with `.init.text` freed in `free_init_memory()`).
- **Path:**
  1. `xen/arch/x86/boot/head.S:59-60` (`start` -> `jmp __start`, legacy BIOS Multiboot1/Multiboot2 entry)
  2. `xen/arch/x86/boot/head.S:346-471` (`__start` -> `trampoline_bios_setup` -> `trampoline_setup`)
  3. `xen/arch/x86/boot/head.S:684-695` (`trampoline_setup`: when `efi_platform == 0` and `MBI_CMDLINE` is set in `multiboot_ptr->flags`, loads `MB_cmdline(%ebx)` and calls `cmdline_parse_early`)
  4. `xen/arch/x86/boot/cmdline.c:338-348` (`cmdline_parse_early` -> `#ifdef CONFIG_VIDEO` calls `vga_parse(cmdline, ebo)`)
  5. `xen/arch/x86/boot/cmdline.c:293-315` (`vga_parse` `"gfx-"` branch advances `++c` at lines 305 and 311 without verifying `*c == 'x'`)
- **Defect description:**
  In `xen/arch/x86/boot/cmdline.c`, `strtoui(s, stop, &next)` terminates its loop normally when `*s == '\0'` (returning the accumulated value, or `0` for an empty string) and sets `*next = s` pointing to the terminating NUL byte (`cmdline.c:134-166`). In `vga_parse()`, the `"gfx-"` parser calls `strtoui()` twice with `stop = "x"`, checks only whether the parsed value exceeds `UINT16_MAX`, and then unconditionally increments `c` (`++c`) before calling `strtoui()` again:

  ```c
  else if ( !strsubcmp(c, "gfx-") )
  {
      vesa_width = strtoui(c + strlen("gfx-"), "x", &c);

      if ( vesa_width > UINT16_MAX )
          return;

      ++c;
      vesa_height = strtoui(c, "x", &c);

      if ( vesa_height > UINT16_MAX )
          return;

      vesa_depth = strtoui(++c, delim_chars_comma, NULL);

      if ( vesa_depth > UINT16_MAX )
          return;

      ebo->vesa_width = vesa_width;
      ebo->vesa_height = vesa_height;
      ebo->vesa_depth = vesa_depth;
      ebo->boot_vid_mode = VIDEO_VESA_BY_SIZE;
  }
  ```

  If the Xen command line ends with a truncated `vga=gfx-` argument such as `vga=gfx-`, `vga=gfx-1024`, `vga=gfx-1024x`, or `vga=gfx-1024x768` (or `vga=gfx-0x768x32`, where `strtoui()` consumes `0x` as a hex prefix so the second `strtoui()` ends at `'\0'`), `strtoui()` returns a value `<= UINT16_MAX` with `*c == '\0'`. Line 305 or line 311 then increments `c` past the terminating NUL byte and passes the out-of-bounds pointer into `strtoui()`. Because `xen/arch/x86/boot/reloc.c:96-107` (`copy_string()`) copies `cmdline` into a downward-growing 16-byte-aligned trampoline heap buffer without zeroing alignment padding, `vga_parse()` reads out-of-bounds memory (uninitialized alignment padding and/or adjacent relocated Multiboot structures). If those out-of-bounds bytes begin with `0x00` or digits `<= UINT16_MAX` followed by a delimiter or NUL, line 319 stores bogus VESA dimensions and line 333 calls `find_opt(c, "vga=", true)` starting past the end of `cmdline`.
- **Preconditions (with Qubes defaults):**
  - Attacker reach: none. No HVM/PVH qube, stub domain, or driver domain can reach `vga_parse()` or control Xen's boot command line.
  - `CONFIG_VIDEO=y` (enabled by default in Qubes `r44` and `r43` `xen/.config`).
  - Legacy BIOS / non-EFI Multiboot boot (`efi_platform == 0` at `head.S:684`; UEFI boots via `xen.efi` or `__efi64_mb2_start` skip `cmdline_parse_early`).
  - Bootloader / dom0 operator must manually supply a truncated `vga=gfx-...` token at the end of the Xen command line (Qubes default `CONFIG_CMDLINE="ept=exec-sp spec-ctrl=unpriv-mmio"` and default GRUB Xen command line do not include `vga=gfx-`).
- **Decisive observation:** Running `vga_parse()` under AddressSanitizer on a NUL-terminated buffer containing `"vga=gfx-1024"` or `"vga=gfx-1024x768"` produces a 1-byte (or larger) heap/stack buffer over-read immediately after `++c` at `cmdline.c:305` / `cmdline.c:311`.
- **Duplicate search:**
  - Newest upstream tree (`/srv/qubes-lab/repos/xen` `HEAD` `119f9b8f47` on `aws`): unfixed; `vga_parse()` is identical (last touched in `e884903ec5` "x86/boot: Use C99 types for integers"; introduced in `b44c43e42a` "x86/boot: implement early command line parser in C").
  - `xsa-history.tsv`: no XSAs touch `xen/arch/x86/boot/cmdline.c` (`-`).
  - Tracker (`/srv/qubes-lab/tracker` on `aws`): not previously reported.
- **Other tree (`r43`):** Identical bug at `xen/arch/x86/boot/cmdline.c:311` and `317` (`U16_MAX` instead of `UINT16_MAX`).
- **Variants checked (`xenidx.py`):**
  - `xenidx.py similar r44:xen/arch/x86/boot/cmdline.c:vga_parse`: checked `xen/drivers/video/vga.c:video_init` (checks `*p == ','` before `p++`), `xen/arch/x86/setup.c:parse_video_info` (struct copy, no string advance), `xen/arch/x86/boot/cmdline.c:edid_parse` and `rows2vmode` (no pointer increment past delimiter).
  - `xenidx.py query --tree r44 "parse width height depth separated by x advancing pointer without checking NUL terminator"`: checked `xen/drivers/video/vesa.c:parse_font_height` (checks `*s == 'x'` before `s + 1`), `xen/arch/x86/dom0_build.c:parse_dom0_nodes` (terminates loop on `*ss == '\0'`), `xen/arch/x86/hvm/viridian/viridian.c:parse_viridian_version` (terminates loop on `*t == '\0'`), `xen/drivers/passthrough/pci.c:parse_phantom_dev` (checks `*s != ','`), `xen/drivers/pci/pci.c:parse_pci_seg` (checks `*s != ':'` and `*s != '.'`). None share the missing delimiter check.
- **Ratings:**
  - `defect: medium` — Clear, unconditional out-of-bounds read past the string NUL terminator caused by missing `*c != 'x'` checks before `++c` at `cmdline.c:305,311`; read-only and non-security (boot-only), hence medium defect severity.
  - `trigger under Qubes defaults: low` — Unreachable from any guest, stub domain, or driver domain; requires legacy BIOS Multiboot boot (`efi_platform == 0`) and manual administrator configuration of a truncated `vga=gfx-` argument at the end of the Xen command line.
- **Confidence:** `high` — Directly verified line by line in `r44`, `r43`, and upstream `HEAD`.

# Findings for X44-0385

Note on classification: none of the 17 functions in X44-0385 yields an attacker-reachable security lead under the Qubes OS threat model. `vga_noop_puts` is reachable at runtime via guest-triggered `printk`/`guest_printk` (`BOOT -> G`) but is an empty no-op `{}` (`clean`). One clear boot-only memory-safety defect is recorded below as a `code-note` lead per METHOD step 3.

## LEAD X44-0385-01 | xen/drivers/video/lfb.c:155 | [code-note] lfb_init allocates lfb.line_len with text_columns instead of text_rows, causing boot heap OOB read/write

- **Kind:** `code-note` (not security under the Qubes OS threat model: strictly boot-only, unreachable by any untrusted guest or dom0 after boot).
- **Path:**
  1. `xen/arch/x86/setup.c:1229` `parse_video_info()` (BIOS/Multiboot2) or `xen/arch/x86/efi/efi-boot.h:506` `efi_arch_video_init()` (UEFI GOP) populates `vga_console_info` with framebuffer dimensions `width` and `height`.
  2. `xen/arch/x86/setup.c:1240` `console_init_preirq()` -> `xen/drivers/char/console.c:1094` `video_init()` (when `console=vga` is active) -> `xen/drivers/video/vga.c:84` `vesa_early_init()` selects `font` (`font_vga_8x8`, `font_vga_8x14`, or `font_vga_8x16` depending on `height` or the `font=` boot parameter).
  3. `xen/arch/x86/setup.c:1946` `vesa_init()` computes `lfbp.text_columns = vlfb_info.width / font->width` (`vesa.c:98`) and `lfbp.text_rows = vlfb_info.height / font->height` (`vesa.c:99`), calls `lfb_init(&lfbp)` (`vesa.c:138`), and sets `video_puts = lfb_redraw_puts` (`vesa.c:140`).
  4. `xen/drivers/video/lfb.c:155` `lfb_init()` allocates `lfb.line_len` with `lfb.lfbp.text_columns` elements instead of `lfb.lfbp.text_rows`.
  5. Subsequent boot `printk()` calls before `console_endboot()` (`setup.c:2220`) invoke `vprintk_common()` -> `__putstr()` -> `console_send()` (`console.c:727`) -> `video_puts()` -> `lfb_redraw_puts()` (`lfb.c:58`), which indexes `lfb.line_len[i]` for row index `0 <= i <= lfb.ypos < lfb.lfbp.text_rows` (`lfb.c:85-97`) and passes `max(lfb.line_len[i], width)` as `nr_cells` to `lfb_show_line()` (`lfb.c:52`).
- **What goes wrong:**
  `lfb.line_len` stores the previously drawn character width of each screen row (`i` from `0` to `text_rows - 1`), so it must have `lfb.lfbp.text_rows` elements. Instead, `lfb_init()` allocates `lfb.lfbp.text_columns` elements:

  ```c
  // xen/drivers/video/lfb.c:152-155
  lfb.lbuf = xvmalloc_array(unsigned char, lfb.lfbp.bytes_per_line);
  lfb.text_buf = xvzalloc_array(unsigned char,
                                lfb.lfbp.text_columns * lfb.lfbp.text_rows);
  lfb.line_len = xvzalloc_array(unsigned int, lfb.lfbp.text_columns);
  ```

  In `lfb_redraw_puts()` (`xen/drivers/video/lfb.c:85-97`), `i` iterates over row indices up to `lfb.ypos` (bounded by `lfb.lfbp.text_rows - 1` at `lfb.c:69-72`):

  ```c
  for ( i = min_redraw_y; i <= lfb.ypos; i++ )
  {
      const unsigned char *line = lfb.text_buf + i * lfb.lfbp.text_columns;
      unsigned int width;

      for ( width = lfb.lfbp.text_columns; width; --width )
          if ( line[width - 1] )
               break;
      lfb_show_line(line,
                     lfb.lfbp.lfb + i * lfb.lfbp.font->height * lfb.lfbp.bytes_per_line,
                     width, max(lfb.line_len[i], width));
      lfb.line_len[i] = width;
  }
  ```

  Whenever `lfb.lfbp.text_rows > lfb.lfbp.text_columns`, once boot log output advances `lfb.ypos` to or beyond `lfb.lfbp.text_columns`:
  1. `lfb.line_len[i]` reads 4 bytes out of bounds past the heap allocation (since `text_columns * sizeof(unsigned int) <= PAGE_SIZE` for typical portrait resolutions, `_xvzalloc()` in `xen/common/vmap.c:385` routes directly to `_xzalloc()` in the TLSF heap).
  2. That out-of-bounds `unsigned int` is passed via `max(lfb.line_len[i], width)` as `nr_cells` into `lfb_show_line()`, which executes `memcpy(video_line, lfb.lbuf, nr_cells * lfb.lfbp.font->width * bpp)` (`lfb.c:52`). If the adjacent heap word is non-zero, `nr_cells` can exceed `text_columns`, causing a secondary out-of-bounds read past `lfb.lbuf` (size `bytes_per_line`) and out-of-bounds write past `video_line` (the `ioremap_wc` framebuffer mapping).
  3. Immediately afterward, `lfb.line_len[i] = width;` (`lfb.c:96`) writes 4 bytes out of bounds past `lfb.line_len` for each row `i` in `[text_columns, text_rows - 1]`, corrupting `4 * (text_rows - text_columns)` bytes of adjacent Xen heap memory.

  Concrete geometry examples where `text_rows > text_columns`:
  - Portrait UEFI panel `800x1280` with `font=8x8`: `text_columns = 100`, `text_rows = 160` (60 out-of-bounds `unsigned int` entries, 240 bytes).
  - Portrait UEFI panel `1080x1920` with `font=8x8`: `text_columns = 135`, `text_rows = 240` (105 entries, 420 bytes); with `font=8x14`: `text_columns = 135`, `text_rows = 137` (2 entries, 8 bytes).
  - Default font selection (no `font=` parameter): `height <= 600` picks `font_vga_8x8` (any `height > width`, e.g., `480x600`: `text_columns = 60`, `text_rows = 75`); `height > 768` picks `font_vga_8x16` (any `height > 2 * width`, e.g., `720x1600`: `text_columns = 90`, `text_rows = 100`).

  Fix in words: allocate `lfb.line_len` with `lfb.lfbp.text_rows` elements (`xvzalloc_array(unsigned int, lfb.lfbp.text_rows)`).
- **Preconditions (with Qubes defaults):**
  - `CONFIG_VIDEO=y` and `CONFIG_VGA=y` (both enabled in Qubes `xen/.config`).
  - `console=vga` on the Xen command line. Under installed Qubes defaults (`qubes-anaconda/qubesos.conf:56`), `GRUB_CMDLINE_XEN_DEFAULT` sets `console=none`, so `video_init()` is not called unless overridden (note: Qubes installer `qubes-lorax-templates/templates/config_files/x86/xen-efi.cfg:15` sets `console=vga`, and users/admins debugging boot commonly enable `console=vga` or `console=com1,vga`).
  - Firmware provides a VESA or EFI linear framebuffer (`XEN_VGATYPE_VESA_LFB` or `XEN_VGATYPE_EFI_LFB`) with `height / font->height > width / 8`.
  - Xen prints more than `text_columns` lines between `vesa_init()` (`setup.c:1946`) and `console_endboot()` (`setup.c:2220`) (typical Xen boot prints >100 lines, and `vesa_init` runs before ACPI/IOMMU/PCI/SMP/dom0 setup).
  - No untrusted guest can trigger or reach this path; `lfb_redraw_puts` is replaced in `video_endboot()` (`setup.c:2220`) before dom0 is unpaused (`init_done()` at `setup.c:847`).
- **Decisive observation for a lab test:**
  Booting Xen with `console=vga font=8x8` on a portrait UEFI GOP / VESA LFB mode (for example `800x1280` or `480x600` with default font) causes `lfb_redraw_puts()` to access `lfb.line_len[i]` for `i >= text_columns` during boot, producing a heap redzone/slab corruption or page fault in `lfb_show_line()`/`lfb_redraw_puts()` on a debug/ASAN or poisoned-heap build before `console_endboot()`, and clean boot with zero OOB accesses once `lfb_init()` allocates `lfb.lfbp.text_rows` entries.
- **Duplicate search:**
  - Newest upstream `QubesOS/xen` (`dev-qubes`, HEAD `119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd`): `xen/drivers/video/lfb.c` is byte-identical to `r44`. `git blame` / `git log -S line_len` shows the wrong dimension originated in `ae695978a6` (2010-03-17, "Improve graphical console performance", in `vesa.c`), was moved to `lfb.c` in `e7cb35e8b1` (2013-02-15), and was last touched in `7ea55796e1` (2025-07-28, converting `xzalloc_array` to `xvzalloc_array`) without changing `text_columns` to `text_rows`. Not fixed upstream.
  - `xsa-history.tsv`: no XSAs recorded for `xen/drivers/video/lfb.c`, `vesa.c`, or `vga.c`.
  - Tracker (`/srv/qubes-lab/tracker`) and other wave `XF*/FINDINGS.md`: no existing finding or mention of `lfb_init` or `lfb.line_len`.
- **Other tree (`r43`):**
  `r43` (`xen/drivers/video/lfb.c:152`) has the exact same bug (`lfb.line_len = xzalloc_array(unsigned int, lfb.lfbp.text_columns);`). (Separately, `r43` `vesa.c:34` `parse_font_height()` also lacked `3bcce461a3`, which is already fixed in `r44`.)
- **Variants checked (`xenidx.py`):**
  - `xenidx.py similar r44:xen/drivers/video/lfb.c:lfb_init -k 15`: checked `lfb_free`, `vesa_init`, `lfb_base`, `vesa_endboot`, `lfb_show_line`, `vesa_early_init`, `lfb_redraw_puts`, `lfb_carriage_return`, `lfb_scroll_puts`, `efi_arch_video_init`, and `libxl_console.c` VFB helpers. No other per-row array allocated with `text_columns`. `vga_text_puts` (`vga.c:173-197`) writes directly to `0xB8000` and has no `line_len` array; `lfb_scroll_puts` (`lfb.c:103-141`) only uses `lfb.text_buf[0..text_columns-1]` and does not index `lfb.line_len`.
  - `xenidx.py query --tree r44 "framebuffer line length array allocated with columns instead of rows" -k 15`: returned the `lfb.c`/`vesa.c`/`vga.c` functions above plus `rows2vmode` and unrelated memory/grant helpers; no other variant found.
- **Ratings:**
  - `defect: medium` — clear, deterministic heap out-of-bounds read and write (with secondary out-of-bounds `memcpy` in `lfb_show_line()` if adjacent heap words are non-zero) in Xen boot code, though non-security (`code-note`) because no untrusted domain can reach it.
  - `trigger under Qubes defaults: low` — Qubes installs with `console=none` in `GRUB_CMDLINE_XEN_DEFAULT` (suppressing `video_init()`/`vesa_early_init()`), and triggering additionally requires a VESA/EFI LFB mode whose geometry satisfies `height / font->height > width / 8` (portrait display or non-default `font=8x8` on portrait hardware, or `console=vga` as in the installer `xen-efi.cfg`).
- **Confidence:** high — verified directly from `lfb.c:155` vs `lfb.c:85-97`, `vmap.c:385`, `vesa.c:98-99`, and upstream `git log`.

# Bug-Class Checklist for X44-0385

Reviewed for the re-classed G function (`vga.c:vga_noop_puts`) and across all 17 functions in `xen/drivers/video/{lfb,vesa,vga}.c` (544 lines).

- **a. Sizes, counts, and indices (overflow, truncation, signedness, off-by-one, missing upper bound):**
  - `vga_noop_puts` (`vga.c:23`, G-class): ignores `nr` completely; no arithmetic or indexing.
  - `lfb_init` (`lfb.c:155`, BOOT) + `lfb_redraw_puts` (`lfb.c:85-97`, BOOT): **DEFECT (`X44-0385-01`, `code-note`)**. `lfb.line_len` is allocated with `lfb.lfbp.text_columns` elements instead of `lfb.lfbp.text_rows`, while `lfb_redraw_puts()` indexes `lfb.line_len[i]` up to `lfb.ypos < lfb.lfbp.text_rows`. When `text_rows > text_columns`, this causes heap OOB read/write and feeds an OOB value as `nr_cells` into `lfb_show_line()` (`lfb.c:52`).
  - `lfb_show_line` (`lfb.c:32-54`, BOOT): `bpp` is 1..4 (bounded by `vesa.c:54` `8 <= bits_per_pixel <= 32`), `text_line[j]` is `unsigned char` (0..255) matching 256-glyph font tables, `1u << b` has `b` in 0..7. `lfb.lbuf` write uses `width * bpp` against allocation `bytes_per_line` (assumes valid firmware `bytes_per_line >= width * bpp`).
  - `vesa_early_init` (`vesa.c:70-82`, BOOT): `vlfb_info.height * vlfb_info.bytes_per_line` promotes `uint16_t` to `int` (safe for all real resolutions); `vram_total << 20` / `lfb_size << 16` can wrap at >=4 GiB VRAM, but `max_t(unsigned int, vram_total, vram_vmode)` preserves `vram_total >= vram_vmode` and `vram_remap >= vram_vmode`. Does not guard against degenerate firmware (`width < 8`, `height < font->height`, `bytes_per_line < width * bpp`); firmware is trusted.
  - `vesa_init` (`vesa.c:128-130`, BOOT): `grey >> (32 - *_size)` would be shift-count UB only if firmware reports a 0-bit color channel on `bits_per_pixel > 8`; non-memory-safety, firmware-only.
  - `vga_text_puts` (`vga.c:173-197`, BOOT): `xpos`/`ypos` stay within `columns`/`lines` for valid text mode 3 (`columns >= 1, lines >= 1`).

- **b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`:**
  - `vga_noop_puts` (`vga.c:23`, G-class): performs no array indexing.
  - `lfb_show_line` (`lfb.c:41`) indexes `font->data` by `text_line[j]`, but under Qubes defaults (`console=none`, no `vga=keep`) it is never guest-reachable. No guest-controlled array indices exist on any Qubes-default runtime path in this chunk.

- **c. Guest memory reads / double fetch / `copy_from_guest` / `copy_to_guest`:**
  - None of the 17 functions calls `copy_from_guest`, `copy_to_guest`, `__copy_*`, or `guest_handle_okay`.
  - `fill_console_start_info()` (`vga.c:199-203`, D0) copies into kernel stack buffer `&op->u.dom0_console` (subsequently copied to dom0 by `platform_hypercall.c:931` after `xsm_platform_op(XSM_PRIV)`).

- **d. Locking, RCU, teardown races, UAF:**
  - `vga_noop_puts` (`vga.c:23`, G-class): stateless, no shared memory access.
  - `video_endboot()` (`vga.c:100-101, 166`) resets `video_puts = vga_noop_puts` before calling `vesa_endboot(false)` -> `lfb_free()` / `iounmap(lfb)` / `ZERO_BLOCK_PTR` and before zeroing/poisoning `video`, all single-threaded during `__start_xen()` before dom0 unpauses.
  - `video_endboot()` (`vga.c:112-116`) takes and drops `pcidevs_lock()` around `pci_get_pdev()`, checks only `!pdev` (never dereferences `pdev`), and calls `find_upstream_bridge()` (takes `pseg->bus2bridge_lock` internally) and `pci_hide_device()` (takes `pcidevs_lock()` internally).
  - `fill_console_start_info()` (`vga.c:199-203`, D0) reads `vga_console_info`, which is write-once during early boot and immutable after `video_init()`.

- **e. Reference counts:**
  - No `get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain*`, or grant reference counting in this chunk.

- **f. Error paths leaving state half-updated:**
  - `lfb_init()` (`lfb.c:157-166`): on any allocation failure, `lfb_free()` cleans up all three pointers via `XVFREE()` and poisons `lfb.lfbp.lfb = ZERO_BLOCK_PTR`, returning `-ENOMEM`; `vesa_init()` returns without setting `video_puts = lfb_redraw_puts` (minor non-memory-safety detail: `vesa_init()` does not `iounmap(lfb)` on `lfb_init()` boot OOM).
  - `vesa_early_init()` (`vesa.c:54-55`): returns with `font == NULL`, causing `vesa_init()` (`vesa.c:89-90`) to return immediately.

- **g. Hypercall continuations and preemption:**
  - None of the 17 functions creates hypercall continuations or runs guest-controlled loops under Qubes defaults (`vga_noop_puts` is O(1) empty; `fill_console_start_info` is a fixed `sizeof(struct dom0_vga_console_info)` `memcpy` for dom0 only).

- **h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`:**
  - Single `BUG()` in the chunk at `vga.c:169` (`video_endboot()` `default:` branch): strictly `__init` boot-only and unreachable because `video_endboot()` returns early when `video_puts == vga_noop_puts` (`vga.c:94`), and `video_puts` is only changed for `XEN_VGATYPE_TEXT_MODE_3`, `XEN_VGATYPE_VESA_LFB`, or `XEN_VGATYPE_EFI_LFB`.

- **i. Uninitialised data copied to a guest:**
  - `fill_console_start_info()` (`vga.c:199-203`, D0) copies `sizeof(*ci)` from the static global `.bss` variable `vga_console_info` (zero-initialized at boot, including struct padding). Only dom0 can retrieve it via `XENPF_get_dom0_console` (`platform_hypercall.c:921-933`) or dom0 `start_info` (`pv/dom0_build.c:973`).

- **j. 32-bit compat translation; PV/HVM/PVH differences; other vCPUs:**
  - `compat_platform_op()` (`xen/arch/x86/x86_64/platform_hypercall.c`) shares `platform_hypercall.c` and executes the same `xsm_platform_op(XSM_PRIV, op->cmd)` gate before `XENPF_get_dom0_console`; `CHECK_dom0_vga_console_info` (`xen/common/compat/xlat.c:30`) verifies identical layout, and PV32 is off in Qubes defaults.

- **k. XSM checks:**
  - `XENPF_get_dom0_console` -> `fill_console_start_info()` is gated by `xsm_platform_op(XSM_PRIV, op->cmd)` (`platform_hypercall.c:254`; `dummy.h:606-610` requires `is_control_domain`).
  - `do_console_io()` is gated by `xsm_console_io(XSM_OTHER, current->domain, cmd)` (`console.c:827`; `dummy.h:257-268` requires `d->is_console` or `XSM_PRIV` since `CONFIG_VERBOSE_DEBUG` is not set). Even on guest `guest_printk()`, `video_puts` is `vga_noop_puts` under Qubes defaults.

- **l. Chunk's own XSA history:**
  - `xsa-history.tsv` has zero XSAs for `xen/drivers/video/lfb.c`, `vesa.c`, and `vga.c`.
  - Recent upstream fix `3bcce461a3` ("video/vesa: harden font height parsing", Apr 2026) is already present in `r44` (`vesa.c:34-35`); checked `video_init()` (`vga.c:62-68`) for the same NUL-skipping parser pattern and confirmed `vga.c:64-65` checks `if ( *p == ',' ) p++;` safely.

# Summary for XF44-0385 (Chunk X44-0385)

- **Chunk:** `X44-0385` (`r44`, Xen 4.22.0 + Qubes `main` queue; `xen/drivers/video/lfb.c:1-175`, `vesa.c:1-166`, `vga.c:1-203`; 544 lines, 17 functions, setup class `BOOT`).
- **Function counts:**
  - Total functions: `17`
  - `clean`: `1` (`vga.c:vga_noop_puts`, reclassed `BOOT -> G`)
  - `lead`: `1` (`lfb.c:lfb_init`, `code-note`, boot-only heap OOB; not security)
  - `unreachable`: `15` (`14` boot-only, `1` dom0-only `vga.c:fill_console_start_info` reclassed `BOOT -> D0`)
  - `not-built`: `0`
- **Class changes:** `2` (recorded in `CLASS.md`):
  - `xen/drivers/video/vga.c:vga_noop_puts`: `BOOT -> G` (invoked at runtime via `console_send` -> `video_puts` on guest-triggered `guest_printk`/`printk`; empty no-op, verdict `clean`).
  - `xen/drivers/video/vga.c:fill_console_start_info`: `BOOT -> D0` (invoked at runtime by dom0 via `do_platform_op` `XENPF_get_dom0_console` after `xsm_platform_op(XSM_PRIV)` as well as boot `dom0_construct`; verdict `unreachable` by untrusted guests).
- **Leads:** `1` (`code-note`, 0 security leads):
  - `X44-0385-01` (`xen/drivers/video/lfb.c:155`, `code-note`, confidence: high, `defect: medium`, `trigger under Qubes defaults: low`): `lfb_init()` allocates `lfb.line_len` with `lfb.lfbp.text_columns` entries instead of `lfb.lfbp.text_rows`, causing boot-time heap OOB read/write in `lfb_redraw_puts()` (and secondary `memcpy` OOB in `lfb_show_line()`) whenever `text_rows > text_columns`. Present in `r44`, `r43`, and newest upstream `QubesOS/xen` (`119f9b8f47a2`).
- **Gate check:** `python3 /srv/lanes/xenwave/ledger_check.py X44-0385 LEDGER.tsv` -> `OK X44-0385 rows=17` (exit 0).
- **Models used (from transcript `out.jsonl`):**
  - Source audit, reachability/class check, duplicate/variant search, ledger and internal lane notes: `ai-gateway/gemini/gemini-4-neon` (configured `ai-gateway/gemini/gemini-4-neon xhigh`; 100% of assistant turns; no refusal fallback occurred). No submitted patches or public prose were written.

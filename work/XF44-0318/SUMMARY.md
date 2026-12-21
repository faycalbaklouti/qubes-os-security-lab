# Summary for XF44-0318 (Chunk X44-0318)

## Scope & Counts

- **Chunk:** `X44-0318` (tree `r44`, initial class `BOOT`, 1,424 lines, 33 functions across `build32.lds.S`, `cmdline.c`, `edd.S`, `head.S`, `mem.S`, `reloc-trampoline.c`)
- **Functions reviewed:** 33
- **Verdict counts:**
  - `unreachable`: 32
  - `lead`: 1 (`code-note`, boot-only memory-safety defect — not a security issue)
  - `clean`: 0
  - `not-built`: 0 (`CONFIG_VIDEO=y` in Qubes `xen/.config`, so all 15 functions in `cmdline.c` are compiled; all other 18 functions are `built=yes`)
- **Leads:** 1 total (0 security leads; 1 `code-note` lead, high confidence)
  - `X44-0318-01` (`xen/arch/x86/boot/cmdline.c:305`, `code-note`, `defect: medium`, `trigger under Qubes defaults: low`, confidence `high`): `vga_parse()` increments `c` past the terminating NUL byte at lines 305 and 311 without checking `*c == 'x'` when the boot command line ends with a truncated `vga=gfx-` argument.
- **Class changes:** 0 (all 33 functions verified `BOOT`; none are reachable by an HVM/PVH guest, stub domain, or driver domain under Qubes defaults; post-boot AP online / S3 resume through `__high_start` is dom0-only via `xsm_platform_op(XSM_PRIV)`).
- **Ledger check:** `python3 /srv/lanes/xenwave/ledger_check.py X44-0318 LEDGER.tsv` -> `OK X44-0318 rows=33`.

## Model Record

From this session's transcript (`PI_SESSION_FILE`, all 24+ assistant turns, no refusal fallbacks):

- **Source review, class check, caller tracing, duplicate/variant search, ledger and deliverable writing:** `ai-gateway/gemini/gemini-4-neon` (`xhigh`)

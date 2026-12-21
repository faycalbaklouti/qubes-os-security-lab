# Summary — XF44-0263 (Chunk X44-0263)

## Chunk
- Chunk ID: `X44-0263`
- Tree: `r44` (Xen 4.22.0 + qubes-vmm-xen `main` queue; both files byte-identical to newest upstream `/srv/qubes-lab/repos/xen` HEAD `119f9b8f47`)
- Setup class: `D0`
- Span: `xen/arch/x86/acpi/cpuidle_menu.c:1-301;xen/arch/x86/acpi/power.c:1-497` (798 lines, 18 functions, all `built=yes`)

## Counts
- Total functions reviewed: **18**
- `clean`: **5** (`which_bucket`, `avg_intr_interval_us`, `get_sleep_length_us`, `menu_select`, `menu_reflect` in `cpuidle_menu.c`, re-classed `D0 -> G`)
- `lead`: **0** (high: 0, medium: 0, low: 0)
- `unreachable`: **13** (`menu_enable_device`, `menu_get_trace_data` in `cpuidle_menu.c`; all 11 functions in `power.c`)
- `not-built`: **0**
- Class changes: **6** (`5` moved `D0 -> G` in `cpuidle_menu.c`; `1` moved `D0 -> BOOT` in `power.c` [`parse_acpi_sleep`]; `12` confirmed `D0`)

## Verification
- `python3 /srv/lanes/xenwave/ledger_check.py X44-0263 LEDGER.tsv`: `OK X44-0263 rows=18` (exit 0).
- All 18 rows written in source order with matching `LEDGER.times` UTC timestamps.
- Full bug-class pass (`a`–`l` from `XEN-FINDER.template.md`) recorded in `CHECKLIST.md`, including XSA history (`XSA-320`, `XSA-377`, `XSA-407`, `XSA-455`) and BSP S3 resume mitigation restoration parity audit on `power.c`.

## Model Record
- All steps (source review, caller/class verification, upstream diff check, bug-class audit, ledger and report generation): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; 100% of assistant turns in session transcript `01a29745-ecb7-7534-8b7c-0f16b0cf9248`, no refusal fallback invoked).

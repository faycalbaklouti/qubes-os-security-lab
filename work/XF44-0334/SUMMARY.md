# Summary: XF44-0334 (Chunk X44-0334)

- Tree: `r44` (Xen 4.22.0 + Qubes `main` queue)
- Files reviewed (576 lines):
  - `xen/arch/x86/include/asm/acpi.h:1-162` (3 functions)
  - `xen/arch/x86/include/asm/apic.h:1-201` (13 functions)
  - `xen/arch/x86/include/asm/bootinfo.h:1-90` (1 function)
  - `xen/arch/x86/include/asm/fixmap.h:1-123` (1 function)
- Original class: `BOOT`

## Counts

- Functions total: 18
  - `clean`: 10
  - `lead`: 0
  - `unreachable`: 6 (3 boot-only, 3 dom0-only)
  - `not-built`: 2 (`acpi_ivrs_init` `#else` stub, unused `apic_icr_read`)
- Leads: 0
- Class changes: 13 (`BOOT -> G`: 10, `BOOT -> D0`: 3; unchanged `BOOT`: 5)
- Ledger gate: `OK X44-0334 rows=18`

## Model Record (from session transcript)

- Transcript: `/root/.omo/agent/sessions/--srv-lanes-XF44-0334--/2026-12-21T07-28-26-661Z_01a29780-7025-7655-accd-903df240ad58.jsonl`
- Class check, source review, checklist verification, ledger generation, and report writing: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; no refusal fallbacks).

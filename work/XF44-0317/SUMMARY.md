# Summary — XF44-0317 (Chunk X44-0317, r44)

- **Chunk:** `X44-0317` | tree `r44` | original class `BOOT` | 600 lines (`xen/arch/x86/alternative.c:1-597`; `xen/arch/x86/asm-macros.S:1-3`)
- **Total functions:** 13
  - `clean`: 1 (`place_ret`, moved `BOOT` -> `G`)
  - `lead`: 0
  - `unreachable`: 10 (boot only: `arch_init_ideal_nops`, `add_nops`, `text_poke`, `seal_endbr64`, `_apply_alternatives`, `apply_alt_calls`, `nmi_apply_alternatives`, `_alternative_instructions`, `alternative_instructions`, `boot_apply_alt_calls`)
  - `not-built`: 2 (`apply_alternatives`, `livepatch_apply_alt_calls`; `# CONFIG_LIVEPATCH is not set` in Qubes `xen/.config`)
- **Class changes:** 1 (`place_ret` moved `BOOT` -> `G`; see `CLASS.md`)
- **Leads:** 0 (see `FINDINGS.md` and `CHECKLIST.md`)
- **Gate check:** `python3 /srv/lanes/xenwave/ledger_check.py X44-0317 LEDGER.tsv` -> `OK X44-0317 rows=13`

## Models used (from session transcript)

- **Class check, source audit, upstream/XSA verification, ledger, and deliverables:** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, no refusal fallbacks).

# Summary for XF44-0324 (chunk X44-0324)

- **Chunk:** `X44-0324` (`r44`, setup class `BOOT`, 941 lines, 22 functions: `xen/arch/x86/cpu/intel.c:1-676`, `xen/arch/x86/cpu/intel_cacheinfo.c:1-265`)
- **Counts:**
  - Total functions: 22
  - `clean`: 1 (`intel_ctxt_switch_masking`, moved `BOOT` -> `G`)
  - `lead`: 0
  - `unreachable`: 21 (1 `D0`: `cpuid4_cache_lookup`, moved `BOOT` -> `D0`; 20 `BOOT`)
  - `not-built`: 0
- **Leads:** 0 (none)
- **Class changes:** 2 (`intel_ctxt_switch_masking`: `BOOT` -> `G`; `cpuid4_cache_lookup`: `BOOT` -> `D0`; details in `CLASS.md`)
- **Gate:** `python3 /srv/lanes/xenwave/ledger_check.py X44-0324 LEDGER.tsv` -> `OK X44-0324 rows=22`
- **Model record (from session transcript):**
  - Source audit, reachability/class verification, checklist review, upstream comparison, and deliverable notes: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, no fallback models)

# Summary — XF44-0110 (`X44-0110`)

- **Chunk:** `X44-0110` | tree `r44` | class `G` | `xen/arch/x86/include/asm/x86_64/page.h:1-166` (166 lines, 5 functions)
- **Counts:**
  - functions: 5
  - clean: 5 (`canonicalise_addr`, `virt_to_maddr`, `maddr_to_virt`, `get_pte_flags`, `put_pte_flags`)
  - lead: 0
  - unreachable: 0
  - not-built: 0
- **Leads by confidence:** none (0 leads).
- **Ledger gate:** `python3 /srv/lanes/xenwave/ledger_check.py X44-0110 LEDGER.tsv` -> `OK X44-0110 rows=5`.
- **Scope note verification (`scope.tsv`):** Class `G` is accurate (PV64 stub domains, HVM/PVH qubes, and driver domains all reach inline functions and macros in this header). The generic G06 memory-ops note is slightly narrow because `canonicalise_addr` is reached via VMX LBR fixup (`vmx.c:4909`) and crash dumps (`traps.c:268,270`), `virt_to_maddr` is also called across VMX/SVM/IOMMU/driver CUs, and `is_canonical_address` is used in MSR/emulation/trap paths beyond memory hypercalls.
- **Comparison with `r43`:** Functional bodies of all 5 functions are identical between `r43` and `r44`; `r44` only renames `__virt_to_maddr`/`__maddr_to_virt` to `virt_to_maddr`/`maddr_to_virt`, switches `__ASSEMBLY__` to `__ASSEMBLER__`, and drops unused `pte_{read,write}*` macros.
- **Model record (from session transcript `PI_SESSION_FILE`):**
  - Source review, caller/input tracing, 12-class checklist, `r43`/XSA-173 checks, and deliverable authoring: `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; no refusal fallback occurred).
- **Proofs to publish:** none (source-only audit, 0 leads).

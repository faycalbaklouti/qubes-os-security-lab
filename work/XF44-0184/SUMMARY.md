# Summary — XF44-0184 (Chunk X44-0184)

## Chunk & Counts

- **Chunk:** `X44-0184` (`r44`, class `G`, 247 lines across 5 files: `xen/arch/x86/lib/clear-page.S`, `copy-page.S`, `generic-hweightl.c`, `memcpy.S`, `memset.S`)
- **Total chunk functions:** 8 (plus top-level assembly routine `arch_generic_hweightl` at `xen/arch/x86/lib/generic-hweightl.c:21-61`, audited alongside the chunk)
- **clean:** 5 (`clear_page_cold`, `clear_page_hot`, `copy_page_cold`, `memcpy`, `memset`)
- **lead:** 0
- **unreachable:** 2 (`clear_page_clzero_post_neg_size`, `copy_page_hot`)
- **not-built:** 1 (`test_arch_generic_hweightl`, disabled under `#ifdef CONFIG_SELF_TESTS` since `CONFIG_DEBUG` is unset in Qubes `xen/.config`)

## Leads by Confidence

- **High:** 0
- **Medium:** 0
- **Low:** 0

No security defects were found in any function or top-level assembly block of chunk `X44-0184`. All XSA-469 (`CONFIG_RETURN_THUNK`) mitigations, alternative relocations (`xen/arch/x86/alternative.c:354-359`), CLZERO boot-time patch bounds (`xen/arch/x86/cpu/common.c:350-381`), 64-bit length handling, forward-copy `memmove` compatibility, and register/DF/IBT/SHSTK invariants hold.

## `scope.tsv` Reachability Notes

- `clear_page_clzero_post_neg_size` (`clear-page.S:33`) is a boot-only `.altinstr_replacement` patch anchor label in `.init`, never callable by guests.
- `copy_page_hot` (`copy-page.S:59-62`) has zero callers in `r44`.
- `test_arch_generic_hweightl` (`generic-hweightl.c:64-74`) is not built (`CONFIG_SELF_TESTS` off); top-level asm `arch_generic_hweightl` (`generic-hweightl.c:21-61`) is only executed on CPUs without `X86_FEATURE_POPCNT` (patched to `xor; popcnt` on POPCNT-capable CPUs).
- Class `G` holds for `clear_page_cold`, `clear_page_hot`, `copy_page_cold`, `memcpy`, and `memset`.

## Gate Verification

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0184 LEDGER.tsv`: `OK X44-0184 rows=8`

## Models Used (from Session Transcript)

Session transcript: `/root/.omo/agent/sessions/--srv-lanes-XF44-0184--/2026-12-21T03-32-56-885Z_01a296a8-d5b5-738a-9fdd-97704c9bee3b.jsonl`

- Metadata inspection, source reading, caller/input tracing (`xenidx.py` + `grep`), bug-class audit (a–l), `r43`/upstream comparison, and deliverable authoring (`LEDGER.tsv`, `LEDGER.times`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`).
- Refusal fallbacks used: none.

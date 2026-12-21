# Summary — XF44-0136 (`X44-0136`, `xen/common/page_alloc.c:2974-3179`)

## Counts

- Functions: 6
- Clean: 0
- Lead: 0
- Unreachable: 0
- Not-built: 6

## Leads by Confidence

- High: 0
- Medium: 0
- Low: 0
- Total leads: 0

## Key Findings & Scope Check

All six functions in `X44-0136` (`free_domstatic_page`, `prepare_staticmem_pages`, `acquire_staticmem_pages`, `assign_domstatic_pages`, `acquire_domstatic_pages`, `acquire_reserved_page`) are inside `#ifdef CONFIG_STATIC_MEMORY` (`xen/common/page_alloc.c:2946-3169`), followed only by trailing editor comments (`3171-3179`). `CONFIG_STATIC_MEMORY` requires `DOM0LESS_BOOT && HAS_DEVICE_TREE_DISCOVERY` (`xen/common/Kconfig:194-196`) and is unset in Qubes x86 `xen/.config`. The `populate_physmap` call site (`xen/common/memory.c:334`) is dead-code-eliminated because `CDF_staticmem` is `0` (`xen/include/xen/domain.h:70`).

`scope.tsv` marks `xen/common/page_alloc.c` as class `G` for the file overall, which does not apply to lines `2974-3179` under Qubes x86 defaults because none of this chunk is compiled. `r43` (`xen/common/page_alloc.c:2743-2948`) is identical.

## Model Record

- Source review and caller/config analysis: `ai-gateway/gemini/gemini-4-neon` (`xhigh`)
- Bug-class checklist and upstream/XSA verification: `ai-gateway/gemini/gemini-4-neon` (`xhigh`)
- Deliverables (`LEDGER.tsv`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon` (`xhigh`)
- Refusal fallbacks: none

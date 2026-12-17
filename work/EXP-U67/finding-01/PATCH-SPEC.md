# PATCH-SPEC: EXP-U67-01 (`x86/gnttab`: `GNTTABOP_cache_flush` out-of-page `CLFLUSH` overrun)

**INTERNAL SPEC ONLY (authored by Gemini 4 Neon).** Do not submit patches directly to Xen (Xen accepts plain bug reports without patches per 2026-12-15 steer). Any Qubes/local patch code must be authored by a Claude model (Opus 5.5 / Fable 5.1 / Fable 5.2) after independent verification.

## Preferred Fix (Upstream `stable-4.19`, `stable-4.20`, and Qubes R4.3 `qubes-vmm-xen`)

Backport upstream commit `5642a6055c26a4000824d7d29d7ff78cdb087466` (`"x86/gnttab: do not implement GNTTABOP_cache_flush"`, merged in Xen 4.21) cleanly to `stable-4.19` and `stable-4.20` (and as a `05xx` security patch in Qubes `qubes-vmm-xen` `release4.3` if Xen issues an advisory or backport):
1. Add Kconfig symbol `HAS_GRANT_CACHE_FLUSH` in `xen/common/Kconfig` and select it only in `xen/arch/arm/Kconfig`.
2. Guard `_cache_flush()`, `gnttab_cache_flush()`, and `case GNTTABOP_cache_flush:` in `xen/common/grant_table.c` with `#ifdef CONFIG_HAS_GRANT_CACHE_FLUSH`, returning `-ENOSYS` when disabled.
3. Remove the broken x86 `invalidate_dcache_va_range()`, `clean_and_invalidate_dcache_va_range()`, and `clean_dcache_va_range()` helpers from `xen/arch/x86/include/asm/flushtlb.h`.

This single change eliminates the out-of-page `CLFLUSH` overrun, also eliminates the unpatched `XSA-520` page-reference leak in Qubes R4.3 `4.19.6-9`, and removes an x86 hypercall with no known x86 users.

## Alternative Minimal Fix (if `GNTTABOP_cache_flush` had to remain enabled on x86)

In `xen/arch/x86/include/asm/flushtlb.h` `clean_and_invalidate_dcache_va_range(const void *p, unsigned long size)`:
- Do not call `flush_area_local(p, FLUSH_CACHE | FLUSH_ORDER(order))` with an unaligned pointer `p` and a page-rounded order.
- Either call `cache_flush(p, size)` directly (matching the exact validated sub-page range `[p, p + size)` that cannot cross the page boundary, with a `wbinvd()` fallback when `x86_clflush_size == 0`), or align `p` down to page start (`(const void *)((unsigned long)p & PAGE_MASK)`) before calling `flush_area_local()` with `FLUSH_ORDER(0)` (when `size <= PAGE_SIZE`).

## Must-Keep-Working Checks

1. PV64, HVM64, and HVM32 domains boot cleanly and run normal grant-table operations (`setup_table`, `map_grant_ref`, `unmap_grant_ref`, `copy`, `query_size`, vchan, blkback/netback).
2. Calling `GNTTABOP_cache_flush` on x86 returns `-ENOSYS` (`-38`), matching Xen 4.21/4.22/staging behavior.
3. No regressions in `xen/arch/x86/mm.c` or `xen/drivers/char/xhci-dbc.c` callers of `cache_flush()` / `flush_area_local()`.

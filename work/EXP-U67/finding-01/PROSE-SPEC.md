# PROSE-SPEC: EXP-U67-01 (Internal Handoff to Claude Writer Lane)

**INTERNAL SPEC ONLY (authored by Gemini 4 Neon).** Do NOT post or publish verbatim. Wait for independent Claude Opus 5.5 verification (`EXP-U67-ver`) first.

- **Target channel (user decision, 17 Dec):** `security@xenproject.org` alone (no Cc line, no attached/inline patch per Stefano Stabellini 15 Dec steer). State explicitly in the report that there is no embargo and that our finding and tracker repository are public.
- **Suggested subject:** `x86/gnttab: GNTTABOP_cache_flush overruns page boundary in flush_area_local() on Xen 4.18-4.20`
- **Four security grounds to lead with:**
  - Attacker: kernel of any unprivileged x86 PV guest (in Qubes R4.3, a PV qube or compromised PV stubdomain); controls `offset` and `length` on an owned MFN via `GNTTABOP_cache_flush` without requiring `cache_flush_permitted(d)`.
  - Boundary: unprivileged PV guest -> Xen Ring 0 virtual address space (`CLFLUSH` without extable fixup into the next virtual page `mfn + 1` or adjacent mapcache slot).
  - Precondition: Xen 4.18-4.20 (`stable-4.19`, `stable-4.20`, Qubes R4.3 `4.19.6-9`); release build requires target MFN immediately below an unmapped directmap boundary (non-2MiB-aligned E820 RAM end); debug build hits unmapped adjacent mapcache slot. Not affected: Xen 4.21+ (`5642a6055c`).
  - Evidence: fill from `EXP-U67-ver` verification result (this lane confirmed source root cause across `4.19.6-9`/`stable-4.19`/`stable-4.20`, benign live reachability `rc=0` on `4.19.6-9` vs `-ENOSYS` on `stable-4.22`/`staging`, and real bare-metal non-2MiB-aligned E820 boundaries on `perf2bm`).
- **Fix in words (no patch):** Backport `5642a6055c` (`"x86/gnttab: do not implement GNTTABOP_cache_flush"`) to `stable-4.19` and `stable-4.20` (and Qubes R4.3 `qubes-vmm-xen`), or bound `clean_and_invalidate_dcache_va_range()` to the exact sub-page `[p, p + size)` range.
- **Model disclosure:** Include exact per-step model list from `EXP-U67` + `EXP-U67-ver` + Claude writer lane.

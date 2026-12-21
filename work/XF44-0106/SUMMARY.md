# Summary — XF44-0106 (Chunk X44-0106)

## Chunk
- **Chunk ID:** `X44-0106`
- **Tree:** `r44` (Xen 4.22.0 + Qubes `main` patch queue)
- **Class:** `G` (priority `G06 memory ops`)
- **File:** `xen/arch/x86/domain_page.c:1-338` (338 lines)

## Function Counts
- **Total functions:** 8
- **clean:** 5 (`mapcache_current_vcpu`, `unmap_domain_page`, `mapcache_vcpu_init`, `unmap_domain_page_global`, `domain_page_map_to_mfn`)
- **lead:** 3 (`map_domain_page`, `mapcache_domain_init`, `map_domain_page_global` — all three share the single root defect `X44-0106-01`)
- **unreachable:** 0
- **not-built:** 0

## Leads by Confidence
- **High defect / Low trigger under Qubes defaults (1 lead):**
  - `X44-0106-01` (`xen/arch/x86/domain_page.c:72`, `:234`, `:305`): Under `CONFIG_PDX_OFFSET_COMPRESSION` (enabled by default on x86 in `r44` and upstream 4.23-unstable), the `NDEBUG` fast-path checks `mfn_x(mfn) <= PFN_DOWN(__pa(HYPERVISOR_VIRT_END - 1))` (and `max_page <= ...`) invoke `directmapoff_to_maddr_xlate(5 TiB - 1)` on an arbitrary boundary offset. Because PDX offset compression is piecewise and non-monotonic across region boundaries (and returns offset `0` on unpopulated table slots), this causes (1) overshoot on sparse multi-node layouts where a valid RAM MFN whose directmap VA is `>= HYPERVISOR_VIRT_END` passes the check and faults Xen with a fatal Ring-0 `#PF` when accessed from a PV vCPU (such as a PV64 stub domain), and (2) false negatives on real sparse systems such as 4-socket Intel Granite Rapids (`commit c5c45bcbd6`) where RAM above 5 TiB physical compressed below 5 TiB directmap unnecessarily falls back to PV mapcache and global `vmap()`. Trigger under typical Qubes defaults is `low` because it depends on rare multi-terabyte sparse server SRAT layouts outside guest control. Not present in `r43` (which uses `CONFIG_PDX_MASK_COMPRESSION`).
  - Sibling variants outside chunk X44-0106 noted in `FINDINGS.md`: `xen/arch/x86/include/asm/mm.h:658` (`arch_mfns_in_directmap`), `xen/arch/x86/setup.c:1775, 1815, 1908`, and `xen/arch/x86/x86_64/mm.c:1231`.

## Scope Note Check
`scope.tsv` class `G` is accurate overall (every qube reaches `map_domain_page{_global}`, `unmap_domain_page{_global}`, and `domain_page_map_to_mfn`). However, the per-domain mapcache logic in `mapcache_current_vcpu()`, `map_domain_page()`, and `unmap_domain_page()` executes only on PV vCPUs (PV64 stub domains and PV dom0 under Qubes defaults), and `mapcache_domain_init()` / `mapcache_vcpu_init()` run only during privileged domain/vCPU creation.

## Gate Verification
- `python3 /srv/lanes/xenwave/ledger_check.py X44-0106 LEDGER.tsv`: `OK X44-0106 rows=8`
- `LEDGER.times`: 8 incremental UTC timestamps recorded in source order.

## Model Record
- **Source audit, variant/duplicate checks, and writing deliverables (`LEDGER.tsv`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`):** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, no fallback triggered; verified from session transcript). No fix code or public prose was written or queued.

# Summary — XF44-0109 (Chunk X44-0109, `r44`)

## Scope
- Chunk: `X44-0109` (`r44`, class `G`, priority `G06 memory ops`, 1020 lines)
- Files:
  - `xen/arch/x86/include/asm/page.h:1-406` (8 functions)
  - `xen/arch/x86/include/asm/paging.h:1-331` (11 functions)
  - `xen/arch/x86/include/asm/shadow.h:1-283` (14 functions)

## Verdict Counts
- Total functions: 33
- `clean`: 15
- `lead`: 1
- `unreachable`: 10
- `not-built`: 7
- `ledger_check.py`: `OK X44-0109 rows=33`

## Leads by Confidence
- **Defect high / Trigger under Qubes defaults low**:
  - `X44-0109-01` — `xen/arch/x86/include/asm/shadow.h:208` (`pv_l1tf_check_pte`): Under `#ifndef CONFIG_SHADOW_PAGING` (Qubes OS default in both `r44` and `r43`), `pv_l1tf_check_pte()` calls `domain_crash(d)` and still returns `true`. All callers (`promote_l[1-4]_table`, `mod_l[1-4]_entry`, `arch_set_info_guest`) convert `true` into `-EINTR` / `-ERESTART` hypercall continuations. When invoked by a foreign domain (`current->domain != d`, i.e., dom0 via `do_mmuext_op`, `do_mmu_update`, or `XEN_DOMCTL_setvcpucontext`), `d` is crashed (`is_shutting_down = 1`, `is_dying = 0`) while `current` (dom0) is not paused and `d->arch.pv.check_l1tf` remains `true` with `PG_SH_forced == 0`, causing an infinite hypercall continuation livelock in dom0. Unfixed in newest upstream `QubesOS/xen` (`119f9b8f47`). Under Qubes defaults, AppVMs are PVH and PV64 stubdoms boot from trusted dom0 kernels without save/restore, keeping Qubes-default triggerability low (relevant if dom0 restores/pins untrusted PV page tables or user-enabled PV domains on L1TF-vulnerable Intel hardware).

## `scope.tsv` Reachability Check
`scope.tsv` classifies all three headers as class `G` with the shared memory-ops reachability note (*"XENMEM_* and MMU hypercalls, p2m, page references and HAP for every qube; XENMEM_access_op only from the stub domain on its target; altp2m, PoD and nested p2m are off unless configured"*). Verified against the code:
- **Accurate overall**: all three headers have guest-reachable inline functions under Qubes defaults (`page.h`: `pte_flags_to_cacheattr`, `cacheattr_to_pte_flags`, `invalidate_icache`; `paging.h`: `paging_flush_tlb`, `paging_update_cr3`, `paging_update_paging_modes`, `safe_write_pte`, `gfn_valid`; `shadow.h`: `sh_remove_shadows`, `is_l1tf_safe_maddr`, `pv_l1tf_check_*`, `pv_l1tf_domain_destroy`).
- **Refinements per file**:
  - `page.h`: `l1e_from_paddr` is unused (`not-built`); `l2e/l3e/l4e_from_paddr` are boot-only (`unreachable`); `perms_strictly_increased` is only compiled behind `nestedhvm_enabled(d)` in `p2m-pt.c:156` (`unreachable` under Qubes defaults).
  - `paging.h`: the four `!PG_log_dirty` inline stubs (lines 173-177) are `not-built` (`CONFIG_HVM=y` selects `CONFIG_PAGING=y`); `paging_fault` and `paging_ga_to_gfn_cr3` are `unreachable` under Qubes defaults (HAP disables `#PF` intercept and `nestedhvm` is off).
  - `shadow.h`: `shadow_prepare_page_type_change` and `shadow_blow_tables_per_domain` are `not-built` (eliminated under `!CONFIG_SHADOW_PAGING`); `shadow_domctl` is dom0-only (`XSM_PRIV`); `pv_l1tf_domain_init` is boot/dom0-only; `shadow_put_top_level` and `shadow_remove_all_shadows` are `unreachable` under `!CONFIG_SHADOW_PAGING`.

## Model Record (from transcript)
- Full audit, caller tracing, checklist pass, duplicate/variant checks, and report generation: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, 100% of assistant turns in `/srv/lanes/XF44-0109/out.jsonl`; no refusal fallbacks).

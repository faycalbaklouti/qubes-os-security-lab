# Summary — XF44-0112 (`X44-0112`, `xen/arch/x86/mm.c:1405-2892`, tree `r44`)

## Function Counts

| Category | Count |
|---|---:|
| Total functions | 30 |
| `clean` | 18 |
| `lead` | 9 |
| `unreachable` | 0 |
| `not-built` | 3 |

`ledger_check.py X44-0112 LEDGER.tsv`: `OK X44-0112 rows=30`.

The 3 `not-built` functions (`current_locked_page_set`, `current_locked_page_check`, `current_locked_page_ne_check`, lines 2024-2038) are inside `#ifndef NDEBUG` and excluded from Qubes release builds (`CONFIG_DEBUG` unset).

The 9 `lead` function rows (`promote_l3_table`, `promote_l4_table`, `demote_l1_table`, `demote_l3_table`, `demote_l4_table`, `mod_l1_entry`, `validate_page`, `_put_final_page_type`, `_put_page_type`) correspond to 4 distinct leads in `FINDINGS.md`.

## Scope Reachability Note Check

`scope.tsv` describes `xen/arch/x86/mm.c` as covering XENMEM/MMU hypercalls, p2m, page references, and HAP for every qube. For this chunk (`1405-2892`), PV page-table promotion/demotion/modification functions (`promote_l*`, `demote_l*`, `mod_l*`, `fill_ro_mpt`, `zap_ro_mpt`, `page_lock*`, `validate_page`, `devalidate_page`, `_put_final_page_type`, `_put_page_type`, `get_page_light`) are reachable only by PV64 domains (under Qubes defaults: PV64 Linux stub domains with `max_vcpus = 1` per `tools/libs/light/libxl_dm.c:2085`, and user-configured `virt_mode=pv` qubes which default to `vcpus = 2` per `qubes/vm/qubesvm.py:903`), not directly by PVH or HVM qubes. General page-reference helpers (`put_page`, `get_page`, `page_get_owner_and_reference`, `cleanup_page_mappings`, `init_xen_l4_slots`, `l3t_lock`, `l3t_unlock`) are reachable by all domain types.

## Leads by Confidence

### High defect, High trigger under Qubes defaults
1. **`X44-0112-02` (`xen/arch/x86/mm.c:1604`, also `1588`, `1795`, `2652-2669`)** — *Incomplete XSA-299/XSA-310 fix in `promote_l3_table` and `promote_l4_table`*: slot-0 preemption (`-ERESTART`) sets `nr_validated_ptes = 0, partial_flags = PTF_partial_set` and retains a general page reference on `pl{3,4}e[0]`, but `if ( i )` instead of `if ( i || partial_flags )` skips partial cleanup/restart on resumed `-EINVAL` (with `old_guest_table == NULL`) or `-EINTR`, permanently leaking the general reference. Deterministically triggerable with zero race by a 1-vCPU PV64 stub domain under Qubes OS 4.3/4.4 defaults, allowing permanent host RAM exhaustion and zombie domains. New, unfixed in `r43`, `r44`, and newest upstream Xen (`119f9b8f47`).

### High defect, Medium trigger under Qubes defaults
2. **`X44-0112-04` (`xen/arch/x86/mm.c:2255`, also `1856`)** — *In-chunk companion sites of `X44-0094-01`*: `mod_l1_entry` (`:2255`) and `demote_l1_table` (`:1856`) drop a foreign PV domain's `PGT_writable_page` reference to 0 via `put_page_from_l1e` without flushing `l1e_owner->dirty_cpumask`, while `_get_page_type` (`:3050`) flushes only `page_get_owner(page)->dirty_cpumask`. Two colluding 1-vCPU PV64 stub domains can retain a live writable TLB entry on a page promoted to `PGT_l1_page_table`. Unfixed in `r43`, `r44`, and newest upstream Xen (`119f9b8f47`); already flagged as out-of-chunk variants in `XF44-0094`.

### High defect, Low trigger under Qubes defaults
3. **`X44-0112-01` (`xen/arch/x86/mm.c:2772`, also `1952`, `1983`, `2837-2890`)** — *Incomplete XSA-310 (`4e70f4476c`) fix in `demote_l3_table`, `demote_l4_table`, and `_put_final_page_type`*: on `-EINTR` from `_put_page_type(..., PTF_partial_set | PTF_preemptible)` at slot `511` (`i == LN_PAGETABLE_ENTRIES - 1`), `demote_l{3,4}_table` skips converting `-EINTR` to `-ERESTART` and returns `-EINTR` to `_put_final_page_type:2772`, which unconditionally sets `PGT_validated` on an unvalidated `PGT_partial` page table (leaving uninitialized guest-controlled Xen L4 slots 256-271 or a child L2 that can be remapped writable, or hitting release-build `BUG_ON` at `mm.c:2814` on retry). Requires `>= 2` vCPUs in a PV64 domain (not default for Qubes 1-vCPU PV64 stubdoms; applies to user-configured `virt_mode=pv` qubes and any multi-vCPU PV64 Xen guest). New, unfixed in `r43`, `r44`, and newest upstream Xen (`119f9b8f47`).

### Medium defect, Low trigger under Qubes defaults
4. **`X44-0112-03` (`xen/arch/x86/mm.c:1994`)** — *Unbalanced `nr_l4_pages` decrement in `demote_l4_table`*: `demote_l4_table` unconditionally calls `atomic_dec(&d->arch.pv.nr_l4_pages)` on demotion completion even for partially-promoted L4 pages that failed `promote_l4_table` before line `1840`'s `atomic_inc`, allowing any 1-vCPU PV64 domain to underflow `nr_l4_pages`. Its sole reader (`arch_set_info_guest`, `domain.c:1443`) runs only before vCPU 0 initialization during PV64 restore, which is unreachable after boot under Qubes defaults. New, unfixed in `r43`, `r44`, and newest upstream Xen (`119f9b8f47`).

## Model Record

- Session model (verified from transcript `PI_SESSION_FILE`, 100% of assistant turns, no refusal fallbacks): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`).
- Steps performed by `ai-gateway/gemini/gemini-4-neon`: source review of all 30 functions in chunk `X44-0112`, LEDGER.tsv and LEDGER.times recording, 12-class checklist audit, duplicate/upstream/variant analysis, and findings/summary documentation (internal audit artifacts only; no submitted code or public prose).

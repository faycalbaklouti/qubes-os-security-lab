# Summary — XF43-0040 (Chunk `X43-0040`)

- **Chunk:** `X43-0040` (`r43`, class `G`, `xen/arch/x86/mm.c:2894-4366`, 1,473 lines, 11 functions)
- **Ledger gate:** `OK X43-0040 rows=11` (`python3 /srv/lanes/xenwave/ledger_check.py X43-0040 LEDGER.tsv`)
- **Models used (from session transcript):** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`) — source review of all 11 functions in source order, caller/input tracing, 12-class checklist, duplicate/r44/variant verification, and report drafting (no refusal fallbacks occurred).

## Function Counts

| Category | Count |
|---|---:|
| Total functions | 11 |
| Clean | 7 |
| Lead | 4 |
| Unreachable | 0 |
| Not-built | 0 |

Clean functions (7): `put_page_type`, `get_page_type`, `put_page_type_preemptible`, `get_page_type_preemptible`, `vcpu_destroy_pagetables`, `new_guest_cr3`, `do_mmuext_op`.

Lead functions (4, producing 5 distinct leads): `_get_page_type` (`X43-0040-01`, `X43-0040-05`), `put_old_guest_table` (`X43-0040-02`), `vcpumask_to_pcpumask` (`X43-0040-03`), `do_mmu_update` (`X43-0040-04`).

## Leads by Confidence and Ratings

1. **`X43-0040-04`** (`xen/arch/x86/mm.c:4239` — `do_mmu_update`, `MMU_MACHPHYS_UPDATE` with `foreigndom=DOMID_IO`):
   - **Ratings:** `defect: high` | `trigger under Qubes defaults: high`
   - **Status:** Unfixed in `r43`, `r44`, and newest upstream Xen (`119f9b8f47`); `r44` sibling in `work/XF44-0113/FINDINGS.md` (`X44-0113-04`), not in `advisories/` or `docs/`.
   - **Summary:** Under Xen/Qubes default dummy XSM (`# CONFIG_XSM is not set`), `xsm_mmu_update` (`xen/include/xsm/dummy.h:657`) unconditionally skips `xsm_default_action` for `f == dom_io`. Unlike `MMU_NORMAL_PT_UPDATE`, `MMU_MACHPHYS_UPDATE` performs no `pg_owner == dom_io` rejection or `iomem_access_permitted()` check, so any default 1-vCPU PV64 stub domain can overwrite global `machine_to_phys_mapping[mfn]` entries for all `dom_io` frames (low 1 MiB `0..0xff` and all non-RAM E820 holes `< max_page`), creating lossless cross-stubdom shared R/W memory via `RO_MPT_VIRT_START` and corrupting `dom0`'s global M2P table.

2. **`X43-0040-05`** (`xen/arch/x86/mm.c:3123` — `_get_page_type`):
   - **Ratings:** `defect: high` | `trigger under Qubes defaults: medium`
   - **Status:** Unfixed in `r43`, `r44`, and newest upstream Xen (`119f9b8f47`); caller side (`get_page_from_l1e`) noted for `r44` in `work/XF44-0111/FINDINGS.md` (`X44-0111-01`).
   - **Summary:** Non-atomic `page->u.inuse.type_info |= PGT_validated;` at `mm.c:3123` races with atomic `set_bit(_PGT_non_coherent, &page->u.inuse.type_info)` in `get_page_from_l1e()` (`mm.c:1031`), which runs without holding a type ref for foreign `_PAGE_WC | _PAGE_RW` mappings of `paging_mode_external` (HVM/PVH) pages. On non-Self-Snoop (AMD) CPUs, this can silently lose `_PGT_non_coherent` and skip the XSA-402 `cache_flush()` in `cleanup_page_mappings()` (`mm.c:2509`).

3. **`X43-0040-03`** (`xen/arch/x86/mm.c:3444` — `vcpumask_to_pcpumask`):
   - **Ratings:** `defect: medium` | `trigger under Qubes defaults: high`
   - **Status:** Unfixed in `r43`, `r44`, and newest upstream Xen (`119f9b8f47`); `r44` sibling in `work/XF44-0113/FINDINGS.md` (`X44-0113-03`).
   - **Summary:** Guest-controlled bit index `vcpu_id` (`0..63`) indexes `d->vcpu[vcpu_id]` after a plain `vcpu_id >= d->max_vcpus` branch without `domain_vcpu()` / `array_index_nospec()`, followed by `read_atomic(&v->dirty_cpu)` and `__cpumask_set_cpu(cpu, pmask)`, reachable from every default 1-vCPU PV64 stub domain under `CONFIG_SPECULATIVE_HARDEN_ARRAY=y`.

4. **`X43-0040-02`** (`xen/arch/x86/mm.c:3194` — `put_old_guest_table`):
   - **Ratings:** `defect: high` | `trigger under Qubes defaults: low`
   - **Status:** Unfixed in `r43`, `r44`, and newest upstream Xen (`119f9b8f47`); `r44` sibling in `work/XF44-0113/FINDINGS.md` (`X44-0113-02`).
   - **Summary:** Incomplete XSA-299 (`c40b33d72630`) fix: when `v->arch.old_guest_table_partial == true` and `_put_page_type(page, PTF_preemptible | PTF_partial_set, ptpg)` returns `-EINTR` (`mm.c:2891` after `cmpxchg` contention at `mm.c:2838` plus guest-controlled `hypercall_preempt_check()`), line `3194` clears `v->arch.old_guest_table_partial = false`. Resumption either hits `BUG_ON` at `mm.c:2815` or drops another vCPU's validated type reference on an active page table. Trigger under Qubes defaults is `low` because default PV64 stub domains hard-code `max_vcpus = 1` (`tools/libs/light/libxl_dm.c:2329`).

5. **`X43-0040-01`** (`xen/arch/x86/mm.c:3094` — `_get_page_type`):
   - **Ratings:** `defect: high` | `trigger under Qubes defaults: low`
   - **Status:** Fixed post-4.22.0 in upstream staging commit `f78ced6adbae` (2026-10-29), absent from both `r43` and `r44`; already tracked in `work/XF44-0113/FINDINGS.md` (`X44-0113-01`), `work/EXP-U68/covered-clean.md:89`, and `work/EXP-U26/notes/02-pv-mmu-physdev.md:52`.
   - **Summary:** Calling `_put_page_type(page, 0, NULL)` on `iommu_legacy_unmap`/`iommu_legacy_map` error while `PGT_validated == 0` unconditionally hits `BUG_ON` at `mm.c:2815` for non-dying PV domains with `need_iommu_pt_sync(d)`, and leaves the new type in `type_info` rather than restoring the prior type even when `d->is_dying` or after `f78ced6adbae`.

## Scope Reachability Note Check (`scope.tsv`)
- `scope.tsv` marks `xen/arch/x86/mm.c` as class `G`: *"memory ops: XENMEM_* and MMU hypercalls, p2m, page references and HAP for every qube; XENMEM_access_op only from the stub domain on its target; altp2m, PoD and nested p2m are off unless configured"*.
- Class `G` is accurate. Refinement for chunk `X43-0040`: `HYPERVISOR_mmu_update` (`hypercall-defs.c:231`) is PV64-only (reachable by every PV64 stub domain for self, target HVM, and `DOMID_IO`, not by HVM/PVH qubes), while `HYPERVISOR_mmuext_op` (`hypercall-defs.c:262`) is wired into PV64, HVM64, and HVM32 (`compat_mmuext_op` since `CONFIG_COMPAT=y`), though HVM/PVH self-calls fail `!is_pv_domain(pg_owner)` at `mm.c:3501` and foreign calls fail `xsm_mmuext_op` at `mm.c:3507`.

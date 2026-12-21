# Summary — XF44-0113 (Chunk `X44-0113`)

- **Chunk:** `X44-0113` (`r44`, class `G`, `xen/arch/x86/mm.c:2893-4363`, 1,471 lines, 11 functions)
- **Ledger gate:** `OK X44-0113 rows=11` (`python3 /srv/lanes/xenwave/ledger_check.py X44-0113 LEDGER.tsv`)
- **Models used (from session transcript):** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`) — source review, caller/input tracing, 12-class checklist, duplicate/variant/r43 checks, and report drafting (no refusal fallbacks occurred).

## Function Counts

| Category | Count |
|---|---:|
| Total functions | 11 |
| Clean | 7 |
| Lead | 4 |
| Unreachable | 0 |
| Not-built | 0 |

Clean functions (7): `put_page_type`, `get_page_type`, `put_page_type_preemptible`, `get_page_type_preemptible`, `vcpu_destroy_pagetables`, `new_guest_cr3`, `do_mmuext_op`.

Lead functions (4): `_get_page_type`, `put_old_guest_table`, `vcpumask_to_pcpumask`, `do_mmu_update`.

## Leads by Confidence and Ratings

1. **`X44-0113-04`** (`xen/arch/x86/mm.c:4236` — `do_mmu_update`, `MMU_MACHPHYS_UPDATE` with `foreigndom=DOMID_IO`):
   - **Ratings:** `defect: high` | `trigger under Qubes defaults: high`
   - **Status:** Unfixed in `r43`, `r44`, and newest upstream Xen staging (`119f9b8f47`); not previously reported in the tracker.
   - **Summary:** `MMU_MACHPHYS_UPDATE` does not reject `pg_owner == dom_io`, and default dummy XSM (`xen/include/xsm/dummy.h:652`, active because `# CONFIG_XSM is not set` in Qubes) unconditionally skips `xsm_default_action` for `f == dom_io` regardless of `XSM_MMU_MACHPHYS_UPDATE`. Any default 1-vCPU PV64 stub domain (`sys-net-dm`, `sys-usb-dm`, any HVM stubdom) can overwrite global host M2P entries (`machine_to_phys_mapping[mfn]`) for all `dom_io`-owned frames (low 1 MiB `mfn 0..255` and all e820 holes `< max_page`), creating persistent cross-stubdom shared read/write memory via `RO_MPT_VIRT_START` and corrupting `dom0`'s M2P view of low-1MiB / ACPI / MMIO pages.

2. **`X44-0113-02`** (`xen/arch/x86/mm.c:3193` — `put_old_guest_table`):
   - **Ratings:** `defect: high` | `trigger under Qubes defaults: low`
   - **Status:** Unfixed in `r43`, `r44`, and newest upstream Xen staging (`119f9b8f47`); not previously reported in the tracker.
   - **Summary:** Incomplete XSA-299 (`c40b33d726`) state update: when `v->arch.old_guest_table_partial == true` and `_put_page_type(page, PTF_preemptible | PTF_partial_set, ptpg)` returns `-EINTR` (`mm.c:2889-2890` on `cmpxchg` contention with another vCPU plus guest-controlled `hypercall_preempt_check()`), `mm.c:3193` overwrites `v->arch.old_guest_table_partial = false`. The resumed call drops another vCPU's validated type reference (type-refcount underflow -> active CR3 / pinned page table freed to `PGT_writable_page` -> arbitrary host physical R/W) or hits `BUG_ON` at `mm.c:2814-2815`. Trigger under Qubes defaults is `low` because default PV64 stub domains are hard-coded to `max_vcpus = 1` (`tools/libs/light/libxl_dm.c:2085`), though any multi-vCPU `virt_mode=pv` qube can trigger it directly. (Variant check also noted a related sibling defect outside this chunk in `_put_final_page_type` `mm.c:2767-2773` + `demote_l{2,3,4}_table` `mm.c:1904,1952,1983`.)

3. **`X44-0113-03`** (`xen/arch/x86/mm.c:3441` — `vcpumask_to_pcpumask`):
   - **Ratings:** `defect: medium` | `trigger under Qubes defaults: high`
   - **Status:** Unfixed in `r43`, `r44`, and newest upstream Xen staging (`119f9b8f47`); not previously reported in the tracker.
   - **Summary:** Guest-controlled bit index `vcpu_id` (`0..63`) indexes `d->vcpu[vcpu_id]` after a plain `vcpu_id >= d->max_vcpus` branch without `domain_vcpu()` / `array_index_nospec()`, followed by `read_atomic(&v->dirty_cpu)` and `__cpumask_set_cpu(cpu, pmask)`. Directly reachable from any default 1-vCPU PV64 stubdom via `MMUEXT_TLB_FLUSH_MULTI` / `MMUEXT_INVLPG_MULTI` or `HYPERVISOR_update_va_mapping(UVMF_MULTI)`.

4. **`X44-0113-01`** (`xen/arch/x86/mm.c:3093` — `_get_page_type`):
   - **Ratings:** `defect: high` | `trigger under Qubes defaults: low`
   - **Status:** Fixed upstream post-4.22.0 by `f78ced6adbae` (2026-10-29), absent from both `r43` and `r44`, and already tracked in `work/EXP-U68/covered-clean.md:89` and `work/EXP-U26/notes/02-pv-mmu-physdev.md:52`.
   - **Summary:** Calling `_put_page_type(page, 0, NULL)` on `iommu_legacy_map`/`iommu_legacy_unmap` error while `PGT_validated` is clear unconditionally hits `BUG_ON` at `mm.c:2814-2815` for non-dying PV domains with `need_iommu_pt_sync(d)`, and leaves the new type in `type_info` (rather than restoring the prior type) even when `d->is_dying` or after `f78ced6adbae`.

## Scope Reachability Note Check (`scope.tsv`)
- `scope.tsv` marks `xen/arch/x86/mm.c` as class `G` with note: *"memory ops: XENMEM_* and MMU hypercalls, p2m, page references and HAP for every qube; XENMEM_access_op only from the stub domain on its target; altp2m, PoD and nested p2m are off unless configured"*.
- Class `G` is confirmed. One refinement for this chunk: `HYPERVISOR_mmu_update` (`hypercall-defs.c:232`) is PV64-only (reachable by every PV64 stub domain for self, target HVM, and `DOMID_IO`, not by HVM/PVH AppVMs), whereas `HYPERVISOR_mmuext_op` (`hypercall-defs.c:263`) is wired into PV64, HVM64, and HVM32 (`compat_mmuext_op`), though HVM/PVH self-calls fail `!is_pv_domain(pg_owner)` at `mm.c:3498`.

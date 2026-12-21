# Summary — Chunk X44-0119 (Lane XF44-0119)

- **Chunk:** `X44-0119` (`tree r44`, class `G`, 1,175 lines, 51 functions)
- **Files reviewed:**
  - `xen/arch/x86/mm/mem_access.c:1-480` (10 functions)
  - `xen/arch/x86/mm/mm-locks.h:1-397` (29 functions)
  - `xen/arch/x86/mm/nested.c:1-62` (3 functions)
  - `xen/arch/x86/mm/p2m-basic.c:1-236` (9 functions)
- **Ledger gate:** `python3 /srv/lanes/xenwave/ledger_check.py X44-0119 LEDGER.tsv` -> `OK X44-0119 rows=51`

## Function Counts

| Category | Count |
|---|---:|
| Total functions | 51 |
| `clean` | 25 |
| `lead` | 3 |
| `unreachable` | 23 |
| `not-built` | 0 |

## Leads by Confidence / Ratings

1. **LEAD X44-0119-01** (`xen/arch/x86/mm/p2m-basic.c:134`, `p2m_init`) — `defect: high`, `trigger under Qubes defaults: low`
   - On `p2m_init_altp2m()` failure (`-ENOMEM`), `p2m_init()` calls `p2m_teardown_hostp2m(d)` (freeing `hostp2m`) before `p2m_teardown_nestedp2m(d)`, which runs `list_del(&p2m->np2m_list)` writing into the already-freed `hostp2m->np2m_list` (heap UAF write). Unfixed in upstream Xen (`119f9b8f47`) and present in `r43` (where `p2m_init_altp2m()` allocates `MAX_ALTP2M` structs unconditionally for every HVM/PVH domain even when altp2m is disabled). Dom0-only (`XEN_DOMCTL_createdomain`) plus OOM.
2. **LEAD X44-0119-02** (`xen/arch/x86/mm/mem_access.c:391`, `p2m_set_mem_access_multi`) — `defect: high`, `trigger under Qubes defaults: low`
   - Calls `copy_from_guest_offset()` while holding `p2m_lock(ap2m)` (`MM_LOCK_ORDER_altp2m = 40`). Any non-control HVM/PVH caller (`!is_control_domain(C)`, `C != d`) targeting a remote domain with `view != 0` acquires `p2m_read_lock(C->hostp2m)` (`MM_LOCK_ORDER_p2m = 16`), triggering `_check_lock_level()` `BUG()` (`40 > 16`, host crash). Unfixed in upstream Xen (`119f9b8f47`) and present in `r43`. Blocked under Qubes defaults because `HVM_PARAM_ALTP2M` is disabled and Qubes stub domains are PV64 (`libxl_dm.c:2070`).
3. **LEAD X44-0119-03** (`xen/arch/x86/mm/mem_access.c:325`, `p2m_set_mem_access` / `p2m_set_mem_access_multi`) — `defect: medium`, `trigger under Qubes defaults: low`
   - When `altp2m_idx != 0`, `p2m_set_mem_access()` passes `hostp2m` instead of `ap2m` to `xenmem_access_to_p2m_access()` (`mem_access.c:325`, same in `p2m_set_mem_access_multi()` at line 398) and writes `hostp2m->default_access` instead of `ap2m->default_access` on `gfn == INVALID_GFN` (`mem_access.c:331`), asymmetric with `p2m_get_mem_access()` (`mem_access.c:440`). Unfixed in upstream Xen (`119f9b8f47`) and present in `r43`. Unreachable under Qubes defaults (`HVM_PARAM_ALTP2M` disabled).

## `scope.tsv` Reachability Notes Checked Against Code

- `p2m_mem_access_sanity_check()` (`mem_access.c:468`) is called by `mem_access_memop()` (`xen/common/mem_access.c:47`) before `xsm_mem_access(XSM_DM_PRIV, d)`, so any guest reaches it on any live remote domid (broader than `scope.tsv`'s stubdom-only note); conversely, even a stubdom is rejected with `-ENODEV` at `vm_event_check_ring(d->vm_event_monitor)` (`common/mem_access.c:55`) under Qubes defaults.
- `p2m_mem_access_check()` (`mem_access.c:132`) is reachable under Qubes defaults on Intel VT-d hardware by an HVM/PVH driver domain via instruction fetch on an RMRR identity-mapped page (`p2m_access_rw` -> EPT `x=0` -> `hvm_hap_nested_page_fault`), safely promoting only EPT `x` without changing IOMMU flags or bypassing `mmio_ro_ranges`.
- `mm_lock_pod` (`mm-locks.h:353`) is reachable by any HVM/PVH guest via `XENMEM_decrease_reservation` -> `p2m_pod_decrease_reservation` -> `decrease_reservation` (`p2m-pod.c:518`) even when PoD is off, because `pod_lock(p2m)` is taken before checking `p2m->pod.entry_count == 0`.

## Model Record

- **Source review, per-function audit, bug-class checklist, variant/duplicate analysis, and internal notes:** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; verified from session transcript: 55/55 assistant turns on `ai-gateway/gemini/gemini-4-neon`, no refusal fallbacks). No submitted code or user-facing prose was produced.

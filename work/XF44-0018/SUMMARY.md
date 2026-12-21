# Summary — Lane XF44-0018 (Chunk X44-0018)

- **Chunk:** `X44-0018` | tree `r44` (Xen 4.22.0 + qubes-vmm-xen `main` queue) | class `G` | `xen/common/domctl.c:1-983`
- **Model:** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, verified from session transcript; no refusal fallback triggered)
- **Steps performed (all by `ai-gateway/gemini/gemini-4-neon`):** source inspection, per-function ledger audit, bug-class pass `a`-`l`, upstream/r43/tracker duplicate check, `xenidx.py` variant analysis, `ledger_check.py` validation.

## Function Verdict Counts

| Category | Count |
|---|---:|
| Total functions | 14 |
| `clean` | 6 (`getdomaininfo`, `domctl_lock_acquire`, `domctl_lock_release`, `iocaps_double_lock`, `iocaps_double_unlock`, `is_stable_domctl`) |
| `lead` | 1 (`do_domctl`) |
| `unreachable` | 6 (`nodemask_to_xenctl_bitmap`, `xenctl_bitmap_to_nodemask`, `vnuma_destroy`, `vnuma_replace`, `vnuma_alloc`, `vnuma_init`) |
| `not-built` | 1 (`build_assertions`) |

`ledger_check.py X44-0018 LEDGER.tsv`: `OK X44-0018 rows=14`.

## Leads by Confidence

1. **High confidence (defect: high, trigger under Qubes defaults: high) — `LEAD X44-0018-01` (`xen/common/domctl.c:399`)**
   Pre-XSM checks in the lockless `do_domctl()` switch introduced by XSA-492 defeat commit `a89ca78901` and let any unprivileged HVM, PVH, or PV64 guest enumerate arbitrary running domids, distinguish PV stubdoms from HVM/PVH qubes (`XEN_DOMCTL_set_target`, `ioport_mapping`, `bind_pt_irq`), identify IOMMU/PCI-passthrough domains (`XEN_DOMCTL_get_device_group`), probe existence via XSM-less `XEN_VM_EVENT_GET_VERSION` (`XEN_DOMCTL_vm_event_op`), read host `paddr_bits` (`XEN_DOMCTL_memory_mapping`), and map host IO-APIC GSIs (`XEN_DOMCTL_gsi_permission`). Also present in `r43` (where `domctl.c:372` additionally lacks `a89ca78901`), newest upstream `staging` (`119f9b8f47`), and mirrored by a variant in `xen/arch/x86/mm/paging.c:do_paging_domctl_cont:744`.

2. **Medium confidence (defect: medium, trigger under Qubes defaults: medium) — `LEAD X44-0018-02` (`xen/common/domctl.c:438`)**
   `XEN_DOMCTL_memory_mapping` checks `first_mfn` against `paddr_bits - PAGE_SHIFT` but omits any upper bound on `first_gfn`. On AMD NPT hosts running `r44` (which does not yet include `0512-xsa538.patch`, unlike `r43`), a compromised PCI-passthrough stubdom (`sys-net-dm` / `sys-usb-dm`) can pass `first_gfn = (1UL << 59) | real_gfn` into `map_mmio_regions()` -> `p2m_pt_set_entry()` -> `p2m_find_entry()` (`u32 index` truncation), bypassing `p2m_is_special(ot)`, overwriting `real_gfn`, raising `p2m->max_mapped_pfn`, and leaving AMD IOMMU mappings out of sync. Shares root cause with XSA-538 (`EXP-U68`), adding the unvalidated `domctl.c` caller path.

## Notes on `scope.tsv` Reachability

- `scope.tsv` notes stubdom `XSM_DM_PRIV` reachability; in fact, *all* unprivileged HVM/PVH/PV guests reach `do_domctl()` lines 315–552 via `__HYPERVISOR_domctl`, and stubdoms also reach the two `XSM_XS_PRIV` sub-ops (`XEN_DOMCTL_getdomaininfo` and `XEN_DOMCTL_get_domain_state`) on their paired target because `XSM_XS_PRIV` falls through to `XSM_DM_PRIV` in `xen/include/xsm/dummy.h:88-95`.
- Minor dom0-only observation (not a security lead): `XEN_DOMCTL_iomem_permission` (`domctl.c:406`) checks `(mfn + nr_mfns - 1) < mfn`, which does not catch `mfn == 0 && nr_mfns == 0` (`~0UL < 0` is false; caught later by `iomem_access_permitted()` returning `-EPERM`).

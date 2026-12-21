# Summary — XF43-0012 (Chunk `X43-0012`, Tree `r43`)

## Counts

- Functions audited: 15 (`xen/common/domctl.c`: 14, `xen/common/guestcopy.c`: 1)
- `clean`: 5 (`getdomaininfo`, `domctl_lock_acquire`, `domctl_lock_release`, `iocaps_double_lock`, `iocaps_double_unlock`)
- `lead`: 1 (`do_domctl`, producing 2 leads)
- `unreachable`: 8 (`nodemask_to_xenctl_bitmap`, `xenctl_bitmap_to_nodemask`, `is_free_domid`, `vnuma_destroy`, `vnuma_replace`, `vnuma_alloc`, `vnuma_init`, `safe_copy_string_from_guest`)
- `not-built`: 1 (`build_assertions`)
- Gate check: `python3 /srv/lanes/xenwave/ledger_check.py X43-0012 LEDGER.tsv` -> `OK X43-0012 rows=15`

## Leads by Confidence

1. **High defect / Low trigger (dom0-only directly; indirect after 32,751 creations) — `X43-0012-01`** (`xen/common/domctl.c:662`, `do_domctl` / `XEN_DOMCTL_createdomain`):
   - Qubes patch `1011-Always-allocate-domid-sequentially-and-do-not-reuse-.patch` returns directly (`return -EINVAL;` at line 662, `return -ENOMEM;` at line 667, `return -EEXIST;` at line 672) while holding `domctl_lock` and `current->domain->hypercall_deadlock_mutex` (acquired at line 572), bypassing `domctl_lock_release()` at line 955 and permanently deadlocking all subsequent `domctl_lock`-acquiring hypercalls until hard power-off.
   - Duplicate of existing tracker Advisory 37 (`37-MEDIUM-xen-r43-domctl-lock-leak-pt-irq-bounds-and-boot-hardening.md`), `QubesOS/qubes-issues#11354`, and `QubesOS/qubes-vmm-xen#226`. Absent from `r44` (`qubes-vmm-xen` `main`), still present in `QubesOS/xen` `dev-qubes` commit `0bc9cd4722`.

2. **Medium defect / High trigger — `X43-0012-02`** (`xen/common/domctl.c:370`, `do_domctl` pre-XSM checks):
   - Any unprivileged guest (PVH AppVM, HVM qube, PV64 stub domain, or driver domain) under Qubes defaults can invoke `__HYPERVISOR_domctl` to enumerate all active `domid`s (`domctl.c:370-372`, `513-517`, `536-543`, `398`, `428`, `486`), classify foreign domains as PV (dom0 / PV64 stubdoms) vs HVM/PVH and detect `refcnt == 0` dying state (`XEN_DOMCTL_set_target` `domctl.c:513-524`), detect which foreign domains have IOMMU/PCI passthrough enabled (`XEN_DOMCTL_get_device_group` -> `iommu_do_domctl` `iommu.c:633-634`), and learn host `paddr_bits` (`XEN_DOMCTL_memory_mapping` `domctl.c:429`).
   - Overlaps `XF44-0018` (`X44-0018-01`) and `XF44-0161` on `r44`; `r43` additionally lacks upstream commit `a89ca78901` (`domctl.c:372`) and retains `XEN_DOMCTL_irq_permission` in `common/domctl.c:480-508`. The `set_target`, `vm_event_op(GET_VERSION)`, `iomem_permission`, `memory_mapping`, and `get_device_group` pre-XSM paths remain unfixed in `r44` and newest upstream (`dev-qubes`).

## Additional Notes

- `scope.tsv` accuracy:
  - `xen/common/guestcopy.c` (`class G`): inaccurate under Qubes x86 defaults; `guestcopy.o` is compiled (`xen/common/Makefile:17`), but `safe_copy_string_from_guest()` has zero compiled callers (`CONFIG_XSM` and `CONFIG_HAS_DEVICE_TREE` are both off).
  - `xen/common/domctl.c` (`class G`): incomplete — besides stubdom `XSM_DM_PRIV`/`XSM_XS_PRIV` sub-ops, every unprivileged guest reaches `do_domctl()` pre-XSM checks and `XEN_DOMCTL_vm_event_op(XEN_VM_EVENT_GET_VERSION)`.
- `XEN_DOMCTL_memory_mapping` AMD NPT GFN check (XSA-538): verified `0512-xsa538.patch` is applied in `r43` (`xen/arch/x86/mm/p2m-pt.c:597`), so `X44-0018-02` does not affect `r43`.
- Minor dom0-only observation (not a security lead): `XEN_DOMCTL_iomem_permission` (`domctl.c:398`) checks `(mfn + nr_mfns - 1) < mfn`, which does not catch `mfn == 0 && nr_mfns == 0` (`~0UL < 0` is false; caught downstream by `xsm_iomem_permission` for guests and `iomem_access_permitted` -> `-EPERM` for dom0).

## Models Used

- Source audit, bug-class checklist, variant/duplicate verification, and report writing (all assistant turns in session transcript): `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; no refusal fallbacks occurred).

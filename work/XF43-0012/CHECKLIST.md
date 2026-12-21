# Bug-Class Checklist — X43-0012 (`r43`)

Chunk: `X43-0012` | Tree: `r43` (`xen-4.19.6` + `qubes-vmm-xen` `release4.3` rel 9) | Files: `xen/common/domctl.c:1-983`, `xen/common/guestcopy.c:1-30`

## `scope.tsv` Reachability Check

- `xen/common/domctl.c` (`class G`): `scope.tsv` states *"the domctl subset a stub domain may use on its target (XSM_DM_PRIV)"*. Partially incomplete:
  - Stub domains (`XSM_DM_PRIV` / `XSM_XS_PRIV` falling through to `XSM_DM_PRIV` in `xen/include/xsm/dummy.h:88-96`) reach `getdomaininfo()` (`domctl.c:379-389`), `XEN_DOMCTL_memory_mapping` (`domctl.c:419-477`, including `iocaps_double_lock()`/`iocaps_double_unlock()`), and dispatch to `arch_do_domctl()` for `ioport_mapping`, `bind_pt_irq`, and `unbind_pt_irq` (`domctl.c:556-561`), plus `domctl_lock_acquire()`/`domctl_lock_release()` via `hvm_set_param(HVM_PARAM_IDENT_PT)` (`xen/arch/x86/hvm/hvm.c:4293,4303`).
  - In addition, **any unprivileged guest** (HVM, PVH, PV64 stub domain, or driver domain) reaches `do_domctl()` entry (`domctl.c:323-374`) and all pre-XSM checks in the lockless switch (`domctl.c:377-566`), including `XEN_DOMCTL_vm_event_op` with `XEN_VM_EVENT_GET_VERSION` (`domctl.c:535-543`), which succeeds (`ret = 0`, `copyback = true`) without any XSM check.
  - All functions reached only after `xsm_domctl(XSM_OTHER, d, op)` (`domctl.c:568` -> `XSM_PRIV` in `xen/include/xsm/dummy.h:171`) — `nodemask_to_xenctl_bitmap`, `xenctl_bitmap_to_nodemask`, `is_free_domid`, `vnuma_destroy`, `vnuma_replace`, `vnuma_alloc`, `vnuma_init` — are dom0-only under Qubes defaults (`CONFIG_XSM` unset).
- `xen/common/guestcopy.c` (`class G`): `scope.tsv` places it in class `G` as guest-memory copy helpers. This is inaccurate for Qubes x86 defaults: `xen/common/Makefile:17` compiles `guestcopy.o` unconditionally (`built=yes`), but its sole function `safe_copy_string_from_guest()` has **zero compiled callers** under Qubes `xen/.config` (its only callers in `r43` are `xen/xsm/flask/flask_op.c:179,250,483,756` requiring `CONFIG_XSM_FLASK`, and `xen/common/device_tree.c:379` requiring `CONFIG_HAS_DEVICE_TREE`, both disabled).

## Bug-Class Pass

### (a) Sizes, counts, and indices from a guest
- `xen/common/domctl.c:391-400` (`XEN_DOMCTL_iomem_permission`): checked `(mfn + nr_mfns - 1) < mfn` wrap test (`domctl.c:398`). When `mfn == 0 && nr_mfns == 0`, `mfn + nr_mfns - 1` underflows to `ULONG_MAX` (`~0UL`), which is not `< 0`, so it bypasses the `-EINVAL` check and proceeds to `xsm_iomem_permission(XSM_PRIV, d, 0, ULONG_MAX, allow)` (returns `-EPERM` for non-dom0; for dom0 `iomem_access_permitted(dom0, 0, ULONG_MAX)` at `domctl.c:407` returns false -> `-EPERM`). Dom0-only input-validation edge case; no guest security impact.
- `xen/common/domctl.c:419-435` (`XEN_DOMCTL_memory_mapping`): checked `mfn_end = mfn + nr_mfns - 1`, `mfn_end < mfn`, `((mfn | mfn_end) >> (paddr_bits - PAGE_SHIFT))` (catches `mfn == 0 && nr_mfns == 0` because `mfn_end == ULONG_MAX`), and `(gfn + nr_mfns - 1) < gfn`. Also checked callee GFN upper bounds in `r43`: `ept_set_entry()` (`xen/arch/x86/mm/p2m-ept.c:821`) checks `((u64)gfn >> ((ept->wl + 1) * EPT_TABLE_ORDER))` and `p2m_pt_set_entry()` (`xen/arch/x86/mm/p2m-pt.c:597`, added by `0512-xsa538.patch` in `r43`) checks `gfn >> (L4_PAGETABLE_SHIFT + PAGETABLE_ORDER - PAGE_SHIFT)`; `ept_get_entry()` (`p2m-ept.c:1026`) and `p2m_pt_get_entry()` (`p2m-pt.c:795`) short-circuit `gfn > p2m->max_mapped_pfn`.
- `xen/common/domctl.c:480-489` (`XEN_DOMCTL_irq_permission`): checked `pirq >= current->domain->nr_pirqs` (`unsigned int`, no sign/overflow issue).
- `xen/common/domctl.c:188-225` (`vnuma_alloc`, dom0-only): checked `nr_vnodes == 0`, `nr_vnodes > (PAGE_SIZE / sizeof(*vnuma->vdistance) / nr_vnodes)` (no div-by-zero; caps `nr_vnodes <= 32` so `nr_vnodes * nr_vnodes <= 1024`), and `nr_ranges > (PAGE_SIZE / sizeof(*vnuma->vmemrange))`.
- `xen/common/domctl.c:230-292` (`vnuma_init`, dom0-only): checked `uinfo->nr_vcpus != d->max_vcpus || uinfo->pad != 0` (`239`), `vcpu_to_vnode[i] >= nr_vnodes` (`262`), `pnode >= MAX_NUMNODES` (`273`), and `vmemrange[i].flags != 0` (`284`).
- `xen/common/domctl.c:591, 778, 827` (`setvcpucontext`, `getvcpucontext`, `getvcpuinfo`, dom0-only): checked `vcpu >= d->max_vcpus` (`unsigned int`) and NULL `d->vcpu[vcpu]`.
- `xen/common/domctl.c:848-856` (`max_mem`, dom0-only): checked shift `max_memkb >> (PAGE_SHIFT - 10)` and `min(new_max, (uint64_t)(typeof(d->max_pages))-1)`.
- `xen/common/guestcopy.c:9-30` (`safe_copy_string_from_guest`, no compiled callers): checked `size > max_size` (`14`) and `size + 1` (`18`); if a caller ever passed `max_size == SIZE_MAX`, `size + 1` would wrap to `0`, though all in-tree callers pass `PAGE_SIZE` and none are built.
- Leads produced: none (wrap-check pre-XSM ordering covered under class (k) in `X43-0012-02`).

### (b) Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- `xen/common/domctl.c:370` (`rcu_lock_domain_by_id(op->domain)`): traced `domid_to_domain()` (`xen/common/domain.c:912-925`), which indexes `domain_hash[DOMAIN_HASH(dom)]` using modular hash `dom % DOMAIN_HASH_SIZE` (always within `[0, DOMAIN_HASH_SIZE)`).
- `xen/common/domctl.c:486-489` (`XEN_DOMCTL_irq_permission`, pre-XSM): `pirq` is checked against `current->domain->nr_pirqs` without `array_index_nospec()`, then passed to `domain_pirq_to_irq()` -> `radix_tree_lookup_element()` (`xen/common/radix-tree.c:218-219`), which masks every slot index with `& RADIX_TREE_MAP_MASK` (`& 63`), preventing out-of-bounds speculative indexing of `node->slots[]`.
- `xen/common/domctl.c:591, 779, 831`: direct `d->vcpu[vcpu]` indexing is behind `xsm_domctl(XSM_PRIV)` (`domctl.c:568`), unreachable by untrusted guests.
- `xen/include/xsm/dummy.h:85, 90, 94`: verified `xsm_default_action` wraps `src == target`, `is_xenstore_domain(src)`, and `src->target == target` in `evaluate_nospec()`.
- Leads produced: none.

### (c) Double fetch, guest handle validation, and `__copy_*` usage
- `xen/common/domctl.c:330`: single `copy_from_guest(op, u_domctl, 1)` into local stack buffer `curop`, performing `guest_handle_okay()` check once. All subsequent sub-op dispatch operates on the private copy `op`.
- `xen/common/domctl.c:731` (`__copy_field_to_guest(u_domctl, op, cmd)`) and `domctl.c:961` (`__copy_to_guest(u_domctl, op, 1)`): both reuse `u_domctl`, already range-checked by `copy_from_guest()` at line 330.
- `xen/common/domctl.c:248, 252, 256, 270` (`vnuma_init`), `domctl.c:613, 615, 619` (`setvcpucontext`), `domctl.c:804, 806, 809` (`getvcpucontext`), `xen/common/guestcopy.c:22` (`safe_copy_string_from_guest`): all use checked `copy_from_guest` / `copy_from_guest_offset` / `copy_to_guest` (and are dom0-only or have no compiled callers).
- Leads produced: none.

### (d) Locking, lock ordering, RCU, teardown races, and use-after-free
- `xen/common/domctl.c:572, 655-687, 955` (`do_domctl`, `XEN_DOMCTL_createdomain` — Qubes patch `1011`): checked all exit paths after `domctl_lock_acquire()` at line 572. Lines `662`, `667`, and `672` execute direct `return -EINVAL;`, `return -ENOMEM;`, and `return -EEXIST;` bypassing `domctl_lock_release()` at line 955, permanently leaking both `domctl_lock` and `current->domain->hypercall_deadlock_mutex`. -> **LEAD `X43-0012-01`**.
- `xen/common/domctl.c:129-154` (`domctl_lock_acquire` / `domctl_lock_release`): checked fixed acquisition order (`hypercall_deadlock_mutex` then `domctl_lock`), non-blocking `spin_trylock`, rollback on second trylock failure (`146`), and reverse unlock order (`152-153`). All three caller pairs (`domctl.c:572/955`, `hvm.c:4293/4303`, `paging.c:769/773`) checked.
- `xen/common/domctl.c:294-321` (`iocaps_double_lock` / `iocaps_double_unlock`): checked total lock order by immutable ascending `domain_id`, single lock when `d == currd`, and matching `write` argument across all five caller pairs (`domctl.c:405/415, 444/475, 497/506`; `arch/x86/domctl.c:236/245, 635/701`).
- `xen/common/domctl.c:169-179` (`vnuma_replace`): checked `write_lock(&d->vnuma_rwlock)` before pointer swap and `vnuma_destroy(old)` against all readers in `xen/common/memory.c:1047,1721,1768` and `xen/common/numa.c:733`.
- `xen/common/domctl.c:419-477` (`XEN_DOMCTL_memory_mapping`, lockless w.r.t. `domctl_lock`, no `d->is_dying` check): traced teardown race with `domain_relinquish_resources()` (`xen/arch/x86/domain.c:2416-2466`), `iommu_free_pgtables()` (`xen/drivers/passthrough/x86/iommu.c:593-619`), `hap_teardown()` (`xen/arch/x86/mm/hap/hap.c:569-631`), `p2m_teardown()` (`p2m-basic.c:148-194`), and `rangeset_domain_destroy()` (`domain.c:506`). Verified safe: `p2m_lock` serializes against `p2m_teardown`, `hap_alloc` refuses `d->is_dying`, `hap_free` frees directly on `d->is_dying`, Intel/AMD IOMMU map handlers check `d->is_dying` under `mapping_lock`, `root_pg` and `d->iomem_caps` stay valid until `complete_domain_destroy()` after RCU grace period.
- `xen/common/domctl.c:489` (`XEN_DOMCTL_irq_permission`): traced `domain_pirq_to_irq(current->domain, pirq)` called without `current->domain->event_lock`; RCU read lock is held from line 370 (`rcu_lock_domain_by_id`), radix-tree nodes are freed via `call_rcu` (`radix-tree.c:75`), and `struct pirq` is freed via `free_pirq_struct()` -> `call_rcu` (`xen/common/domain.c:2127-2132`).
- `xen/common/domctl.c:65-127, 379-389` (`getdomaininfo` without `domctl_lock`): RCU read lock protects `d`, `d->vcpu`, and `d->shared_info` until `complete_domain_destroy()`; `vcpu_runstate_get()` takes `vcpu_schedule_lock_irqsave()`.
- Leads produced: `X43-0012-01`.

### (e) Reference counts
- `xen/common/domctl.c:336-374, 574-575, 674-686, 958-959`: checked `rcu_lock_domain_by_id(op->domain)` pairing with `rcu_unlock_domain(d)` across every command and exit path, including `d == NULL` (`createdomain`, `test_assign_device`/`vm_event_op` with `DOMID_INVALID`, `domain_create` error/success resetting `d = NULL`) and `d == dom_io` (`assign_device`/`deassign_device` with `DOMID_IO`, excluded by `d != dom_io`).
- `xen/common/domctl.c:513-532` (`XEN_DOMCTL_set_target`): checked `get_domain_by_id()` paired with `if ( ret ) put_domain(e);` on all error paths (`d == e`, `!is_hvm_domain(e)`, `xsm_set_target` failure, and `cmpxchgptr` contention when `d->target != NULL`).
- `xen/common/domctl.c:51-63` (`is_free_domid`): checked `rcu_lock_domain_by_id()` paired with `rcu_unlock_domain(d)` when non-NULL.
- Leads produced: none.

### (f) Error paths leaving state half-updated
- `xen/common/domctl.c:662, 667, 672` (`XEN_DOMCTL_createdomain` — Qubes patch `1011`): leaves `domctl_lock` and `hypercall_deadlock_mutex` permanently held on all three error returns. -> **LEAD `X43-0012-01`**.
- `xen/common/domctl.c:217-222` (`vnuma_alloc`) and `domctl.c:289-291` (`vnuma_init`): all four sub-arrays assigned before NULL check and freed cleanly via `vnuma_destroy()`.
- `xen/common/domctl.c:690-718` (`max_vcpus`): unpauses domain via `maxvcpu_out` on partial `vcpu_create` failure.
- `xen/common/domctl.c:456, 468` (`memory_mapping`): partial progress returns positive `ret` per documented ABI (`xen/include/public/domctl.h:613-620`).
- `xen/common/guestcopy.c:22-26`: frees `tmp` on `copy_from_guest` error.
- Leads produced: `X43-0012-01`.

### (g) Hypercall continuations and preemption
- `xen/common/domctl.c:456, 468` (`XEN_DOMCTL_memory_mapping`, stubdom-reachable): `map_mmio_regions()` and `unmap_mmio_regions()` (`xen/arch/x86/mm/p2m.c:1684-1754`) bound each invocation to `MAP_MMIO_MAX_ITER = 64` iterations and return positive count to caller without creating a hypercall continuation.
- `xen/common/domctl.c:65-127` (`getdomaininfo`, stubdom-reachable): `for_each_vcpu(d, v)` bounded by `d->max_vcpus` (`<= HVM_MAX_VCPUS = 128` on x86).
- `xen/common/domctl.c:576, 598, 630, 732, 742, 946`: all `hypercall_create_continuation(__HYPERVISOR_domctl, "h", u_domctl)` paths sit behind `xsm_domctl(XSM_PRIV)` (dom0-only), release `rcu_unlock_domain(d)` (at `575` or `959`) and `domctl_lock_release()` (at `955`), and `soft_reset` (`730-735`) advances `op->cmd` to `XEN_DOMCTL_soft_reset_cont` via `__copy_field_to_guest` before creating the continuation.
- Leads produced: none.

### (h) `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- `xen/common/domctl.c:120` (`getdomaininfo`): `BUG_ON(SHARED_M2P(info->shared_info_frame))` — reachable by stubdom on its HVM target `d`. Traced `mfn_to_gfn(d, _mfn(virt_to_mfn(d->shared_info)))` (`p2m.h:572-578`), `set_gpfn_from_mfn` (`x86_64/mm.c:1357-1377`), and `xenmem_add_to_physmap_one(XENMAPSPACE_shared_info)` (`p2m.c:2003-2104`): `CONFIG_MEM_SHARING` is disabled (`dom_cow` unused) and `p2m_set_entry` rejects GFNs above GAW (`SHARED_M2P_ENTRY = ~0UL - 1UL`), so `BUG_ON` cannot be triggered.
- `xen/common/domctl.c:385` (`XEN_DOMCTL_getdomaininfo`): `ASSERT(op->domain == op->u.getdomaininfo.domain)` — always holds because `rcu_lock_domain_by_id` does not translate `DOMID_SELF` (`xen/common/domain.c:912-956`).
- `xen/common/domctl.c:971-972` (`build_assertions`): compile-time `BUILD_BUG_ON` only.
- No `domain_crash()` or `panic()` calls in `domctl.c` or `guestcopy.c`.
- Leads produced: none.

### (i) Uninitialized data / padding copied to guest
- `xen/common/domctl.c:72` (`getdomaininfo`): `memset(info, 0, sizeof(*info))` zeroes the full output struct including `pad1` and trailing padding before writing fields.
- `xen/common/domctl.c:330, 961` (`do_domctl`): `op` (`curop`) is completely initialized from caller memory by `copy_from_guest(op, u_domctl, 1)` at line 330 before any `copyback` path copies `op` back at line 961 (`getdomaininfo`, `vm_event_op`, `createdomain`, `scheduler_op`, `getvcpucontext`, `getvcpuinfo`, `monitor_op`, `get_paging_mempool_size`).
- `xen/common/domctl.c:792` (`getvcpucontext`, dom0-only): uses `xzalloc(struct vcpu_guest_context)` before `arch_get_info_guest()` and `copy_to_guest()`.
- `xen/common/domctl.c:40` (`nodemask_to_xenctl_bitmap`, dom0-only): `bitmap_to_xenctl_bitmap()` writes `xen_bytes` and explicitly zero-fills remaining `guest_bytes`.
- Leads produced: none.

### (j) 32-bit compat translation; PV / HVM / PVH differences; other vCPUs
- `xen/include/hypercall-defs.c:199, 278`: `do_domctl` is called directly for PV64, HVM64, HVM32, and PVH (`struct xen_domctl` uses fixed-width `uint64_aligned_t` and `XEN_GUEST_HANDLE_64` fields, verified by `build_assertions` lines `971-972`; `CONFIG_PV32` is off in Qubes).
- `xen/common/domctl.c:603-620, 787-810`: `setvcpucontext` / `getvcpucontext` branch on `is_pv_32bit_domain(d)` under `CONFIG_COMPAT` (dom0-only).
- `xen/common/domctl.c:521-522` (`XEN_DOMCTL_set_target`): checks `!is_hvm_domain(e)` (PV vs HVM/PVH) before `xsm_set_target()`, creating a PV-vs-HVM/PVH classification oracle accessible to all guest modes. -> **LEAD `X43-0012-02`**.
- `xen/common/domctl.c:118-119` (`getdomaininfo`): for HVM targets (`paging_mode_translate(d)` true), `mfn_to_gfn()` returns GFN rather than host MFN; under Qubes defaults stubdom targets are always HVM (`XEN_DOMCTL_set_target` enforces `is_hvm_domain(e)`).
- Leads produced: `X43-0012-02`.

### (k) XSM checks (unprivileged guest, stub domain, driver domain)
- Verified every XSM call site in `xen/common/domctl.c` against `xen/include/xsm/dummy.h` (`CONFIG_XSM` unset under Qubes defaults):
  - `domctl.c:370-372`: `rcu_lock_domain_by_id(op->domain)` returns `-ESRCH` when `d == NULL` ahead of all XSM checks (`r43` lacks upstream commit `a89ca78901`). -> **LEAD `X43-0012-02`**.
  - `domctl.c:379-389` (`getdomaininfo`): `xsm_getdomaininfo(XSM_XS_PRIV, d)` -> allows stubdom on its target (`XSM_DM_PRIV`) and dom0.
  - `domctl.c:391-417` (`iomem_permission`): wrap check (`398`, `-EINVAL`) runs before `xsm_iomem_permission(XSM_PRIV)` (`401`); access gated by `XSM_PRIV` (dom0 only). -> **LEAD `X43-0012-02`**.
  - `domctl.c:419-477` (`memory_mapping`): wrap and `paddr_bits` checks (`428-431`, `-EINVAL`) run before `xsm_iomem_mapping(XSM_DM_PRIV)` (`433`); mapping itself requires both `XSM_DM_PRIV` and `iomem_access_permitted` on both `current->domain` and `d` under `iocaps_double_lock(d, false)`. -> **LEAD `X43-0012-02`** (pre-XSM `paddr_bits` and existence leak).
  - `domctl.c:480-509` (`irq_permission`): `pirq >= current->domain->nr_pirqs` (`486`, `-EINVAL`) and `domain_pirq_to_irq()` (`489`) run before `xsm_irq_permission(XSM_PRIV)` (`493`); access gated by `XSM_PRIV` (dom0 only). -> **LEAD `X43-0012-02`**.
  - `domctl.c:511-533` (`set_target`): `get_domain_by_id(target)` (`513`, `-ESRCH`), `d == e` (`519`, `-EINVAL`), and `!is_hvm_domain(e)` (`521`, `-EOPNOTSUPP`) all run before `xsm_set_target(XSM_PRIV, d, e)` (`524`). -> **LEAD `X43-0012-02`**.
  - `domctl.c:535-550` (`vm_event_op`): `XEN_VM_EVENT_GET_VERSION` (`536-543`) has no XSM check, returning `0` when `op->domain` exists vs `-ESRCH` (or `-EPERM` in `r44`) when absent. Other sub-ops fall through to `xsm_domctl(XSM_PRIV)`. -> **LEAD `X43-0012-02`**.
  - `domctl.c:552-554` (`get_device_group`): dispatches to `iommu_do_domctl()` (`xen/drivers/passthrough/iommu.c:633-634`), which checks `is_iommu_enabled(d)` (`-EOPNOTSUPP`) before `xsm_get_device_group(XSM_PRIV)` (`xen/drivers/passthrough/pci.c:1713`). -> **LEAD `X43-0012-02`**.
  - `domctl.c:556-561` (`ioport_permission`, `ioport_mapping`, `bind_pt_irq`, `unbind_pt_irq`): dispatches to `arch_do_domctl()` before `xsm_domctl()`, where `arch/x86/domctl.c:229,539,577,622` perform bounds and `!is_hvm_domain(d)` checks (`-EINVAL`) before their `xsm_*` checks. -> **LEAD `X43-0012-02`**.
  - `domctl.c:568-570`: all remaining domctl sub-ops are gated by `xsm_domctl(XSM_OTHER, d, op)` -> `XSM_PRIV` (`is_control_domain`, dom0 only).
- Leads produced: `X43-0012-02`.

### (l) Chunk's own XSA history (`xen/common/domctl.c`)
Checked all 12 XSAs recorded in `xsa-history.tsv` for `xen/common/domctl.c` (`xen/common/guestcopy.c` has none):
- `XSA-9` (`8e66050e32`, `domain_create` error return): `domctl.c:674-680` checks `IS_ERR(d)` and resets `d = NULL`; complete.
- `XSA-45` (`4939f9a6de`, preemptible `vcpu_reset`): `domctl.c:596-600` handles `-ERESTART`; complete.
- `XSA-46` (`545607eb3c`, guest IRQ handling): `domctl.c:486-507` checks `nr_pirqs`, `xsm_irq_permission`, and `irq_access_permitted` under `iocaps_double_lock`; complete.
- `XSA-77` (`53f808a388`, pause domain / vNUMA `PAGE_SIZE` cap): `domctl.c:199-202, 625-627, 699-716, 795-800, 871-873, 897-900`; complete.
- `XSA-125` (`b10bca0483`, cap `memory_mapping` work): x86 `map_mmio_regions`/`unmap_mmio_regions` cap at `MAP_MMIO_MAX_ITER = 64` (`p2m.c:1684-1754`); complete.
- `XSA-127` (`131a0ea637`, forbid self-pause): checked at `domctl.c:590, 640, 649, 694, 722, 780, 867, 893` and `domain_kill` (`domain.c:1012`); complete.
- `XSA-217` (`e42c68e8b5`, restrict `set_target` to HVM): added `else if ( !is_hvm_domain(e) ) ret = -EOPNOTSUPP;` at `domctl.c:521-522` **ahead of** `xsm_set_target()` (`524`), directly contributing to the pre-XSM PV-vs-HVM type oracle when `XSA-492` moved `set_target` ahead of `xsm_domctl()`. -> **LEAD `X43-0012-02`**.
- `XSA-302` (`319f9a0ba9`, PCI quarantine `DOMID_IO`): `domctl.c:344-352, 574, 958` handles `d = dom_io` cleanly without mis-unlocking RCU; complete.
- `XSA-344` (`2785b2a9e0`, `soft_reset` preemption): `domctl.c:727-736` handles `-ERESTART` with `XEN_DOMCTL_soft_reset_cont`; complete.
- `XSA-409` (`22b20bd98c`, paging mempool hypercalls): `domctl.c:936-948` handles `get/set_paging_mempool_size` with `-ERESTART`; complete.
- `XSA-492` (`4a93d1fb4f`, lockless domctl subset): moved `getdomaininfo`, `iomem_permission`, `memory_mapping`, `irq_permission`, `set_target`, `get_device_group`, `ioport_*`, and `*_pt_irq` ahead of `xsm_domctl()` and `domctl_lock_acquire()`. While this prevents stubdom `domctl_lock` contention, it exposed pre-XSM checks in those cases to all unprivileged guests (and later upstream hardening commit `a89ca78901` masked only line 372, missing these sub-ops). -> **LEAD `X43-0012-02`**.
- `XSA-502` (`2afa6fea9d`, vNUMA teardown race): `vnuma_replace()` (`domctl.c:169-179`) serializes pointer swap under `write_lock(&d->vnuma_rwlock)` before `vnuma_destroy(old)`; complete.
- Leads produced: `X43-0012-02`.

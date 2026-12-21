# Bug-Class Checklist — Chunk X44-0018 (`xen/common/domctl.c:1-983`, tree `r44`)

## Scope and Reachability Note Verification (`scope.tsv`)

`scope.tsv` lists `xen/common/domctl.c` as class `G` with the note:
> hypercall entry and dispatch, vcpu_op, sched_op, physdev_op, xen_version, multicall, the domctl subset a stub domain may use on its target (XSM_DM_PRIV), and the guest-memory copy helpers

Checking against the `r44` code:
- **Correction / nuance 1 (all unprivileged guests reach `do_domctl()` before XSM):** In `xen/include/hypercall-defs.c:278`, `__HYPERVISOR_domctl` is installed in every x86 hypercall table (`pv32`, `pv64`, `hvm32`, `hvm64`) and `hvm_hypercall()` / `_pv_hypercall()` do not filter `domctl` by privilege. Consequently, *any* unprivileged HVM, PVH, PV64 stubdom, or driver domain reaches `do_domctl()` lines 315–552 (including `copy_from_guest()`, `is_stable_domctl()`, domain lookup at lines 329–374, and the entire lockless pre-`xsm_domctl()` switch at lines 377–548, which executes input/domain checks before per-sub-op XSM checks in several sub-ops, and calls `vm_event_domctl(XEN_VM_EVENT_GET_VERSION)` with no XSM check at all).
- **Correction / nuance 2 (stubdom reaches two `XSM_XS_PRIV` sub-ops in addition to `XSM_DM_PRIV`):** Under `# CONFIG_XSM is not set` (Qubes default), `xsm_default_action()` in `xen/include/xsm/dummy.h:88-95` lets `XSM_XS_PRIV` fall through to `XSM_DM_PRIV` (`target && evaluate_nospec(src->target == target)`). Therefore a device-model stub domain can invoke `XEN_DOMCTL_getdomaininfo` (line 379) and `XEN_DOMCTL_get_domain_state` (line 391) on its paired HVM target `d`, in addition to `XEN_DOMCTL_memory_mapping` (line 427) and the `arch_do_domctl()` `XSM_DM_PRIV` ops (`ioport_mapping`, `bind_pt_irq`, `unbind_pt_irq`).
- All remaining functions (`nodemask_to_xenctl_bitmap`, `xenctl_bitmap_to_nodemask`, `vnuma_destroy`, `vnuma_replace`, `vnuma_alloc`, `vnuma_init`) and all sub-ops after line 550 (`xsm_domctl(XSM_PRIV, d, op)`) are unreachable by guests under Qubes defaults (dom0/control-domain only or domain teardown). `build_assertions()` (lines 967–973) is not emitted in the release binary (`built=no`).

---

## Class-by-Class Audit (`a` through `l`)

### a. Sizes, counts, and indices from a guest (overflow, truncation, signedness, off-by-one, missing upper bound)
- Checked `XEN_DOMCTL_iomem_permission` (`domctl.c:399-425`):
  - Wrap check at line 406: `if ( (mfn + nr_mfns - 1) < mfn )`. When `mfn == 0 && nr_mfns == 0`, `mfn + nr_mfns - 1` underflows to `~0UL`, and `~0UL < 0` is false, bypassing the wrap check (dom0-only after `xsm_iomem_permission(XSM_PRIV)` at line 409, and `iomem_access_permitted(dom0, 0, ~0UL)` fails with `-EPERM` because dom0's `iomem_caps` does not cover `[0, ~0UL]`, so no guest security impact; clear dom0-only validation oversight).
- Checked `XEN_DOMCTL_memory_mapping` (`domctl.c:427-488`):
  - `mfn_end = mfn + nr_mfns - 1`. Line 436 checks `mfn_end < mfn` and line 437 checks `((mfn | mfn_end) >> (paddr_bits - PAGE_SHIFT))`, which together reject `nr_mfns == 0` (even for `mfn == 0`, since `~0UL >> (paddr_bits - 12) != 0`), wraparound, and MFNs exceeding `paddr_bits`.
  - Line 438 checks `(gfn + nr_mfns - 1) < gfn`, which rejects GFN wraparound, **but imposes no upper bound on `first_gfn` / `gfn + nr_mfns - 1`** against guest physical address width (`hap_paddr_bits - PAGE_SHIFT` or the 4-level P2M limit `1UL << 36`).
  - On AMD NPT hosts, `r44` does not include XSA-538 (`0512-xsa538.patch` is in `r43` only, not `r44` or `staging`), so passing `first_gfn = (1UL << 59) | real_gfn` from a compromised PCI-passthrough stubdom (which holds `XSM_DM_PRIV` and PCI BAR `iomem_caps` via `libxl_pci.c:1362`) reaches `map_mmio_regions()` -> `set_typed_p2m_entry()` -> `p2m_pt_set_entry()` -> `p2m_find_entry()`, where `u32 index = *gfn_remainder >> 27` truncates bit 32, aliases onto `real_gfn`, bypasses `p2m_is_special(ot)` because `p2m_pt_get_entry()` returned `p2m_mmio_dm` for `gfn > p2m->max_mapped_pfn`, raises `p2m->max_mapped_pfn` to `(1UL << 59) | real_gfn`, and leaves AMD IOMMU entries out of sync (since `amd/iommu_init.c:1474` disables HAP PT sharing and `iommu_pde_from_dfn()` ignores `dfn >> (9 * level)`).
  - Produced lead: **LEAD X44-0018-02**.
- Checked `vnuma_alloc()` (`domctl.c:186-189`) and `vnuma_init()` (`domctl.c:224-273`):
  - `nr_vnodes == 0`, `nr_vnodes > (PAGE_SIZE / sizeof(*vnuma->vdistance) / nr_vnodes)` (division avoids `nr_vnodes * nr_vnodes` multiplication overflow), and `nr_ranges > (PAGE_SIZE / sizeof(*vnuma->vmemrange))` bound all allocations to `<= PAGE_SIZE`. `vcpu_to_vnode[i] >= nr_vnodes` and `pnode >= MAX_NUMNODES` are checked. Dom0-only (`XSM_PRIV`).
- Checked `XEN_DOMCTL_getvcpuinfo` (`domctl.c:558`), `XEN_DOMCTL_setvcpucontext` (`domctl.c:610`), `XEN_DOMCTL_getvcpucontext` (`domctl.c:794`), `XEN_DOMCTL_max_vcpus` (`domctl.c:705`), `XEN_DOMCTL_max_mem` (`domctl.c:839-847`), `XEN_DOMCTL_set_llc_colors` (`domctl.c:942`):
  - All gated by `xsm_domctl(XSM_PRIV)` at line 550 (dom0-only). Bounds against `d->max_vcpus` and `typeof(d->max_pages)` are present.
- Checked `getdomaininfo()` (`domctl.c:54-114`):
  - `d->shutdown_code << XEN_DOMINF_shutdownshift`: `d->shutdown_code` is `(u8)reason` when `d->is_shut_down` is true; while alive, `d->shutdown_code == SHUTDOWN_CODE_INVALID (~0u)`, so `~0u << 16` sets bits 31..16 (all within the shutdown code field and unused high bits, never overlapping bits 0..8 `XEN_DOMINF_*`; `XEN_DOMINF_shutdown` bit 2 gates interpretation).

### b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all array indexing in `xen/common/domctl.c`:
  - `XEN_DOMCTL_getvcpuinfo` (`domctl.c:558`): uses `domain_vcpu(d, op->u.getvcpuinfo.vcpu)` which applies `array_index_nospec()`.
  - `XEN_DOMCTL_setvcpucontext` (`domctl.c:610`) and `XEN_DOMCTL_getvcpucontext` (`domctl.c:795`): index `d->vcpu[vcpu]` directly without `array_index_nospec()`, but both are behind `xsm_domctl(XSM_PRIV)` (dom0-only, trusted caller).
  - `vnuma_init()` (`domctl.c:248-272`): loops bounded by `d->max_vcpus`, `nr_vnodes`, `nr_vmemranges`, behind `xsm_domctl(XSM_PRIV)` (dom0-only).
  - `xsm_default_action()` (`xen/include/xsm/dummy.h:85-95`): uses `evaluate_nospec()` on `src == target`, `is_xenstore_domain(src)`, and `src->target == target`.
  - No guest-reachable speculative array-index bypass found in this chunk. Leads produced: none.

### c. Guest memory access: double fetch, private copies, `copy_from_guest` / `copy_to_guest` / `__copy_*`
- Checked `do_domctl()` entry (`domctl.c:322`) and exit (`domctl.c:961`):
  - `copy_from_guest(op, u_domctl, 1)` at line 322 validates `u_domctl` via `access_ok()` (on PV) / HVM linear walk and copies the entire 144-byte `struct xen_domctl` into stack local `curop` once. No subsequent reads from `u_domctl` occur in `domctl.c`, preventing double-fetch bugs.
  - `__copy_to_guest(u_domctl, op, 1)` at line 961 and `__copy_field_to_guest(u_domctl, op, cmd)` at line 747 operate on the exact `u_domctl` handle already validated by `copy_from_guest(op, u_domctl, 1)` at line 322.
- Checked `vnuma_init()` (`domctl.c:235-263`): copies `vdistance`, `vmemrange`, `vcpu_to_vnode`, and each `vnode_to_pnode[i]` into private kernel buffers before validating values (no double fetch); dom0-only.
- Checked `XEN_DOMCTL_setvcpucontext` (`domctl.c:632-636`) and `XEN_DOMCTL_getvcpucontext` (`domctl.c:820-825`): use checked `copy_from_guest()` / `copy_to_guest()`; dom0-only.
- Checked `nodemask_to_xenctl_bitmap()` (`domctl.c:43`) and `xenctl_bitmap_to_nodemask()` (`domctl.c:50`): delegate to `bitmap_to_xenctl_bitmap()` / `xenctl_bitmap_to_bitmap()` which use checked guest copies; dom0-only.
- Leads produced: none.

### d. Locking, lock ordering, RCU, teardown races, use-after-free
- Checked `domctl_lock_acquire()` (`domctl.c:116-135`) and `domctl_lock_release()` (`domctl.c:137-141`):
  - Acquires `current->domain->hypercall_deadlock_mutex` then `domctl_lock` via `spin_trylock()`, releasing `hypercall_deadlock_mutex` on failure and returning 0 so `do_domctl()` (`domctl.c:591-597`) unlocks RCU and creates a hypercall continuation. `domctl_lock_release()` unlocks in exact reverse order.
- Checked `iocaps_double_lock()` (`domctl.c:281-295`) and `iocaps_double_unlock()` (`domctl.c:297-308`):
  - Enforces canonical lock ordering by ascending `domain_id` (`currd->caps_lock` read-lock before `d->caps_lock` if `d->domain_id > currd->domain_id`, after if `d->domain_id < currd->domain_id`; skips `currd` when `d == currd` to avoid self-deadlock). `iocaps_double_unlock()` unlocks `currd->caps_lock` only if `d != currd` and unlocks `d->caps_lock` with matching read/write mode.
  - Verified lock hierarchy against `p2m_lock`, `pcidevs_lock`, `g2m_ioport_lock`, and `rangeset_lock`: `caps_lock` is always outermost; no inversion found.
- Checked `vnuma_replace()` (`domctl.c:156-166`):
  - Swaps `d->vnuma` under `write_lock(&d->vnuma_rwlock)` and calls `vnuma_destroy(old)` outside the lock (XSA-502 fix). Checked all readers of `d->vnuma` in `xen/common/memory.c` and `xen/common/numa.c`; all hold `read_lock(&d->vnuma_rwlock)`.
- Checked lockless sub-ops (`domctl.c:377-548`) racing concurrent `domain_kill()` / `domain_relinquish_resources()` (introduced by XSA-492):
  - `getdomaininfo()` (`domctl.c:54-114`): runs under RCU (`rcu_lock_domain_by_id`); `d->shared_info`, `d->vcpu`, and `d->cpupool` remain valid until `complete_domain_destroy()` after an RCU grace period; `vcpu_runstate_get_running()` uses `v->runstate_seq` seqcount.
  - `XEN_DOMCTL_memory_mapping` (`domctl.c:427-488`) racing `domain_relinquish_resources()` (`hap_teardown()` / `iommu_free_pgtables()`): checked `hap_alloc()` (`hap.c:240`, returns NULL when `d->is_dying`), `p2m_teardown()` (retains `root_pg` until `paging_final_teardown()` after RCU grace period), `intel_iommu_map_page()` / `amd_iommu_map_page()` (check `d->is_dying` under `mapping_lock`), and `intel_iommu_unmap_page()` / `amd_iommu_unmap_page()` (check cleared root table under `mapping_lock`). Safe against teardown UAF.
  - `XEN_DOMCTL_set_target` (`domctl.c:506`): uses `cmpxchgptr(&d->target, NULL, e)` so concurrent calls cannot leak a `get_domain()` reference.
- Leads produced: none.

### e. Reference counts (`get_domain`/`put_domain`, `rcu_lock_domain_by_id`/`rcu_unlock_domain`)
- Checked every path out of `do_domctl()` for RCU domain lock balance:
  - `d == NULL` (`createdomain`, `test_assign_device`/`vm_event_op` with `DOMID_INVALID`), `d == dom_io` (`assign_device`/`deassign_device` with `DOMID_IO`), and `d == dom_xen` (`get_domain_state` with `DOMID_INVALID`) are never passed to `rcu_unlock_domain()`.
  - At line 593 (`domctl_lock_acquire()` contention): `if ( d && d != dom_io ) rcu_unlock_domain(d);` — safe because `XEN_DOMCTL_get_domain_state` (the only path setting `d = dom_xen`) always jumps to `domctl_out_unlock_rcuonly` at line 397 and never reaches line 591, and system domains are never inserted into `domain_hash`.
  - At line 958 (`domctl_out_unlock_rcuonly`): `if ( d && !is_system_domain(d) ) rcu_unlock_domain(d);` — balanced for every normal domain; `createdomain` clears `d = NULL` at lines 688 and 695 so newly created domains are not wrongly RCU-unlocked.
- Checked `XEN_DOMCTL_set_target` (`domctl.c:492-511`): `e = get_domain_by_id(...)`; if `ret` is non-zero (including `cmpxchgptr` failure at line 506), `put_domain(e)` is called at line 510; on success, reference is transferred to `d->target` (released on `d` teardown). Balanced on all paths.
- Leads produced: none.

### f. Error paths leaving state half-updated
- Checked `vnuma_alloc()` (`domctl.c:204-209`) and `vnuma_init()` (`domctl.c:276-278`): every error path calls `vnuma_destroy()` before returning `ERR_PTR(ret)` and `d->vnuma` is only updated via `vnuma_replace()` at line 911 after full validation.
- Checked `XEN_DOMCTL_createdomain` (`domctl.c:676-696`): `domain_create()` frees `domid` on failure (verified commit `656b9ca03b`).
- Checked `XEN_DOMCTL_max_vcpus` (`domctl.c:709-727`): calls `domain_unpause(d)` via `maxvcpu_out` on `vcpu_create()` failure; partial vCPUs are cleaned up at domain destruction.
- Checked `XEN_DOMCTL_memory_mapping` (`domctl.c:479`): partial completion returns positive count `i` per Xen ABI (`xc_domain_memory_mapping` loops advancing `gfn`/`mfn`).
- Leads produced: none.

### g. Hypercall continuations and preemption
- Checked all continuations in `do_domctl()`:
  - Line 595 (`domctl_lock_acquire()` contention): unlocks RCU, calls `hypercall_create_continuation(__HYPERVISOR_domctl, "h", u_domctl)`.
  - Lines 617, 649 (`setvcpucontext`), 748 (`soft_reset` / `soft_reset_cont`), 758 (`destroydomain`), 937 (`set_paging_mempool_size`): all dom0-only; `domctl_lock_release()` and `rcu_unlock_domain(d)` run at lines 955–959 before returning the continuation code.
- Checked guest-reachable lockless ops for unbounded work without preemption:
  - `getdomaininfo()` (`domctl.c:69-81`): loops over `d->vcpu` (bounded by target's `max_vcpus`, typically small in Qubes).
  - `XEN_DOMCTL_memory_mapping` (`domctl.c:467, 479`): on x86, `map_mmio_regions()` and `unmap_mmio_regions()` cap work at `MAP_MMIO_MAX_ITER` (64 iterations, XSA-125 fix in `xen/arch/x86/mm/p2m.c:1711,1728,1763`) and return progress to caller.
- Leads produced: none.

### h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()` paths
- Checked `BUG_ON(SHARED_M2P(info->shared_info_frame))` in `getdomaininfo()` (`domctl.c:107`):
  - `d->shared_info` is a Xen heap page owned by `d` (`share_xen_page_with_guest()`, never `dom_cow`), and `CONFIG_MEM_SHARING` is disabled in Qubes `xen/.config`. Even via `XENMEM_add_to_physmap(XENMAPSPACE_shared_info)`, `p2m_set_entry()` rejects `gfn == SHARED_M2P_ENTRY` (`~0UL - 1UL`) on EPT (`gfn >> 36`) and on AMD NPT (`p2m_find_entry` rejects `0xffffffff` >= 512, and `set_gpfn_from_mfn` only writes `SHARED_M2P_ENTRY` when `owner == dom_cow` or if `pfn == SHARED_M2P_ENTRY`, which fails `p2m_set_entry` first). Cannot be triggered by a guest.
- Checked `ASSERT(op->domain == op->u.getdomaininfo.domain)` (`domctl.c:385`): always true because `d` was looked up by `op->domain` (`rcu_lock_domain_by_id(op->domain)`) and `getdomaininfo()` sets `info->domain = d->domain_id`.
- Checked `domctl.c:479` -> `set_typed_p2m_entry()` (`p2m.c:1095`): `domain_crash(d)` only crashes the stubdom's own target `d` (which the stubdom already controls), not the host.
- Leads produced: none.

### i. Uninitialised data copied to guest (padding, partial structures)
- Checked `do_domctl()` (`domctl.c:322, 961`): stack variable `curop` is completely overwritten by `copy_from_guest(op, u_domctl, 1)` at line 322 before any sub-op executes, so `__copy_to_guest(u_domctl, op, 1)` at line 961 never copies uninitialised hypervisor stack bytes back to the guest.
- Checked `getdomaininfo()` (`domctl.c:60`): calls `memset(info, 0, sizeof(*info))` before filling fields, zeroing `pad1`, `pad2[7]`, `shr_pages`, `paged_pages`, and `arch_config` padding.
- Checked `get_domain_state()` (`domain.c:218-263`): checks `info->pad0 == 0` and fills all other fields (`state`, `caps`, `unique_id`) or `memset(info, 0, sizeof(*info))`.
- Checked `XEN_DOMCTL_getvcpucontext` (`domctl.c:808`): allocates with `xzalloc()` (zeroed); dom0-only.
- Checked `XEN_DOMCTL_vm_event_op` (`XEN_VM_EVENT_GET_VERSION`, `domctl.c:515-521`): only sets `vec->u.version = VM_EVENT_INTERFACE_VERSION` on the guest-supplied `curop`.
- Leads produced: none.

### j. 32-bit compat translation; PV / HVM / PVH differences; other vCPUs
- Checked `hypercall-defs.c:278`: `domctl` has no separate `compat_domctl` handler (`do` for `pv32`, `pv64`, `hvm32`, `hvm64`) because `struct xen_domctl` uses fixed-width `uint64_aligned_t` and `XEN_GUEST_HANDLE_64` ABI-invariant fields (verified by `build_assertions()` at lines 971–972: 16-byte header + 128-byte union). `CONFIG_PV32` is disabled in Qubes `xen/.config`.
- Checked `setvcpucontext` (`domctl.c:631`) and `getvcpucontext` (`domctl.c:819`): branch on `is_pv_32bit_domain(d)` (always false under `!CONFIG_PV32`, and dom0-only).
- Checked HVM vs PVH vs PV64 stubdom differences:
  - All three domain types can invoke `__HYPERVISOR_domctl` and trigger **LEAD X44-0018-01** (pre-XSM domain existence and attribute oracles).
  - Only a PV64 stubdom paired with an HVM target with PCI passthrough (e.g., `sys-net-dm`, `sys-usb-dm`) can reach `map_mmio_regions()` in `XEN_DOMCTL_memory_mapping` for **LEAD X44-0018-02** (and only on AMD NPT hosts without XSA-538).
- Checked cross-vCPU state: `getdomaininfo()` iterates `for_each_vcpu()` using `vcpu_runstate_get_running(v)` (seqcount) and atomic/flag reads; `setvcpucontext`/`max_vcpus`/`setdebugging`/`set_access_required` check `d == current->domain` before `domain_pause(d)` and `getvcpucontext` checks `v == current` before `vcpu_pause(v)` (XSA-127 fix intact).
- Leads produced: **LEAD X44-0018-01**, **LEAD X44-0018-02**.

### k. XSM: privileged operations reachable by unprivileged guests, stubdoms, or driver domains without the right `xsm_*` check
- Audited every sub-op in `do_domctl()` against `xen/include/xsm/dummy.h`:
  - Commit `a89ca78901` ("domctl: error code adjustment for unpriv callers", June 2026) explicitly attempted to prevent unprivileged callers from determining domain existence via domctl error codes by returning `-EPERM` instead of `-ESRCH` at `domctl.c:372` when `rcu_lock_domain_by_id(op->domain)` returns `NULL`.
  - **Defect found:** Because XSA-492 moved 11 sub-ops into the lockless pre-`xsm_domctl()` switch (`domctl.c:377-548`), multiple sub-ops now execute domain lookups, input validation, or state queries *before* their per-sub-op XSM check (or with no XSM check at all), completely defeating `a89ca78901` and leaking cross-domain and host information to *any* unprivileged HVM/PVH/PV guest:
    1. `XEN_DOMCTL_set_target` (`domctl.c:490-512`): calls `get_domain_by_id(op->u.set_target.target)` (`-ESRCH`), checks `d == e` (`-EINVAL`), and checks `!is_hvm_domain(e)` (`-EOPNOTSUPP`) **before** `xsm_set_target(XSM_PRIV, d, e)` (`-EPERM`). Passing `op->domain = 0` (dom0 always exists) lets any unprivileged qube enumerate every running domid and distinguish PV domains (e.g., stubdoms) from HVM/PVH qubes.
    2. `XEN_DOMCTL_get_device_group` (`domctl.c:531-533` -> `iommu.c:634`): checks `!(d ? is_iommu_enabled(d) : iommu_enabled)` (`-EOPNOTSUPP`) **before** `xsm_get_device_group(XSM_PRIV, ...)` (`-EPERM` in `pci.c:1776`). Lets any unprivileged qube determine which running domids have IOMMU enabled (identifying PCI-passthrough driver domains such as `sys-net` and `sys-usb`).
    3. `XEN_DOMCTL_vm_event_op` (`domctl.c:514-522`): `XEN_VM_EVENT_GET_VERSION` runs **with no XSM check** on any existing `op->domain`, returning `0` (with copyback) if `op->domain` exists versus `-EPERM` at line 372 if `op->domain` does not exist.
    4. `XEN_DOMCTL_iomem_permission` (`domctl.c:399-411`) and `XEN_DOMCTL_memory_mapping` (`domctl.c:427-443`): run wraparound and `paddr_bits` checks (`-EINVAL`) **before** `xsm_iomem_permission()` / `xsm_iomem_mapping()` (`-EPERM`). This leaks both existence of arbitrary `op->domain` (`-EINVAL` vs `-EPERM`) and the host's exact `paddr_bits` (via `op->domain = 0`, `mfn = 1UL << b`, `nr_mfns = 1`).
    5. `arch_do_domctl()` pre-XSM dispatch (`domctl.c:535-543` -> `xen/arch/x86/domctl.c`): `XEN_DOMCTL_ioport_permission` (bounds `-EINVAL`), `XEN_DOMCTL_irq_permission` (`pirq >= nr_pirqs` `-EINVAL`), `XEN_DOMCTL_ioport_mapping` (`!is_hvm_domain(d)` `-EOPNOTSUPP`, bounds `-EINVAL`), `XEN_DOMCTL_bind_pt_irq`/`unbind_pt_irq` (`!is_hvm_domain(d)` `-EINVAL`), and `XEN_DOMCTL_gsi_permission` (calls `gsi_2_irq(gsi)` returning `-ERANGE`/`-EINVAL`/`-EACCES` before `xsm_irq_permission()` `-EPERM`, leaking `highest_gsi()` and which host IO-APIC GSIs are mapped to IRQs).
- Produced lead: **LEAD X44-0018-01**.

### l. Chunk's own XSA history (`xsa-history.tsv`)
Checked all 12 XSAs listed in `xsa-history.tsv` for `xen/common/domctl.c`:
- **XSA-9** (`8e66050e3223`, `domain_create` error code): intact at `domctl.c:684-690` (`IS_ERR(d)` / `PTR_ERR(d)`).
- **XSA-45** (`4939f9a6dee4`, `vcpu_reset` preemption): intact at `domctl.c:615-618` and `645-650`.
- **XSA-46** (`545607eb3cfe`, guest IRQ handling): `irq_permission` moved to `arch/x86/domctl.c`; XSM pre-check ordering regressed in XSA-492 (captured in **LEAD X44-0018-01**).
- **XSA-77** (`53f808a3880d`, domctl lock/pause/PAGE_SIZE limits): `vnuma_alloc()` PAGE_SIZE checks intact (`domctl.c:186-189`); all dom0-only ops remain behind `XSM_PRIV`.
- **XSA-125** (`b10bca0483a1`, `XEN_DOMCTL_memory_mapping` 64-iteration cap): intact via `MAP_MMIO_MAX_ITER` (64) in `map_mmio_regions()` / `unmap_mmio_regions()`, though `domctl.c:436-438` still lacks an upper bound on `first_gfn` (**LEAD X44-0018-02**).
- **XSA-127** (`131a0ea637e3`, prevent self-`domain_pause()` deadlock): checked every `domain_pause(d)` and `vcpu_pause(v)` call in `domctl.c` (`setvcpucontext`:609, `pausedomain`:659, `resumedomain`:668, `max_vcpus`:704, `soft_reset`:738, `getvcpucontext`:796, `setdebugging`:858, `set_access_required`:884); all guard against `d == current->domain` / `v == current`.
- **XSA-217** (`e42c68e8b542`, restrict `set_target` to HVM): intact (`domctl.c:500`), but moving `set_target` ahead of `xsm_domctl()` in XSA-492 placed the `!is_hvm_domain(e)` check before `xsm_set_target()`, turning it into an unprivileged PV-vs-HVM oracle (**LEAD X44-0018-01**).
- **XSA-302** (`319f9a0ba94c`, PCI quarantine `DOMID_IO`): intact (`domctl.c:337-345`); `dom_io` is excluded from `rcu_unlock_domain()` at lines 593 and 958.
- **XSA-344** (`2785b2a9e04a`, `evtchn_reset` preemption): intact (`domain_soft_reset` continuation at `domctl.c:744-752`).
- **XSA-409** (`22b20bd98c02`, paging mempool size domctls): intact (`domctl.c:927-939`, dom0-only).
- **XSA-492** (`4a93d1fb4f7f` + 81 commits, lockless domctls & XSM split): **incomplete security hardening** — moving sub-ops ahead of `xsm_domctl()` introduced pre-XSM error-code oracles across 10 sub-ops despite follow-up commit `a89ca78901` attempting to hide domain existence from unprivileged callers (**LEAD X44-0018-01**). Locking (`iocaps_double_lock`, `cmpxchgptr`, RCU) for the moved ops was checked and holds up.
- **XSA-502** (`2afa6fea9d9e`, vNUMA teardown race): complete in `domctl.c` (`vnuma_replace()` at lines 156–166 swaps under `write_lock(&d->vnuma_rwlock)` and frees outside the lock, and `domain_kill()` calls `vnuma_replace(d, NULL)`).

# Findings — Chunk X44-0018 (`xen/common/domctl.c:1-983`, tree `r44`)

## LEAD X44-0018-01 | xen/common/domctl.c:399 | Pre-XSM checks in lockless domctl sub-ops let any unprivileged guest enumerate running domains, PV-vs-HVM type, IOMMU presence, host paddr_bits, and host GSI-to-IRQ mappings

### Path from attacker to the line
Any unprivileged HVM, PVH, PV64 stubdom, or driver domain kernel can issue `__HYPERVISOR_domctl` directly:
1. HVM/PVH guest kernel (CPL 0) -> `hvm_hypercall()` (`xen/arch/x86/hvm/hypercall.c:105,163,175`) -> `call_handlers_hvm64`/`32` -> `do_domctl()` (`xen/include/hypercall-defs.c:278`, `xen/common/domctl.c:315`); or PV64 guest kernel (stubdom) -> `_pv_hypercall()` (`xen/arch/x86/pv/hypercall.c:21,47`) -> `call_handlers_pv64` -> `do_domctl()`.
2. `do_domctl()` copies `struct xen_domctl` from the guest (`xen/common/domctl.c:322`), validates `op->interface_version == XEN_DOMCTL_INTERFACE_VERSION` (`0x18`, `xen/common/domctl.c:325-327`), and resolves `d = rcu_lock_domain_by_id(op->domain)` (`xen/common/domctl.c:370`).
3. If `d == NULL`, line 372 returns `is_control_domain(current->domain) ? -ESRCH : -EPERM` (added by upstream commit `a89ca78901` specifically to stop unprivileged callers from deducing domain existence).
4. If `d != NULL`, execution enters the lockless `switch ( op->cmd )` (`xen/common/domctl.c:377-548`) **before** `xsm_domctl(XSM_PRIV, d, op)` (`xen/common/domctl.c:550`). Several cases perform domain lookups, parameter validation, or sub-handlers before calling their dedicated `xsm_*` hook (or without any XSM check):
   - `XEN_DOMCTL_iomem_permission`: `xen/common/domctl.c:399-411`
   - `XEN_DOMCTL_memory_mapping`: `xen/common/domctl.c:427-443`
   - `XEN_DOMCTL_set_target`: `xen/common/domctl.c:490-512`
   - `XEN_DOMCTL_vm_event_op`: `xen/common/domctl.c:514-529` -> `vm_event_domctl()` (`xen/common/vm_event.c:599-603`)
   - `XEN_DOMCTL_get_device_group`: `xen/common/domctl.c:531-533` -> `iommu_do_domctl()` (`xen/drivers/passthrough/iommu.c:634`) -> `iommu_do_pci_domctl()` (`xen/drivers/passthrough/pci.c:1776`)
   - `XEN_DOMCTL_ioport_permission`, `ioport_mapping`, `irq_permission`, `gsi_permission`, `bind_pt_irq`, `unbind_pt_irq`: `xen/common/domctl.c:535-543` -> `arch_do_domctl()` (`xen/arch/x86/domctl.c:234-324,620-715`).

### What the attacker controls and what goes wrong
The attacker controls `op->cmd`, `op->domain`, and all sub-op fields in `op->u`. Because `dom0` (`op->domain = 0`) always exists, and probing arbitrary `op->domain = X` differentiates `d == NULL` (`-EPERM` at line 372) from `d != NULL` (reaching a pre-XSM check that returns a different error code or `0`), an unprivileged guest gets five distinct information-disclosure oracles (all `shown`):

1. **Arbitrary domain existence and PV-vs-HVM type oracle via `XEN_DOMCTL_set_target` (`xen/common/domctl.c:490-512`) (`shown`):**
   ```c
    case XEN_DOMCTL_set_target:
    {
        struct domain *e = get_domain_by_id(op->u.set_target.target);

        ret = -ESRCH;
        if ( !e )
            goto domctl_out_unlock_rcuonly;

        if ( d == e )
            ret = -EINVAL;
        else if ( !is_hvm_domain(e) )
            ret = -EOPNOTSUPP;
        else
            ret = xsm_set_target(XSM_PRIV, d, e);
   ```
   With `op->domain = 0` (`d = dom0`, always present) and `op->u.set_target.target = X`:
   - `X` does not exist (or is dead with refcnt 0): returns `-ESRCH`.
   - `X == 0`: returns `-EINVAL`.
   - `X` exists and is a PV domain (in Qubes OS, PV64 device-model stub domains such as `sys-net-dm`, `sys-usb-dm`, and HVM stubdoms): returns `-EOPNOTSUPP`.
   - `X` exists and is an HVM or PVH domain: reaches `xsm_set_target(XSM_PRIV, d, e)` and returns `-EPERM`.

2. **Per-domain IOMMU presence oracle via `XEN_DOMCTL_get_device_group` (`xen/common/domctl.c:531-533`, `xen/drivers/passthrough/iommu.c:634`) (`shown`):**
   ```c
   // xen/common/domctl.c:531-533
    case XEN_DOMCTL_get_device_group:
        ret = iommu_do_domctl(op, d, u_domctl);
        goto domctl_out_unlock_rcuonly;

   // xen/drivers/passthrough/iommu.c:634
    if ( !(d ? is_iommu_enabled(d) : iommu_enabled) )
        return -EOPNOTSUPP;
   ```
   With `op->domain = X`:
   - `X` exists and has no IOMMU context (ordinary PVH AppVMs, HVM qubes without PCI devices, PV stubdoms): returns `-EOPNOTSUPP` before `xsm_get_device_group()` (`xen/drivers/passthrough/pci.c:1776`).
   - `X` does not exist, or `X` exists and has IOMMU enabled (`dom0`, `sys-net`, `sys-usb`, any PCI-passthrough driver domain): returns `-EPERM`. Combined with oracle 1 (or 3/4), this identifies which running qubes have PCI passthrough devices attached.

3. **Domain existence oracle via `XEN_DOMCTL_vm_event_op` (`xen/common/domctl.c:514-522`) (`shown`):**
   ```c
    case XEN_DOMCTL_vm_event_op:
        if ( op->u.vm_event_op.op == XEN_VM_EVENT_GET_VERSION )
        {
            /* No XSM check (and potentially d == NULL) here. */
            ret = vm_event_domctl(d, &op->u.vm_event_op);
            if ( !ret )
                copyback = true;
            goto domctl_out_unlock_rcuonly;
        }
   ```
   With `op->domain = X` (`X != DOMID_INVALID`) and `op->u.vm_event_op.op = XEN_VM_EVENT_GET_VERSION`:
   - `X` does not exist: line 372 returns `-EPERM`.
   - `X` exists: line 518 runs without any XSM check and returns `0` (writing `VM_EVENT_INTERFACE_VERSION` back to the guest).

4. **Domain existence and host `paddr_bits` oracle via `XEN_DOMCTL_iomem_permission` (`xen/common/domctl.c:399-411`) and `XEN_DOMCTL_memory_mapping` (`xen/common/domctl.c:427-443`) (`shown`):**
   ```c
    case XEN_DOMCTL_iomem_permission:
    {
        ...
        ret = -EINVAL;
        if ( (mfn + nr_mfns - 1) < mfn ) /* Wrap? */
            goto domctl_out_unlock_rcuonly;

        ret = xsm_iomem_permission(XSM_PRIV, d, mfn, mfn + nr_mfns - 1, allow);
   ...
    case XEN_DOMCTL_memory_mapping:
    {
        ...
        ret = -EINVAL;
        if ( mfn_end < mfn || /* Wrap? */
             ((mfn | mfn_end) >> (paddr_bits - PAGE_SHIFT)) ||
             (gfn + nr_mfns - 1) < gfn ) /* Wrap? */
            goto domctl_out_unlock_rcuonly;

        ret = xsm_iomem_mapping(XSM_DM_PRIV, d, mfn, mfn_end, add);
   ```
   - With `first_mfn = 1, nr_mfns = 0`: existing `op->domain` returns `-EINVAL`, non-existent `op->domain` returns `-EPERM`.
   - With `op->domain = 0`, `first_gfn = 0`, `nr_mfns = 1`, `first_mfn = 1UL << b`: returns `-EINVAL` iff `b >= paddr_bits - PAGE_SHIFT`, else `-EPERM`, disclosing the host's physical address width `paddr_bits`.

5. **Domain existence, PV-vs-HVM type, and host IO-APIC GSI-to-IRQ map oracle via `arch_do_domctl()` pre-XSM dispatch (`xen/common/domctl.c:535-543`, `xen/arch/x86/domctl.c:234-324,620-715`) (`shown`):**
   - `XEN_DOMCTL_gsi_permission` (`xen/arch/x86/domctl.c:291-311`) calls `gsi_2_irq(gsi)` (`xen/arch/x86/io_apic.c:997-1014`) before `xsm_irq_permission(XSM_PRIV, d, irq, flags)`. With `op->domain = 0, flags = 0`, scanning `gsi = 0..N` returns `-ERANGE` for `gsi > highest_gsi()`, `-EINVAL` for unmapped pins/gaps, and `-EPERM` for active GSIs mapped to an IRQ, leaking host IO-APIC topology and active GSI allocations.
   - `XEN_DOMCTL_ioport_mapping` (`xen/arch/x86/domctl.c:696`), `XEN_DOMCTL_bind_pt_irq` (`621`), `XEN_DOMCTL_unbind_pt_irq` (`659`), `XEN_DOMCTL_ioport_permission` (`241`), and `XEN_DOMCTL_irq_permission` (`267`) similarly test `!is_hvm_domain(d)` or argument bounds before their XSM hooks.

Consequences:
- Breaks Xen's intended domid-secrecy invariant from commit `a89ca78901` (`shown`): any unprivileged qube can continuously poll all domids (`0..32751`), observe every qube start/shutdown/restart in real time (and use VM lifecycle timing as a cross-qube side/covert channel) (`inferred`), count running qubes, distinguish PV stubdoms from HVM/PVH qubes, identify which domids have IOMMU/PCI passthrough (`sys-net`, `sys-usb`), and read host `paddr_bits` and active IO-APIC GSIs (`shown`).

### Preconditions under Qubes defaults
- Domain type: **any** unprivileged HVM, PVH, PV64 stubdom, or driver domain (guest kernel privilege / CPL 0).
- Config / XSM: Qubes defaults (`CONFIG_HVM=y`, `CONFIG_PV=y`, `# CONFIG_XSM is not set`, `CONFIG_HAS_PASSTHROUGH=y`, `CONFIG_VM_EVENT=y` default on x86). Note that even with Flask enabled, the pre-XSM checks execute before the Flask hooks too.
- What could not be established from source alone: whether any Qubes guest hardening patch filters `__HYPERVISOR_domctl` inside the guest kernel (a compromised guest kernel can always issue the `vmcall`/`syscall` directly, so guest-kernel filtering would not be a security boundary).

### Decisive observation for a lab test
From an unprivileged PVH or HVM AppVM kernel on Xen 4.22.0 (`r44`), invoke `__HYPERVISOR_domctl` with `interface_version = 0x18`:
1. `XEN_DOMCTL_set_target` with `domain = 0` and `u.set_target.target = X` across a range of domids: observe `-ESRCH` for unused domids, `-EINVAL` for `0`, `-EOPNOTSUPP` for running PV64 stubdoms (e.g., `sys-net-dm`), and `-EPERM` for running HVM/PVH qubes.
2. `XEN_DOMCTL_get_device_group` with `domain = X`: observe `-EOPNOTSUPP` for running non-PCI AppVMs versus `-EPERM` for `sys-net` / `sys-usb` / `dom0`.
3. `XEN_DOMCTL_vm_event_op` (`op = XEN_VM_EVENT_GET_VERSION`) with `domain = X`: observe `0` for existing domids versus `-EPERM` for non-existent domids.
4. `XEN_DOMCTL_gsi_permission` with `domain = 0`, `flags = 0`, scanning `gsi = 0..128`: observe `-EPERM` on populated IO-APIC GSIs, `-EINVAL` on unmapped pins, and `-ERANGE` past `highest_gsi()`.

### Duplicate search
- Newest upstream tree (`ssh aws /srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): unfixed. `git log -L` shows the pre-XSM moves were introduced by XSA-492 (`4a93d1fb4f`, `5a81fb873c`, `9f54e10bf3`, `471b377747`, `6b71151cd8`, `e263eeaf71`, `9ac94138a5`, `b4a7c17146`, June 4 2026), followed by commit `a89ca78901` ("domctl: error code adjustment for unpriv callers", June 16 2026) which only changed line 372 (`!d` -> `-EPERM`) without auditing the pre-XSM checks in the moved sub-ops. HEAD (`119f9b8f47`) lines 417–555 are identical to `r44` lines 399–538.
- `xsa-history.tsv`: XSA-492 introduced this regression by moving sub-ops ahead of `xsm_domctl()`; no later XSA fixes it.
- Tracker (`/srv/qubes-lab/tracker`): grepped for `XEN_DOMCTL_set_target`, `XEN_DOMCTL_get_device_group`, `XEN_DOMCTL_iomem_permission`, `XEN_DOMCTL_gsi_permission`, `XEN_VM_EVENT_GET_VERSION`, `a89ca78901`, and `domctl` existence oracles — no prior finding reports this. (`ENTRY-XEN-20261217/reviews.md:157` checked only which XSM actions each hook uses, not pre-XSM validation ordering.)

### Comparison with `r43`
`r43` (`xen-4.19.6` + release4.3 patches) has the **same pre-XSM checks** (XSA-492 was backported into `r43`), and is even more open: `r43` lacks commit `a89ca78901`, so `r43` `xen/common/domctl.c:372` directly returns `-ESRCH` for non-existent `op->domain` on every domctl sub-op, in addition to having the identical `XEN_DOMCTL_set_target` (`511-525`), `iomem_permission` (`391-403`), `memory_mapping` (`419-435`), `vm_event_op`, `get_device_group`, and `arch_do_domctl()` pre-XSM checks.

### Variants (`xenidx.py`)
Ran `xenidx.py similar r44:xen/common/domctl.c:do_domctl -k 15` and `xenidx.py query --tree r44 "validate input or look up domain before XSM permission check returning EINVAL or ESRCH instead of EPERM" -k 15`:
- Checked `xen/arch/x86/mm/paging.c:do_paging_domctl_cont` (`728-772`, rank 11 in `similar`): **same domain-existence oracle variant** — line 742 calls `rcu_lock_domain_by_id(op.domain)` and returns `-ESRCH` if `d == NULL` (line 744) vs `-EPERM` from `xsm_domctl(XSM_PRIV, d, &op)` (line 746) when `d != NULL`! Commit `a89ca78901` missed `do_paging_domctl_cont` completely (`hypercall-defs.c:296` exposes `paging_domctl_cont` to `pv32`, `pv64`, `hvm32`, `hvm64`).
- Checked `xen/arch/x86/domctl.c:arch_do_domctl` (rank 2 in `similar`): contains the pre-XSM checks for `ioport_permission`, `irq_permission`, `gsi_permission`, `bind_pt_irq`, `unbind_pt_irq`, and `ioport_mapping` noted above.
- Checked `xen/drivers/passthrough/iommu.c:iommu_do_domctl` (rank 4) and `pci.c:iommu_do_pci_domctl` (rank 15): `iommu_do_domctl` checks `is_iommu_enabled(d)` before `xsm_get_device_group()` (noted above).
- Checked `xen/common/memory.c:xatp_permission_check` (rank 3 in `query`): checks `paging_mode_translate(d)` (`-EACCES`) before `xsm_add_to_physmap(XSM_TARGET, ...)`, and its caller uses `rcu_lock_domain_by_any_id()` returning `-ESRCH` (outside this chunk, standard memory_op path).
- Checked `xen/common/domain.c:rcu_lock_remote_domain_by_id` (rank 11 in `query`): returns `-ESRCH` before `-EPERM` (used by grant/event-channel/dm_op callers, outside this chunk).

### Optional features / Qubes defaults
- `CONFIG_XSM`: `# CONFIG_XSM is not set` (`trees/r44/xen/.config`); guest cannot change it. (Defect also holds with Flask enabled because checks precede the XSM hooks.)
- `CONFIG_VM_EVENT`: enabled by default on x86 (`xen/common/Kconfig:182`, `common/vm_event.o` built in `meta/r44/build/built-files.tsv`); guest cannot change it.
- `CONFIG_HAS_PASSTHROUGH`: `CONFIG_HAS_PASSTHROUGH=y` (`trees/r44/xen/.config`); IOMMU is enabled on Qubes hosts by default (`sys-net`/`sys-usb` have `virt_mode=hvm` and PCI devices in `qubes-core-admin/qubes/vm/qubesvm.py:261-263`); guest cannot change it.

### Ratings
- `defect: high` — Clear, directly verified violation of Xen's own unprivileged-caller privilege-check ordering and commit `a89ca78901`'s stated goal, across 10 domctl sub-ops (plus `do_paging_domctl_cont`), leaking cross-domain existence, domain type (PV vs HVM/PVH), IOMMU status, host `paddr_bits`, and host IO-APIC GSI layout.
- `trigger under Qubes defaults: high` — Any unprivileged PVH, HVM, or stubdom guest can invoke these hypercalls directly under default Qubes OS 4.4 (`r44`) and 4.3 (`r43`) configurations with zero special preconditions.

---

## LEAD X44-0018-02 | xen/common/domctl.c:438 | `XEN_DOMCTL_memory_mapping` omits a GFN upper-bound check, exposing AMD NPT hosts (unpatched for XSA-538 in `r44`) to stubdom-triggered P2M aliasing and IOMMU desynchronisation

### Path from attacker to the line
1. Compromised PV64 device-model stub domain paired with an HVM target `d` that has a PCI device passed through (e.g., `sys-net-dm` -> `sys-net`, or `sys-usb-dm` -> `sys-usb`): `libxl_pci.c:1362,1655` grants PCI BAR `iomem_caps` via `xc_domain_iomem_permission()` to both the stubdom and the target HVM domain.
2. Stubdom kernel calls `__HYPERVISOR_domctl` -> `_pv_hypercall()` (`xen/arch/x86/pv/hypercall.c:47`) -> `do_domctl()` (`xen/common/domctl.c:315`) with `op->cmd = XEN_DOMCTL_memory_mapping`, `op->domain = target_domid`, `add_mapping = 1`, `first_mfn = <allowed PCI BAR mfn>`, `nr_mfns = 1`, and `first_gfn = (1UL << 59) | real_gfn`.
3. `do_domctl()` (`xen/common/domctl.c:427-487`) passes validation at lines 436–438, passes `xsm_iomem_mapping(XSM_DM_PRIV, d, ...)` at line 441 (`current->domain->target == d`), passes `iomem_access_permitted()` for both stubdom and `d` at lines 459 and 473, and calls `map_mmio_regions(d, _gfn(gfn), nr_mfns, _mfn(mfn))` at line 479.
4. `map_mmio_regions()` (`xen/arch/x86/mm/p2m.c:1713`) -> `set_mmio_p2m_entry()` (`p2m.c:1184`) -> `set_typed_p2m_entry()` (`p2m.c:1059`) -> `p2m_set_entry()` (`p2m.c:422`) -> on AMD NPT, `p2m_pt_set_entry()` (`xen/arch/x86/mm/p2m-pt.c:567`) -> `p2m_next_level()` (`p2m-pt.c:214`) -> `p2m_find_entry()` (`p2m-pt.c:169-184`).

### What the attacker controls and what goes wrong
The stubdom controls `first_gfn` (`uint64_aligned_t`), `first_mfn`, `nr_mfns`, and `add_mapping`. At `xen/common/domctl.c:436-439`, `do_domctl()` bounds `mfn` and `mfn_end` against `paddr_bits - PAGE_SHIFT`, but only checks `gfn` for 64-bit wraparound and never checks that `gfn` (or `gfn + nr_mfns - 1`) fits within the guest's physical address width / P2M range:
```c
// xen/common/domctl.c:429-439
        unsigned long gfn = op->u.memory_mapping.first_gfn;
        unsigned long mfn = op->u.memory_mapping.first_mfn;
        unsigned long nr_mfns = op->u.memory_mapping.nr_mfns;
        unsigned long mfn_end = mfn + nr_mfns - 1;
        bool add = op->u.memory_mapping.add_mapping;

        ret = -EINVAL;
        if ( mfn_end < mfn || /* Wrap? */
             ((mfn | mfn_end) >> (paddr_bits - PAGE_SHIFT)) ||
             (gfn + nr_mfns - 1) < gfn ) /* Wrap? */
            goto domctl_out_unlock_rcuonly;
```
On Intel EPT, `ept_set_entry()` (`xen/arch/x86/mm/p2m-ept.c:824`) rejects `(u64)gfn >> ((ept->wl + 1) * EPT_TABLE_ORDER)`. However, on AMD NPT in `r44` (which does **not** carry `0512-xsa538.patch` — see Duplicate Search below), `p2m_pt_set_entry()` has no GFN upper-bound check, and `p2m_find_entry()` (`xen/arch/x86/mm/p2m-pt.c:172-182`) truncates the shifted L4 index to `u32`:
```c
// xen/arch/x86/mm/p2m-pt.c:169-184
p2m_find_entry(void *table, unsigned long *gfn_remainder,
                   unsigned long gfn, uint32_t shift, uint32_t max)
{
    u32 index;

    index = *gfn_remainder >> shift;
    if ( index >= max )
        return NULL;
    *gfn_remainder &= (1 << shift) - 1;
    return (l1_pgentry_t *)table + index;
}
```
When `gfn = (1UL << 59) | real_gfn` (`shift = L4_PAGETABLE_SHIFT - PAGE_SHIFT = 27`):
1. **Bypass of `p2m_is_special(ot)` and M2P cleanup (`shown`):** In `set_typed_p2m_entry()` (`p2m.c:1078`), `p2m_pt_get_entry()` sees `gfn > p2m->max_mapped_pfn` and returns `INVALID_MFN` with `ot = p2m_mmio_dm`, bypassing `if ( p2m_is_special(ot) )` (`p2m.c:1084`) and `else if ( p2m_is_ram(ot) )` (`p2m.c:1149`).
2. **P2M L4 index truncation aliases `real_gfn` (`shown`):** `p2m_find_entry()` computes `(u32)(((1UL << 59) | real_gfn) >> 27) = (u32)(0x100000000UL | (real_gfn >> 27)) = real_gfn >> 27 < 512`, overwriting the P2M L1 entry at `real_gfn` (even if `real_gfn` held `p2m_grant_map_rw`, `p2m_map_foreign`, or `p2m_ram_rw`) with `p2m_mmio_direct -> bar_mfn`.
3. **AMD IOMMU desynchronisation (`shown`):** On AMD hosts, `amd/iommu_init.c:1474` unconditionally disables HAP PT sharing (`clear_iommu_hap_pt_share()`), so `need_iommu_pt_sync(d)` is true. `p2m_pt_set_entry()` (`p2m-pt.c:750-752`) passes `_dfn((1UL << 59) | real_gfn)` to `iommu_legacy_map()` / `iommu_legacy_unmap()`, and `iommu_pde_from_dfn()` (`xen/drivers/passthrough/amd/iommu_map.c:290`) silently returns `0` because `dfn >> (PTE_PER_TABLE_SHIFT * level)` is non-zero. Thus the AMD IOMMU page table at `real_gfn` is never updated/unmapped.
4. **Raising `p2m->max_mapped_pfn` enables guest-side DMA UAF (`shown`):** `p2m_pt_set_entry()` (`p2m-pt.c:745`) raises `p2m->max_mapped_pfn` to `(1UL << 59) | real_gfn`. Subsequent calls by the HVM domain `d` (e.g., `XENMEM_decrease_reservation` -> `guest_remove_page()` with `gmfn = (1UL << 59) | ram_gfn`) pass `gfn <= p2m->max_mapped_pfn`, alias `ram_gfn` via `addr = gfn << PAGE_SHIFT` (`p2m-pt.c:774`), clear the P2M entry and free the RAM page back to Xen's domheap (`memory.c:550`), while `iommu_legacy_unmap(_dfn((1UL << 59) | ram_gfn))` is a no-op — leaving the freed host physical page mapped RW in `d`'s AMD IOMMU page table for DMA by the passed-through PCI device (`inferred` for full cross-domain DMA escalation; `shown` at the P2M/IOMMU/page-free level).

Note: Even independently of `XEN_DOMCTL_memory_mapping`, on an unpatched `r44` build (without XSA-538) an AMD PVH/HVM guest can already reach `p2m_pt_set_entry()` directly via `XENMEM_add_to_physmap` / `XENMEM_populate_physmap` (that is XSA-538 itself). Adding a GFN bound check in `XEN_DOMCTL_memory_mapping` (or backporting XSA-538 to `r44` / `staging`, plus fixing `p2m_find_entry()`'s `u32 index`) closes this `domctl.c` vector too.

### Preconditions under Qubes defaults
- Host CPU: **AMD** (SVM / NPT + AMD-Vi IOMMU; Intel EPT is unaffected because `ept_set_entry()` checks `gfn >> ((ept->wl + 1) * 9)`).
- Domain type: compromised PV64 stubdom paired with an HVM qube that has a PCI device passed through (`sys-net-dm` / `sys-usb-dm` in Qubes OS; `qubes-core-admin/qubes/vm/qubesvm.py:261-263` defaults PCI qubes to `hvm`, `templates/libvirt/xen.xml:196-197` defaults HVM to `stubdom-linux`, and `libxl_pci.c:1362,1655` grants PCI BAR `iomem_caps` to both stubdom and target).
- Tree: **`r44`** (Xen 4.22.0-1) and newest `staging` (`119f9b8f47`), which do **not** yet include XSA-538 (`0512-xsa538.patch`). `r43` (4.19.6-9) **does** include `0512-xsa538.patch` in `p2m_pt_set_entry()`, blocking the trigger there.

### Decisive observation for a lab test
On an AMD host running `r44` (`xen-4.22.0-1`, without XSA-538), from a PV64 stubdom holding `iomem_caps` for a BAR MFN shared with its HVM target `d`: call `XEN_DOMCTL_memory_mapping(d, first_gfn = (1UL << 59) | real_gfn, first_mfn = bar_mfn, nr_mfns = 1, add_mapping = 1)`. Observe that the hypercall returns `0` (instead of `-EINVAL`), overwrites the P2M entry at `real_gfn` with `p2m_mmio_direct`, raises `p2m->max_mapped_pfn` above `1UL << 59`, and leaves the AMD IOMMU mapping at `real_gfn` intact.

### Duplicate search
- Newest upstream tree (`ssh aws /srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): `xen/common/domctl.c:454-457` has no GFN upper-bound check, and `xen/arch/x86/mm/p2m-pt.c` in `dev-qubes` HEAD (`06cf6cdab4` last touched `p2m-pt.c`) does not yet have XSA-538 (`gfn >> (L4_PAGETABLE_SHIFT + PAGETABLE_ORDER - PAGE_SHIFT)`).
- `xsa-history.tsv`: `XSA-125` touched `XEN_DOMCTL_memory_mapping` for iteration capping; `XSA-538` (`CVE-2026-119787`, applied in `r43` as `0512-xsa538.patch`, not yet in `r44` 4.22.0-1) fixes the underlying `p2m_pt_set_entry()` bug.
- Tracker (`/srv/qubes-lab/tracker`): `EXP-U68` already documented that `r44` (4.22.0-1) and `staging` lack `0512-xsa538.patch` and that `p2m_find_entry()` still truncates to `u32` (via `XENMEM_*` hypercalls). `EXP-U68` did not specifically list the `XEN_DOMCTL_memory_mapping` caller path (`xen/common/domctl.c:438`), which is an additional unvalidated GFN entry point into the same XSA-538 root cause.

### Comparison with `r43`
`r43` `xen/common/domctl.c:428-431` has the **exact same missing GFN upper-bound check**, but `r43` applies `0512-xsa538.patch` to `xen/arch/x86/mm/p2m-pt.c:599`, so `p2m_pt_set_entry()` returns `-EINVAL` for `gfn >> 36 != 0` and blocks the defect in `r43`.

### Variants (`xenidx.py`)
Ran `xenidx.py query --tree r44 "check mfn wraparound and paddr_bits but omit upper bound on gfn before mapping MMIO into p2m" -k 15`:
- Checked `xen/arch/x86/mm/p2m.c:map_mmio_regions` (rank 3), `clear_mmio_p2m_entry` (rank 5), `set_mmio_p2m_entry` (rank 8), `unmap_mmio_regions` (rank 9): none validate `gfn` against guest physical address width; they rely on `p2m->set_entry` (`ept_set_entry` checks `gfn >> ((ept->wl + 1) * 9)`, whereas `p2m_pt_set_entry` in `r44` does not).
- Checked `xen/arch/x86/mm/p2m-pt.c:p2m_pt_get_entry` (rank 7): relies on `gfn > p2m->max_mapped_pfn` and aliases via `((paddr_t)gfn) << PAGE_SHIFT` once `max_mapped_pfn` is raised.

### Optional features / Qubes defaults
- Host architecture: AMD with SVM + AMD-Vi (Intel EPT is immune).
- Qubes defaults for PCI-passthrough HVM + stubdom: `qubes-core-admin/qubes/vm/qubesvm.py:261-263` (`_default_virt_mode` returns `"hvm"` whenever PCI devices are assigned); `qubes-core-admin/templates/libvirt/xen.xml:196-197` (`linux-stubdom` defaults `True` -> `type="stubdom-linux"`); `tools/libs/light/libxl_pci.c:1362,1655` grants PCI BAR `iomem_caps` to both stubdom and target. Guest cannot change host CPU or libxl grants.

### Ratings
- `defect: medium` — Missing GFN upper-bound validation in `XEN_DOMCTL_memory_mapping` (`domctl.c:438`) is a real defense-in-depth omission that reaches the unpatched XSA-538 `p2m_find_entry()` truncation on `r44` AMD NPT, though the root cause and primary fix live in `p2m_pt_set_entry()` / `p2m_find_entry()` (XSA-538, already tracked in `EXP-U68`).
- `trigger under Qubes defaults: medium` — Directly triggerable on AMD Qubes OS 4.4 (`r44`) hosts from a compromised `sys-net-dm` / `sys-usb-dm` stubdom; does not affect Intel EPT hosts or `r43` (4.19.6-9, which includes `0512-xsa538.patch`).

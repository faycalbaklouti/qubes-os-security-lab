# Findings — X44-0113 (`xen/arch/x86/mm.c:2893-4363`, tree `r44`)

## LEAD X44-0113-01 | xen/arch/x86/mm.c:3093 | _get_page_type() calls _put_page_type() on an unvalidated page after IOMMU map/unmap failure

### Path from attacker to the line
1. PV64 guest hypercall entry `HYPERVISOR_mmuext_op` (`xen/include/hypercall-defs.c:263`) -> `do_mmuext_op()` (`xen/arch/x86/mm.c:3450`) -> `MMUEXT_PIN_L*_TABLE` (`mm.c:3580`) -> `get_page_type_preemptible()` (`mm.c:3175`) -> `_get_page_type()` (`mm.c:2895`) -> `mm.c:3093`.
2. Alternative paths: `HYPERVISOR_mmu_update` (`hypercall-defs.c:232`) -> `do_mmu_update()` (`mm.c:3986`) -> `mod_l1_entry()` (`mm.c:2223`) -> `get_page_from_l1e()` (`mm.c:1004`) -> `get_page_type()` (`mm.c:3158`) -> `_get_page_type()` (`mm.c:3093`); or `new_guest_cr3()` (`mm.c:3349`) -> `get_page_and_type_from_mfn()` (`mm.c:1069`) -> `_get_page_type()` (`mm.c:3093`); or `guest_physmap_add_page()` (`xen/arch/x86/mm/physmap.c:42`) -> `get_page_and_type()` -> `get_page_type()` -> `_get_page_type()` (`mm.c:3093`).

### What the attacker controls and what goes wrong
A PV domain with `need_iommu_pt_sync(d)` transitions one of its own pages (with type count 0) between `PGT_writable_page` and another type (`PGT_none`, `PGT_l1..l4_page_table`, or `PGT_seg_desc_page`). Because the old and new types differ, `_get_page_type()` clears `PGT_validated` and sets the new type with count 1 via `cmpxchg`:

```c
/* xen/arch/x86/mm.c:2927-2931 */
if ( (x & PGT_type_mask) != type )
{
    nx &= ~(PGT_type_mask | PGT_validated);
    nx |= type;
}
```

Then, before `PGT_validated` is set (lines 3122 / 3132), `_get_page_type()` updates the PV domain's IOMMU page tables:

```c
/* xen/arch/x86/mm.c:3073-3097 */
if ( unlikely(((x & PGT_type_mask) == PGT_writable_page) !=
              (type == PGT_writable_page)) )
{
    struct domain *d = page_get_owner(page);

    if ( d && unlikely(need_iommu_pt_sync(d)) && is_pv_domain(d) )
    {
        mfn_t mfn = page_to_mfn(page);

        if ( (x & PGT_type_mask) == PGT_writable_page )
            rc = iommu_legacy_unmap(d, _dfn(mfn_x(mfn)),
                                    1UL << PAGE_ORDER_4K);
        else
            rc = iommu_legacy_map(d, _dfn(mfn_x(mfn)), mfn,
                                  1UL << PAGE_ORDER_4K,
                                  IOMMUF_readable | IOMMUF_writable);

        if ( unlikely(rc) )
        {
            _put_page_type(page, 0, NULL);
            goto out;
        }
    }
}
```

Inside `_put_page_type(page, 0, NULL)`:

```c
/* xen/arch/x86/mm.c:2813-2815 */
if ( !(flags & PTF_partial_set) )
    BUG_ON((x & PGT_partial) ||
           !((x & PGT_validated) || page_get_owner(page)->is_dying));
```

Consequences:
- **Host panic via `BUG_ON` (`shown`):** Because `flags == 0` (`PTF_partial_set` is clear) and `PGT_validated` was cleared at line 2929, `_put_page_type()` triggers `BUG_ON` at `mm.c:2814-2815` whenever `!d->is_dying`. Note that `iommu_unmap()`/`iommu_map()` (`xen/drivers/passthrough/iommu.c:438-441`) only call `domain_crash(d)` (which sets `is_shutting_down`/`is_shut_down`, not `is_dying`, and is skipped for `hardware_domain`).
- **Stale page type on dying domain / post-`f78ced6adb` recovery (`shown`):** When `d->is_dying` is true (or after upstream's `PTF_recovery` patch `f78ced6adb` skips the `BUG_ON`), `_put_page_type()` decrements count from 1 to 0 while leaving `type_info` set to the new `type` rather than restoring the prior type `x & PGT_type_mask`. If `iommu_legacy_unmap()` failed on a `PGT_writable_page -> PGT_l1_page_table` transition, `PGT_writable_page` is lost from `type_info`, so `cleanup_page_mappings()` (`mm.c:2480`) skips unmapping the frame and (for a still-live `hardware_domain`) a retry of `_get_page_type(page, PGT_l1_page_table)` skips `iommu_legacy_unmap()`.

### Preconditions under Qubes defaults
- Requires `is_pv_domain(d)` and `need_iommu_pt_sync(d)` (a PV domain with an active IOMMU, i.e., PCI passthrough), plus an `iommu_legacy_map()` or `iommu_legacy_unmap()` failure (such as `-ENOMEM` allocating an IOMMU page-table page or IOTLB flush error).
- Under Qubes OS defaults, `dom0` is PV64 with IOMMU (trusted), AppVMs are PVH (HVM mode, `is_pv_domain` false), driver domains (`sys-net`, `sys-usb`) are HVM (`is_pv_domain` false), and PV64 stub domains (`sys-net-dm`, `sys-usb-dm`) have no PCI devices passed through (`need_iommu_pt_sync` false).
- Could not establish whether any non-default Qubes configuration still runs a PV driver domain with PCI passthrough or whether a PV guest can reliably force `-ENOMEM` inside `iommu_legacy_map`/`iommu_legacy_unmap` without host memory pressure.

### Decisive observation for a lab test
In a PV domain with IOMMU page-table sync enabled (`need_iommu_pt_sync(d)` true, `!d->is_dying`), inject or trigger a non-zero return from `iommu_legacy_map()` or `iommu_legacy_unmap()` during a type transition between `PGT_writable_page` and `PGT_l1_page_table` (e.g. `MMUEXT_PIN_L1_TABLE`). Observe Xen hitting `BUG_ON` at `xen/arch/x86/mm.c:2814-2815` (`_put_page_type`) called from `_get_page_type` (`mm.c:3093`).

### Duplicate search
- Newest upstream tree (`ssh aws /srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): **Fixed upstream** by commit `f78ced6adbaef158b62a5d7a368f95368b36cc62` (2026-10-29, Jan Beulich, `"x86/mm: special-case IOMMU (un)mapping failure path in _get_page_type()"`), which introduces `PTF_recovery` (`1 << 1`) to bypass the `BUG_ON` at `mm.c:2814-2815` (note: `f78ced6adbae` is **absent** from both Qubes `r44` 4.22.0-1 and `r43` 4.19.6-9; it also does not restore the old `PGT_type_mask` on failure).
- `xsa-history.tsv`: lists `-` for `xen/arch/x86/mm.c` (git log shows `f78ced6adbae` fixes XSA-299 commit `c40b33d72630` breaking XSA-291 commit `fad0de9862`).
- Tracker grep (`/srv/qubes-lab/tracker`): **already tracked** as an absent upstream fix in `work/EXP-U68/covered-clean.md:89`, `work/EXP-U68/logs/source/patchcheck.txt:11,24`, and `work/EXP-U26/notes/02-pv-mmu-physdev.md:52`.

### Other tree (`r43`) comparison
`r43` (`xen/arch/x86/mm.c:3074-3097`) has the exact same unpatched code (`_put_page_type(page, 0, NULL);` at line 3094).

### Variants
- `xenidx.py similar r44:xen/arch/x86/mm.c:_get_page_type -k 10`: checked `_put_page_type` (`mm.c:2786-2892`), `validate_page` (`mm.c:2606-2685`, clears `type_info = 0` directly instead of calling `_put_page_type`), `_put_final_page_type` (`mm.c:2746-2783`), `get_page_and_type_from_mfn` (`mm.c:1055-1114`). None of the other sites calls `_put_page_type(page, 0, NULL)` on an unvalidated page.
- `xenidx.py query --tree r44 "iommu_legacy_map or iommu_legacy_unmap failure path calling put_page_type on unvalidated page" -k 10`: checked `cleanup_page_mappings` (`mm.c:2462-2515`, leaves `type_info` alone when `rc != 0` at lines 2496-2497 — safe) and `guest_physmap_add_page` (`xen/arch/x86/mm/physmap.c:18-54`, delegates to `get_page_and_type(..., PGT_writable_page)` which routes into `_get_page_type()`). No other callers have this bug.

### Optional features / modes / parameters
- PV domain with IOMMU (`is_pv_domain(d)` and `need_iommu_pt_sync(d)`): Qubes default for driver domains (`sys-net`, `sys-usb`) is `virt_mode=hvm` (`qubes-core-admin/templates/libvirt/xen.xml:10,38`), and stub domains are `LIBXL_DOMAIN_TYPE_PV` (`tools/libs/light/libxl_dm.c:2070`) without PCI passthrough; `dom0` is PV64 with IOMMU. A guest cannot change its domain type or attach PCI devices to itself.

### Ratings
- `defect: high` — Unconditional `BUG_ON` host crash on IOMMU map/unmap error in `_get_page_type()` (confirmed and patched upstream in `f78ced6adbae`, absent from `r43` and `r44`).
- `trigger under Qubes defaults: low` — Untrusted Qubes domains are either HVM/PVH (`!is_pv_domain`) or PV64 stub domains without PCI passthrough (`!need_iommu_pt_sync`), so only `dom0` (trusted) or a non-default PV driver domain hits this path; already recorded in the tracker.

---

## LEAD X44-0113-02 | xen/arch/x86/mm.c:3193 | put_old_guest_table() clears old_guest_table_partial on -EINTR, enabling type-refcount underflow or BUG_ON

### Path from attacker to the line
1. PV64 guest hypercall `HYPERVISOR_mmuext_op` (`xen/include/hypercall-defs.c:263`) -> `do_mmuext_op()` (`xen/arch/x86/mm.c:3450`) -> `put_old_guest_table(curr)` (`mm.c:3462`) -> `mm.c:3193`.
2. Also reachable from `HYPERVISOR_mmu_update` (`hypercall-defs.c:232`) -> `do_mmu_update()` (`mm.c:4004`), `new_guest_cr3()` (`mm.c:3334`, via `MMUEXT_NEW_BASEPTR` or trapped CR3 write in `pv/emul-priv-op.c:830`), `VCPUOP_initialise` -> `arch_set_info_guest()` (`xen/arch/x86/domain.c:1477`), and `vcpu_destroy_pagetables()` (`mm.c:3221`).

### What the attacker controls and what goes wrong
In a PV64 domain with at least two vCPUs, vCPU 0 first places an L2/L3/L4 page table `page` into `v0->arch.old_guest_table` with `v0->arch.old_guest_table_partial = true` (e.g. by getting preempted with `-ERESTART` during `MMUEXT_UNPIN_TABLE` at `mm.c:3663-3668`, during `MMUEXT_NEW_BASEPTR`/`new_guest_cr3` at `mm.c:3395-3396`, during `MMUEXT_NEW_USER_BASEPTR` at `mm.c:3739-3744`, or by failing `promote_l{2,3,4}_table` past slot 0 at `mm.c:1488-1489, 1630-1631, 1825-1826`). At this point, `page->u.inuse.type_info` is `PGT_lN_page_table | PGT_partial | 1`, and vCPU 0 does **not** hold a validated type reference — it only holds the cleanup responsibility for `PGT_partial` (`PTF_partial_set`).

When vCPU 0 resumes and enters `put_old_guest_table(v0)`:

```c
/* xen/arch/x86/mm.c:3178-3195 */
int put_old_guest_table(struct vcpu *v)
{
    int rc;

    if ( !v->arch.old_guest_table )
        return 0;

    rc = _put_page_type(v->arch.old_guest_table,
                        PTF_preemptible |
                        ( v->arch.old_guest_table_partial ?
                          PTF_partial_set : 0 ),
                        v->arch.old_guest_ptpg);

    if ( rc == -ERESTART || rc == -EINTR )
    {
        v->arch.old_guest_table_partial = (rc == -ERESTART);
        return -ERESTART;
    }
```

Inside `_put_page_type()` (`mm.c:2813-2890`), vCPU 0 reads `x = PGT_lN | PGT_partial | 1`, sets `nx = x & ~(PGT_validated | PGT_partial)` (`mm.c:2836`), and attempts `cmpxchg(&page->u.inuse.type_info, x, nx)` (`mm.c:2837`). If vCPU 1 concurrently invokes `_get_page_type(page, PGT_lN, true)` (e.g. via `MMUEXT_PIN_L4_TABLE` or `MMUEXT_NEW_BASEPTR`) and wins the `cmpxchg` at `mm.c:3005` (clearing `PGT_partial` to claim validation), then vCPU 0's `cmpxchg` at `mm.c:2837` fails and breaks out of the `switch` to:

```c
/* xen/arch/x86/mm.c:2889-2890 */
if ( preemptible && hypercall_preempt_check() )
    return -EINTR;
```

Because `hypercall_preempt_check()` (`xen/include/xen/sched.h:954-957`) tests `softirq_pending(smp_processor_id()) | local_events_need_delivery()`, the guest can keep an unmasked pending event on vCPU 0 so `hypercall_preempt_check()` evaluates true whenever `cmpxchg` fails, causing `_put_page_type()` to return `-EINTR` without having modified `page`.

Back in `put_old_guest_table()` at `mm.c:3193`, `(rc == -ERESTART)` evaluates to **`false`** for `rc == -EINTR`, unconditionally overwriting `v0->arch.old_guest_table_partial` from `true` to **`false`** while keeping `v0->arch.old_guest_table = page`.

On vCPU 0's next continuation, `put_old_guest_table(v0)` calls `_put_page_type(page, PTF_preemptible, NULL)` **without `PTF_partial_set`** — even though vCPU 0 never owned a validated type reference.

Consequences:
- **Type reference count underflow and active page-table use-after-free (`shown`):** If vCPU 1 finished validating `page` and installed it as `v1->arch.guest_table` (active CR3 via `MMUEXT_NEW_BASEPTR`) or pinned it (`MMUEXT_PIN_L4_TABLE`) so `page->u.inuse.type_info == PGT_l4_page_table | PGT_validated | 1`, vCPU 0's resumed `_put_page_type()` passes the `BUG_ON` at `mm.c:2814-2815` (since `PGT_validated` is set and `PGT_partial` is clear), decrements the type count from 1 to 0, and devalidates `page`. `page` now has type count 0 while still loaded as vCPU 1's active hardware CR3 (or pinned). The guest can then acquire `PGT_writable_page` on `page` (`_get_page_type` sees type count 0) and write arbitrary page-table entries directly into live hardware page tables, yielding arbitrary host physical memory read/write (`inferred` from active CR3 page becoming writable).
- **Host panic via `BUG_ON` (`shown`):** If on vCPU 0's continuation `page` still has `PGT_partial` set or `PGT_validated` clear (and `!d->is_dying`), `_put_page_type()` with `PTF_partial_set` clear hits `BUG_ON((x & PGT_partial) || !((x & PGT_validated) || page_get_owner(page)->is_dying))` at `mm.c:2814-2815`. If `page` is locked (`page_lock`) when underflowed to count 1, a subsequent drop hits `case PGT_locked:` -> `-EILSEQ` -> `BUG_ON(rc)` at `mm.c:3400/3672/3748` (`shown`).

### Preconditions under Qubes defaults
- Requires a PV64 domain with **at least 2 vCPUs** (`d->max_vcpus >= 2`) so a second vCPU can concurrently race `_get_page_type()` against vCPU 0's `put_old_guest_table()`.
- Under Qubes OS defaults, AppVMs are PVH (`virt_mode=pvh`), driver/HVM qubes are HVM (`virt_mode=hvm`), and PV64 stub domains are hard-coded to `dm_config->b_info.max_vcpus = 1` in `tools/libs/light/libxl_dm.c:2085`. A 1-vCPU PV64 stubdom cannot self-contend on `page->u.inuse.type_info` in `_put_page_type()`.
- Applies immediately to any non-default multi-vCPU PV64 qube (`qvm-prefs <vm> virt_mode pv`, default `vcpus=2`) and to standard multi-vCPU PV64 guests on Xen.
- Could not establish any single-vCPU path that causes `_put_page_type(page, PTF_preemptible | PTF_partial_set, NULL)` to return `-EINTR`: on 1 vCPU, `cmpxchg` at `mm.c:2837` cannot fail, `PGT_locked | 1` is unreachable with count 1, and in `demote_l{2,3,4}_table` (`mm.c:1862-1999`) preemption checks run only after `i--` (so `i < L*_PAGETABLE_ENTRIES - 1` converts `-EINTR` to `-ERESTART`).

### Decisive observation for a lab test
In a 2-vCPU PV64 domain, arrange for vCPU 0 to hold a partially demoted L4 (or L2/L3) page table in `v0->arch.old_guest_table` with `old_guest_table_partial == true` and a pending event making `local_events_need_delivery()` true, while vCPU 1 concurrently pins or loads the same page table via `MMUEXT_PIN_L4_TABLE` / `MMUEXT_NEW_BASEPTR`. Observe either (a) Xen panicking at `BUG_ON` `xen/arch/x86/mm.c:2814-2815` on vCPU 0's continuation, or (b) after vCPU 1 pins/loads `page`, `page`'s `type_info` dropping to count 0 while `PGT_pinned` remains set or `v1->arch.guest_table` still points to `page`, allowing `MMUEXT_CLEAR_PAGE` or a writable L1 mapping to succeed on the pinned/active page table.

### Duplicate search
- Newest upstream tree (`ssh aws /srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): **Not fixed.** `git log -L :put_old_guest_table:xen/arch/x86/mm.c` shows `put_old_guest_table` has not been changed since XSA-299 commit `c40b33d726` (`"x86/mm: Don't drop a type ref unless you held a ref to begin with"`), and line 3207 in staging still reads `v->arch.old_guest_table_partial = (rc == -ERESTART);`.
- `xsa-history.tsv`: lists `-` for `xen/arch/x86/mm.c`.
- Tracker grep (`/srv/qubes-lab/tracker`): **Not reported.** Only incidental mentions in `work/EXP-U26/notes/02-pv-mmu-physdev.md:29` and `work/XV-PILOT-C/VARIANTS.md:25` (checked for a different grant-table pattern); this defect is absent from all advisories and prior findings.

### Other tree (`r43`) comparison
`r43` (`xen/arch/x86/mm.c:3179-3216`) has the exact same vulnerable code at line 3194.

### Variants
- `xenidx.py similar r44:xen/arch/x86/mm.c:put_old_guest_table -k 10` and `xenidx.py query --tree r44 "put_page_type preemptible EINTR ERESTART partial page table cleanup state flag" -k 10`:
  - Checked `vcpu_destroy_pagetables` (`mm.c:3273-3280`), `new_guest_cr3` (`mm.c:3390-3398`), `do_mmuext_op` `MMUEXT_UNPIN_TABLE` (`mm.c:3658-3670`) and `MMUEXT_NEW_USER_BASEPTR` (`mm.c:3734-3746`): all call `put_page_and_type_preemptible(page)` starting from an owned full validated ref (not `PTF_partial_set`), so setting `old_guest_table_partial = (rc == -ERESTART)` is valid there.
  - Checked `arch_set_info_guest` (`xen/arch/x86/domain.c:1565-1570`): stores a validated table with `old_guest_table_partial = false` — safe.
  - **Related sibling defect found outside this chunk** during variant check of `_put_final_page_type` (`mm.c:2746-2783`) and `demote_l{2,3,4}_table` (`mm.c:1862-1999`): when `devalidate_page` runs on a page with `PGT_partial` set and `nr_validated_ptes == L*_PAGETABLE_ENTRIES - 1` (`511`) and `partial_flags == PTF_partial_set` (e.g. an L3 page table whose slot 511 failed or paused promotion inside its L2 child), if a concurrent vCPU causes the recursive `_put_page_type()` on slot 511's child to return `-EINTR` (`mm.c:2889-2890`), `demote_l3_table` (`mm.c:1952`, `i < L3_PAGETABLE_ENTRIES - 1` is false for `i == 511`) returns `-EINTR` to `_put_final_page_type()`, where `mm.c:2767-2773` sets `page->u.inuse.type_info |= PGT_validated;` on a page that came in with `PGT_partial` (never validated, with an unvalidated/invalid child table at slot 511). Same applies to `demote_l2_table:1904` and `demote_l4_table:1983`. (Out of this chunk's line range; noted here for follow-up / chunk covering `mm.c:1862-2892`.)

### Optional features / modes / parameters
- PV64 domain with `>= 2` vCPUs: Qubes default for HVM stub domains is `LIBXL_DOMAIN_TYPE_PV` with `dm_config->b_info.max_vcpus = 1` (`tools/libs/light/libxl_dm.c:2070,2085`); Qubes default `virt_mode` for AppVMs is `pvh` and for PCI/HVM qubes is `hvm` (`qubes-core-admin/templates/libvirt/xen.xml:38-57`). A guest cannot change its own `max_vcpus` or `virt_mode`; only an admin creating a `virt_mode=pv` qube (`vcpus >= 2`, default `vcpus=2`) or raising stubdom vCPUs exposes >=2 PV64 vCPUs.
- `CONFIG_PV=y` in `xen/.config` (enabled by default in Qubes).

### Ratings
- `defect: high` — Unfixed zero-day in `r43`, `r44`, and upstream Xen staging (`119f9b8f47`): incomplete XSA-299 handling in `put_old_guest_table()` causes type-refcount underflow on active page tables (full PV64-to-Xen hypervisor escape) or `BUG_ON` host panic.
- `trigger under Qubes defaults: low` — Requires a PV64 domain with >=2 vCPUs, whereas Qubes OS default PV64 stub domains are created with `max_vcpus = 1` (`libxl_dm.c:2085`) and default user qubes are PVH/HVM. (High if a user configures any multi-vCPU `virt_mode=pv` qube.)

---

## LEAD X44-0113-03 | xen/arch/x86/mm.c:3441 | vcpumask_to_pcpumask() indexes d->vcpu[vcpu_id] without domain_vcpu()/array_index_nospec()

### Path from attacker to the line
1. PV64 stub domain hypercall `HYPERVISOR_mmuext_op` (`xen/include/hypercall-defs.c:263`) -> `do_mmuext_op()` (`xen/arch/x86/mm.c:3450`) -> `MMUEXT_TLB_FLUSH_MULTI` or `MMUEXT_INVLPG_MULTI` (`mm.c:3770-3780`) -> `vcpumask_to_pcpumask()` (`mm.c:3410`) -> `mm.c:3441`.
2. Alternative path: PV64 stub domain hypercall `HYPERVISOR_update_va_mapping` / `HYPERVISOR_update_va_mapping_otherdomain` (`hypercall-defs.c:245, 257`) with `UVMF_MULTI` -> `__do_update_va_mapping()` (`mm.c:4538, 4558`) -> `vcpumask_to_pcpumask()` (`mm.c:3441`).

### What the attacker controls and what goes wrong
The guest supplies a pointer `bmap` (`op.arg2.vcpumask`) to a bitmap in guest memory. `vcpumask_to_pcpumask()` copies 64-bit words into `vmask` (`mm.c:3426`) and extracts set bit positions `vcpu_id` (`0..63` for `offs == 0`):

```c
/* xen/arch/x86/mm.c:3434-3446 */
for_each_set_bit ( vcpu_id, vmask )
{
    unsigned int cpu;

    vcpu_id += vcpu_bias;
    if ( (vcpu_id >= d->max_vcpus) )
        return 0;
    if ( (v = d->vcpu[vcpu_id]) == NULL )
        continue;
    cpu = read_atomic(&v->dirty_cpu);
    if ( is_vcpu_dirty_cpu(cpu) )
        __cpumask_set_cpu(cpu, pmask);
}
```

Xen's own `domain_vcpu()` helper (`xen/include/xen/sched.h:1091-1097`) protects `d->vcpu[vcpu_id]` with `array_index_nospec(vcpu_id, d->max_vcpus)`. Here, `vcpumask_to_pcpumask()` uses a bare bounds check followed directly by `d->vcpu[vcpu_id]` without `domain_vcpu()` or `array_index_nospec()`.

Consequences:
- **Speculative out-of-bounds read and cache-side-channel gadget (`shown` for missing nospec barrier and dependent load/bit-test, `inferred` for microarchitectural secret recovery):** In a default 1-vCPU PV64 stub domain (`d->max_vcpus == 1`), `d->vcpu` is a single 8-byte pointer allocation (`xzalloc_array(struct vcpu *, 1)`). By setting any bit `1..63` in `vmask`, the guest can supply `vcpu_id` up to 63. Under branch misprediction past `mm.c:3439`, the CPU speculatively loads `v = d->vcpu[vcpu_id]` (up to 504 bytes past `d->vcpu`), dereferences `cpu = read_atomic(&v->dirty_cpu)`, checks `cpu != VCPU_CPU_CLEAN` (`sched.h:1043`), and executes `__cpumask_set_cpu(cpu, pmask)` (a data-dependent memory access indexed by the 32-bit secret `cpu` relative to `this_cpu(scratch_cpumask)`).

### Preconditions under Qubes defaults
- Any PV64 domain, including every default 1-vCPU PV64 stub domain (`sys-net-dm`, `sys-usb-dm`, any HVM qube's stubdom). No special config or privileges required (`foreigndom = DOMID_SELF`).
- Requires Spectre v1 speculative execution on the host CPU (dependent on CPU microarchitecture and branch-predictor training; not verified on hardware).

### Decisive observation for a lab test
Inspect compiled `xen-syms` disassembly of `vcpumask_to_pcpumask` to confirm no `sbb`/`and` speculation mask or `lfence` guards `d->vcpu[vcpu_id]` between `cmp max_vcpus` and the `d->vcpu[]` load; in a PV64 stubdom (`max_vcpus == 1`), calling `MMUEXT_TLB_FLUSH_MULTI` with `vmask = 1UL << k` (`1 <= k <= 63`) returns 0 cleanly after reaching line 3439.

### Duplicate search
- Newest upstream tree (`ssh aws /srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): **Not fixed.** `git log -L :vcpumask_to_pcpumask:xen/arch/x86/mm.c` shows commit `78ce2be733` (`"x86/mm: Improve bitops in vcpumask_to_pcpumask()"`) converted `ffsl` to `for_each_set_bit`, leaving `d->vcpu[vcpu_id]` without `domain_vcpu()`/`array_index_nospec()` at line 3457 of staging.
- `xsa-history.tsv`: lists `-` for `xen/arch/x86/mm.c`.
- Tracker grep (`/srv/qubes-lab/tracker`): **Not reported.** Only a one-line summary in `work/EXP-U26/notes/02-pv-mmu-physdev.md:30` noting the architectural `max_vcpus` check.

### Other tree (`r43`) comparison
`r43` (`xen/arch/x86/mm.c:3411-3451`) has the exact same missing `array_index_nospec`/`domain_vcpu()` at line 3444 (using `ffsl` instead of `for_each_set_bit`).

### Variants
- `xenidx.py similar r44:xen/arch/x86/mm.c:vcpumask_to_pcpumask -k 10`: checked `viridian.c:vpmask_set` (`553-573`, bounds-checked against `HVM_MAX_VCPUS` writing fixed bitmap, not indexing `d->vcpu[]`) and `bitmap.c:xenctl_bitmap_to_cpumask` (`457-474`, domctl/sysctl).
- `xenidx.py query --tree r44 "guest controlled vcpu bitmap or vcpu id indexing domain vcpu array without array_index_nospec" -k 10` plus `grep 'd->vcpu\['`: confirmed `xen/include/xen/sched.h:1091-1097` (`domain_vcpu`) uses `array_index_nospec(vcpu_id, d->max_vcpus)`, while several sites outside this chunk also index `d->vcpu[]` directly without `domain_vcpu()` (e.g., `xen/arch/x86/hvm/dm.c:307` in `inject_event`, `xen/arch/x86/hvm/hvm.c:817,1035,1285,1495`, `xen/arch/x86/cpu/vpmu.c:572,620`).

### Optional features / modes / parameters
- PV64 stub domain: enabled by default in Qubes OS for all HVM qubes (`sys-net`, `sys-usb`, etc.; `tools/libs/light/libxl_dm.c:2070`), `CONFIG_PV=y` in `xen/.config`. Guest cannot disable or change it.
- Host CPU speculative execution (Spectre v1): hardware-dependent (present on standard Intel/AMD x86_64 CPUs; not disabled globally in Xen).

### Ratings
- `defect: medium` — Missing Spectre v1 `array_index_nospec()` / `domain_vcpu()` hardening on a guest-controlled `d->vcpu[]` index where Xen's own `domain_vcpu()` applies it, with a dependent double-load gadget (`v->dirty_cpu` -> `__cpumask_set_cpu`).
- `trigger under Qubes defaults: high` — Directly reachable from any default 1-vCPU PV64 stub domain (`sys-net-dm`, `sys-usb-dm`, any HVM stubdom) with zero extra configuration (microarchitectural leakage rate depends on host CPU).

---

## LEAD X44-0113-04 | xen/arch/x86/mm.c:4236 | MMU_MACHPHYS_UPDATE allows foreigndom=DOMID_IO under dummy XSM, letting any PV64 stubdom overwrite global dom_io M2P entries

### Path from attacker to the line
1. PV64 stub domain hypercall `HYPERVISOR_mmu_update(ureqs, count, pdone, DOMID_IO)` (`xen/include/hypercall-defs.c:232`) -> `do_mmu_update()` (`xen/arch/x86/mm.c:3986`) -> `get_pg_owner((uint16_t)DOMID_IO)` (`mm.c:4052`, `xen/common/page_alloc.c:2928-2929`) -> `case MMU_MACHPHYS_UPDATE:` (`mm.c:4217`) -> `xsm_mmu_update(XSM_TARGET, d, NULL, dom_io, XSM_MMU_MACHPHYS_UPDATE)` (`mm.c:4236`, `xen/include/xsm/dummy.h:646-656`) -> `get_page_from_mfn(mfn, dom_io)` (`mm.c:4242`) -> `set_gpfn_from_mfn(mfn_x(mfn), gpfn)` (`mm.c:4251`).

### What the attacker controls and what goes wrong
Any unprivileged PV64 domain (including every PV64 stub domain in Qubes OS, with zero `iomem` permissions) invokes `HYPERVISOR_mmu_update` with `foreigndom = DOMID_IO` (`0x7ff1U`, upper 16 bits 0 so `pt_owner = d`) and requests `req.ptr = (mfn << PAGE_SHIFT) | MMU_MACHPHYS_UPDATE`, `req.val = gpfn` (any attacker-chosen 64-bit value):

```c
/* xen/arch/x86/mm.c:4052-4056 */
if ( (pg_owner = get_pg_owner((uint16_t)foreigndom)) == NULL )
{
    rc = -ESRCH;
    goto out;
}
...
/* xen/arch/x86/mm.c:4217-4255 */
case MMU_MACHPHYS_UPDATE:
    if ( unlikely(d != pt_owner) )
    {
        rc = -EPERM;
        break;
    }

    if ( unlikely(paging_mode_translate(pg_owner)) )
    {
        rc = -EINVAL;
        break;
    }

    mfn = maddr_to_mfn(req.ptr);
    gpfn = req.val;

    xsm_needed |= XSM_MMU_MACHPHYS_UPDATE;
    if ( xsm_needed != xsm_checked )
    {
        rc = xsm_mmu_update(XSM_TARGET, d, NULL, pg_owner, xsm_needed);
        if ( rc )
            break;
        xsm_checked = xsm_needed;
    }

    page = get_page_from_mfn(mfn, pg_owner);
    if ( unlikely(!page) )
    {
        gdprintk(XENLOG_WARNING,
                 "Could not get page for mach->phys update\n");
        rc = -EINVAL;
        break;
    }

    set_gpfn_from_mfn(mfn_x(mfn), gpfn);
    paging_mark_pfn_dirty(pg_owner, _pfn(gpfn));

    put_page(page);
    break;
```

And in the default dummy XSM policy (`# CONFIG_XSM is not set` in Qubes `xen/.config`):

```c
/* xen/include/xsm/dummy.h:646-656 */
static XSM_INLINE int cf_check xsm_mmu_update(
    XSM_DEFAULT_ARG struct domain *d, struct domain *t, struct domain *f,
    uint32_t flags)
{
    int rc = 0;
    XSM_ASSERT_ACTION(XSM_TARGET);
    if ( f != dom_io )
        rc = xsm_default_action(action, d, f);
    if ( evaluate_nospec(t) && !rc )
        rc = xsm_default_action(action, d, t);
    return rc;
}
```

Because:
1. `get_pg_owner(DOMID_IO)` (`xen/common/page_alloc.c:2928-2929`) returns `dom_io` to any caller;
2. `paging_mode_translate(dom_io)` is `false`;
3. `xsm_mmu_update()` in `dummy.h:652` unconditionally skips `xsm_default_action(XSM_TARGET, d, f)` when `f == dom_io` (even when `flags & XSM_MMU_MACHPHYS_UPDATE` is set, unlike `flask_mmu_update()` in `xen/xsm/flask/hooks.c:1770-1774` which checks `MMU__UPDATEMP`), and `t` is `NULL`, so `xsm_mmu_update()` returns `0`;
4. `MMU_MACHPHYS_UPDATE` has neither a `pg_owner == dom_io` rejection nor an `iomem_access_permitted()` check (unlike `MMU_NORMAL_PT_UPDATE` -> `get_page_from_l1e()` at `mm.c:882-909`);
5. At boot, `arch_init_memory()` (`mm.c:265-330`) calls `assign_io_page()` on every frame in the low 1 MiB (`mfn 0..255`) and every e820 non-RAM, non-UNUSABLE hole below `max_page` (BIOS, ACPI, reserved, PCI MMIO regions), setting `page_set_owner(page, dom_io)`, `page->count_info |= PGC_allocated | 1`, and `machine_to_phys_mapping[mfn] = INVALID_M2P_ENTRY`;
6. Therefore `get_page_from_mfn(mfn, dom_io)` succeeds for every `dom_io` frame, and `set_gpfn_from_mfn(mfn_x(mfn), gpfn)` (`xen/arch/x86/x86_64/mm.c:1344-1364`) writes the attacker's arbitrary 64-bit `gpfn` directly into the global host M2P table `machine_to_phys_mapping[mfn]`.

Consequences:
- **Unauthorized write to host-global M2P table (`shown`):** Any unprivileged PV64 stub domain can arbitrarily overwrite `machine_to_phys_mapping[mfn]` for all `dom_io`-owned MFNs (at least 256 entries / 2 KiB in low 1 MiB, plus all e820 reserved/ACPI/MMIO holes below `max_page`), breaking the invariant set by `assign_io_page()` (`mm.c:267`) that `dom_io` MFNs hold `INVALID_M2P_ENTRY`.
- **Cross-qube unauthorized shared read/write memory channel between isolated PV64 stub domains (`shown` for RO M2P mapping in Xen + write via `MMU_MACHPHYS_UPDATE`; `inferred` for Linux stubdom guest access):** `new_guest_cr3()` (`mm.c:3366-3367`) and `arch_set_info_guest()` (`domain.c:1530-1531`) map `machine_to_phys_mapping` read-only (`RO_MPT_VIRT_START`) into every PV64 domain that does not set `VMASST_TYPE_m2p_strict` (default for Linux PV64 kernels). Two completely isolated HVM qubes' PV64 stub domains (e.g., `sys-net-dm` and another HVM qube's stubdom) can read and write arbitrary 64-bit words through `dom_io` M2P slots directly via hypervisor-owned memory with no grant, event channel, or qrexec link.
- **Corruption of PV64 `dom0`'s M2P view of low-1MiB / ACPI / MMIO / PCI BAR frames (`inferred`):** PV64 `dom0` Linux reads the same global `machine_to_phys_mapping[mfn]` via `RO_MPT_VIRT_START` in `mfn_to_pfn()`/`mfn_to_pfn_no_override()`/`pte_pfn()`, relying on `INVALID_M2P_ENTRY` to distinguish I/O/identity frames from RAM or foreign frames; overwriting those entries to non-`INVALID_M2P_ENTRY` values (e.g. a valid `dom0` RAM PFN) can misclassify low-1MiB / ACPI / MMIO pages mapped in `dom0`.

### Preconditions under Qubes defaults
- Requires only a single unprivileged PV64 domain — satisfied by **every** HVM qube's default PV64 stub domain (`sys-net-dm`, `sys-usb-dm`, any HVM qube's `-dm` domain) under 100% stock Qubes OS defaults.
- Requires `# CONFIG_XSM is not set` (dummy XSM policy) — **the Qubes OS default** (`xen/.config`).
- Requires `CONFIG_PV=y` — **the Qubes OS default** (`xen/.config`).
- Requires `dom_io` pages below `max_page` — **always present** (`mfn 0..255` unconditionally assigned to `dom_io` in `arch_init_memory()` at `mm.c:294-295`, plus e820 holes at `mm.c:301-330`).
- Could not establish in source alone the exact degree of dom0 Linux kernel failure (crash vs wrong `pte_pfn`/DMA translation) on a live Qubes dom0 when specific `dom_io` M2P slots (e.g. ACPI/VGA/PCI BAR below `max_page`) are overwritten; that is for lab verification.

### Decisive observation for a lab test
From an unprivileged default 1-vCPU PV64 stub domain (such as `sys-net-dm`, with no `iomem` permissions), issue `HYPERVISOR_mmu_update` with `foreigndom = DOMID_IO`, `req.ptr = (mfn << PAGE_SHIFT) | MMU_MACHPHYS_UPDATE` for a `dom_io` MFN (e.g. `mfn = 0x10` in the low 1 MiB), and `req.val = 0x123456789abcdef0UL`. Observe (1) the hypercall returns `0` (not `-EPERM`/`-EINVAL`), (2) reading `machine_to_phys_mapping[0x10]` (`RO_MPT_VIRT_START`) from a second, completely isolated PV64 stub domain and from `dom0` returns `0x123456789abcdef0UL` instead of `INVALID_M2P_ENTRY` (`~0UL`).

### Duplicate search
- Newest upstream tree (`ssh aws /srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): **Not fixed.** `xen/arch/x86/mm.c:4240-4265` and `xen/include/xsm/dummy.h:675-686` still have the exact same code; `git log -S XSM_MMU_MACHPHYS_UPDATE` shows only `aaba7a677d` (`"arch/x86: use XSM hooks for get_pg_owner access checks"`).
- `xsa-history.tsv`: lists `-` for `xen/arch/x86/mm.c` (older XSA-113 from 2014 was a page reference leak on `MMU_MACHPHYS_UPDATE`, unrelated).
- Tracker grep (`/srv/qubes-lab/tracker`): **Not reported.** Earlier `EXP-U26` tested `MMU_MACHPHYS_UPDATE` only with `foreigndom = target` (`-EINVAL`, `work/FINDINGS-R2-CORE-A2/docs.patch:5740`) and `docs/audits/dom0-core-and-xen-notes-2026-12-13.md:83` mistakenly assumed "`get_pg_owner` handing `DOMID_XEN` or `DOMID_IO` to unprivileged callers is refused later by the target checks."

### Other tree (`r43`) comparison
`r43` (`xen/arch/x86/mm.c:4220-4258` and `xen/include/xsm/dummy.h:651-662`) has the exact same vulnerable code.

### Variants
- `xenidx.py similar r44:xen/arch/x86/mm.c:do_mmu_update -k 10` and `xenidx.py query --tree r44 "xsm check skipping dom_io foreign domain allowing m2p or page modification" -k 10`, plus `grep 'dom_io' xen/include/xsm/`:
  - Checked `xen/include/xsm/dummy.h`: `xsm_mmu_update` (`dummy.h:652`) is the **only** hook in `xen/include/xsm/` that exempts `dom_io`.
  - Checked `do_mmuext_op` (`mm.c:3498-3504`): rejects `dom_io` via `!is_pv_domain(pg_owner)` AND `xsm_mmuext_op` does not exempt `dom_io` — safe.
  - Checked `__do_update_va_mapping` (`mm.c:4470-4569`): calls `xsm_update_va_mapping` which does NOT exempt `dom_io`, and `mod_l1_entry` -> `get_page_from_l1e` checks `iomem_access_permitted` — safe.
  - Checked `do_mmu_update` `MMU_NORMAL_PT_UPDATE` / `PRESERVE_AD` / `NO_TRANSLATE` (`mm.c:4081-4166`): L2/L3/L4 require `pg_owner == pt_owner`, and L1 calls `get_page_from_l1e()` (`mm.c:882-909`) which reverts `pg_owner = dom_io` to `curr->domain` and enforces `iomem_access_permitted` — safe.
  - Checked `xen/common/memory.c:xatp_permission_check` (`1257-1271`): requires `paging_mode_translate(d)` and `xsm_add_to_physmap` (no `dom_io` exemption) — safe.

### Optional features / modes / parameters
- XSM / FLASK (`CONFIG_XSM`): Qubes default is `# CONFIG_XSM is not set` (`xen/.config`), enabling `xen/include/xsm/dummy.h`. Guest cannot change it.
- PV64 stub domains (`CONFIG_PV=y` in `xen/.config`, `LIBXL_DOMAIN_TYPE_PV` in `tools/libs/light/libxl_dm.c:2070`): enabled by default in Qubes OS for all HVM qubes (`sys-net`, `sys-usb`, etc.). Guest cannot change it.
- `VMASST_TYPE_m2p_strict`: off by default (`qubes-vmm-xen-stubdom-linux` and PV64 Linux do not enable it, so `fill_ro_mpt()` maps `RO_MPT_VIRT_START` into dom0 and every PV64 stubdom). A guest controls its own `VM_ASSIST` flags (so a malicious stubdom can always read `RO_MPT_VIRT_START` by not enabling `m2p_strict`).

### Ratings
- `defect: high` — Unfixed zero-day in `r43`, `r44`, and upstream Xen staging (`119f9b8f47`): missing `dom_io` check in `MMU_MACHPHYS_UPDATE` / `xsm_mmu_update` breaks XSM isolation and allows arbitrary unprivileged writes to Xen's global M2P table for all `dom_io` pages.
- `trigger under Qubes defaults: high` — Deterministic single-hypercall trigger from any default 1-vCPU PV64 stub domain (`sys-net-dm`, `sys-usb-dm`, any HVM stubdom) with zero special configuration, enabling cross-stubdom shared memory and `dom0` `dom_io` M2P corruption.

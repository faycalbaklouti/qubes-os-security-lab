# Findings: X44-0002 (`xen/arch/x86/domain.c:1-1110`, tree `r44`)

## LEAD X44-0002-01 | xen/arch/x86/domain.c:1091 | arch_domain_soft_reset() acquires domain_lock under host p2m_lock (ABBA deadlock) and skips time-area teardown when shared_info is unmapped

### Path from attacker to the line
1. An untrusted HVM or PVH qube kernel calls `HYPERVISOR_sched_op(SCHEDOP_shutdown, { .reason = SHUTDOWN_soft_reset })` (reason `5`), reaching `do_sched_op()` (`xen/common/sched/core.c:1935`) -> `domain_shutdown(d, SHUTDOWN_soft_reset)` (`xen/common/domain.c:1381`), which pauses all vCPUs (`v->paused_for_shutdown = 1`) and raises `VIRQ_DOM_EXC` to dom0. Alternatively, a compromised HVM stub domain triggers the same shutdown on its target domain `d` via `SCHEDOP_remote_shutdown` (`xen/common/sched/core.c:1988`, `xsm_schedop_shutdown(XSM_DM_PRIV, current->domain, d)`) or `XEN_DMOP_remote_shutdown` (`xen/arch/x86/hvm/dm.c:554`, `xsm_dm_op(XSM_DM_PRIV, d)`).
2. In dom0, Qubes OS's shipped `libvirt_driver_libxl.so` (`libxlDomainShutdownThread`, verified in `objdump -d /usr/lib64/libvirt/connection-driver/libvirt_driver_libxl.so` at `0x1454b`/`0x14698`/`0x14708`) matches `ev->u.domain_shutdown.shutdown_reason == 5` (`LIBXL_SHUTDOWN_REASON_SOFT_RESET`) and unconditionally calls `libxl_domain_soft_reset()` (`tools/libs/light/libxl_create.c:2471`) -> `do_domain_soft_reset()` (`libxl_create.c:2270`) -> `soft_reset_dm_suspended()` (`libxl_create.c:2369`) -> `libxl__domain_destroy()` (`tools/libs/light/libxl_domain.c:1158`) -> `libxl__destroy_domid()` (`libxl_domain.c:1643`) -> `xc_domain_soft_reset()`.
3. `xc_domain_soft_reset()` invokes `do_domctl(XEN_DOMCTL_soft_reset)` (`xen/common/domctl.c:743`, holding `domctl_lock`) -> `domain_soft_reset(d, false)` (`xen/common/domain.c:1776, 1805`) -> `arch_domain_soft_reset(d)` (`xen/arch/x86/domain.c:1003`).
4. Inside `arch_domain_soft_reset(d)`, execution reaches `if ( gfn_eq(gfn, INVALID_GFN) ) goto exit_put_page;` (`xen/arch/x86/domain.c:1048-1049`), or when `shared_info` is mapped in `d`'s physmap, acquires `p2m_lock(hostp2m)` via `get_gfn_query()` (`domain.c:1051` -> `xen/arch/x86/mm/p2m.c:306` -> `xen/arch/x86/mm/mm-locks.h:331`) and holds it across `unmap_guest_area(v, &v->arch.time_guest_area)` (`domain.c:1094` -> `xen/common/domain.c:1974` `domain_lock(d)`) before calling `put_gfn()` at `domain.c:1098`.

Opposite lock-order path (`domain_lock(d)` -> `p2m_lock(hostp2m)`):
- Guest vCPU writes `APIC_DM_STARTUP` to its vLAPIC ICR (`xen/arch/x86/hvm/vlapic.c:508-517`), scheduling `v->arch.hvm.vlapic.init_sipi.tasklet` (`vlapic_init_sipi_action`, `vlapic.c:313`). That tasklet runs in idle-vCPU context and is only killed in `vlapic_destroy()` (`vlapic.c:1725`), not during `domain_shutdown()`, `domain_pause()`, or `domain_soft_reset()`. It calls `vlapic_init_sipi_one()` (`vlapic.c:300`) -> `hvm_vcpu_reset_state()` (`xen/arch/x86/hvm/hvm.c:3966`, acquires `domain_lock(d)`) -> `paging_update_paging_modes()` (`hvm.c:4030`) -> `hap_update_paging_modes()` (`xen/arch/x86/mm/hap/hap.c:790`, calls `get_gfn(d, cr3_gfn, &t)` -> acquires `p2m_lock(hostp2m)`).
- A second opposite-order path without `domctl_lock` is `HVMOP_set_param(d, HVM_PARAM_ACPI_S_STATE, 3)` (`xen/arch/x86/hvm/hvm.c:4276`, allowed for a stub domain on its target by `xsm_hvm_param(XSM_TARGET, d)` at `hvm.c:4137`) -> `hvm_s3_suspend(d)` (`hvm.c:4045` `domain_lock(d)` -> `4060` `vcpu_reset(v)` clearing `v->is_initialised` -> `4071` `hvm_vcpu_reset_state()` -> `4030` -> `hap.c:790` `get_gfn()` -> `p2m_lock(hostp2m)`).

### What the attacker controls and what goes wrong
The guest controls whether `d->shared_info` is mapped in its physmap (`XENMAPSPACE_shared_info` / `XENMEM_remove_from_physmap`), whether `v->arch.time_info_guest` / `v->arch.time_guest_area` are registered (`VCPUOP_register_vcpu_time_memory_area` / `VCPUOP_register_vcpu_time_phys_area`), vLAPIC `APIC_DM_STARTUP` IPIs to an uninitialised AP, and when `SHUTDOWN_soft_reset` is requested.

Quoted code from `/srv/lanes/xenwave/trees/r44/xen/arch/x86/domain.c:1041-1102`:
```c
    mfn = page_to_mfn(page);
    gfn = mfn_to_gfn(d, mfn);

    /*
     * gfn == INVALID_GFN indicates that the shared_info page was never mapped
     * to the domain's address space and there is nothing to replace.
     */
    if ( gfn_eq(gfn, INVALID_GFN) )
        goto exit_put_page;

    if ( !mfn_eq(get_gfn_query(d, gfn_x(gfn), &p2mt), mfn) )
    {
        ...
        ret = -EINVAL;
        goto exit_put_gfn;
    }

    new_page = alloc_domheap_page(d, 0);
    ...
    ret = guest_physmap_remove_page(d, gfn, mfn, PAGE_ORDER_4K);
    ...
    ret = guest_physmap_add_page(d, gfn, page_to_mfn(new_page),
                                 PAGE_ORDER_4K);
    if ( ret )
    {
        ...
        free_domheap_page(new_page);
        goto exit_put_gfn;
    }

    for_each_vcpu ( d, v )
    {
        set_xen_guest_handle(v->arch.time_info_guest, NULL);
        unmap_guest_area(v, &v->arch.time_guest_area);
    }

 exit_put_gfn:
    put_gfn(d, gfn_x(gfn));
 exit_put_page:
    put_page(page);

    return ret;
```
And `xen/common/domain.c:1965-1989`:
```c
void unmap_guest_area(struct vcpu *v, struct guest_area *area)
{
    struct domain *d = v->domain;
    void *map;
    struct page_info *pg;

    if ( v != current )
        ASSERT(atomic_read(&v->pause_count) | atomic_read(&d->pause_count));

    domain_lock(d);
    map = area->map;
    ...
    pg = area->pg;
    area->pg = NULL;
    domain_unlock(d);

    if ( pg )
    {
        unmap_domain_page_global((void *)((unsigned long)map & PAGE_MASK));
        put_page_and_type(pg);
    }
}
```
And `xen/arch/x86/hvm/hvm.c:3961-4030` + `xen/arch/x86/mm/hap/hap.c:780-791`:
```c
void hvm_vcpu_reset_state(struct vcpu *v, uint16_t cs, uint16_t ip)
{
    ...
    domain_lock(d);
    if ( v->is_initialised )
        goto out;
    ...
    paging_update_paging_modes(v);
```
```c
static void cf_check hap_update_paging_modes(struct vcpu *v)
{
    ...
    (void)get_gfn(d, cr3_gfn, &t);
    paging_lock(d);
```

Because the `for_each_vcpu` cleanup loop (`domain.c:1091-1095`) was placed inside the `get_gfn_query()`..`put_gfn()` critical section and after the `INVALID_GFN` bail-out, this single placement defect causes two distinct consequences:
1. **`shown` — Lock-order inversion (`p2m_lock` -> `domain_lock`) and ABBA spinlock deadlock:** `arch_domain_soft_reset()` holds the host P2M write lock (`p2m_lock`) from line 1051 through line 1098, and unconditionally acquires `domain_lock(d)` inside `unmap_guest_area()` at line 1094 (even when `v->arch.time_guest_area.pg == NULL`, and when non-NULL also calls `unmap_domain_page_global()` and `put_page_and_type(pg)` while `p2m_lock` is held). Concurrent execution with any `domain_lock(d)` -> `p2m_lock(hostp2m)` path (`vlapic_init_sipi_action` -> `hvm_vcpu_reset_state` -> `hap_update_paging_modes`, or `hvm_s3_suspend` -> `hvm_vcpu_reset_state` -> `hap_update_paging_modes`) deadlocks both pCPUs permanently in hypervisor context while `domctl_lock` is held, hanging all dom0 domain control operations and triggering Xen's watchdog panic (`inferred` for watchdog panic timing; `shown` for the lock-order cycle).
2. **`shown` — Skipped `time_info_guest` / `time_guest_area` teardown on `gfn == INVALID_GFN`:** When `d->shared_info` is not mapped in `d`'s physmap (`gfn == INVALID_GFN`, either never mapped or unmapped via `XENMEM_remove_from_physmap` before soft reset), `domain.c:1048-1049` jumps to `exit_put_page` and returns `0`, skipping lines 1091–1095. `domain_soft_reset()` (`xen/common/domain.c:1798-1807`) then resumes `d` with stale `v->arch.time_info_guest` and `v->arch.time_guest_area` (holding the global domain-page mapping and page/type reference) still active, whereas `runstate_guest`, `vcpu_info_area`, and `runstate_guest_area` were cleared unconditionally. This corrupts guest-owned memory on subsequent secondary time updates after soft reset; it does not corrupt Xen or another domain, and the mapping/reference is eventually released on domain destruction at `xen/arch/x86/domain.c:2545`.

### Preconditions under Qubes defaults and unknowns
- Domain type: any HVM or PVH qube (`is_hvm_domain(d)` is true for both; AppVMs default to PVH, `sys-net`/`sys-usb` and Windows qubes are HVM with Linux PV64 stub domains).
- Xen config: `CONFIG_HVM=y`, `CONFIG_HAS_SOFT_RESET=y`, `# CONFIG_XSM is not set` (dummy policy), `# CONFIG_DEBUG is not set`.
- Toolstack reachability: Qubes's shipped `libvirt_driver_libxl.so` unconditionally calls `libxl_domain_soft_reset()` on `LIBXL_SHUTDOWN_REASON_SOFT_RESET` (5).
- Concurrency constraints for consequence 1 (ABBA deadlock):
  - For the `hvm_s3_suspend` stubdom path: in `libxl__domain_destroy()` (`tools/libs/light/libxl_domain.c:1144-1159`), `libxl__destroy_domid(&dds->stubdom)` is queued before `libxl__destroy_domid(&dds->domain)` and pauses the stubdom via `xc_domain_pause(stubdomid)` (`libxl_domain.c:1274`) before the forked child runs `xc_domain_soft_reset(domid)` (`libxl_domain.c:1643`). That sequencing blocks a stubdom from issuing `HVMOP_set_param(HVM_PARAM_ACPI_S_STATE, 3)` during `xc_domain_soft_reset` under normal `libxl` execution (unless `xc_domain_pause(stubdomid)` fails or a non-`libxl` caller invokes `XEN_DOMCTL_soft_reset` directly).
  - For the `vlapic_init_sipi_action` tasklet path (works on PVH or HVM with `>= 2` vCPUs, no stubdom needed): `tasklet_schedule()` (`xen/common/tasklet.c:47-50`) raises `SCHEDULE_SOFTIRQ` immediately on the guest's pCPU, whereas dom0 `libvirtd` -> `libxl_domain_soft_reset` takes milliseconds. What could not be established by source review alone is whether a guest can reliably delay `vlapic_init_sipi_action` on its pCPU across the dom0 `libvirtd`/`libxl` IPC latency window under real Qubes scheduling without extreme pCPU contention.
- For consequence 2 (skipped `time_info_guest`/`time_guest_area` teardown): zero race or concurrency preconditions; any HVM/PVH qube can register a time area, unmap (or omit mapping) `shared_info`, and trigger `SHUTDOWN_soft_reset`.

### Decisive observation for a lab test
- Consequence 1 (lock-order inversion): run a debug Xen build (with `CONFIG_DEBUG_LOCKS=y` / lock-order diagnostics) or trigger `XEN_DOMCTL_soft_reset` concurrently with `HVMOP_set_param(HVM_PARAM_ACPI_S_STATE=3)` or a delayed `vlapic_init_sipi_action` on an HVM/PVH domain whose `shared_info` is mapped, and observe either a lock-order violation diagnostic or two pCPUs permanently spinning in `arch_domain_soft_reset` (`unmap_guest_area` -> `domain_lock`) and `hvm_vcpu_reset_state` (`hap_update_paging_modes` -> `get_gfn` -> `p2m_lock`) followed by Xen watchdog timeout.
- Consequence 2 (skipped cleanup): in an HVM or PVH guest that registers `VCPUOP_register_vcpu_time_phys_area` and does not map (or removes) `XENMAPSPACE_shared_info`, trigger `SHUTDOWN_soft_reset` and observe after `arch_domain_soft_reset()` returns `0` that `v->arch.time_guest_area.map` remains non-NULL and secondary time updates continue writing into the pre-reset page.

### Duplicate search
- Newest upstream tree (`/srv/qubes-lab/repos/xen`, `HEAD` `119f9b8f47`): `git log -L :arch_domain_soft_reset:xen/arch/x86/domain.c` shows the last substantive commits touching lines 1091–1095 were `b80d4f8d2e` ("x86: also zap secondary time area handles during soft reset") and `c4630e3162` ("domain: GADDR based shared guest area registration alternative - teardown"), followed only by `dedbb0e212` ("domain: adjust soft-reset arch dependency"). Neither the lock-order inversion nor the `INVALID_GFN` skipped cleanup is fixed in `119f9b8f47`.
- `xsa-history.tsv`: lists `XSA-222`, `XSA-277`, and `XSA-548` for `arch_domain_soft_reset()`. Inspected `xsa548.patch` (`/srv/qubes-lab/tracker/work/E-lab-freshness/xsa/xsa548.patch`): XSA-548 only fixes the `page_get_owner_and_reference()` refcount imbalance (see `LEAD X44-0002-02`) and changes `goto exit_put_page;` to `return 0;`, leaving both consequences of `LEAD X44-0002-01` unfixed.
- Tracker grep (`/srv/qubes-lab/tracker` for `arch_domain_soft_reset` and `unmap_guest_area`): earlier lane `EXP-U67/covered-clean.md:48` marked `arch_domain_soft_reset` clean (noting only XSA-548) and did not report either the `p2m_lock -> domain_lock` lock-order inversion or the `INVALID_GFN` skipped teardown. **Not a duplicate.**

### Comparison with `r43`
- `/srv/lanes/xenwave/trees/r43/xen/arch/x86/domain.c:972-1072` has the **exact same code** (lines `1017-1018` jump to `exit_put_page`, line `1020` calls `get_gfn_query()`, lines `1060-1064` call `unmap_guest_area(v, &v->arch.time_guest_area)` before `put_gfn()` at line `1067`). Both `r44` and `r43` are affected identically.

### Variant search (`xenidx.py`)
- `xenidx.py similar r44:xen/arch/x86/domain.c:arch_domain_soft_reset -k 15`: top hits `domain_soft_reset` (`common/domain.c:1776`, calls `unmap_guest_area` without holding `p2m_lock`), `vcpu_reset` (`common/domain.c:1815`), `arch_vcpu_reset` (`domain.c:1647`), `arch_domain_destroy` (`domain.c:960`), `pt_pirq_softirq_reset` (`drivers/passthrough/x86/hvm.c:116`). None hold `p2m_lock` across `unmap_guest_area` or `domain_lock`.
- `xenidx.py query --tree r44 "unmap_guest_area or domain_lock called while holding get_gfn or p2m lock" -k 15` plus full grep of all `unmap_guest_area()` and `get_gfn_query()` callers in `r44`:
  - All other `unmap_guest_area()` callers checked (`xen/arch/x86/domain.c:2545`, `xen/common/domain.c:1340-1341, 1801-1802`, `xen/arch/x86/pv/shim.c:394-396`): none hold `p2m_lock` / `get_gfn`.
  - `map_guest_area()` (`xen/common/domain.c:1875-1907`) releases `p2m_lock` inside `check_get_page_from_gfn()` before acquiring `domain_lock(d)`.
  - Other `get_gfn_query()` callers checked (`xen/arch/x86/hvm/grant_table.c:48`, `xen/arch/x86/cpu/mcheck/vmce.c:532`, `xen/arch/x86/hvm/mmio.c:46,91`, `xen/arch/x86/mm.c:4738`, `xen/arch/x86/domctl.c:1135`): none acquire `domain_lock(d)`.
  - No other variant of `p2m_lock -> domain_lock` via `unmap_guest_area` was found.

### Optional features / modes / Qubes defaults
- **Soft reset dispatch (`LIBXL_SHUTDOWN_REASON_SOFT_RESET`)**: Qubes `templates/libvirt/xen.xml:104-108` sets `<on_poweroff>destroy</on_poweroff>`, `<on_reboot>preserve</on_reboot>`, `<on_crash>destroy</on_crash>` and sets no `<on_soft_reset>`; however, Qubes's shipped `libvirt_driver_libxl.so` (`libxlDomainShutdownThread`, verified at `0x1454b`..`0x14708`) handles `LIBXL_SHUTDOWN_REASON_SOFT_RESET` (5) unconditionally by calling `libxl_domain_soft_reset()` without consulting `<on_reboot>`. The guest cannot change libvirt config, and does not need to because `soft_reset` is already active by default.
- **`CONFIG_HAS_SOFT_RESET`**: selected unconditionally on x86 in `r44` (`arch_domain_soft_reset` compiled into `xen-syms`, `built=yes`). Guest cannot change it.
- **vCPU count (`>= 2` vCPUs for `vlapic_init_sipi_action` AP startup)**: Qubes defaults to 2 vCPUs for standard AppVMs/HVM qubes (`qubes-core-admin` `vcpus` property default = 2; guest cannot increase vCPU count).
- **HVM/PVH HAP paging**: Qubes defaults all AppVMs to PVH and PCI/Windows qubes to HVM, both with HAP enabled (`CONFIG_SHADOW_PAGING` is disabled in `xen/.config`). Guest cannot change paging mode.

### Ratings
- `defect: high` — Unambiguous lock-order inversion (`p2m_lock -> domain_lock` vs Xen's `domain_lock -> p2m_lock`, plus `unmap_domain_page_global()` under `p2m_lock`) and unconditional bypass of `time_info_guest`/`time_guest_area` teardown on `INVALID_GFN`, directly proven in code and still unfixed in `r44`, `r43`, upstream `dev-qubes` (`119f9b8f47`), and `xsa548.patch`.
- `trigger under Qubes defaults: low` — For the security-relevant ABBA deadlock consequence: although any HVM/PVH qube can trigger `arch_domain_soft_reset()` under Qubes defaults via `libvirt_driver_libxl.so`, `libxl__domain_destroy()` pauses the stubdom before `xc_domain_soft_reset()` (closing the direct stubdom `HVM_PARAM_ACPI_S_STATE` race under normal `libxl` flow), and delaying `vlapic_init_sipi_action` across dom0 `libvirtd`/`libxl` IPC latency requires heavy scheduling contention. (The non-security consequence of skipped `time_info_guest`/`time_guest_area` teardown on `INVALID_GFN` has high triggerability under Qubes defaults, but only affects the calling guest's own memory.)

---

## LEAD X44-0002-02 | xen/arch/x86/domain.c:1038 | Unpatched XSA-548: arch_domain_soft_reset() ignores page_get_owner_and_reference() failure and underflows shared_info refcount in put_page()

### Path from attacker to the line
1. An untrusted HVM or PVH qube maps its own `shared_info` page into its guest physical address space via `HYPERVISOR_memory_op(XENMEM_add_to_physmap, { .space = XENMAPSPACE_shared_info, .idx = 0, .gpfn = G })` -> `xenmem_add_to_physmap_one()` (`xen/arch/x86/mm/p2m.c:2008-2092`).
2. The guest releases that GFN via `HYPERVISOR_memory_op(XENMEM_decrease_reservation, ...)` -> `guest_remove_page(d, G)` (`xen/common/memory.c:429-552`): line 513 takes a temporary ref (`get_page`), line 535 unmaps it from the P2M (`guest_physmap_remove_page`), line 550 calls `put_page_alloc_ref(page)` (clearing `PGC_allocated` and dropping the allocation reference on the xenheap `shared_info` page), and line 552 drops the temporary ref (`put_page`), leaving `page->count_info`'s reference count at `0`.
3. The guest invokes `HYPERVISOR_sched_op(SCHEDOP_shutdown, { .reason = SHUTDOWN_soft_reset })` (reason `5`) -> `domain_shutdown(d, SHUTDOWN_soft_reset)` (`xen/common/domain.c:1381`), or a compromised stub domain invokes `SCHEDOP_remote_shutdown` / `XEN_DMOP_remote_shutdown` with reason `5` after the target dropped `shared_info`.
4. Qubes OS's `libvirt_driver_libxl.so` (`libxlDomainShutdownThread`, `0x1454b`..`0x14708`) unconditionally calls `libxl_domain_soft_reset()` -> `xc_domain_soft_reset()` -> `do_domctl(XEN_DOMCTL_soft_reset)` (`xen/common/domctl.c:743`) -> `domain_soft_reset(d, false)` (`xen/common/domain.c:1805`) -> `arch_domain_soft_reset(d)` (`xen/arch/x86/domain.c:1003, 1038-1039, 1100`).

### What the attacker controls and what goes wrong
The guest controls mapping and then releasing `d->shared_info` via `XENMEM_decrease_reservation` before requesting `SHUTDOWN_soft_reset`.

Quoted code from `/srv/lanes/xenwave/trees/r44/xen/arch/x86/domain.c:1038-1049, 1099-1102`:
```c
    owner = page_get_owner_and_reference(page);
    ASSERT( owner == d );

    mfn = page_to_mfn(page);
    gfn = mfn_to_gfn(d, mfn);

    /*
     * gfn == INVALID_GFN indicates that the shared_info page was never mapped
     * to the domain's address space and there is nothing to replace.
     */
    if ( gfn_eq(gfn, INVALID_GFN) )
        goto exit_put_page;
...
 exit_put_page:
    put_page(page);

    return ret;
```
Consequences:
1. **`shown` — Reference count underflow on `d->shared_info`:** Because `guest_remove_page()` (`xen/common/memory.c:549-552`) already dropped `d->shared_info`'s reference count to `0`, `page_get_owner_and_reference(page)` (`domain.c:1038`) returns `NULL` without incrementing the reference count. In Qubes release builds (`# CONFIG_DEBUG is not set`), `ASSERT( owner == d )` (`domain.c:1039`) is compiled out. Since `gfn == INVALID_GFN`, line 1049 jumps to `exit_put_page`, where line 1100 unconditionally calls `put_page(page)`, underflowing `page->count_info` and corrupting the page state.
2. **`shown` — Host crash (`BUG()` / DoS):** The corrupted `page->count_info` triggers `BUG()` when `put_page()` or domain teardown (`free_xenheap_page(d->shared_info)` -> `free_domheap_pages()` -> `mark_page_free()` at `xen/common/page_alloc.c:1522`) observes the invalid state, crashing the entire Xen host (confirmed by XSA-548 / CVE-2026-142565).

### Preconditions under Qubes defaults and unknowns
- Domain type: any HVM or PVH qube (PVH AppVMs, HVM `sys-net`/`sys-usb`, Windows HVMs).
- Xen config: `CONFIG_HVM=y`, `CONFIG_HAS_SOFT_RESET=y`, `# CONFIG_DEBUG is not set`, `# CONFIG_XSM is not set`.
- Toolstack: Qubes's shipped `libvirt_driver_libxl.so` unconditionally invokes `libxl_domain_soft_reset()` on `LIBXL_SHUTDOWN_REASON_SOFT_RESET` (5).
- No unknowns on the Xen code path; this is a known upstream XSA (`XSA-548` / `CVE-2026-142565`) whose patch has not yet been applied to `r44` (`qubes-vmm-xen main 9b0525df4bcc`) or `r43` (`4.19.6-9`). Note that `r44` also lacks upstream's non-XSA root-cause commit (`1c07278d90` in `staging`) that prevents `guest_remove_page()` from dropping `PGC_allocated` on `d->shared_info`.

### Decisive observation for a lab test
On an unpatched Qubes Xen `r44` (4.22.0-1) or `r43` (4.19.6-9) hypervisor, an HVM or PVH guest that maps `XENMAPSPACE_shared_info`, calls `XENMEM_decrease_reservation` on that GFN, and then invokes `SCHEDOP_shutdown(SHUTDOWN_soft_reset)` causes `arch_domain_soft_reset()` to underflow `virt_to_page(d->shared_info)->count_info` and hit a Xen `BUG()` panic on the host (immediately or upon subsequent domain destruction).

### Duplicate search
- **KNOWN / DUPLICATE of XSA-548 (CVE-2026-142565) and tracker patch `11327-04`:**
  - `xsa-history.tsv` lists `XSA-548:13bb384d4a1e(+6)` for `xen/arch/x86/domain.c`.
  - `/srv/qubes-lab/tracker/work/E-lab-freshness/xsa/xsa548.patch` and `advisory-548.txt` fix this exact bug (dated 4 Dec 2026, published 9–10 Dec 2026).
  - `/srv/qubes-lab/tracker/patches/verified/xen-qemu/README.md` tracks this as `11327-04` (`11327-04-xen-419-soft-reset-shared-info-refcount.patch`), noting it was fixed on upstream `xen.git` `staging` (`13bb384d4a` + root cause `1c07278d90`) and `stable-4.19` (`1d0012de0d`), but not yet pulled into `qubes-vmm-xen`.
  - Checked `/srv/qubes-lab/repos/xen` (`HEAD` `119f9b8f47`, `dev-qubes`): still unpatched there as well (`git log -L :arch_domain_soft_reset:xen/arch/x86/domain.c` ends at `dedbb0e212`).
  - Checked `/srv/lanes/xenwave/meta/r44/patches.tsv` and `meta/r43/patches.tsv`: neither tree includes an `xsa548` patch. Recorded here so the wave tracks that `r44` (and `r43`) remain unpatched for XSA-548; **do not open a duplicate upstream report**.

### Comparison with `r43`
- `/srv/lanes/xenwave/trees/r43/xen/arch/x86/domain.c:1007-1008, 1069` has the **exact same unpatched code** (`owner = page_get_owner_and_reference(page); ASSERT( owner == d ); ... put_page(page);`).

### Variant search (`xenidx.py`)
- `xenidx.py similar r44:xen/arch/x86/domain.c:arch_domain_soft_reset -k 15`: checked `domain_soft_reset`, `vcpu_reset`, `arch_vcpu_reset`, `arch_domain_destroy`, `pt_pirq_softirq_reset` — none call `page_get_owner_and_reference()`.
- `xenidx.py query --tree r44 "page_get_owner_and_reference asserted without null check before put_page" -k 15` plus full grep of all `page_get_owner_and_reference()` callers in `r44/xen/arch/x86/` and `r44/xen/common/`:
  - Checked every x86 call site (`mm/p2m.c:366`, `mm.c:873, 2565, 4396`, `hvm/emulate.c:193`, `include/asm/p2m.h:1072`, `pv/ro-page-fault.c:398`) and common call sites (`common/grant_table.c:1149, 2870, 3622`, `common/page_alloc.c:1770`, `common/device-tree/static-shmem.c:70`): every other x86 site checks `owner != NULL` (or `owner == expected`) before calling `put_page()`. `xen/arch/x86/domain.c:1038` is the only x86 caller that relies solely on `ASSERT( owner == d )`.

### Optional features / modes / Qubes defaults
- **Soft reset dispatch (`LIBXL_SHUTDOWN_REASON_SOFT_RESET`)**: Enabled unconditionally in Qubes's shipped `libvirt_driver_libxl.so` (`0x1454b`..`0x14708`) regardless of `<on_reboot>preserve</on_reboot>` in `qubes-core-admin/templates/libvirt/xen.xml:106`. Guest triggers it via `SCHEDOP_shutdown(SHUTDOWN_soft_reset)`.
- **`CONFIG_DEBUG`**: Disabled (`# CONFIG_DEBUG is not set` in `xen/.config`), so `ASSERT( owner == d )` is compiled out. Guest cannot change it.
- **`CONFIG_HAS_SOFT_RESET`**: Enabled unconditionally on x86. Guest cannot change it.

### Ratings
- `defect: high` — Unchecked `page_get_owner_and_reference()` with a release-stripped `ASSERT()` followed by unconditional `put_page()` underflows `d->shared_info`'s refcount and causes a host `BUG()` crash; confirmed XSA-548 / CVE-2026-142565 and still unpatched in `r44` and `r43`.
- `trigger under Qubes defaults: high` — Any HVM or PVH qube kernel can perform `XENMAPSPACE_shared_info` + `XENMEM_decrease_reservation` + `SCHEDOP_shutdown(SHUTDOWN_soft_reset)` under default Qubes OS `libvirt_driver_libxl.so` and `xen/.config` settings (already known upstream as XSA-548 / `11327-04`).

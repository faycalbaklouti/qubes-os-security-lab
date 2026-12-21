## LEAD X44-0054-01 | xen/arch/x86/hvm/vlapic.c:1725 | vlapic_destroy kills init_sipi.tasklet too late, enabling UAF and Ring-0 NULL dereference during domain teardown

### Entry point and call chain
1. Guest schedules `vlapic->init_sipi.tasklet` from any HVM or PVH qube:
   - xAPIC MMIO write to `0xfee00300` (`APIC_ICR`): `vlapic_mmio_write` (`xen/arch/x86/hvm/vlapic.c:917,960`) -> `vlapic_reg_write` (`vlapic.c:790,852`) -> `vlapic_ipi` (`vlapic.c:494,507-518`).
   - Intel APICv write VM exit: `vlapic_apicv_write` (`vlapic.c:966,980`) -> `vlapic_reg_write` (`vlapic.c:852`) -> `vlapic_ipi` (`vlapic.c:507-518`).
   - x2APIC `WRMSR` to MSR `0x830` (`APIC_ICR`): `guest_wrmsr_x2apic` (`vlapic.c:985,1042-1048,1066`) -> `vlapic_reg_write` (`vlapic.c:852`) -> `vlapic_ipi` (`vlapic.c:507-518`).
2. `vlapic_ipi` pauses the sending vCPU asynchronously and queues the vCPU-context tasklet (initialized in `vlapic_init` at `vlapic.c:1710`) onto `per_cpu(tasklet_list, cpu)` without taking a domain reference (`vlapic.c:514-517`).
3. Idle vCPU later executes `idle_loop` (`xen/arch/x86/domain.c:158-160`) -> `do_tasklet` (`xen/common/tasklet.c:107,126`) -> `do_tasklet_work` (`tasklet.c:78,94`) -> `vlapic_init_sipi_action` (`vlapic.c:313-334`) -> `vlapic_init_sipi_one` (`vlapic.c:272-311`) -> `hvmemul_cancel` (`xen/arch/x86/hvm/emulate.c:153,164`) -> `hvmemul_cache_disable` (`emulate.c:3095-3103`).
4. Concurrently, domain teardown (triggered by guest shutdown/crash or dom0 `XEN_DOMCTL_destroydomain`) runs `domain_kill` (`xen/common/domain.c:1307-1356`) -> `domain_pause` (`1319`) -> `domain_relinquish_resources` (`1333` -> `xen/arch/x86/domain.c:2442,2609`) -> `hvm_domain_relinquish_resources` (`xen/arch/x86/hvm/hvm.c:742,763-764`) -> `hvmemul_cache_destroy` (`xen/arch/x86/include/asm/hvm/emulate.h:120-127`), and then `put_domain` (`common/domain.c:1348`) -> `domain_destroy` (`1547,1561`) -> `complete_domain_destroy` (`1480,1498-1506`) -> `arch_vcpu_destroy` (`xen/arch/x86/domain.c:586`) -> `hvm_vcpu_destroy` (`hvm.c:1689,1703-1705`) -> `vlapic_destroy` (`vlapic.c:1718-1730`).

### Attacker control, defect, and consequences
An HVM or PVH guest controls `icr_low` (selecting `APIC_DM_INIT` — including no-op INIT level de-assert `APIC_DM_INIT | APIC_INT_LEVELTRIG` — or `APIC_DM_STARTUP`, plus destination shorthand `APIC_DEST_ALLINC`/`APIC_DEST_ALLBUT`/`APIC_DEST_SELF`) and `dest`, and can initiate its own shutdown/crash while `init_sipi.tasklet` is queued or executing.

`vlapic_destroy` (`xen/arch/x86/hvm/vlapic.c:1718-1730`) is the only place in Xen that calls `tasklet_kill(&vlapic->init_sipi.tasklet)`:
```c
void vlapic_destroy(struct vcpu *v)
{
    struct vlapic *vlapic = vcpu_vlapic(v);

    if ( !has_vlapic(v->domain) )
        return;

    tasklet_kill(&vlapic->init_sipi.tasklet);
    TRACE_TIME(TRC_HVM_EMUL_LAPIC_STOP_TIMER);
    destroy_periodic_time(&vlapic->pt);
    unmap_domain_page_global(vlapic->regs);
    free_domheap_page(vlapic->regs_page);
}
```
And `vlapic_ipi` (`vlapic.c:507-518`) schedules the tasklet without holding a domain reference (unlike `continue_hypercall_on_cpu` at `common/domain.c:2494`), while `vlapic_init_sipi_action` (`vlapic.c:313-334`) and `vlapic_init_sipi_one` (`vlapic.c:272-311`) never check `d->is_dying`:
```c
    case APIC_DM_INIT:
    case APIC_DM_STARTUP:
        ...
        vcpu_pause_nosync(vlapic_vcpu(vlapic));
        vlapic->init_sipi.icr = icr_low;
        vlapic->init_sipi.dest = dest;
        tasklet_schedule(&vlapic->init_sipi.tasklet);
        break;
```
```c
    for_each_vcpu ( origin->domain, v )
    {
        if ( vlapic_match_dest(vcpu_vlapic(v), vcpu_vlapic(origin),
                               short_hand, dest, dest_mode) )
            vlapic_init_sipi_one(v, icr);
    }
```
```c
    hvmemul_cancel(target);
    vcpu_unpause(target);
```
Meanwhile `hvm_domain_relinquish_resources` (`hvm.c:758-765`) frees and NULLs every vCPU's emulation cache without killing `init_sipi.tasklet`:
```c
    /* Stop all asynchronous timer actions. */
    rtc_deinit(d);
    pmtimer_deinit(d);
    hpet_deinit(d);

    for_each_vcpu ( d, v )
        hvmemul_cache_destroy(v);
```
And `hvmemul_cache_disable` (`emulate.c:3095-3103`) dereferences `v->arch.hvm.hvm_io.cache` unconditionally:
```c
unsigned int hvmemul_cache_disable(struct vcpu *v)
{
    struct hvmemul_cache *cache = v->arch.hvm.hvm_io.cache;
    unsigned int token = cache->num_ents;

    cache->num_ents = cache->max_ents + 1;

    return token;
}
```
And `complete_domain_destroy` (`common/domain.c:1498-1506`) destroys vCPUs in descending order (`max_vcpus - 1` down to `0`):
```c
    for ( i = d->max_vcpus; i-- > 0; )
    {
        if ( (v = d->vcpu[i]) == NULL )
            continue;
        tasklet_kill(&v->continue_hypercall_tasklet);
        arch_vcpu_destroy(v);
        sched_destroy_vcpu(v);
        destroy_waitqueue_vcpu(v);
    }
```

Consequences:
1. **Ring-0 NULL pointer dereference or heap UAF write in `hvmemul_cache_disable` during `domain_kill` (`shown`):** `domain_pause(d)` (`common/domain.c:1319`) only waits for guest vCPUs to deschedule (`v->is_running == 0`), not for the idle-vCPU tasklet `vlapic_init_sipi_action`. Once `hvm_domain_relinquish_resources` executes `hvmemul_cache_destroy(v)` (`XVFREE(v->arch.hvm.hvm_io.cache)`), any queued or in-flight `vlapic_init_sipi_action` that subsequently calls `hvmemul_cancel(target)` -> `hvmemul_cache_disable(target)` reads/writes through `NULL` (immediate Xen Ring-0 `#PF` host crash, even in release builds) or through a concurrently freed `xvmalloc` object (UAF write of `max_ents + 1`). If `APIC_DM_STARTUP` enters `hvm_vcpu_reset_state` -> `hap_update_paging_modes`, it blocks on `p2m_lock`/`paging_lock` held by `domain_relinquish_resources` and resumes right as `hvm_domain_relinquish_resources` frees `hvm_io.cache`.
2. **Cross-vCPU UAF / unmapped page fault during `complete_domain_destroy` (`shown`):** Because `vlapic->init_sipi.tasklet` holds no domain reference and no RCU read lock, a pCPU passing through `do_softirq()` (`arch/x86/domain.c:177`, e.g., after an earlier tasklet on `per_cpu(tasklet_list, cpu)` completes) reports RCU quiescent while `v0->init_sipi.tasklet` is still queued. `complete_domain_destroy(d)` can then run concurrently on another pCPU and destroy `v1..v_{N-1}` (`vmx_vcpu_destroy`, `vlapic_destroy` unmapping/freeing `regs` and `regs_page`, and `sched_destroy_vcpu` freeing `sched_unit`) before reaching `i = 0` to call `vlapic_destroy(v0)` -> `tasklet_kill(&v0->init_sipi.tasklet)`. `vlapic_init_sipi_action(v0)` iterating `for_each_vcpu(origin->domain, v)` then accesses destroyed `v1..v_{N-1}` (`vlapic->regs`, `sched_unit`, VMCS, `hvm_io.cache`).
3. **Host memory corruption / privilege escalation (`inferred`):** A concurrent UAF write to freed `xvmalloc` memory (`hvmemul_cache_disable`) or VMCS/scheduler memory (`vlapic_init_sipi_one`) could corrupt reallocated hypervisor objects, though hitting a controlled reallocation window is harder than causing a host crash.

### Preconditions under Qubes defaults
- Domain type: any HVM or PVH qube (every Qubes AppVM, disposable VM, and HVM/driver qube has `has_vlapic(d) == true`).
- Config/XSM: default Qubes `xen/.config` (`CONFIG_HVM=y`, `# CONFIG_XSM is not set`, `# CONFIG_DEBUG is not set`); at least 2 host pCPUs so `domain_kill`/`complete_domain_destroy` runs concurrently with `idle_loop` -> `do_tasklet` on another pCPU. Consequence 1 requires >= 1 vCPU; Consequence 2 requires >= 2 vCPUs (Qubes default is 2 vCPUs).
- Could not establish from source alone: exact race hit rate under normal Qubes VM teardown latency without adding a synthetic delay or heavy pCPU tasklet contention.

### Decisive observation for a lab test
Run an HVM or PVH guest that issues repeated APIC INIT/SIPI writes right as the domain is shut down or destroyed across multiple pCPUs, and inspect the Xen serial/hypervisor console (`xl dmesg`) for a Ring-0 page fault (`#PF`) in `hvmemul_cache_disable` (fault address `0x0`/small offset, called from `hvmemul_cancel` <- `vlapic_init_sipi_one` <- `vlapic_init_sipi_action` <- `do_tasklet`) or in `vlapic_match_dest` / `vcpu_pause` / `vmx_vmcs_enter` concurrent with `hvm_domain_relinquish_resources` / `complete_domain_destroy`.

### Duplicate search
- Newest upstream Xen (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47` on `dev-qubes` / 4.23-unstable): `git log -L :vlapic_destroy:xen/arch/x86/hvm/vlapic.c`, `git log -L :vlapic_init_sipi_action:xen/arch/x86/hvm/vlapic.c`, and `git log -L :hvm_domain_relinquish_resources:xen/arch/x86/hvm/hvm.c` show no fix; `vlapic_destroy`, `vlapic_init_sipi_action`, and `hvm_domain_relinquish_resources` still match `r44`.
- `xsa-history.tsv`: lists `XSA-45`, `XSA-108`, `XSA-462` for `vlapic.c`; none relates to `init_sipi.tasklet` teardown.
- Tracker (`/srv/qubes-lab/tracker`): grep for `vlapic_destroy`, `init_sipi`, `hvmemul_cache_disable`, `hvmemul_cache_destroy` found no prior finding or advisory. Earlier reviews (`EXP-U4/covered-clean.md:42`, `EXP-U19/covered-clean.md:43`, `XF44-0033/CHECKLIST.md:39`) missed that `hvmemul_cache_destroy` runs in `hvm_domain_relinquish_resources` and that `vlapic_destroy` runs per-vCPU in descending order.

### Comparison with r43
`r43` (Xen 4.19.6-9) has the exact same defect:
- `r43/xen/arch/x86/hvm/vlapic.c:1698-1710` (`vlapic_destroy`) is identical to `r44:1718-1730`.
- `r43/xen/arch/x86/hvm/vlapic.c:273-338,517` (`vlapic_init_sipi_one`, `vlapic_init_sipi_action`, `vlapic_ipi`) has the same unreferenced tasklet and `hvmemul_cancel` call.
- `r43/xen/arch/x86/hvm/hvm.c:727-750` (`hvm_domain_relinquish_resources`) calls `hvmemul_cache_destroy(v)` (`XFREE(v->arch.hvm.hvm_io.cache)`) without killing `init_sipi.tasklet`.
- `r43/xen/common/domain.c:1176-1198` (`complete_domain_destroy`) uses the same descending vCPU teardown loop.

### Variants
Checked `xenidx.py similar r44:xen/arch/x86/hvm/vlapic.c:vlapic_destroy` and `xenidx.py query --tree r44 "tasklet_kill during vcpu destroy or domain teardown after relinquishing resources"`:
- `xen/common/domain.c:continue_hypercall_tasklet` (`1502`, `2444-2511`): safe — `continue_hypercall_on_cpu` (`2494`) takes `get_knownalive_domain(curr->domain)` and `continue_hypercall_tasklet_handler` (`2466`) calls `put_domain(v->domain)`, blocking `domain_destroy` until completion.
- `xen/arch/x86/hvm/hvm.c:hvm_vcpu_destroy` (`1702`) / `assert_evtchn_irq_tasklet` (`irq.c:304-323`): similar pattern — scheduled without `get_knownalive_domain`, not killed in `hvm_domain_relinquish_resources`, and killed only per-vCPU in `hvm_vcpu_destroy` during `complete_domain_destroy`; for `v0` using legacy callback IRQ (`hvm_set_callback_irq_level` -> `vioapic`), it can target another already-destroyed vCPU if still queued on `TASKLET_SOFTIRQ` across `complete_domain_destroy` (outside this chunk, narrower window because it is a softirq tasklet and `evtchn_destroy` runs in `domain_kill`).
- `xen/arch/x86/include/asm/shadow.h:pv_l1tf_domain_destroy` (`252-257`): compiled out (`# CONFIG_SHADOW_PAGING is not set`).
- `xen/drivers/passthrough/x86/iommu.c:730` (`free_pgt_tasklet`): per-CPU global tasklet, killed on `CPU_DOWN_PREPARE`, not tied to a domain struct.

### Optional features / Qubes defaults
- `has_vlapic(d)` (`XEN_X86_EMU_LAPIC`): on by default for both PVH (`tools/libs/light/libxl_x86.c:16`) and HVM (`libxl_x86.c:11`); Qubes sets `virt_mode` default to `"pvh"` (or `"hvm"` when PCI devices are assigned) in `qubes-core-admin/qubes/vm/qubesvm.py:261-269`. Guest cannot disable `has_vlapic`.
- `vcpus`: default `2` in `qubes-core-admin/qubes/vm/qubesvm.py:899-906` (`templates/libvirt/xen.xml:20`). Guest cannot change vCPU count.
- `hvmemul_cache`: unconditionally enabled when `CONFIG_HVM=y` (`xen/.config`). Guest cannot disable it.
- x2APIC vs xAPIC: guest can switch freely via `MSR_APIC_BASE`, and both paths reach `vlapic_ipi`.

### Ratings
- `defect: high` — Clear teardown-order and missing-synchronization bug: `vlapic->init_sipi.tasklet` holds no domain reference, is not killed before `hvm_domain_relinquish_resources` frees/NULLs `hvmemul_cache`, and is killed only per-vCPU in descending order inside `complete_domain_destroy` while iterating all vCPUs.
- `trigger under Qubes defaults: medium` — Reachable from every default PVH and HVM qube with no optional features, and the guest can continuously schedule `init_sipi.tasklet` (e.g., via INIT level de-assert or STARTUP) around self-initiated shutdown/crash or qube teardown, but hitting `hvmemul_cache_disable` after `hvmemul_cache_destroy` or overlapping `complete_domain_destroy` requires winning an SMP timing race between `domain_kill` and `do_tasklet`.

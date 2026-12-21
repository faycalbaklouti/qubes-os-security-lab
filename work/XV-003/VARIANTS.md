# XV-003: similar code found from the kept leads

For each lead I didn't refute (14 of 15), I ran `xenidx.py similar` on the lead function and two `query` runs describing its code pattern: 43 runs in all, top 15 hits each, in `XENIDX-RUNS.txt`. I then checked the top hits in the code. For the speculative-index pattern I also grepped every `->vcpu[...]` use in `xen/common`, `xen/arch/x86` and `xen/drivers`. The searches found nothing new for X44-0021-01 (`arch_vcpu_block()` has only the two callers named in the lead), X44-0022-01 (vHPET and vLAPIC TMICT expiries are bounded; the vLAPIC TSC-deadline path is already listed in the stime2tsc record), X44-0026-02 (every other `p2m_change_type_one()` caller passes fixed RAM types, or filters with `p2m_is_ram()`), or the remaining vPMU leads (the `mem_sharing.c` copy of the `last_pcpu` logic isn't built, and the Intel MSR path bounds its counters by the host's counter count).

## LEAD V-003-01 | xen/common/sched/credit2.c:2664 | credit2 load balancing moves a blocked, polling vCPU without moving its urgent count
VERDICT V-003-01: confirmed-source

`balance_load()` (credit2.c:2701-2883) considers every unit assigned to a runqueue, blocked ones included. Blocked units stay on `rqd->svc`, because only `migrate()` and unit removal call `_runq_deassign()` (credit2.c:1145-1169, 2658, 3272). `migrate()` moves a unit that isn't running with `sched_set_res()` (credit2.c:2659-2667), which rewrites `v->processor` (private.h:148-160). Unlike `sched_unit_move_locked()` (core.c:1054-1061), nothing on this path moves `per_cpu(sched_urgent_count)`. A vCPU blocked in `SCHEDOP_poll` keeps `is_urgent` set (core.c:250-258), so its wake decrements the count of its new CPU while the old CPU keeps +1.

The reach and effect are the same as X44-0021-02: any guest that uses `SCHEDOP_poll`, on a host with two or more credit2 runqueues, in normal operation, and both CPUs held at C1 through `sched_has_urgent_vcpu()`. There's no security impact. Found with `similar r44:xen/common/sched/core.c:sched_unit_move_locked` (`csched2_unit_migrate` at rank 2) and the query on changing `v->processor` without moving per-CPU accounting. Unchanged in dev-qubes, identical in r43.

## LEAD V-003-02 | xen/common/sched/core.c:783 | moving a domain to another cpupool rewrites v->processor without moving the urgent count
VERDICT V-003-02: code-note

`sched_move_domain()` pauses the domain and calls `sched_set_res()` for each unit twice (core.c:783 and 825), without transferring `sched_urgent_count`. A vCPU blocked in `SCHEDOP_poll` stays urgent through the pause, so its count ends up charged to the wrong CPU, as in X44-0021-02. Only dom0 moves domains between cpupools, and Qubes doesn't use cpupools by default. The effect is the same C1 limit on two CPUs.

## LEAD V-003-03 | xen/arch/x86/cpu/mcheck/mce_intel.c:1010 | the vMCE CTL2 bank index has the same missing speculation barrier as X44-0026-01
VERDICT V-003-03: code-note

`vmce_intel_wrmsr()` and `vmce_intel_rdmsr()` index `v->arch.vmce.bank[]` with `msr - MSR_IA32_MC0_CTL2` after a plain `bank < GUEST_MC_BANK_NUM` check (mce_intel.c:1008-1013, 1022-1046). Every guest reaches them with RDMSR or WRMSR of 0x280-0x29f on Intel hosts (`mce_vendor_bank_msr()`, mce.h:138-163, then `bank_mce_rdmsr()`/`wrmsr()`). The reasoning is the same as for X44-0026-01: the index is bounded architecturally, and the speculative load stays inside the caller's own `struct vcpu`, feeding only a printk branch and the caller's result. Found with `similar r44:xen/arch/x86/cpu/mcheck/vmce.c:bank_mce_rdmsr` (`vmce_intel_rdmsr` at rank 2).

## LEAD V-003-04 | xen/arch/x86/mm.c:3441 | PV vCPU-mask conversion indexes d->vcpu[] with a guest bit position and no speculation barrier
VERDICT V-003-04: code-note

`vcpumask_to_pcpumask()` takes vCPU numbers from a bitmap the guest passes in. It checks `vcpu_id >= d->max_vcpus`, then loads `d->vcpu[vcpu_id]` and reads `v->dirty_cpu` through the pointer (mm.c:3434-3445), without `array_index_nospec()` or `domain_vcpu()` (sched.h:1091-1097). PV domains reach it through `MMUEXT_TLB_FLUSH_MULTI` and `MMUEXT_INVLPG_MULTI` (mm.c:3770-3777) and the `UVMF_MULTI` flush of `update_va_mapping` (mm.c:4538, 4558). In Qubes the PV domains are dom0 and the stub domains. This is the same Spectre v1 pattern as X44-0027-06 (a bound check, then a pointer load and a load through it), with no architectural defect. Found from the query on a bounds-checked vCPU number used as a `d->vcpu` index, followed by the `->vcpu[` grep.

## LEAD V-003-05 | xen/arch/x86/hvm/dm.c:307 | device-model event injection indexes d->vcpu[] with its vcpuid and no speculation barrier
VERDICT V-003-05: code-note

`inject_event()` checks `data->vcpuid` against `d->max_vcpus`, then loads `d->vcpu[data->vcpuid]` and uses the pointer (dm.c:302-312), without `domain_vcpu()`. Its caller is the target domain's device model, through `XEN_DMOP_inject_event` (dm.c:523-532), which in Qubes runs in the stub domain. Same Spectre v1 pattern as X44-0027-06, with no architectural defect. Found by the same query and grep as V-003-04.

# XV-039 variants

For every lead I ran `xenidx.py similar` on the lead's function and two `query` runs that describe its pattern. That makes 69 runs with the top 15 hits each, all in `XENIDX-RUNS.txt` (one process, one model load, same ranking code as `xenidx.py`). I then read the top hits. Two new locations follow, then a table of the hits that add nothing.

## LEAD V-039-01 | xen/common/sched/credit2.c:3887 | csched2_dump() walks each domain's unit list while vCPU creation and destruction change that list without its lock
VERDICT V-039-01: code-note

Found from X44-0296-03: `similar` on `rt_dump` returns `csched2_dump` second. XF44-0295 and XF44-0296 mention it in their notes, but no lane has a LEAD for it.

**Code.** `csched2_dump()` takes `read_lock(&prv->lock)` (credit2.c:3836), walks `prv->sdom` and then `for_each_sched_unit(sdom->dom, unit)` (3887). For each unit it takes `unit_schedule_lock(unit)`, which reads `unit->res->master_cpu` (private.h:264), and it prints `csched2_dump_unit(prv, svc)` (3895).

**Defect.** The domain is on `prv->sdom` from `csched2_alloc_domdata()` until the domain is destroyed. `sched_init_vcpu()` links a unit before it sets `unit->res` and `unit->priv` (core.c:515, 582, 584). `sched_destroy_vcpu()` frees `priv` and then the unit (core.c:868-869). None of these take `prv->lock`, and `csched2_unit_remove()` takes only the unit's own lock (credit2.c:3259-3277).

**Effect.** A NULL dereference of `unit->res` or `svc`, or a read of freed memory, which crashes Xen.

**Reach.** Credit2 is the Qubes default, so no special setup is needed. But the dump is debug key `r` (serial console or `XEN_SYSCTL_debug_keys`, `XSM_PRIV`), and the racing domain creation and destruction are dom0 operations. dom0-only.

**Newer code and earlier reports.** Unchanged in dev-qubes (credit2.c:3887) and in r43, which isn't listed among the functions whose bodies differ. It is the same pattern as X44-0296-03 (RTDS) and X44-0295-04 (null).

## LEAD V-039-02 | xen/common/sched/core.c:2111 | sched_adjust() calls the domain's scheduler hook without excluding a concurrent cpupool move
VERDICT V-039-02: code-note

Found from X44-0297-01: the first query returns `sched_move_domain` third and `sched_adjust` fourth, and `similar` returns `csched2_dom_cntl` and `csched_dom_cntl` third and fourth.

**Code.** `sched_adjust()` (core.c:2089-2117) checks `op->sched_id` against `dom_scheduler(d)` (2093). It then calls `sched_adjust_dom(dom_scheduler(d), d, op)` (2111) with only the `sched_res` RCU read lock held. `vcpu_affinity_domctl()` keeps `unit = v->sched_unit` (1722) and reads that unit's masks later (1805-1809).

**Defect.** `sched_move_domain()` (712-846) runs from `XEN_SYSCTL_cpupool_op` under `cpupool_lock`, not under `domctl_lock`. It swaps `d->sched_priv`, each `v->sched_unit` and `d->sched_unit_list` (787-805) and frees the old units at once (843, then 679). So the scheduler hooks can walk freed units, or another scheduler's data, under the wrong lock. `csched2_dom_cntl()` uses `d->sched_priv` and walks `for_each_sched_unit(d)` under its own `prv` lock (credit2.c:2954-2964). `csched_dom_cntl()` uses `d->sched_priv` too, which the move frees through `csched_free_domdata()`. `rt_dom_cntl()` is X44-0297-01. The two reads of `dom_scheduler(d)` can also return different schedulers.

**Effect.** Use after free of scheduling units, and updates made under the wrong scheduler lock.

**Reach.** Both hypercalls need `XSM_PRIV`, so this is dom0 racing dom0. A move also needs a second cpupool, which Qubes doesn't create.

**Newer code and earlier reports.** In dev-qubes `sched_adjust()` is unchanged apart from the `->ops` indirection (58db743e3b). There is no report in the tracker or in earlier lanes. XV-021's X44-0196-01 uses a cpupool move as a precondition, but for a different defect.

## Hits checked that add nothing

| Lead | Hits read | Why nothing new |
|---|---|---|
| X44-0296-01 | `csched_move_timers`, `sched_migrate_timers`, `migrate_timers_from_cpu`, `csched2_deinit_pdata`, `csched_deinit_pdata`, the cpupool removal helpers | Credit1 moves its own per-CPU ticker, and neither credit1's nor credit2's `deinit_pdata` reads `sr->cpupool`. The upstream fix f294e3abe4 covers both RTDS callers. |
| X44-0296-02 | credit1 `__runq_tickle`, credit2 `runq_tickle` and `tickle_cpu`, RTDS `rt_res_pick_locked` and `runq_pick`, `sched_select_initial_cpu` | They use the scratch mask of a CPU whose lock they hold: the unit's `sched_unit_master()`, the locked CPU, or the running CPU under its own lock. |
| X44-0296-03 | `csched_dump`, `null_dump`, `dump_domains`, `schedule_dump` | Credit1 walks its own `active_unit` list under `prv->lock`. Null is X44-0295-04 and credit2 is V-039-01. `dump_domains()` reads only `unit_id`, the affinity masks and `vcpu_list`, which are all set before a unit is linked. |
| X44-0297-01 | `csched2_dom_cntl`, `csched_dom_cntl`, `sched_adjust`, `vcpu_affinity_domctl`, `sched_adjust_global`, `sched_move_domain_cleanup` | The first four are V-039-02. `sched_adjust_global()` runs under the sysctl lock with a cpupool reference. The cpumasks that `sched_move_domain_cleanup()` leaks are already noted in tracker `work/XF44-0021/SUMMARY.md:19`. |
| X44-0299-01 | `hvm_get_param`, `hvmop_get_param`, `hvmop_set_param`, `viridian_feature_mask`, `arch_acquire_resource_check`, `pv_domain_initialise` | Each checks the domain type first, or runs only for HVM domains. `arch_acquire_resource_check()` is guarded by `is_pv_domain(d) ||` (p2m-basic.c:224). |
| X44-0299-02 | `free_xen_event_channel`, `evtchn_free`, `default_xen_notification_fn`, `vm_event_cleanup`, `destroy_ring_for_helper`, the ioreq event channels | The other x86 users of `alloc_unbound_xen_event_channel()` (ioreq.c:375, 384) use the default notification, which only wakes a vCPU under the domain RCU reference. vm_event is the only user whose callback touches state that disable frees. |
| X44-0299-03 | other pre-XSM lookups in `do_domctl()`, and lookups in xenstored and xenconsoled | Already X44-0018-01 and V-017-05. The tools hits are dom0 daemons. |
| X44-0300-01 | `set_cpufreq_para`, `get_cpufreq_cppc`, `set_cpufreq_gov`, `get_hwp_para`, `cpufreq_limit_change`, `write_userspace_scaling_setspeed` | All are covered by X44-0307-03's unlocked policy lifetime. |
| X44-0300-02 | `cpufreq_statistic_reset`, `cpufreq_statistic_exit`, `vmx_pi_per_cpu_init`, the trace buffer lock | `trace.c:84` initialises its per-CPU lock at `CPU_UP_PREPARE`, and `vmx.c:98` while the CPU is being brought up (vmcs.c:789), both before the CPU can use them. `trace.c:228` does so before tracing starts (`tb_init_done` is set at 256). Only the cpufreq statistics lock is reset while it may be in use. |
| X44-0300-03 | `update_idle_stats`, `update_last_cx_stat`, `pmstat_get_cx_stat`, `do_get_pm_info`, `transition_pstate` | C-state statistics use bounded counts or fixed entries. `do_get_pm_info()` clamps with `min(state_count, total)`, and acpi-cpufreq stores the _PSS index (acpi.c:430). |
| X44-0301-01 to X44-0302-01 | the other ehci-dbgp.c functions, xHCI `dbc_getc`, the generic memmove and copy helpers | `dbgp_control_msg()` clamps its copy (674-678), and the xHCI work ring index is masked. Nothing else uses a register length or a one-based port index. |
| X44-0303-01 | `ns16550_delayed_resume`, the EHCI and xHCI suspend and resume hooks, the time.c suspend and resume code | EHCI checks `ehci_debug` first, xHCI initialises its timer unconditionally, and `ns16550_delayed_resume()` runs only from the timer once it has been armed. |
| X44-0303-02 | `smp_intr_init`, `setup_irq`, `init_irq_data`, `create_irq` | `serial_irq()` has one x86 caller (smpboot.c:1477), and both sinks are in the lead. |
| X44-0304-01 | `parse_positional`, `parse_namevalue_pairs`, `pci_uart_config`, `ns16550_uart_dt_init` | `pci_uart_config()` takes the shift from the built-in table. The DT and ACPI SPCR paths are Arm-only and not built. |
| X44-0306-01 | the other `printk()` calls in xhci-dbc.c (978, 1211-1245, 1309, 1314, 1377, 1414), `dbgp_printk`, `ehci_dbgp_check_release` | They run at boot or on resume without `tx_lock`. `dbgp_printk` compiles to nothing. `ehci_dbgp_check_release()` prints after the lock is dropped (1591), or at the end of boot (1419). |
| X44-0306-02 | `dbc_reset_debug_port`, `dbc_init_xhc`, `__find_dbgp`, the PCI and vPCI capability walks | `dbc_reset_debug_port()` is part of X43-0094-01, and the PCI walks are bounded by config space. |
| X44-0306-03 | the `dbc_uart_poll()` RX drain, the vm_event ring, the console ring, vchan | The RX drain stops when `deq` reaches `enq`. The others are bounded or are tools code. |
| X44-0306-04 | `dbc_push_trb`, the `dbc_work_ring_*` and `xhci_trb_ring_*` helpers | Their indexes are masked to the ring size. |
| X44-0306-05 | `kb_wait`, microcode `wait_for_condition`, `apic_wait_icr_idle`, `dbgp_wait_until_complete`, the ns16550 polling | These have their own bound or wait on core CPU hardware. The EHCI waits are bounded by `DBGP_TIMEOUT`. |

VERDICT X44-0186-01: duplicate XEN-KITS-stime2tsc (tracker EXP-U19-02, proofs/xenproject__xen__stime2tsc-overflow; patchless bug report mailed to security@xenproject.org on 16 Dec 2026)
VERDICT X44-0187-01: duplicate XSA-552 (QSB-131, CVE-2026-142569; fix 0f55dac2b9 + 63ff34b475, stable-4.22 a00279bc19 + 59e7e39179; the r44 gap is tracked as EXP-U67-N01)
VERDICT X44-0190-01: duplicate upstream 4e3c0eeac5 (stable-4.22 183547d69b, in 4.22.1; listed as missing from R4.4 in tracker proofs/QubesOS__qubes-vmm-xen__rdevel-4.22.0-xsa-gap/stable-4.22-comparison-2026-12-15, row 56)
VERDICT X44-0190-02: needs-lab
VERDICT X44-0192-01: code-note
VERDICT X44-0193-01: code-note
VERDICT X44-0193-02: code-note
VERDICT X44-0193-03: code-note
VERDICT X44-0193-04: code-note
VERDICT X44-0193-05: duplicate upstream 314d360390 (stable-4.22 dba365174d, in 4.22.1; listed in the same tracker comparison, row 77)
VERDICT X44-0193-06: code-note
VERDICT X44-0193-07: duplicate upstream f38e8cb85a (stable-4.22 fe13e27783, in 4.22.1; listed in the same tracker comparison, row 6)
VERDICT X44-0195-01: code-note
VERDICT X44-0195-02: code-note
VERDICT X44-0195-03: duplicate XV-003 V-003-01 and X44-0021-02 (confirmed-source there, power-management accounting only)

# XV-020: second review of the leads from XF44-0186 to XF44-0195

Second reviewer: Claude Opus 5.5 (`anthropic/claude-opus-5-5`, every assistant message of this lane). The ten first-review lanes ran only on Gemini 4 Neon: every assistant message in their `out.jsonl` on aws2 is `ai-gateway/gemini/gemini-4-neon`. Lanes XF44-0188, 0189, 0191 and 0194 noted no leads.

Code read: r44 (`/srv/lanes/xenwave/trees/r44`, Xen 4.22.0 with the qubes-vmm-xen `main` queue at `9b0525df4bcc`), r43 compared function by function, and QubesOS/xen `dev-qubes` at `119f9b8f47` (22 Nov 2026) as the newer code (`DEVQ-DIFF.txt`). Line numbers are r44 unless stated.

Qubes defaults assumed for reach: credit2 is the scheduler (`CONFIG_SCHED_DEFAULT="credit2"`; nothing in the Qubes boot line or toolstack selects credit1, RTDS or null, or creates cpupools), XSM off, a release build (`# CONFIG_DEBUG is not set`, so `ASSERT()` is compiled out), `# CONFIG_TRACEBUFFER is not set`. AppVMs are PVH; sys-net and sys-usb are HVM with PCI devices and a PV stub domain.

How the verdicts were set. Eight leads are real defects that no guest can reach under the Qubes defaults: six are in credit1, which Qubes never runs, and two are credit2 paths whose inputs only dom0 supplies (soft affinity, CPU removal). They are code-notes, and each section says what the defect would do. Six leads are duplicates: one is our own reported finding, one is XSA-552, one is an earlier verifier's result, and three are upstream fixes made after 4.22.0 that the tracker already lists as missing from R4.4. One lead, the RCU idle window, needs a lab test.

## X44-0186-01 | xen/arch/x86/time.c:1179 | a far-future timer deadline overflows stime2tsc()

What the code does. `stime2tsc()` converts an absolute system time to a TSC value. It takes `stime - t->stamp.local_stime` and, when that is positive, scales it with `scale_delta()` and the reciprocal of the CPU's TSC scale (time.c:1179-1199). `scale_delta()` shifts the delta left by the scale's shift before its 64x32 multiply (time.c:136-151). With the TSC-deadline timer, `reprogram_timer()` writes `stime2tsc(timeout)` to `MSR_IA32_TSC_DEADLINE` with no bound (apic.c:1220-1224), unlike the `APIC_TMICT` branch below it.

The defect. Above 2 GHz the reciprocal shift is at least 2, so a delta of 2^62 ns or more loses its top bits in the shift, and `local_tsc + delta` can also wrap. The result is a TSC value in the past, or 0. A guest picks the deadline through `VCPUOP_set_singleshot_timer`, `SCHEDOP_poll` and the vLAPIC TSC-deadline MSR.

Effect. A past deadline fires at once. `timer_softirq_action()` finds nothing expired and programs the same value again, so the CPU loops in the timer interrupt and stops scheduling.

Newer code and earlier reports. Unchanged in dev-qubes. r43 has the older `stime2tsc()` with the same unchecked shift. This is our own finding EXP-U19-02, published in tracker `proofs/xenproject__xen__stime2tsc-overflow` and mailed to security@xenproject.org on 16 Dec 2026 as "x86/time: a far single-shot timer can stop scheduling on a host CPU" (`ops/completion-2026-12-12/ACTIONS.md`, verdict `XEN-KITS-stime2tsc`). XV-003 (X44-0022-01) and XV-002 (X44-0017-02) recorded the same duplicate for other callers.

Why duplicate. Same function, same paths, already reported. A related conversion in the HPET broadcast code has a separate defect (VARIANTS.md, V-020-01).

## X44-0187-01 | xen/arch/x86/time.c:1807 | a remote update of a vCPU's time area races with its replacement

What the code does. `update_secondary_system_time()` loads `v->arch.time_guest_area.map` and writes the time record through it without a lock (time.c:1803-1814). In r44, two hypercalls run it for a vCPU other than the caller. `VCPUOP_register_vcpu_time_memory_area` calls `force_update_vcpu_system_time(v)` without pausing `v` (x86 domain.c:1703-1705, x86_64/domain.c:111), and `map_guest_area()` does the same for the vCPU-info area after dropping `domain_lock` (common/domain.c:1944). Meanwhile the owning vCPU can replace or remove the area with `VCPUOP_register_vcpu_time_phys_area`, which swaps the pointer and drops the page reference.

The defect and effect. The remote writer can write through a pointer to a page that was just unmapped and released. That is a write to freed memory, or a Xen page fault when the mapping came from `vmap()`.

Newer code and earlier reports. This is XSA-552 (CVE-2026-142569, QSB-131, public 15 Dec 2026, "x86: race between update and replacement of a vCPU's time area"). r43 carries the fix (`0513-xsa552-4.19-1.patch`, `0514-xsa552-4.19-2.patch`: `update_vcpu_time_handle()`, and `-EXDEV` for registering another vCPU's phys area). r44 doesn't. qubes-vmm-xen `main` is still at `9b0525d` (8 Dec), with no XSA-552 patch in `meta/r44/patches.tsv`, and dev-qubes (22 Nov) predates the advisory. The gap is already tracked as EXP-U67-N01. XV-001B (X44-0003-03) and XV-002 (X44-0013-01, X44-0017-01) recorded the same duplicate.

Why duplicate. It is the race XSA-552 fixes.

## X44-0190-01 | xen/common/rangeset.c:242 | rangeset_remove_range() keeps the last range as [0, end] when e == ~0UL

What the code does. When the removal spans several ranges, the last one is trimmed with `x->s = e + 1` and destroyed only if that leaves it empty (rangeset.c:242-244).

The defect. For `e == ~0UL`, `e + 1` is 0, so the range survives as `[0, x->e]`. It now covers everything below it instead of being removed.

Reach. The multi-range branch needs a caller that removes up to `~0UL` across more than one range. In the built x86 code only Xen's own setup does that. `arch_iommu_hwdom_init()` removes `[iomem.last, ~0UL]` from the hardware domain's identity map (drivers/passthrough/x86/iommu.c:491-494), and `pv_shim_shutdown()` denies `[0, ~0UL]` (pv/shim.c:342; not built, since `CONFIG_PV_SHIM` is off). The two callers a stub domain drives can't reach it. `ioreq_server_unmap_io_range()` requires one range that contains `[start, end]` (common/ioreq.c:935-938), so it takes the single-range branch. `change_type_range()` clips `end` to `max_mapped_pfn` (mm/p2m.c:869-874). dom0's `XEN_DOMCTL_iomem_permission` can't pass `~0UL` either, because dom0's own iomem capabilities end below it.

Effect. A wrong hardware-domain IOMMU map at boot, in the rare firmware layout the upstream commit describes (an E820 entry above a PVH dom0's iomem limit). Nothing a guest can trigger.

Newer code and earlier reports. Fixed upstream by 4e3c0eeac5 "xen/rangeset: Fix rangeset_remove_range() with e == ~0UL" (committed 23 Oct 2026), which destroys the range when `x->e <= e`. It is on stable-4.22 as 183547d69b (29 Oct), before the 4.22.1 release commit. r44 and r43 have the old code. The tracker's stable-4.22 comparison (`proofs/QubesOS__qubes-vmm-xen__rdevel-4.22.0-xsa-gap/stable-4.22-comparison-2026-12-15/stable-4.22-after-4.22.0.tsv`, row 56) already lists it as a fix R4.4 lacks.

Why duplicate. Same defect, same fix, already listed. Without the upstream fix it would be a code-note, because only Xen's setup code reaches it.

## X44-0190-02 | xen/common/rcupdate.c:702 | a CPU marked idle for RCU still runs interrupt handlers and softirqs

What the code does. `rcu_idle_enter()` sets the CPU's bit in `rcu_ctrlblk.idle_cpumask` (rcupdate.c:699-714). `rcu_start_batch()` leaves every CPU with that bit out of the grace period it starts (rcupdate.c:368). The comment above `rcu_idle_enter()` states the assumption: the CPU runs "no more read side critical sections". Both x86 idle drivers break it. `mwait_idle()` sets the bit, then runs `process_pending_softirqs()` (timers, tasklets, HVM_DPCI) with interrupts on (mwait-idle.c:1083-1085). After `mwait` it re-enables interrupts at line 1127 but clears the bit only at line 1135, so the interrupt that woke the CPU is handled while the bit is set. `acpi_processor_idle()` has the same order (acpi/cpu_idle.c:743-756, 871-889), and both drivers' abort paths also enable interrupts before `rcu_idle_exit()` (mwait-idle.c:1090-1092, cpu_idle.c:755-756).

The defect. Readers in those windows have no RCU protection. The concrete guest-driven pair is the per-domain pirq radix trees. `do_IRQ_guest()` (irq.c:1924-1977; the reviewer calls it `__do_IRQ_guest`) makes two lockless `radix_tree_lookup()` calls while holding only the IRQ descriptor's lock: `domain_irq_to_pirq()` on `d->arch.irq_pirq` and `pirq_info()` on `d->pirq_tree` (irq.c:1963). Radix-tree nodes are freed with `call_rcu()` (radix-tree.c:70-75), and that includes the old root when a delete shrinks the tree (radix-tree.c:572-577, 643-645). The stub domain of an HVM qube changes both trees of its target with `PHYSDEVOP_map_pirq` and `PHYSDEVOP_unmap_pirq`. `prepare_domain_irq_pirq()` inserts the keys (irq.c:1314-1333, common/domain.c:2410), and `cleanup_domain_irq_pirq()` and `pirq_cleanup_check()` delete them (irq.c:1351-1357, 1432). Suppose such a delete frees the old root while the target's device interrupt is being handled on a CPU whose idle bit is set. The grace period doesn't wait for that CPU, and `_rcu_node_free()` can free the node the lookup is using.

Reach. A PV stub domain, which is untrusted under the Qubes threat model, supplies the frees. The passthrough device of sys-net or sys-usb supplies the interrupts. Both idle drivers run under the defaults. Other readers in the same windows (`rcu_read_lock(&sched_res_rculock)` in `vcpu_wake()`, the timer lock in `set_timer()`) protect objects that only dom0 frees, by removing CPUs.

Effect. If the race is won, the interrupt handler reads a freed and reused radix node. It then uses a wild `struct pirq *` in `test_and_set_bool(pirq->masked)`, which is a write, or takes a Xen page fault. Winning needs the lookup on the idle CPU to stall, between loading the root pointer and reading its slot, for longer than the other CPUs take to finish a grace period. That can be a few microseconds when they are idle. On bare metal it needs an SMI or a similar stall, so the practical rate is unknown.

What a test should observe. First, that the window exists. A debug build that reports whenever `do_IRQ_guest()` or a timer callback runs on a CPU whose bit is set in `rcu_ctrlblk.idle_cpumask` should print right after `mwait_idle_with_hints()` returns and inside `process_pending_softirqs()`. Second, whether it matters. Inject a delay between the two loads of `radix_tree_lookup_element()` on such a CPU and poison freed nodes. A stub domain that keeps mapping and unmapping MSI pirqs of its target, while the target's device interrupts wake an idle CPU, should then show a poisoned read or a Xen fault. Without the injected delay the expected result is no fault in a long run, which would bound the practical impact.

Newer code and earlier reports. `rcu_idle_enter()`, `rcu_idle_exit()` and both idle paths are the same in dev-qubes. Its rcupdate.c changes are types and includes only, and the idle drivers keep the same order. They are also the same in r43, apart from the `max_cstate` rename. No XSA and no tracker item covers it (tracker grep for `idle_cpumask` and `rcu_idle_enter`).

Why needs-lab. The defect and the guest-driven reach follow from the code, but only a test can show whether the window can be hit in practice, and so whether this is more than a latent defect.

## X44-0192-01 | xen/common/sched/credit.c:301 | __runq_insert() reads the run-queue head as a unit

What the code does. `__runq_insert()` walks the run queue to the first unit of lower priority. If the walk ends without a match, `iter` is the list head. For a unit with `CSCHED_FLAG_UNIT_YIELD` it then evaluates `__runq_elem(iter)->pri` before it checks `iter->next != runq` (credit.c:290-305).

The defect. Suppose the idle unit is running on the CPU, and so isn't on its queue, and the queue holds only units of equal or higher priority. Then `__runq_elem(runq)` treats `struct csched_pcpu` as a `struct csched_unit` and reads `pri` at offset 60, which lies inside `spc->ticker` (layouts at credit.c:154-197 and xen/timer.h). The YIELD flag can reach this point on a unit that isn't running. `csched_unit_yield()` sets it (credit.c:1177-1183). If the vCPU stops being runnable before `csched_schedule()` runs, for example because another vCPU of the same guest calls `VCPUOP_down` on it, `csched_schedule()` doesn't re-queue it and the flag stays set (credit.c:1958-1965; only `__runq_remove()` clears it, 316-325). The later wake inserts it through `runq_insert()` (credit.c:1172).

Effect. The read stays inside the `csched_pcpu` allocation, and its value is the upper half of the ticker's list pointer. For a stopped ticker that is negative, which makes the test false. It is 0, from `list_del()` poisoning, only while the ticker is armed on a CPU running its idle unit. That happens only on a CPU that hasn't run a guest unit since `init_pdata()` armed it (credit.c:610-611, 2024-2028). In that case the yielding unit goes to the head of the queue instead of the tail. No memory is written and nothing crashes.

Reach. Credit1 only. Under the Qubes defaults credit1 never runs; it needs `sched=credit` or a credit pool that dom0 creates.

Newer code and earlier reports. Same in dev-qubes and r43; nothing in the tracker.

Why code-note. A real out-of-type read whose only effect is the order of one credit1 run queue.

## X44-0193-01 | xen/common/sched/credit.c:1544 | the credit1 unpark in csched_acct() and csched_unit_remove() can both unpause

What the code does. For a capped domain, `csched_acct()` parks a unit with `test_and_set_bit(PARKED)` and `sched_unit_pause_nosync()`. It unparks it with `test_bit(PARKED)`, `sched_unit_unpause()` and then `clear_bit(PARKED)`, all under `prv->lock` (credit.c:1523-1529, 1544-1554). `csched_unit_remove()` does `test_and_clear_bit(PARKED)` and `sched_unit_unpause()` before it takes `prv->lock`, while the unit is still on its domain's active list (credit.c:1074-1085).

The defect. Between `csched_acct()`'s `test_bit` and `clear_bit`, `csched_unit_remove()` can also see the flag set and unpause again, so `v->pause_count` drops to -1. In the other order, `csched_acct()` can park the unit after `csched_unit_remove()` tested the flag, which leaves a pause that nothing undoes.

Effect. After a cpupool move, the vCPU is either never runnable (a pause count of -1 is non-zero) or can't be paused any more. The effect stays with the moved domain.

Reach. Credit1, plus a cap (`XEN_DOMCTL_SCHEDOP_putinfo`), plus a cpupool move or domain destruction. All of these are dom0 actions.

Newer code and earlier reports. Same in dev-qubes and r43; nothing in the tracker.

Why code-note. Real, but only dom0 can trigger it, and only in a non-default scheduler.

## X44-0193-02 | xen/common/sched/credit.c:1397 | csched_deinit_pdata() kills the master ticker while holding the lock its handler takes

What the code does. When the pool loses its last CPU, `csched_deinit_pdata()` calls `kill_timer(&prv->master_ticker)` while holding `prv->lock` with interrupts off (credit.c:551, 569-572). `kill_timer()` spins until the timer's handler isn't running on any CPU (timer.c:439-441). The handler, `csched_acct()`, starts by taking `prv->lock` (credit.c:1397). The removal runs on a CPU other than the one being removed, because `cpupool_unassign_cpu()` picks a `work_cpu` (cpupool.c:623-638). The master ticker lives on the removed CPU, `prv->master`.

The defect and effect. If the ticker fires in that short window, each CPU waits for the other with interrupts off, and the host hangs.

Reach. dom0 removes the last CPU of a credit1 pool (`xl cpupool-cpu-remove`). The last CPU can leave a pool only when it holds no live domains (cpupool.c:540-551). Not a default configuration.

Newer code and earlier reports. Same in dev-qubes and r43; nothing in the tracker. The RTDS scheduler has the same pattern (VARIANTS.md, V-020-02).

Why code-note. dom0-only, in a non-default scheduler.

## X44-0193-03 | xen/common/sched/credit.c:1588 | csched_tick() still races with schedule_cpu_rm()

What the code does. `schedule_cpu_rm()` sets `sr->scheduler = &sched_idle_ops` and then `sr->sched_priv = NULL` (core.c:3380-3381). It drops the lock and only then calls `csched_deinit_pdata()`, which kills the ticker (core.c:3389-3391, credit.c:568). `csched_tick()` reads `spc` from `sched_priv`, then `prv` from `sr->scheduler->sched_data`, and returns early only if `spc` is NULL (credit.c:1587-1593), the check that ea1d785a5f added. It then calls `csched_runq_sort(prv, cpu)`, which reads `CSCHED_PCPU(cpu)` again and dereferences both (credit.c:1337-1345).

The defect. Two windows remain. If the tick reads `spc` before the `sched_priv` store and `sr->scheduler` after the `scheduler` store, `prv` is `sched_idle_ops.sched_data`, which is NULL (core.c:133), and `prv->runq_sort` faults. If both reads come before the stores, `csched_runq_sort()` can read `sched_priv` after it became NULL and fault on `spc->runq_sort_last`.

Effect. A NULL dereference in Xen, so a host crash.

Reach. dom0 removes a CPU from a credit1 pool while that CPU's ticker is armed. The ticker is armed from `init_pdata()` until the CPU first goes idle after running a guest, and it re-arms itself on every tick (credit.c:610-611, 1612). Not a default configuration.

Newer code and earlier reports. ea1d785a5f ("xen/credit: fix race with schedule_cpu_rm() in csched_timer()", 29 Jul 2026) is in r44 and dev-qubes, and it covers only the `spc == NULL` case. r43 lacks even that check. Nothing in the tracker.

Why code-note. Real, and a crash, but only dom0 can trigger it, in a non-default scheduler.

## X44-0193-04 | xen/common/sched/credit.c:1788 | csched_load_balance() reads a peer's per-CPU data without a lock

What the code does. The load balancer builds `workers` from the pool's `res_valid` minus the idlers (credit.c:1750-1752). It then reads `CSCHED_PCPU(peer_cpu)->nr_runnable` for each peer without the peer's lock (credit.c:1788). The comment there accepts a stale count, not a stale pointer.

The defect. Suppose a peer is removed from the pool while the balancer is between computing `workers` and reading that peer. `sched_priv` can already be NULL (core.c:3381), or freed with the rest of the removal data (`free_cpu_rm_data()`, core.c:3303). The read then faults or reads freed memory.

Reach and effect. `cpupool_unassign_cpu_start()` clears the CPU from `res_valid` (cpupool.c:563-564) well before `schedule_cpu_rm()` runs through a hypercall continuation, while the balancer's loop takes microseconds. So the balancer would have to stall for the whole removal. dom0-only and credit1 only; the result would be a crash if it ever happened.

Newer code and earlier reports. Same in dev-qubes and r43.

Why code-note. A real unprotected pointer read that only a dom0 CPU removal can race with.

## X44-0193-05 | xen/common/sched/credit.c:1993 | csched_schedule() drops non-runnable units without uncounting them

What the code does and the defect. The pick loop takes `snext` off the queue with `__runq_remove()`, which doesn't touch `nr_runnable`, and if the unit isn't runnable any more it loops again (credit.c:1967-1995). A unit that stopped being runnable while it was queued stays counted, because `csched_unit_sleep()` later finds it neither running nor queued (credit.c:1101-1112). The lead's second point, `migrated` staying set when a stolen unit is dropped, only makes the next unit run `vcpu_move_irqs()` once (credit.c:2021, core.c:2430-2431). That is harmless.

Effect. `nr_runnable` only feeds the load balancer's skip test (credit.c:1788), so an inflated count costs a few extra stealing attempts. Credit1 only.

Newer code and earlier reports. Fixed upstream by 314d360390 ("xen/credit: Uncount units dropped by csched_schedule()", 9 Nov 2026), and on stable-4.22 as dba365174d (11 Nov), before the 4.22.1 release commit. dev-qubes has the fix; r44 and r43 don't. The tracker's stable-4.22 comparison lists it (row 77).

Why duplicate. Same defect, same fix, already listed.

## X44-0193-06 | xen/common/sched/credit.c:1935 | the rate-limit floor compares the wrong variable, in the wrong unit

What the code does. When rate limiting keeps the current unit running, the code sets `tslice = prv->ratelimit - runtime` and means never to go below `CSCHED_MIN_TIMER` (credit.c:1928-1936). It tests `runtime < CSCHED_MIN_TIMER` instead of `tslice`. `CSCHED_MIN_TIMER` is `XEN_SYSCTL_SCHED_RATELIMIT_MIN` (credit.c:59), which is 100 in microseconds (public/sysctl.h:797, compared with `ratelimit_us` at credit.c:1275), while `runtime` and `tslice` are in nanoseconds.

Effect. The floor almost never applies, so the next timer can be set a few nanoseconds ahead. The call after it sees `runtime >= ratelimit` and schedules normally. That is at most one extra scheduler call per rate-limit window, a performance effect only. Credit2 gets the unit right (`CSCHED2_MIN_TIMER` is `MICROSECS(500)`, credit2.c:234).

Newer code and earlier reports. Same in dev-qubes and r43.

Why code-note. A real logic bug with a small performance effect, in a scheduler Qubes doesn't use.

## X44-0193-07 | xen/common/sched/credit.c:2086 | the 'r' debug key dumps free CPUs with the default scheduler's callback

What the code does. For free CPUs, `schedule_dump(NULL)` uses `&operations`, the boot default scheduler (core.c:3455-3456, 3477). Free CPUs run `sched_idle_ops` with `sched_priv == NULL` (core.c:3380-3381). So with credit1 as the boot default, `csched_dump_pcpu()` dereferences a NULL `spc` (credit.c:2086-2090).

Reach and effect. A dom0 debug key, `sched=credit` on the command line, and a CPU outside every pool. Credit2, the Qubes default, has no `dump_cpu_state` callback, so it isn't affected.

Newer code and earlier reports. Fixed upstream by f38e8cb85a ("xen/sched: fix schedule_dump() handling of free cpus", 29 Jul 2026), whose message names exactly this NULL dereference for credit1 and null. It is on stable-4.22 as fe13e27783 (24 Aug), before 4.22.1. dev-qubes has the fix; r44 and r43 don't. The tracker's stable-4.22 comparison lists it (row 6).

Why duplicate. Same defect, same fix. The null scheduler's dumper is the same case (VARIANTS.md, V-020-04).

## X44-0195-01 | xen/common/sched/credit2.c:2545 | csched2_res_pick() stores one runqueue's CPU in another runqueue's pick_bias

What the code does. The scan finds `min_s_rqd`, the least loaded runqueue in the unit's soft affinity, and `min_rqd`, the least loaded in its hard affinity (credit2.c:2440-2495). With soft affinity, the CPU mask is narrowed to `min_s_rqd` (2497-2518), but the pick and its bookkeeping use `min_rqd`: `new_cpu = cpumask_cycle(min_rqd->pick_bias, mask); min_rqd->pick_bias = new_cpu` (2545-2546).

The defect. When a runqueue outside the soft affinity is less loaded, `min_rqd != min_s_rqd`, and `min_rqd->pick_bias` gets a CPU of another runqueue.

Effect. `pick_bias` is the starting point of later picks, so placement in `min_rqd` is slightly off. It is also the CPU that `cpu_runqueue_match()` uses to stand for the runqueue's topology, under `BUG_ON(cpu_to_socket(peer_cpu) == XEN_INVALID_SOCKET_ID)` (credit2.c:867-878). `csched2_deinit_pdata()` repairs only the `pick_bias` of the removed CPU's own runqueue (4107-4108). Hosts that don't park offline CPUs are AMD and Hygon (cpu/common.c:435-436). On those, offlining a CPU resets its socket to `XEN_INVALID_SOCKET_ID` (smpboot.c:996-999, 1152). So if dom0 offlines the borrowed CPU and then adds another CPU to the pool, Xen hits that `BUG_ON`.

Reach. It needs soft affinity, set by dom0's toolstack (for example libxl's NUMA placement), and two or more runqueues. The escalation needs dom0 to offline one CPU and add another. S3 suspend doesn't go through this path (cpupool.c:1052-1079). A guest supplies none of these.

Newer code and earlier reports. Same in dev-qubes and r43. dev-qubes also always parks offline CPUs (b0597289eb; smpboot.c `CPU_DEAD` calls `cpu_smpboot_free(cpu, false)`), which removes the `BUG_ON` escalation there. Nothing in the tracker.

Why code-note. A real bug in a path that dom0 configures.

## X44-0195-02 | xen/common/sched/credit2.c:2765 | balance_load() uses the wrong runqueue for its threshold and keeps runqueue pointers after dropping prv->lock

What the code does and the defects. In the scan, `st.orqd` takes each runqueue in turn, and the best one is kept in `max_delta_rqd` (credit2.c:2729-2752). After `read_unlock(&prv->lock)`, the threshold uses `st.orqd`. That is the last runqueue of the list, which may be `st.lrqd` itself, not `max_delta_rqd` (2755-2768). Only afterwards is `st.orqd = max_delta_rqd` set and trylocked (2804-2806). Runqueues are freed with a plain `xfree()` once the per-CPU data of their last CPU goes (credit2.c:4136-4144). Nothing sets `id` to -1 any more, so the checks `st.orqd->id < 0` (2809) and `svc->migrate_rqd->id < 0` (2403) can't catch a freed runqueue. A pointer kept after `prv->lock` is dropped (`max_delta_rqd`, or `svc->migrate_rqd`, which `migrate()` stores at 2642) can be used after that free. That includes `spin_trylock()` on freed memory and the `pick_bias` store at 2422.

Effect. The threshold mix-up makes balancing decisions on the wrong numbers in normal operation, a performance effect only. The use after free needs dom0 to remove the last CPU of a runqueue while another CPU is in `balance_load()` or a migration request is pending, and then means memory corruption or a crash.

Reach. The free needs dom0 (cpupool removal or CPU offline). S3 doesn't free runqueues (cpupool.c:1052-1079).

Newer code and earlier reports. Same in dev-qubes and r43; nothing in the tracker.

Why code-note. The part a guest's load influences is a performance bug; the memory-safety part is dom0-only.

## X44-0195-03 | xen/common/sched/credit2.c:2664 | migrate() moves a unit without moving its urgent count

This lead covers two paths that XV-003 already verified. V-003-01 is `balance_load()` calling `migrate()`, which rewrites `v->processor` of a blocked, polling vCPU through `sched_set_res()` (credit2.c:2659-2667). X44-0021-02 is `csched2_unit_migrate()` placing the unit on the CPU after the one that `sched_unit_move_locked()` moved the count to. The code is the same in r44, r43 and dev-qubes. XV-003 rated both confirmed-source with a power-management effect only: both CPUs stay out of deep C-states. This lead adds nothing new.

Why duplicate. Same lines, same mechanism, already verified.

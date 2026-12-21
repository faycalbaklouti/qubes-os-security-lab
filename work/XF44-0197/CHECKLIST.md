# Bug-Class Checklist: X44-0197 (`xen/common/sched/private.h:1-673`)

Chunk: `X44-0197` | Tree: `r44` (`xen/common/sched/private.h:1-673`, 46 functions)

## a. Sizes, counts, and indices from a guest
- Checked all array accesses, bit positions, and integer arithmetic across `xen/common/sched/private.h:1-673`:
  - `per_cpu(sched_res, cpu)` in `get_sched_res` (`private.h:68`) and `set_sched_res` (`private.h:73`), and `cpumask_scratch_cpu(c)` (`private.h:209`): traced callers in `core.c`, `credit2.c`, `credit.c`, `rt.c`, `null.c`, and `cpupool.c`; `cpu` is always an internal Xen pCPU id (`smp_processor_id()`, `v->processor`, `sched_unit_master()`, or online cpumask iteration), never guest-supplied.
  - `unit->runstate_cnt[RUNSTATE_running]` in `unit_running` (`private.h:100`): compile-time constant index `0` into `unsigned int runstate_cnt[4]` (`xen/include/xen/sched.h:334`).
  - `sched_set_res` (`private.h:148-162`): iterates `for_each_sched_unit_vcpu` and assigns `v->processor = cpu` with `cpu = cpumask_next(cpu, res->cpus)`; verified `cpupool_check_granularity` (`cpupool.c:110-128`) ensures every `sched_resource` covers `cpupool->sched_gran` CPUs (1 under default `sched-gran=cpu`), matching the maximum vCPUs per `sched_unit`.
  - `sched_set_pause_flags` (`private.h:171-178`) and `sched_clear_pause_flags` (`private.h:181-188`): verified all 5 call sites (`credit2.c:1939,2048,2643`, `credit.c:462,995`) pass compile-time bit constants `_VPF_parked` or `_VPF_migrating` (< 64).
  - Signed `int` parameters in `sched_dump_cpu_state` (`private.h:392`), `sched_alloc_pdata` (`private.h:412`), `sched_free_pdata` (`private.h:417`), `sched_deinit_pdata` (`private.h:425`), and `affinity_balance_cpumask` (`private.h:624`): all values come from internal Xen loops or constants (`BALANCE_SOFT_AFFINITY`/`BALANCE_HARD_AFFINITY`).
  - Flexible array `struct sched_resource *sr[]` in `struct cpu_rm_data` (`private.h:652`): allocated only in `alloc_cpu_rm_data` (`core.c:3258`) for CPU hotplug / dom0 cpupool removal.
- Leads produced: none

## b. Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`
- Checked all indexing and speculative lock paths in `xen/common/sched/private.h:1-673`:
  - No guest-controlled array indices exist in `private.h`.
  - Checked speculative lock hardening (`CONFIG_SPECULATIVE_HARDEN_LOCK=y` in `r44` `xen/.config`):
    - `sched_lock` macro (`private.h:226-252`, generating `pcpu_schedule_lock*` and `unit_schedule_lock*`) is `static always_inline` and executes `block_lock_speculation()` (`private.h:247`) after confirming `lock == get_sched_res(cpu)->schedule_lock`.
    - `pcpu_schedule_trylock` (`private.h:285-295`) uses `spin_trylock(lock)` which expands to `lock_evaluate_nospec(_spin_trylock(lock))` (`xen/include/xen/spinlock.h:280`). It is declared `static inline` rather than `static always_inline` (DWARF at `meta/r44/build/dwarf-functions.tsv:8534-8535` shows GCC 14.3.1 inlined it at both call sites, `credit.c:1801` and `null.c:902`) and its second check `if ( lock == get_sched_res(cpu)->schedule_lock )` (`private.h:291`) has no `lock_evaluate_nospec`; neither `credit.c` nor `null.c` runs under Qubes defaults (`CONFIG_SCHED_DEFAULT="credit2"`), and `->schedule_lock` is rewritten only in boot/hotplug/dom0 cpupool ops (`core.c:2826,3213,3291,3375,3386`).
- Leads produced: none

## c. Guest memory double fetch and guest copy helpers
- Searched `xen/common/sched/private.h:1-673` for `copy_from_guest`, `copy_to_guest`, `__copy_*`, `guest_handle_okay`, and `XEN_GUEST_HANDLE`.
- Zero guest memory accesses appear anywhere in `private.h`. `sched_adjust_dom` (`private.h:509-513`) and `sched_adjust_cpupool` (`private.h:516-520`) forward already-copied kernel structs (`struct xen_domctl_scheduler_op *`, `struct xen_sysctl_scheduler_op *`) on dom0-only paths (`xsm_domctl` / `xsm_sysctl`).
- Leads produced: none

## d. Locking, RCU, teardown races, and use-after-free
- Checked RCU protection in `get_sched_res` (`private.h:66-69`) and `set_sched_res` (`private.h:71-74`): uses `rcu_dereference` / `rcu_assign_pointer`; replaced `struct sched_resource` objects are freed via `call_rcu(&sr->rcu, sched_res_free)` (`core.c:2807,3196`), and callers hold `sched_res_rculock` (or run inside non-preemptible timer softirq callbacks in `credit2.c:2089`).
- Checked retry-on-remap logic in `sched_lock` (`private.h:226-252`), macro instantiations (`private.h:262-280`), `sched_unlock` (`private.h:254-260`), and `pcpu_schedule_trylock` (`private.h:285-295`):
  - Verified `_sched_spinlock0` / `_sched_spinlock1` (`private.h:215-224`) and `#define spin_unlock_irqsave spin_unlock_irqrestore` (`private.h:274`) so IRQ flags are saved and restored properly on retry in `*_schedule_lock_irqsave`.
  - Verified callers that change `v->processor` or `sr->schedule_lock` under the lock (`core.c:831,3215,3389`) release via raw `spin_unlock*` rather than `*_schedule_unlock*`.
- Checked `unit_runnable_state` (`private.h:127-146`): all 8 call sites (`credit2.c:3411,3465,3497`, `credit.c:1921,1995`, `rt.c:1126,1135`, `null.c:940`) hold the unit's `schedule_lock`; `v->new_state` is consumed in `sched_switch_units` (`core.c:2241-2247`) before lock release.
- Checked `sched_set_pause_flags` / `sched_clear_pause_flags` (`private.h:171-188`): atomic `set_bit` / `clear_bit` prevents lost updates on concurrent `v->pause_flags` modifications.
- Checked `cpupool_domain_master_cpumask` (`private.h:564-572`) and `has_soft_affinity` (`private.h:610-615`): traced all 22 callers; `d->cpupool` is assigned in `sched_init_domain` (`core.c:883`) before vCPUs exist and cleared in `sched_destroy_domain` (`core.c:919`) after vCPU teardown, and idle units are excluded before call.
- Leads produced: none

## e. Reference counts
- Checked `xen/common/sched/private.h:1-673` for `get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain_by_id`, and grant reference operations: none exist in this file (`struct cpupool` declares `atomic_t refcnt` at `private.h:559`, manipulated only in `cpupool.c`).
- Checked `sched_unit_pause_nosync` (`private.h:530-536`) and `sched_unit_unpause` (`private.h:538-544`): symmetric `vcpu_pause_nosync` / `vcpu_unpause` loops over `for_each_sched_unit_vcpu`, called only by non-default `credit.c:1077,1528,1552`.
- Leads produced: none

## f. Error paths leaving state half-updated
- Checked all branching/retry/error paths in `xen/common/sched/private.h`:
  - `sched_lock` retry path (`private.h:245-250`): unlocks mismatched `lock` with matching `irq` variant before looping.
  - `pcpu_schedule_trylock` (`private.h:289-294`): returns `NULL` cleanly on failed `spin_trylock` and unlocks `lock` before returning `NULL` on lock-pointer mismatch.
  - `sched_alloc_domdata` (`private.h:398-402`), `sched_alloc_pdata` (`private.h:412-415`), `sched_alloc_udata` (`private.h:432-436`), `sched_adjust_dom` (`private.h:509-513`), `sched_adjust_cpupool` (`private.h:516-520`): single-call wrappers returning `NULL` or `0` when the optional callback pointer is absent, leaving cleanup to callers.
  - `affinity_balance_cpumask` (`private.h:624-636`): falls back to `unit->cpu_hard_affinity` if soft/hard intersection is empty (`private.h:631-632`).
- Leads produced: none

## g. Hypercall continuations and preemption
- Checked all loops and control flow in `xen/common/sched/private.h`:
  - No hypercall continuations appear in `private.h`.
  - All `for_each_sched_unit_vcpu` loops (`private.h:91,108,135,154,176,186,534,542`) are bounded by `cpupool->sched_gran` (1 under Qubes default `sched-gran=cpu`).
  - `for ( ; ; )` in `sched_lock` (`private.h:230`) retries only when a unit's `res->master_cpu` or `sr->schedule_lock` changes concurrently during lock acquisition.
- Leads produced: none

## h. `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `domain_crash()`, and `panic()`
- Enumerated every assertion/bug macro in `xen/common/sched/private.h:1-673` (no `BUG()`, `BUG_ON()`, `domain_crash()`, or `panic()` exists; `# CONFIG_DEBUG is not set` in Qubes `xen/.config`):
  - `private.h:156` (`sched_set_res`): `ASSERT(cpu < nr_cpu_ids)` — invariant upheld by `cpupool_check_granularity` (`cpupool.c:110-128`) and always 1 vCPU per 1-CPU resource under Qubes default `sched-gran=cpu`.
  - `private.h:217` (`_sched_spinlock1`): `BUILD_BUG_ON(sizeof(arg) != sizeof(unsigned long))` — compile-time check only.
  - `private.h:258` (`sched_unlock`): `ASSERT(lock == get_sched_res(cpu)->schedule_lock)` — debug consistency check; callers that remap locks use `spin_unlock*` directly (`core.c:831,3215,3389`).
  - `private.h:407` (`sched_free_domdata`) and `private.h:420` (`sched_free_pdata`): `ASSERT(s->free_* || !data)` — followed immediately by `if ( s->free_* )` null checks (`private.h:408,421`), and unreachable by guests.
  - `private.h:570` (`cpupool_domain_master_cpumask`): `ASSERT(d->cpupool != NULL)` — verified all 22 callers exclude the idle domain and run while `d->cpupool` is valid.
- Leads produced: none

## i. Uninitialised data copied to a guest
- Checked `xen/common/sched/private.h:1-673` for stack/heap structures copied to guest memory: none exist in this file.
- Leads produced: none

## j. 32-bit compat translation, PV/HVM/PVH differences, and other vCPU state
- Checked `xen/common/sched/private.h:1-673` for `#ifdef CONFIG_COMPAT`, PV/HVM/PVH branching, and cross-vCPU state handling:
  - No compat translation or guest-mode-specific branches exist in `private.h` (`CONFIG_PV32` is off in Qubes `xen/.config`).
  - Cross-vCPU unit helpers (`is_unit_online`, `unit_runnable`, `unit_runnable_state`, `sched_set_res`, `sched_set_pause_flags`, `sched_clear_pause_flags`, `sched_unit_pause_nosync`, `sched_unit_unpause`) iterate `for_each_sched_unit_vcpu` consistently; under Qubes default `sched-gran=cpu`, each `sched_unit` holds one vCPU.
- Leads produced: none

## k. XSM checks for stub domains and driver domains
- Checked reachability of every privileged wrapper in `xen/common/sched/private.h` under Qubes default dummy XSM policy (`# CONFIG_XSM is not set`, `xen/include/xsm/dummy.h`):
  - `sched_adjust_dom` (`private.h:509-513`, via `domctl.c:784` `XEN_DOMCTL_scheduler_op`): gated by `xsm_domctl` -> `XSM_PRIV` (`dummy.h:154,173`), not in stubdom `XSM_DM_PRIV` allowlist.
  - `sched_adjust_cpupool` (`private.h:516-520`, via `XEN_SYSCTL_scheduler_op`), `set_sched_res`, `sched_init`, `sched_deinit`, `sched_switch_sched`, `sched_alloc_pdata`, `sched_free_pdata`, `sched_deinit_pdata`: gated by `xsm_sysctl` -> `XSM_PRIV` (`dummy.h:180`) or boot/CPU hotplug.
  - `sched_alloc_domdata`, `sched_free_domdata`, `sched_alloc_udata`, `sched_free_udata`, `sched_insert_unit`, `sched_remove_unit`: gated by dom0 domain/vCPU lifecycle domctls or cpupool sysctls (`XSM_PRIV`).
  - `sched_adjust_affinity` (`private.h:500-507`, via `core.c:1353`): `XEN_DOMCTL_setvcpuaffinity` is `XSM_PRIV`; `SCHEDOP_pin_override` checks `is_hardware_domain(current->domain)` at `core.c:2016`; `wait_event` (`vm_event.c:508`) is unconfigured under Qubes defaults.
- Leads produced: none

## l. Chunk XSA history (`XSA-453`)
- Checked `xsa-history.tsv`: `xen/common/sched/private.h` was touched by `XSA-453` / CVE-2024-2193 (`197ecd838a`, "locking: attempt to ensure lock wrappers are always inline").
- Reviewed commit `197ecd838a` against `r44` `xen/common/sched/private.h:211-295`:
  - All 6 `sched_lock` macro variants (`private.h:226-252,263-276`) retain `static always_inline`, call `_sched_spinlock` (unbarriered `_spin_lock*`), re-verify `lock == get_sched_res(cpu)->schedule_lock`, and execute `block_lock_speculation()` before returning.
  - Audited `pcpu_schedule_trylock` (`private.h:285-295`), which `197ecd838a` did not modify: it remains `static inline` (GCC 14.3.1 inlined it at both call sites per `meta/r44/build/dwarf-functions.tsv:8534-8535`), uses `spin_trylock(lock)` (`lock_evaluate_nospec(_spin_trylock(lock))`), and omits `lock_evaluate_nospec` on the secondary `lock == get_sched_res(cpu)->schedule_lock` remap check (`private.h:291`). Confirmed all call sites (`credit.c:1801`, `null.c:902`) are in non-default schedulers inactive under Qubes defaults (`CONFIG_SCHED_DEFAULT="credit2"`), and `->schedule_lock` is rewritten only by boot, CPU hotplug, or dom0-only cpupool sysctls (`core.c:2826,3213,3291,3375,3386`).
- Leads produced: none

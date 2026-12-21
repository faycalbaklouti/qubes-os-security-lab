# Bug-Class Checklist — X44-0198

Chunk: `X44-0198` (`r44`, class `G`, 1337 lines, 75 functions)
Files: `xen/common/smp.c:1-114`, `xen/common/softirq.c:1-151`, `xen/common/spinlock.c:1-809`, `xen/common/tasklet.c:1-263`

Note on `scope.tsv` reachability: `scope.tsv` classifies all four files as `G` ("core services every hypercall and exit path uses"). That classification is accurate at the file level (each file contains functions reached on guest VMEXIT, hypercall, I/O emulation, event-channel, or driver-domain IRQ paths), while individual functions are narrower: 20 functions in `spinlock.c` are not compiled under Qubes `xen/.config` (`CONFIG_DEBUG_LOCKS` and `CONFIG_DEBUG_LOCK_PROFILE` are unset), and 13 built functions across the four files are reachable only from boot, host shutdown/crash, CPU hotplug, dom0 sysctl/keyhandlers, or have zero callers (`_nrspin_trylock`).

## a. Sizes, counts, and indices from a guest
- Checked `xen/common/smp.c`: `smp_call_function()` (35-45), `on_selected_cpus()` (47-74), and `smp_call_function_interrupt()` (76-105) take no guest-supplied sizes, counts, or indices; `cpu` comes from `smp_processor_id()` and `selected` is a Xen-owned `cpumask_t` subset of `cpu_online_map`.
- Checked `xen/common/softirq.c`: `softirq_handlers[NR_SOFTIRQS]` (line 23) is indexed in `__do_softirq()` (51-53) by `ffsl(pending) - 1` where bits in `softirq_pending(cpu)` are set only by Xen-internal compile-time softirq constants (`< NR_SOFTIRQS = 11`), and in `open_softirq()` (77-81, boot/suspend only) by compile-time constants. `per_cpu(batching, this_cpu)` (26, 119, 133) is incremented/decremented in balanced pairs in `vlapic_ipi()` (`xen/arch/x86/hvm/vlapic.c:543,551`) and `send_ipi()` (`xen/arch/x86/hvm/viridian/viridian.c:794,805`) with no guest-controlled nesting depth or overflow path.
- Checked `xen/common/spinlock.c`: `spinlock_tickets_t` uses `uint16_t head` and `uint16_t tail` (204, `xen/include/xen/spinlock.h:194-200`). `arch_fetch_and_add(&t->head_tail, 0x10000)` increments `tail` in the upper 16 bits, and `add_sized(&t->head, 1)` performs a 16-bit add on `head` that wraps cleanly without carrying into `tail`. With Qubes `CONFIG_NR_CPUS=256`, at most 256 concurrent waiters can exist (`<< 65536`), so `tail` cannot wrap around to collide with `head`. For `rspinlock_t`, `recurse_cpu` (`uint16_t`) satisfies `BUILD_BUG_ON(NR_CPUS > SPINLOCK_NO_CPU)` (`256 <= 65535`, line 488), and `recurse_cnt` (`uint8_t`) is bounded by shallow Xen call graphs (`console_lock`, `domain_lock`, `page_alloc_lock`, `ioreq_server.lock`, `p2m/mm` locks, `_pcidevs_lock`), with no guest-controlled recursive acquisition depth.
- Checked `xen/common/tasklet.c`: `t->scheduled_on` (`int`) is either `-1` or an online pCPU index from `smp_processor_id()` or Xen-validated CPU numbers (`continue_hypercall_on_cpu()` checks `cpu >= nr_cpu_ids || !cpu_online(cpu)` at `xen/common/domain.c:2475`, and is dom0-only). No guest-supplied counts or indices enter `tasklet.c`.
- Leads produced: none.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked every array indexing and conditional lock primitive across all four files (`softirq_handlers[i]` at `softirq.c:53`, `irq_stat[cpu]` via `arch_set_softirq`/`softirq_pending`, `per_cpu(...)` slots, `locks_taken[i]` in unbuilt `CONFIG_DEBUG_LOCKS`, `lock_profile_ancs[type]` in unbuilt `CONFIG_DEBUG_LOCK_PROFILE`).
- None of the built array indices are guest-controlled.
- Verified speculative lock hardening in `xen/include/xen/spinlock.h` with Qubes `CONFIG_SPECULATIVE_HARDEN_LOCK=y`: every public `spin_lock*`, `rspin_lock*`, and `nrspin_lock*` wrapper invokes `block_lock_speculation()`, and every `spin_trylock`, `rspin_trylock`, `nrspin_trylock`, and `pcidevs_trylock` wrapper wraps its boolean return in `lock_evaluate_nospec()`.
- Leads produced: none.

## c. Guest memory reads/writes, double fetches, and guest handles
- Searched all four files for `copy_from_guest`, `copy_to_guest`, `__copy_*`, and `guest_handle*`.
- Zero guest-memory accesses exist in built code across `smp.c`, `softirq.c`, `spinlock.c`, and `tasklet.c`.
- The sole guest-memory call in the chunk is `copy_to_guest_offset(p->pc->data, p->pc->nr_elem, &elem, 1)` at `spinlock.c:717` inside `spinlock_profile_ucopy_elem()`, which is compiled out (`CONFIG_DEBUG_LOCK_PROFILE` is unset) and belongs to dom0-only `XEN_SYSCTL_lockprof_op`.
- Leads produced: none.

## d. Locking, lock ordering, RCU, teardown races, and use-after-free
- Checked `xen/common/smp.c`: `on_selected_cpus()` serializes `call_data` with `call_lock` (line 56), copies `selected`, sends IPIs, and waits until `call_data.selected` is empty before unlocking (69-73). In `smp_call_function_interrupt()` (76-105), `func` and `info` are loaded locally before clearing the CPU's bit; `smp_mb()` precedes `cpumask_clear_cpu()` in both `wait` (94-95) and `!wait` (99-100) modes, ensuring the caller cannot reuse `call_data` before target CPUs have read `func`/`info` (and finished `func` when `wait != 0`). Verified guest-reachable callers (`irq.c:1264,1549,1798,1831`, `hap.c:766`, `p2m-ept.c:1265`, `vmcs.c:652`, `nestedhvm.c:97`) call `on_selected_cpus()` with IRQs enabled and without holding `call_lock`.
- Checked `xen/common/softirq.c`: `cpumask_raise_softirq()` (88-94) and `cpu_raise_softirq()` (111-114) check `!per_cpu(batching, this_cpu) || in_irq()` so IRQ handlers cannot race on the per-CPU `batch_mask`. `cpu_raise_softirq_batch_finish()` (122-134) flushes and clears `batch_mask` before decrementing `batching`. `arch_set_softirq()` (`xen/arch/x86/include/asm/softirq.h:21-57`) updates `__softirq_pending` and observes `in_mwait` atomically via 64-bit `cmpxchg`. `__do_softirq()` (42) reloads `smp_processor_id()` each iteration after scheduler softirqs, and `process_pending_softirqs()` (60-65) masks `SCHEDULE_SOFTIRQ`, `SCHED_SLAVE_SOFTIRQ`, and (when `!rcu_quiesce_allowed()`) `RCU_SOFTIRQ`.
- Checked `xen/common/spinlock.c`: verified acquire/release barriers (`arch_lock_acquire_barrier()` at line 331, `arch_lock_release_barrier()` at line 369, full-barrier `cmpxchg` at line 422, `smp_mb()` before and after `spin_barrier_common()` at lines 450 and 458). Verified `preempt_disable()`/`preempt_enable()` balance across `spin_lock_common()`, `spin_unlock_common()`, and all failure paths of `spin_trylock_common()` (lines 412, 417, 424). Verified `_rspin_unlock()` clears `lock->recurse_cpu = SPINLOCK_NO_CPU` before calling `spin_unlock_common()` (538-542), preventing another CPU from observing a stale `recurse_cpu` matching itself. Verified IRQ-disabling order (`local_irq_disable`/`local_irq_save` before lock, unlock before `local_irq_enable`/`local_irq_restore`). Checked `_rspin_lock()`/`_nrspin_lock()` callers in `console.c`, `pci.c`, `memory.c`, `page_alloc.c`, `grant_table.c`, `p2m.c`, and `ioreq.c` for mixed recursive/non-recursive IRQ-safety deadlocks; `console.c` uses `nrspin_lock_irq*` only in dom0/boot paths and `rspin_lock` with IRQs saved in `vprintk_common` and `__printk_ratelimit`.
- Checked `xen/common/tasklet.c`: `tasklet_lock` is consistently acquired with IRQs disabled (`spin_lock_irqsave` / `spin_lock_irq`) everywhere and dropped only around `sync_local_execstate(); t->func(t->data);` in `do_tasklet_work()` (92-95) and around `cpu_relax()` in `tasklet_kill()` (174-176). Checked teardown races for guest-reachable tasklets: `vlapic_destroy()` (`vlapic.c:1725`) calls `tasklet_kill(&vlapic->init_sipi.tasklet)` and `hvm_vcpu_destroy()` (`hvm.c:1702`) calls `tasklet_kill(&v->arch.hvm.assert_evtchn_irq_tasklet)` before freeing `v`/vlapic resources, after `domain_kill()` has paused all vCPUs and waited an RCU grace period (`complete_domain_destroy()`). In `do_tasklet_work()` (99-103), if `tasklet_kill()` ran while `t->is_running == 1`, `tasklet_kill()` sets `t->scheduled_on = -1` and `t->is_dead = 1`, so `do_tasklet_work()` sees `t->scheduled_on < 0`, does not hit `BUG_ON(t->is_dead)`, and exits while `tasklet_kill()` stops spinning once `t->is_running = 0`.
- Leads produced: none.

## e. Reference counts
- Checked all four files for `get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain_by_id`/`rcu_unlock_domain`, and grant reference counts.
- None of the four files manipulate domain, page, or grant reference counts.
- Leads produced: none.

## f. Error paths leaving state half-updated
- Checked all early-return and error paths in built code:
  - `on_selected_cpus()` (`smp.c:60-61`): jumps to `out:` and releases `call_lock` when `selected` is empty.
  - `smp_call_function_interrupt()` (`smp.c:82-83, 87-90`): returns cleanly if local CPU bit is not set; clears completion bit when `func == NULL`.
  - `spin_trylock_common()` (`spinlock.c:415-426`): calls `preempt_enable()` before both `return false` paths.
  - `_rspin_trylock()` (`spinlock.c:497-501`): returns `false` without altering `recurse_cpu` or `recurse_cnt` if `spin_trylock_common()` fails.
  - `tasklet_schedule_on_cpu()` (`tasklet.c:60-68`): leaves tasklet untouched when `!tasklets_initialised || t->is_dead`.
  - `tasklet_kill()` (`tasklet.c:160-161`): jumps to `unlock:` and releases `tasklet_lock` if `list_head_is_null(&t->list)`.
- Leads produced: none.

## g. Hypercall continuations and preemption
- Checked all loops in all four files:
  - `on_selected_cpus()` (`smp.c:69-70`): spins on `call_data.selected` until online target CPUs handle `CALL_FUNCTION_VECTOR` IPI; bounded by hardware IPI delivery to online CPUs.
  - `__do_softirq()` (`softirq.c:36-54`): loops until all non-ignored pending softirqs are serviced (or CPU goes offline); each softirq handler limits its own per-activation work (`tasklet_softirq_action` executes at most one tasklet per softirq activation and re-raises `TASKLET_SOFTIRQ` at `tasklet.c:145-148`, allowing higher-priority softirqs including `TIMER_SOFTIRQ`, `RCU_SOFTIRQ`, and `SCHEDULE_SOFTIRQ` to run first).
  - `cpumask_raise_softirq()` (`softirq.c:96-98`) and `cpu_raise_softirq_batch_finish()` (`softirq.c:128-130`): iterate at most `NR_CPUS` (256) bits.
  - `spin_lock_common()` (`spinlock.c:324-330`) and `spin_barrier_common()` (`spinlock.c:454-455`): FIFO ticket spin loops bounded by critical-section duration of the lock holder(s).
  - `tasklet_kill()` (`tasklet.c:172-177`): spins with `tasklet_lock` dropped until the currently running callback finishes; not directly guest-callable in a loop.
  - `migrate_tasklets_from_cpu()` (`tasklet.c:190-197`): CPU hotplug (dom0-only).
- No hypercall continuations or guest-controlled loop counters exist in this chunk.
- Leads produced: none.

## h. `ASSERT()` checks (absent in release builds) and guest-reachable `BUG()` / `BUG_ON()` / `domain_crash()` / `panic()`
- Inspected every `ASSERT`, `BUG`, `BUG_ON`, `WARN`, `domain_crash`, and `panic` across all four files:
  - `smp.c:53-54`: `ASSERT(local_irq_is_enabled())` and `ASSERT(cpumask_subset(selected, &cpu_online_map))`. Checked guest-reachable callers (`irq.c`, `hap.c`, `p2m-ept.c`, `vmcs.c`, `nestedhvm.c`): all release IRQ locks before calling `on_selected_cpus()` and construct masks from online CPUs or `dirty_cpumask` / `cpu_eoi_map` (updated on CPU offline).
  - `softirq.c:34,67,73,79,127`: all five `ASSERT`s check internal Xen calling-context invariants (`rcu_quiesce_allowed()`, `!in_irq() && local_irq_is_enabled()`, `ASSERT_NOT_IN_ATOMIC()`, `nr < NR_SOFTIRQS`, `per_cpu(batching, this_cpu)`). Checked all callers of `cpu_raise_softirq_batch_finish()` (`vlapic.c:551`, `viridian.c:805`) and `open_softirq()`: invariants hold unconditionally.
  - `spinlock.c:349,504,522,574`: `ASSERT(local_irq_is_enabled())` in `_spin_lock_irq`/`_nrspin_lock_irq` and `ASSERT(lock->recurse_cnt < SPINLOCK_MAX_RECURSE)` in `_rspin_trylock`/`_rspin_lock`. Verified no guest-controlled path can induce recursive `rspin_lock` acquisition beyond fixed shallow Xen depth (max 2-3 levels). All `BUG()`/`BUG_ON()` in `spinlock.c` (lines 133, 144, 164, 238) are inside unbuilt `#ifdef CONFIG_DEBUG_LOCKS`.
  - `tasklet.c:88,101,165,193`: four `BUG_ON()` invariant checks (`t->is_dead || t->is_running || (t->scheduled_on != cpu)` at line 88; `t->is_dead || !list_empty(&t->list)` at line 101; `t->is_dead || t->is_running || (t->scheduled_on < 0)` at line 165; `t->scheduled_on != cpu` at line 193) and one `ASSERT(tasklet_work_to_do(cpu))` at line 122. Verified state-machine transitions under `tasklet_lock`: `tasklet_kill()` clears `scheduled_on = -1` and detaches from the list before setting `is_dead = 1`; `tasklet_schedule_on_cpu()` ignores `t->is_dead` and only enqueues when `!t->is_running`; `do_tasklet_work()` detaches with `list_del_init()` and sets `scheduled_on = -1`, `is_running = 1` before dropping `tasklet_lock`. No guest can violate these invariants.
- Leads produced: none.

## i. Uninitialized data copied to a guest
- No built function in `smp.c`, `softirq.c`, `spinlock.c`, or `tasklet.c` copies data to a guest.
- Noted for completeness (unbuilt and dom0-only): in `spinlock_profile_ucopy_elem()` (`spinlock.c:703-717`, guarded by `#ifdef CONFIG_DEBUG_LOCK_PROFILE` and `#ifdef CONFIG_SYSCTL`), stack variable `struct xen_sysctl_lockprof_data elem` is not zero-initialized before `safe_strcpy(elem.name, data->name)`, leaving tail bytes of `elem.name[40]` after the NUL terminator uninitialized when copied to dom0. Because `CONFIG_DEBUG_LOCK_PROFILE` is disabled in Qubes `xen/.config` and `XEN_SYSCTL_lockprof_op` is dom0-only (`xsm_sysctl`), this is neither built nor reachable by an untrusted domain under the threat model.
- Leads produced: none.

## j. 32-bit compat translation; PV / HVM / PVH differences; state of other vCPUs
- None of the four files implement hypercall ABI or 32-bit compat translation (compat is only relevant to `XEN_SYSCTL_lockprof_op`, which uses fixed-width `uint64_aligned_t`/`XEN_GUEST_HANDLE_64` and is unbuilt).
- Checked PV vs HVM vs PVH differences in callers: HVM/PVH guests reach `cpu_raise_softirq_batch_{begin,finish}` via `vlapic_ipi()` and `viridian.c:send_ipi()`, `tasklet_schedule()` via `vlapic_ipi()` INIT/SIPI and `hvm_assert_evtchn_irq()`, `spin_barrier()` via `pmtimer_ioport_read()`, and `on_selected_cpus()` via `ept_sync_domain_mask()`/`hap.c:flush_tlb()`/`vmx_clear_vmcs()`. PV stub domains and driver domains reach `spinlock.c`, `softirq.c`, `on_selected_cpus()` (driver-domain `desc_guest_eoi()` / `__pirq_guest_unbind()`), and `conring_tasklet`. No cross-mode discrepancy causes a defect in these four files.
- Checked state of other vCPUs: `vlapic_init_sipi_action()` pauses target vCPUs before reset and `domain_kill()` pauses all domain vCPUs before `tasklet_kill()`.
- Leads produced: none.

## k. XSM checks
- None of the built functions in `smp.c`, `softirq.c`, `spinlock.c`, or `tasklet.c` are hypercall entry points or privileged operations requiring `xsm_*` checks; they are internal hypervisor synchronization and scheduling primitives.
- The only sysctl handler in the chunk (`spinlock_profile_control()` at `spinlock.c:726`, unbuilt) is invoked from `do_sysctl()` only after `xsm_sysctl(XSM_PRIV, ...)` authorizes dom0.
- Leads produced: none.

## l. Chunk XSA history
- `xen/common/smp.c` and `xen/common/softirq.c`: no historical XSAs in `xsa-history.tsv`.
- `xen/common/spinlock.c`: `XSA-114` (CVE-2014-9065, commit `2a549b9c8aa4`, "switch to write-biased r/w locks") previously fixed reader-starvation of writers in rwlocks when rwlocks lived in `spinlock.c`. In `r44`, rwlocks live in `xen/common/rwlock.c` (outside this chunk), while `spinlock.c` implements strictly FIFO ticket spinlocks (`spinlock_t` and `rspinlock_t`), which are inherently fair and immune to waiter starvation by later acquirers.
- `xen/common/tasklet.c`: `XSA-273` (CVE-2018-3620, commit `b76ec3946bf6`, "x86/shadow: Infrastructure to force a PV guest into shadow mode") touched `tasklet_kill()` (lines 159-161) solely to make `tasklet_kill()` safe on zero-initialized/uninitialized `struct tasklet` objects via `if ( list_head_is_null(&t->list) ) goto unlock;`. Checked the fixed site and sibling functions: `tasklet_kill()` correctly checks `list_head_is_null(&t->list)` under `tasklet_lock` before dereferencing `list_empty(&t->list)`, and all guest-reachable `tasklet_schedule()` targets (`conring_tasklet`, `free_pgt_tasklet`, `vtd_fault_tasklet`, `amd_iommu_irq_tasklet`, `assert_evtchn_irq_tasklet`, `init_sipi.tasklet`) are initialized before they can be scheduled.
- Also compared `r43` vs `r44` across all four files: `smp.c` and `tasklet.c` are byte-identical; `softirq.c` differs only by caching `unsigned int cpu = smp_processor_id();` in `raise_softirq()`; `spinlock.c` differs only by `#include <xen/sections.h>` and `#ifdef CONFIG_SYSCTL` around the unbuilt `CONFIG_DEBUG_LOCK_PROFILE` sysctl functions.
- Leads produced: none.

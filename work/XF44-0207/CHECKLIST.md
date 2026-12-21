# Bug-Class Checklist — X44-0207

Chunk: `X44-0207` (`r44`, class `G`, 640 lines, 32 functions)
Files: `xen/include/xen/rcupdate.h:1-182`, `xen/include/xen/rwlock.h:1-458`

## a. Sizes, counts, and indices from a guest
- Checked `rcu_lock_cnt` (`rcupdate.h:42-61`) and `rwlock_t.cnts` bit layout (`rwlock.h:26-54,164-167`): `_QW_CPUMASK` covers 16384 CPUs (`BUILD_BUG_ON((_QW_CPUMASK + 1) < NR_CPUS)` at `rwlock.h:39`), reader bias is `1U << 16`, and `BUILD_BUG_ON(NR_CPUS * _QR_BIAS > INT_MAX)` (`rwlock.h:40`) plus `cnts <= INT_MAX` (`rwlock.h:52`) bound reader counts. No guest-supplied size, count, or index enters this chunk.
- Leads: none.

## b. Speculative bounds hardening (`array_index_nospec` / `evaluate_nospec`)
- Checked all array/index operations and lock acquisition wrappers (`rwlock.h:269-321,350-393,440-452`). No guest-indexed arrays exist in this chunk.
- Checked `CONFIG_SPECULATIVE_HARDEN_LOCK=y` wrappers: `read_lock`, `read_lock_irq`, `read_lock_irqsave`, `write_lock`, `write_lock_irq`, `write_lock_irqsave`, `_percpu_read_lock`, and `percpu_write_lock` all emit `block_lock_speculation()`; `read_trylock`, `write_trylock`, and `rw_is_write_locked_by_me` wrap with `lock_evaluate_nospec()`. Noted `pt_lock()` (`xen/arch/x86/hvm/vpt.c:177`, outside chunk) calls `_read_lock()` directly before `spin_lock()`, and `opt_lock_harden` defaults to `false` under Xen defaults.
- Leads: none.

## c. Guest memory access (double fetch, `copy_from_guest` / `copy_to_guest`)
- Checked all 640 lines of `rcupdate.h` and `rwlock.h`. Neither header reads or writes guest memory or handles `XEN_GUEST_HANDLE`.
- Leads: none.

## d. Locking, RCU, barriers, races, and use-after-free
- Checked `rcu_quiesce_disable`/`enable`/`allowed` and `rcu_read_lock`/`unlock` (`rcupdate.h:44-61,119-133`): preemption and per-CPU `rcu_lock_cnt` bracketed by compiler `barrier()`, masking `RCU_SOFTIRQ` in `process_pending_softirqs()` (`softirq.c:64`). Noted macros `rcu_dereference(p)` (`rcupdate.h:154`, expands to `(p)` without `READ_ONCE`) and `rcu_assign_pointer(p, v)` (`rcupdate.h:168`, lacks `WRITE_ONCE`); checked RCU callers (`domain.c`, `hvm/vmsi.c`, `hvm/mtrr.c`, `radix-tree.c`), whose concurrent RCU writers are dom0-only or serialized under write locks.
- Checked queued rwlock acquire/release paths (`rwlock.h:37-267`): `_read_trylock`, `_read_lock`, `_write_lock`, `_write_trylock` use full-barrier atomics; `_read_unlock` (`rwlock.h:139`) and `_write_unlock` (`rwlock.h:247`) execute `arch_lock_release_barrier()` before release atomics, and `_write_unlock` uses `atomic_and(~(_QW_CPUMASK | _QW_WMASK), &lock->cnts)` so transient concurrent reader increments do not underflow.
- Checked per-CPU rwlock paths (`rwlock.h:350-452`): `_percpu_read_lock` uses Dekker `smp_mb()` pairing with `_percpu_write_lock` (`rwlock.c:140-165`), but `_percpu_read_unlock` (`rwlock.h:415-416`) places `smp_wmb()` after `this_cpu_ptr(per_cpudata) = NULL` with no preceding release barrier, and `_percpu_write_unlock` (`rwlock.h:431-435`) clears `percpu_rwlock->writer_activating = 0` before `write_unlock()` with no preceding release barrier.
- Leads: `X44-0207-01`, `X44-0207-02`.

## e. Reference counts
- Checked all functions in `rcupdate.h` and `rwlock.h` for domain, page, or grant refcount operations. Only lock/preemption/RCU nesting counters are manipulated; `_read_trylock` (`rwlock.h:80-82`) and `_write_trylock` (`rwlock.h:228-231`) restore `cnts` and `preempt_count` on failure.
- Leads: none.

## f. Error paths leaving state half-updated
- Checked failure paths in `_read_trylock` (`rwlock.h:68-83`) and `_write_trylock` (`rwlock.h:225-232`): both roll back any speculative counter increment and call `preempt_enable()` before returning `0`.
- Leads: none.

## g. Hypercall continuations and preemption
- Checked preemption management across `rcu_quiesce_*`, `_read_lock*`, `_write_lock*`, `_percpu_read_lock`, and unlocks: every acquire disables preemption and every unlock re-enables it. No hypercall continuation loops or guest-controlled iterations exist in this chunk.
- Leads: none.

## h. Debug-only `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- Checked all assertions (`rcupdate.h:131`, `rwlock.h:118,199,243,338,357,402,430`): all are `ASSERT()` compiled out under Qubes release config (`CONFIG_DEBUG` unset). No `BUG()`, `BUG_ON()`, `domain_crash()`, or `panic()` exists in this chunk. Noted `_percpu_read_lock` (`rwlock.h:357`) relies on debug-only `ASSERT(this_cpu_ptr(per_cpudata) != percpu_rwlock)` against same-lock recursion; checked `grant_table.c` and `mm-locks.h` callers.
- Leads: none.

## i. Uninitialised data copied to guest
- Checked all structs and initializers (`rcupdate.h:68-75`, `rwlock.h:12-23,326-348`). Nothing is copied to guest memory.
- Leads: none.

## j. 32-bit compat, PV/HVM/PVH differences, other vCPUs
- Checked cross-vCPU synchronization in `rcupdate.h` and `rwlock.h`: primitives are arch/mode agnostic and shared across PV stubdoms, PVH, and HVM guests; no compat translation exists here. Multi-vCPU concurrency in `_percpu_read_unlock` and `_percpu_write_unlock` is covered under class (d).
- Leads: `X44-0207-01`, `X44-0207-02`.

## k. XSM checks
- Checked `rcupdate.h` and `rwlock.h`: low-level synchronization primitives perform no privileged operations and carry no XSM hooks.
- Leads: none.

## l. Chunk XSA history (`XSA-314`, `XSA-453`)
- Checked `XSA-314` (`6890a04072e6`): added `arch_lock_release_barrier()` before the release atomic in `_read_unlock()` (`rwlock.h:139`) and `_write_unlock()` (`rwlock.h:247`), but omitted `_percpu_read_unlock()` (`rwlock.h:415`) and `_percpu_write_unlock()` (`rwlock.h:431`) in the same header.
- Checked `XSA-453` (`f218daf6d3a3`, `a1fb15f616`): added `block_lock_speculation()` and `lock_evaluate_nospec()` to all public rwlock and percpu-rwlock acquisition wrappers (`rwlock.h:269-321,388,448`); all built public lock wrappers in `rwlock.h` include the barrier.
- Leads: `X44-0207-01`, `X44-0207-02`.

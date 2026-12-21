# Bug-Class Audit Checklist: Chunk X44-0021 (`xen/common/sched/core.c:1-1447`)

Tree: `r44` (Xen 4.22.0 + qubes-vmm-xen `main` queue; no Qubes patches touch `xen/common/sched/core.c`).
Scope note check (`scope.tsv`): `scope.tsv` lists `xen/common/sched/core.c` as class `G` with the generic `G01` hypercall reachability note (`hypercall entry and dispatch, vcpu_op, sched_op, physdev_op, xen_version, multicall, the domctl subset a stub domain may use on its target (XSM_DM_PRIV), and the guest-memory copy helpers`). For lines `1-1447`, class `G` is accurate, but the actual guest reachability is narrower: no hypercall entry point (`do_sched_op`, `do_poll`) or guest-memory copy helper is in lines `1-1447`. Instead, untrusted HVM/PVH guests, PV64 stub domains, and HVM/PVH driver domains reach scheduling core helpers (`unit2vcpu_cpu`, `sched_unit2vcpu_cpu`, `dom_scheduler`, `unit_scheduler`, `vcpu_scheduler`, `vcpu_urgent_count_update`, `vcpu_runstate_change`, `vcpu_runstate_get`, `vcpu_runstate_get_running`, `sched_spin_lock_double`, `sched_spin_unlock_double`, `vcpu_move_irqs`, `sched_move_irqs`, `vcpu_sleep_nosync_locked`, `vcpu_sleep_nosync`, `vcpu_sleep_sync`, `vcpu_wake`, `vcpu_unblock`, `sched_unit_move_locked`, `sched_unit_migrate_start`, `sched_unit_migrate_finish`, `sched_check_affinity_broken`, `sched_set_affinity`, `vcpu_block`, `vcpu_block_enable_events`, plus tracing/idle helpers) indirectly through `do_sched_op`, `do_vcpu_op`, `do_multicall`, `XEN_DOMCTL_getdomaininfo`, HVM `HLT`/vLAPIC/VMX exits, and scheduler softirqs. The remaining 23 functions (`sched_idle_*`, `get_cpu_idle_time`, unit/domain/vCPU lifecycle, cpupool move, CPU hotplug, and `vcpu_set_[hard_]affinity`) are dom0/boot-only (`XSM_PRIV` or boot/hotplug notifiers).

## a. Sizes, counts, and indices from a guest
- Checked every array index and arithmetic expression in `core.c:1-1447`:
  - `unit2vcpu_cpu` (`core.c:145-148`): `idx = unit->unit_id + per_cpu(sched_res_idx, cpu)`, checked with `idx < d->max_vcpus`. Both operands are hypervisor-assigned (`unit_id < d->max_vcpus`, `sched_res_idx < NR_CPUS` where `NR_CPUS=256`), so `unsigned int` addition cannot overflow.
  - `vcpu_runstate_change` (`core.c:278-280,282-294`), `vcpu_runstate_get` (`core.c:321-325`), `vcpu_runstate_get_running` (`core.c:339-346`): `v->runstate.state` and `new_state` are always hypervisor `RUNSTATE_*` constants in `0..3` indexing `time[4]` and `runstate_cnt[4]`; `delta` is signed `s_time_t` guarded by `delta > 0`.
  - `vcpu_urgent_count_update` (`core.c:242-259`), `sched_guest_idle` (`core.c:306-308`), `sched_destroy_vcpu` (`core.c:857-858`), `sched_unit_move_locked` (`core.c:1044-1061`): per-CPU `atomic_t sched_urgent_count` accounting. Found mismatch in `sched_unit_move_locked` (`core.c:1044,1056-1060`) where `sched_urgent_count` is transferred between `unit->res->master_cpu` and `new_cpu` before `sched_migrate()`, causing permanent counter drift/underflow when `csched2_unit_migrate` -> `migrate()` places the unit on a different pCPU in the target runqueue or when `sched-gran > 1` moves secondary vCPUs.
  - `sched_move_domain` (`core.c:723,741-750`): `n_units = d->vcpu[0] ? DIV_ROUND_UP(d->max_vcpus, gran) : 0` (dom0-only `XEN_SYSCTL_cpupool_op`).
- Leads produced: `X44-0021-02`.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all array/per-CPU lookups in `core.c:1-1447`:
  - `d->vcpu[idx]` (`core.c:148`, `544`, `723`, `749`), `idle_vcpu[cpu]` (`core.c:156`, `354`), `unit->runstate_cnt[...]` (`core.c:278-279`, `433`, `457`, `798`), `v->runstate.time[...]` (`core.c:289`, `324`, `339`), `per_cpu(sched_urgent_count, ...)` (`core.c:248`, `257`, `306`, `308`, `858`, `1058-1059`).
  - None of these indices come directly from a guest; guest `vcpuid` for `vcpu_runstate_get` is already checked through `domain_vcpu()` (which applies `array_index_nospec()`) in `common_vcpu_op` / `compat_vcpu_op` before calling into `core.c`.
- Leads produced: none.

## c. Guest memory double-fetch and `copy_from_guest` / `copy_to_guest` / `guest_handle_okay`
- Audited `core.c:1-1447` for any guest-memory access (`copy_from_guest`, `copy_to_guest`, `__copy_*`, `guest_handle_okay`, `raw_copy_*`). Zero direct guest-memory accesses occur in lines `1-1447`.
- Verified callers that pass structs populated by chunk functions to guest memory (`vcpu_runstate_get` in `xen/common/domain.c:2225,2339`, `xen/common/compat/domain.c:112`, `xen/arch/x86/x86_64/domain.c:69`; `vcpu_runstate_get_running` in `xen/common/domctl.c:71`).
- Leads produced: none.

## d. Locking, lock order, RCU, teardown races, and use-after-free
- Checked all locking patterns in `core.c:1-1447`:
  - `sched_spin_lock_double` / `sched_spin_unlock_double` (`core.c:364-394`): strict pointer address ordering (`lock1 == lock2`, `lock1 < lock2`, else) avoids ABBA deadlock; `block_lock_speculation()` applied after lock acquisition (`core.c:385`); `sched_spin_unlock_double` checks `lock1 != lock2` and restores IRQs on final unlock.
  - `vcpu_runstate_change` (`core.c:268,285-294`) and `vcpu_runstate_get` / `vcpu_runstate_get_running` (`core.c:314-325,330-343`): writer holds `schedule_lock` with IRQs disabled and updates `v->runstate_seq`; remote readers spin on `until_seq_read`/`read_seqcount_retry` with `block_lock_speculation()`/`lock_evaluate_nospec()`.
  - `vcpu_sleep_nosync`, `vcpu_sleep_sync`, `vcpu_wake`, `vcpu_unblock` (`core.c:923-1035`): proper `sched_res_rculock` and `unit_schedule_lock_irqsave` pairing; `vcpu_sleep_sync` uses `cpu_relax()` (clobbering memory) and `smp_rmb()` before `sync_vcpu_execstate`; `vcpu_unblock` closes the `poll_mask`/`_VPF_blocked` wakeup race at `core.c:1030-1031`.
  - `sched_unit_migrate_finish` (`core.c:1110-1204`): holds `sched_res_rculock` from every caller (`cpu_disable_scheduler`, `vcpu_set_affinity`, `vcpu_temporary_affinity`, `sched_context_switched`->`unit_context_saved`), retries lock pair acquisition if `schedule_lock` pointers or `cpupool->cpu_valid` change, and re-checks `unit->is_running` and `_VPF_migrating` under both locks.
  - `vcpu_block` (`core.c:1421-1441`): calls `arch_vcpu_block(v)` (`core.c:1429` -> `vmx_vcpu_block()` when VT-d posted interrupts are active), inserting `v` onto `per_cpu(vmx_pi_blocking, v->processor).list` and setting `pi_blocking.lock`, but when `local_events_need_delivery()` is true (`core.c:1432-1435`) only clears `_VPF_blocked` without removing `v` from `vmx_pi_blocking`. Combined with `do_multicall` (two `SCHEDOP_block` calls, or `SCHEDOP_poll` + `SCHEDOP_block`), `vmx_vcpu_block()` runs a second time before `vmx_vmenter_helper()` (`vmx_pi_do_resume`) executes, calling `list_add_tail()` on an already-linked node and corrupting the per-CPU `vmx_pi_blocking` doubly-linked list (self-loop leading to host IRQ hang in `pi_wakeup_interrupt` with spinlock held, or `ASSERT(old_lock == NULL)` in debug builds).
  - Checked `sched_move_domain` (`core.c:725-765`, dom0-only): checks `v->affinity_broken` before `domain_pause(d)` (dom0-only TOCTOU, unreachable by untrusted guests).
- Leads produced: `X44-0021-01`.

## e. Reference counts and resource leaks/underflows
- Checked all domain/vCPU/page/memory allocations and frees in `core.c:1-1447`:
  - No `get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain_by_id`, or grant map counts are touched in lines `1-1447`.
  - Checked `sched_alloc_unit_mem` / `sched_free_unit_mem` (`core.c:396-420,460-477`), `sched_move_domain_cleanup` (`core.c:667-683`), and `sched_destroy_vcpu` (`core.c:850-873`):
    - Dom0-only non-security bugs noted in `LEDGER.tsv` (all unreachable from untrusted guests): (1) `sched_move_domain_cleanup` calls `xfree(old_unit)` (`core.c:679`) without freeing the three dynamically allocated `cpumask_var_t` masks (`NR_CPUS=256 > 128`); (2) `sched_destroy_vcpu` under `sched-gran > 1` does not unlink `v` from `v->next_in_list`, so `sched_free_unit` counts higher vCPUs (`cnt > 0`) and leaks `struct sched_unit` and its 3 cpumasks; (3) `sched_alloc_unit_mem` OOM rollback calls `sched_free_unit_mem(unit)` with `unit->domain == NULL` (`core.c:472->401`).
  - Checked `sched_urgent_count` atomic reference counting: see `X44-0021-02` (`sched_unit_move_locked` underflow/leak of per-CPU `sched_urgent_count`).
- Leads produced: `X44-0021-02`.

## f. Error paths leaving state half-updated
- Checked every error/abort/rollback path in `core.c:1-1447`:
  - `vcpu_block` (`core.c:1429-1435`): abort path when `local_events_need_delivery()` is true clears `_VPF_blocked` but leaves `arch_vcpu_block(v)` state (`vmx_pi_blocking` list membership, `pi_blocking.lock`, and `pi_desc->nv = pi_wakeup_vector`) active until vmentry.
  - `sched_alloc_unit_mem` (`core.c:468-474`, dom0-only OOM path): passes `unit` with `unit->domain == NULL` to `sched_free_unit_mem()`, dereferencing NULL at `core.c:401`.
  - `sched_init_vcpu` (`core.c:568-590`, dom0-only): arms/initializes timers before `sched_alloc_udata()` fails (unarmed timers; upstream later added `kill_timer` in `2565341135`).
  - `sched_move_domain` (`core.c:754-760`, dom0-only): rollback calls `sched_move_domain_cleanup()`, which leaks cpumasks.
  - `vcpu_set_affinity` (`core.c:1378-1404`, dom0-only): on `-EBUSY` (`v->affinity_broken`), still calls `domain_update_node_affinity` and `sched_unit_migrate_finish` (harmless because `_VPF_migrating` is not set).
- Leads produced: `X44-0021-01`.

## g. Hypercall continuations and preemption
- No hypercall continuation or preemption loop exists directly in `core.c:1-1447`.
- Checked interaction between `vcpu_block` (`core.c:1421-1441`) and `do_multicall` (`xen/common/multicall.c:54-114`): `do_multicall` only preempts between subcalls when `hypercall_preempt_check()` (`softirq_pending || local_events_need_delivery`) is true, and when `vcpu_block()` takes the `local_events_need_delivery()` path it clears `_VPF_blocked` without setting `SCHEDULE_SOFTIRQ`, while `do_poll()` failing on an invalid port or fault (`core.c:1492-1502`) clears `_VPF_blocked` with neither softirq nor pending event, allowing the next multicall entry to re-enter `vcpu_block()` immediately without exiting to `vmx_vmenter_helper()`.
- Checked unbounded spin loops in `core.c:1-1447`: `vcpu_runstate_get` / `vcpu_runstate_get_running` seqcount retry (bounded by short IRQ-disabled `vcpu_runstate_change` writes), `vcpu_sleep_sync` (`while (!vcpu_runnable(v) && v->is_running)` — callers guarantee `v != current`), `sched_unit_migrate_finish` lock-acquisition retry loop (only retries when lock pointer changes during cpupool/CPU reconfig).
- Leads produced: `X44-0021-01`.

## h. `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- Enumerated every `ASSERT`/`BUG`/`domain_crash`/`panic` in `core.c:1-1447` (no `BUG`, `BUG_ON`, `domain_crash`, or `panic` in lines `1-1447`):
  - `core.c:173` `ASSERT(is_idle_domain(d))` in `dom_scheduler`: guarded by `d->cpupool != NULL`; active guest domains always have non-NULL `d->cpupool`.
  - `core.c:196` `ASSERT(is_idle_domain(d))` in `unit_scheduler`: same invariant.
  - `core.c:268` `ASSERT(spin_is_locked(...))` in `vcpu_runstate_change`: verified across all 5 callers.
  - `core.c:542` `ASSERT(!is_idle_domain(d))` in `sched_select_initial_cpu`: only called when `!is_idle_domain(d)` (`core.c:561-564`).
  - `core.c:880,881,905` in `sched_init_domain`/`sched_destroy_domain`: dom0/boot lifecycle invariants.
  - `core.c:927` `ASSERT(spin_is_locked(...))` in `vcpu_sleep_nosync_locked`: verified across both callers (`vcpu_sleep_nosync`, `sched_unit_migrate_start`).
  - `core.c:1392` `ASSERT(which == unit->cpu_soft_affinity)` in `vcpu_set_affinity`: dom0-only; only called with `cpu_hard_affinity` from `vcpu_set_hard_affinity`.
- Checked callee assertions reached from `vcpu_block` (`core.c:1429`): `vmx_vcpu_block` (`xen/arch/x86/hvm/vmx/vmx.c:119`) relies only on `ASSERT(old_lock == NULL)` (compiled out in Qubes release builds where `CONFIG_DEBUG` is unset) before unconditionally executing `list_add_tail()` on an already-linked `pi_blocking.list` node.
- Leads produced: `X44-0021-01`.

## i. Uninitialized data copied to a guest (padding, partial structs)
- Checked `vcpu_runstate_get` (`core.c:311-326`): `struct vcpu_runstate_info` has 4 bytes of alignment padding between `int state` (offset 0) and `uint64_t state_entry_time` (offset 8). Verified that:
  - `v->runstate` lives inside `struct vcpu`, allocated via `alloc_vcpu_struct()` (`xen/common/domain.c:355`), which zeroes the entire page with `clear_page(v)`.
  - Xen compiles on x86 with GCC `-O2 -mno-mmx -mno-sse -fno-builtin` (and `-fzero-init-padding-bits=all` when supported); `*runstate = v->runstate` compiles to six 64-bit `movq` copies covering offsets `0..47` including the zeroed 4-byte padding at offsets `4..7`.
  - No other function in `core.c:1-1447` populates a guest-copied structure.
- Leads produced: none.

## j. 32-bit compat translation; PV/HVM/PVH differences; state of other vCPUs
- Checked `#ifndef COMPAT` guard (`core.c:15`, closed at `core.c:1905`): all 51 functions in `core.c:1-1447` are compiled once (non-compat); `xen/common/sched/compat.c` only wraps `do_sched_op` and `do_poll` (lines `1907+`).
- Checked compat callers of chunk functions:
  - `compat_vcpu_op` (`xen/common/compat/domain.c:112`, `xen/arch/x86/x86_64/domain.c:69`) calls `vcpu_runstate_get` and translates via `XLAT_vcpu_runstate_info` / `xlat_vcpu_runstate_info` (copies fields explicitly into `struct compat_vcpu_runstate_info`, which has no padding).
  - `compat_multicall` (`xen/common/compat/multicall.c`) + `compat_sched_op` (`xen/common/sched/compat.c`) reaches `vcpu_block` / `do_poll` identically for 32-bit HVM guests as for 64-bit HVM/PVH guests.
- Checked PV vs HVM vs PVH differences:
  - `arch_vcpu_block(v)` in `vcpu_block` (`core.c:1429`) is active only for HVM/PVH domains (`is_hvm_domain(d_)`) with VT-d posted interrupts assigned (`d_->arch.hvm.pi_ops.vcpu_block != NULL`), i.e., Intel VT-d driver domains when `iommu=intpost` is enabled.
  - `vcpu_block_enable_events()` (`core.c:1443-1447`) sets `vcpu_info(current, evtchn_upcall_mask) = 0`; for HVM/PVH guests `local_events_need_delivery()` calls `hvm_local_events_need_delivery(v)` rather than inspecting `evtchn_upcall_mask`.
- Checked cross-vCPU state: `vcpu_runstate_get`, `vcpu_sleep_sync`, `vcpu_wake`, `vcpu_unblock`, and `sched_unit_migrate_finish` properly handle other vCPUs via seqcount, atomic bitops, and `unit_schedule_lock`.
- Leads produced: `X44-0021-01`.

## k. XSM checks for stub domains and driver domains
- No `xsm_*` calls appear directly in `core.c:1-1447`.
- Verified XSM checks at all external entry points into chunk functions under Qubes defaults (`CONFIG_XSM` unset -> `xen/include/xsm/dummy.h`):
  - `vcpu_runstate_get_running`: reachable by a stub domain on its target domain via `XEN_DOMCTL_getdomaininfo` (`xsm_getdomaininfo(XSM_XS_PRIV, d)` falls through to `XSM_DM_PRIV` in `dummy.h:88-95`). Read-only running time of target vCPUs; intended for device model.
  - `vcpu_set_hard_affinity` / `vcpu_set_affinity`: behind `XEN_DOMCTL_setvcpuaffinity` -> `xsm_domctl(XSM_PRIV, d, op)` (`dummy.h:154,173`), restricted strictly to `is_control_domain(src)` (dom0 only).
  - `sched_move_domain` / `cpu_disable_scheduler` / `get_cpu_idle_time`: behind `xsm_sysctl(XSM_PRIV, op)` (`dummy.h:177-182`), dom0 only.
  - `vcpu_block` / `vcpu_block_enable_events` / `vcpu_runstate_get`: unprivileged guest hypercalls (`do_sched_op`, `do_vcpu_op`) operating on `current` or own domain's vCPUs.
- Leads produced: none.

## l. Chunk XSA history (`xsa-history.tsv`)
Checked all 7 XSAs recorded against `xen/common/sched/core.c`:
1. **XSA-9 (`8e66050e3223`)**: `domain_create()` / `sched_init_domain()` error-code propagation (`ERR_PTR`). Verified `sched_init_domain` (`core.c:891-896`) and `sched_move_domain` (`core.c:733-739`) both check `IS_ERR(...)` and propagate `PTR_ERR(...)` cleanly. No recurrence in `1-1447`.
2. **XSA-221 (`e7719a0dfac7`)**: NULL deref in `do_poll()` (lines `1449-1521`, outside chunk `1-1447`; fixed via `evtchn_port_poll`). Checked `core.c:1-1447` for unvalidated event-channel/bucket derefs: none in `1-1447`.
3. **XSA-342 & XSA-343 (`62bcdc4edbf6`)**: `do_poll()` accessing `d->max_evtchns` unlocked / wrong 32-bit bound (outside `1-1447`). Checked `core.c:1-1447` for unlocked reads of domain arrays or 32-bit/64-bit bound mismatches: `d->max_vcpus` and `d->vcpu[]` are fixed once created before vCPUs run; `d->poll_mask` is allocated before vCPUs run and indexed by `v->vcpu_id < d->max_vcpus`. No recurrence in `1-1447`.
4. **XSA-453 (`197ecd838a2a`)**: Speculation bypass of non-inline lock wrappers (`sched_spin_lock_double` at `core.c:364-386`). Verified `sched_spin_lock_double` is `static always_inline` and ends with `block_lock_speculation()` (`core.c:385`); checked all other lock wrappers used in `core.c:1-1447` (`unit_schedule_lock*`, `pcpu_schedule_lock*` in `private.h:226-252`, `read_seqcount_begin`/`read_seqcount_retry` in `seqcount.h:57-88`) — all are `always_inline` with `block_lock_speculation()` / `lock_evaluate_nospec()`. Fix is complete in `1-1447`.
5. **XSA-492 (`3ba374d3886f`)** and **XSA-499 (`751e371c913c`)**: Moving `xsm_domctl` / `xsm_sysctl` scheduler-op checks earlier (in `sched_adjust` / `sched_adjust_global`, lines `2089+`, outside `1-1447`). Verified all domctl/sysctl-reached functions in `1-1447` sit behind early `xsm_domctl`/`xsm_sysctl`/`xsm_getdomaininfo` checks in `domctl.c` and `sysctl.c`.
- Leads produced: none.

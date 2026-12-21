# Bug-Class Checklist — Chunk X44-0190

Scope: `xen/common/rangeset.c:1-618` (31 functions) and `xen/common/rcupdate.c:1-721` (26 functions) in tree `r44` (Xen 4.22.0 + Qubes `qubes-vmm-xen` `main` queue; Qubes `xen/.config` has `# CONFIG_DEBUG is not set`, `CONFIG_NR_CPUS=256`, `# CONFIG_XSM is not set`, `# CONFIG_PV32 is not set`, `# CONFIG_XEN_GUEST is not set`, `# CONFIG_LIVEPATCH is not set`, `CONFIG_HAS_VPCI=y`, `CONFIG_IOREQ_SERVER=y`).

## a. Sizes, counts, and indices from a guest (overflow, truncation, signedness, off-by-one, missing upper bound)
- `xen/common/rangeset.c:115-181` (`rangeset_add_range`): checked unsigned `s, e` arithmetic on lines 130, 154, and 172. At lines 130 and 154, `x->e < s` guarantees `x->e < ~0UL` before `x->e + 1`; at line 172, `y = next_range(r, x)` non-NULL guarantees `x->e < y->s <= ~0UL`, so `x->e + 1` cannot wrap.
- `xen/common/rangeset.c:183-250` (`rangeset_remove_range`): checked `e + 1` and `s - 1` across lines 210, 212, 219, 221, 231, and 242. In the `x == y` branch, `x->e > e` guards `e + 1` and `x->s < s` guards `s - 1`; at line 228 `x->s < s` guards `s - 1`. At line 242 in the `x != y` branch (`x->s = e + 1; if ( x->s > x->e ) destroy_range(r, x);`), `e == ~0UL` wraps `e + 1` to `0UL`, making `x->s > x->e` false so the trailing range is kept as `[0, x->e]` instead of destroyed. **Lead: X44-0190-01**.
- `xen/common/rangeset.c:308-358` (`rangeset_claim_range`): checked `(~0UL - start) + 1 >= size` at line 329 (`start == 0` wraps to `0UL`, returning `-ENOSPC` on an empty rangeset), `start + size - 1` at line 347 (wraps if `size == 0`), and missing coalescing with `next` at lines 346-352 when filling a gap exactly; only caller in source is `xen/arch/x86/guest/xen/xen.c:313` under `CONFIG_XEN_GUEST` (unset in Qubes).
- `xen/common/rangeset.c:360-386` (`rangeset_consume_ranges`): checked `ASSERT(consumed <= x->e - x->s + 1)` at line 375 and `x->s += consumed; if ( x->s > x->e ) destroy_range(r, x);` at lines 376-378 (shares the `~0UL` wraparound pattern with `rangeset_remove_range:242` if a range ended at `~0UL`, which would wrap `x->s` to `0` and loop infinitely under `write_lock(&r->lock)`); on x86 only PVH dom0 `vpci` calls it with `PFN_DOWN(...)` values (`<= ~0UL >> 12`).
- `xen/common/rangeset.c:30,89,101-106,447,496` (`nr_ranges`, `alloc_range`, `destroy_range`, `rangeset_limit`): `long nr_ranges` starts at `-1` (unlimited) or `unsigned int limit`; `alloc_range` checks `nr_ranges == 0` and decrements only on `xmalloc` success; stubdom-controlled `ioreq_server` rangesets are capped at `MAX_NR_IO_RANGES` (256) at `xen/common/ioreq.c:528`.
- `xen/common/rangeset.c:452` (`rangeset_new`): `safe_strcpy(r->name, name ?: "(no name)")` bounds writes to `char name[32]`.
- `xen/common/rcupdate.c:244-247` (`rcu_batch_before`): signed difference `(a - b) < 0` on 64-bit `long` batch counters (`cur`, `completed`, `batch`, `quiescbatch`, initialized at `-300`).
- `xen/common/rcupdate.c:217-219` (`rcu_barrier`): `n_cpus + 1` bounded by `CONFIG_NR_CPUS` (256), no `atomic_t` overflow.
- `xen/common/rcupdate.c:254-255` (`force_quiescent_state`): `rdp->last_rs_qlen` is never reset when `rdp->qlen` drains, so after a peak `qlen`, remote `RCU_SOFTIRQ` IPIs wait until `qlen > last_rs_qlen + rsinterval`; local `RCU_SOFTIRQ` is still raised and grace periods still complete.
- `xen/common/rcupdate.c:584-588,679-686` (`rcu_idle_timer_handler`, `rcu_init`): `idle_timer_period` is clamped to `[IDLE_TIMER_PERIOD_MIN, IDLE_TIMER_PERIOD_MAX]` (`100us..100ms`).

## b. Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`
- `xen/common/rangeset.c:1-618`: uses `struct list_head` doubly-linked lists only; no arrays indexed by guest-controlled values.
- `xen/common/rcupdate.c:1-721`: only per-CPU accessors indexed by hypervisor CPU IDs (`smp_processor_id()`, hotplug notifier `hcpu`, `rdp->cpu`), none guest-controlled.
- Leads produced: none.

## c. Guest memory double fetch and guest copy helpers
- `xen/common/rangeset.c:1-618` and `xen/common/rcupdate.c:1-721`: neither file accesses guest memory (`copy_from_guest`, `copy_to_guest`, `__copy_*`, `guest_handle_okay` do not appear in either file).
- Leads produced: none.

## d. Locking, RCU, teardown races, and use after free
- `xen/common/rcupdate.c:368,699-721` (`rcu_start_batch`, `rcu_idle_enter`, `rcu_idle_exit`): checked `rcu_ctrlblk.idle_cpumask` lifecycle against `rcu_start_batch()` (`cpumask_andnot(&rcp->cpumask, &cpu_online_map, &rcp->idle_cpumask)`), `rcu_idle_timer_start()` / `rcu_idle_timer_stop()` (`set_timer`/`stop_timer` -> `timer_lock_unsafe` -> `rcu_read_lock(&timer_cpu_read_lock)` at `xen/common/timer.c:247`), and x86 idle drivers (`xen/arch/x86/cpu/mwait-idle.c:1083-1135`, `xen/arch/x86/acpi/cpu_idle.c:743-889`), which call `process_pending_softirqs()` right after `rcu_idle_enter()` and `local_irq_enable()` before `rcu_idle_exit()`. Because `irq_enter()` (`xen/arch/x86/include/asm/hardirq.h:30`) has no RCU hook, waking hard IRQs (`do_IRQ` -> `__do_IRQ_guest` at `xen/arch/x86/irq.c:1963`) and `TIMER_SOFTIRQ` (`irq_guest_eoi_timer_fn` at `xen/arch/x86/irq.c:1237`) perform lockless RCU `radix_tree_lookup` on `d->arch.irq_pirq` and `d->pirq_tree` (as well as `vcpu_wake` under `sched_res_rculock` and timer ops under `timer_cpu_read_lock`) while the CPU is excluded from new RCU grace periods. **Lead: X44-0190-02**.
- `xen/common/rcupdate.c:171-241,470-486` (`rcu_barrier_callback`, `rcu_barrier_action`, `rcu_barrier`, `rcu_process_callbacks`): checked `pending_count` vs `cpu_count` ordering (`rcu_process_callbacks:480` tests `cpu_count`, set only at line 229 after `get_cpu_maps()` and `pending_count` cmpxchg), stack `struct rcu_head head` lifetime (bounded by `while (atomic_read(&cpu_count))`), and `rdp->barrier_active` reentrancy guard across `process_pending_softirqs()`.
- `xen/common/rcupdate.c:276-385,392-468` (`call_rcu`, `rcu_do_batch`, `rcu_start_batch`, `cpu_quiet`, `rcu_check_quiescent_state`, `__rcu_process_callbacks`): checked IRQ disabling around `nxtlist`/`nxttail`, `smp_wmb()`/`smp_rmb()` pairing between `rcu_start_batch:356` and `__rcu_process_callbacks:453`, `smp_mb()` pairing between `rcu_start_batch:367` and `rcu_idle_enter:711`, and `rcp->lock` recheck at `rcu_check_quiescent_state:411-417`.
- `xen/common/rangeset.c:123,191,263,282,297,314,367,430-491,506-608`: checked `r->lock` (`rwlock_t`) and `d->rangesets_lock` (`spinlock_t`) ordering (`rangeset_domain_printk` takes `d->rangesets_lock` -> `r->lock`; `rangeset_new`/`rangeset_destroy` take only `d->rangesets_lock`, unlinking before purge/free); checked `rangeset_purge:464-473` (does not take `r->lock`; safe in `rangeset_destroy` where caller owns `r` exclusively; `vpci_process_pending` is PVH dom0 only with `RANGESETF_no_print`); checked `rangeset_swap:526-547` (address-ordered double write lock, would self-deadlock on `a == b` and does not swap `nr_ranges`, but only called by `late_hwdom_init` with distinct unlimited capability sets); checked `rangeset_domain_destroy:506-524` (runs in `_domain_destroy` after RCU grace period and `refcnt == DOMAIN_DESTROYED`).

## e. Reference counts
- `xen/common/rangeset.c:1-618` and `xen/common/rcupdate.c:1-721`: neither file calls `get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain_by_id`/`rcu_unlock_domain`, or grant map count helpers. `rangeset.c` holds a raw `r->domain` pointer detached under `d->rangesets_lock` in `rangeset_destroy` or cleared in `rangeset_domain_destroy`.
- Leads produced: none.

## f. Error paths leaving state half-updated
- `xen/common/rangeset.c:133-137` (`rangeset_add_range`), `204-208` (`rangeset_remove_range`), `340-344` (`rangeset_claim_range`), `442-443` (`rangeset_new`): allocation failures return `-ENOMEM` / `NULL` before mutating list links or `nr_ranges`.
- `xen/common/rangeset.c:360-386,395-410` (`rangeset_consume_ranges`, `rangeset_merge`, `rangeset_subtract`): partial progress on callback error is documented/handled by callers (`vpci_process_pending` purges all BAR rangesets; `p2m_activate_altp2m` calls `p2m_free_logdirty`; `arch_iommu_hwdom_init` panics); all three are unreachable by untrusted domains under Qubes defaults.
- `xen/common/rcupdate.c:1-721`: no fallible heap allocations or partial-failure mutations.
- Leads produced: none.

## g. Hypercall continuations, preemption, and unbounded work
- `xen/common/rangeset.c:45-58` (`find_range`): linear O(N) list traversal under `r->lock`; checked guest-reachable callers: `ioreq.c:528` bounds stubdom-controlled rangesets via `rangeset_limit(..., MAX_NR_IO_RANGES)` (256); `hap_track_dirty_vram` (`xen/arch/x86/mm/hap/hap.c:87-158`) keeps at most one active range in `p2m->logdirty_ranges`; `mmio_ro_ranges` and `iocap` sets are dom0/boot-populated.
- `xen/common/rcupdate.c:288-291,299-322` (`call_rcu`, `rcu_do_batch`): normally caps work per softirq at `blimit = 10` and re-raises `RCU_SOFTIRQ`; above `qhimark = 10000`, sets `rdp->blimit = INT_MAX` and calls `force_quiescent_state` until `qlen <= qlowmark` (`100`). Checked guest-reachable `call_rcu` callers (`hvm_set_mem_pinned_cacheattr` max 8 ranges, `del_msixtbl_entry`, `free_pirq_struct`, `radix_tree_node_free`): each callback is a single `xfree()`.
- Leads produced: none.

## h. `ASSERT()`-only checks (gone in release builds) and reachable `BUG()`/`BUG_ON()`/`domain_crash()`/`panic()`
- Qubes `xen/.config` leaves `CONFIG_DEBUG` unset, so all `ASSERT()` checks are compiled out.
- `xen/common/rangeset.c:121,189,258,277`: `ASSERT(s <= e)` in `rangeset_add_range`, `rangeset_remove_range`, `rangeset_contains_range`, `rangeset_overlaps_range`. If `s > e` reached `rangeset_remove_range` with `x != y` in a release build, `while (x != y)` at line 235 would walk to `NULL` and dereference `NULL` in `next_range(r, NULL)`. Checked all guest/stubdom callers: `ioreq.c:850,902` reject `start > end` with `-EINVAL`; `ioreq.c:1125-1135` uses `end = start + p->size - 1` (`p->size >= 1`, 16-bit ports / guest MMIO); `p2m.c:877` returns early on `start > end`; `vpci/header.c:638` aligns `guest_addr` to power-of-2 `bar->size` and is PVH dom0 only; singleton wrappers pass `s == e`.
- `xen/common/rangeset.c:375`: `ASSERT(consumed <= x->e - x->s + 1)` in `rangeset_consume_ranges` (PVH dom0 `vpci` only).
- `xen/common/rangeset.c:449,518`: `BUG_ON(flags & ~(...))` (all callers pass constant Xen flags) and `BUG_ON(r->domain != d)` (internal invariant in `rangeset_domain_destroy`, dom0 teardown only).
- `xen/common/rcupdate.c:211,701,719`: `ASSERT(!in_irq() && local_irq_is_enabled())` in `rcu_barrier` (dom0/boot/hotplug only); `ASSERT(!cpumask_test_cpu(...))` / `ASSERT(cpumask_test_cpu(...))` in `rcu_idle_enter`/`rcu_idle_exit` (paired in idle drivers). No `BUG()`, `BUG_ON()`, `domain_crash()`, or `panic()` in `rcupdate.c`.
- Leads produced: none (caller checks prevent `s > e` from reaching `rangeset.c` from untrusted domains).

## i. Uninitialised data copied to a guest
- Neither `xen/common/rangeset.c` nor `xen/common/rcupdate.c` copies structures or buffers to guest memory.
- Leads produced: none.

## j. 32-bit compat translation, PV/HVM/PVH path differences, and state of other vCPUs
- Neither file implements 32-bit compat translation (`CONFIG_PV32` is unset in Qubes).
- Checked PV/HVM/PVH path differences: in `rangeset.c`, `ioreq_server` rangesets apply to HVM domains with PV64 stubdoms, `mmio_ro_ranges` applies to PV (`get_page_from_l1e`, `ro-page-fault.c`) and HVM/PVH (`p2m-ept.c`, `p2m-pt.c`, `hvm/emulate.c`, `hvm.c`), and `vpci` (`rangeset_consume_ranges`) is restricted on x86 to PVH dom0 (`xen/arch/x86/domain.c:775-793`). In `rcupdate.c`, `rcu_idle_enter`/`rcu_idle_exit` affect all physical CPUs across PV/HVM/PVH; the multi-CPU race in **X44-0190-02** involves an idle pCPU handling a waking IRQ or `TIMER_SOFTIRQ` for an HVM driver domain (`sys-net`/`sys-usb`) while another pCPU executes `PHYSDEVOP_map_pirq`/`unmap_pirq` from its PV64 stubdom.
- Leads produced: X44-0190-02.

## k. XSM checks for stub domains and driver domains
- Neither file implements hypercall entry points or calls `xsm_*` (`xen/common/rangeset.c:13` includes `<xsm/xsm.h>` unused).
- Checked caller XSM gates: `xen/common/ioreq.c:862,914` enforces `s->emulator == current->domain`; `xen/arch/x86/mm.c:4846` enforces `xsm_machine_memory_map(XSM_PRIV)` (dom0 only); `xen/arch/x86/physdev.c:112,145` enforces `xsm_map_domain_pirq(XSM_DM_PRIV, d)` and `xsm_unmap_domain_pirq(XSM_DM_PRIV, d)`, which permit a PV stub domain (`IS_PRIV_FOR(stubdom, d)`) to map/unmap PIRQs on its target HVM domain (`sys-net`/`sys-usb`) and thereby reach `radix_tree_delete` + `call_rcu` in **X44-0190-02**.
- Leads produced: X44-0190-02.

## l. Chunk XSA history
- `xsa-history.tsv` records `-` (no historical XSAs) for `xen/common/rangeset.c`, `xen/common/rcupdate.c`, and `xen/include/xen/rcupdate.h`.
- Checked upstream post-4.22.0 history on `xen/common/rangeset.c` and `xen/common/rcupdate.c`: upstream commit `4e3c0eeac5` fixed **X44-0190-01** (`rangeset_remove_range` with `e == ~0UL`) after 4.22.0; checked the same `~0UL` wraparound class in `rangeset_consume_ranges:376` and `rangeset_claim_range:329`. **X44-0190-02** (`rcu_idle_enter`/`rcu_idle_exit`) remains unpatched in upstream Xen `119f9b8f47`.
- Leads produced: X44-0190-01, X44-0190-02.

## `scope.tsv` Reachability Check
- `scope.tsv` classifies both `xen/common/rangeset.c` and `xen/common/rcupdate.c` as class `G` with the generic G10 note (`core services every hypercall and exit path uses ...`).
- Both files are indeed class `G`, but the generic note overstates per-function reachability:
  - In `xen/common/rangeset.c`, 17 of 31 functions are reachable by untrusted HVM/PVH qubes, PV stub domains, or driver domains (primarily via `ioreq.c`, `p2m.c`/`p2m-ept.c`/`p2m-pt.c`/`mm.c`/`hvm.c`, and `iocap.h`), while 14 functions (`rangeset_report_ranges`, `rangeset_claim_range`, `rangeset_consume_ranges`, `merge`, `rangeset_merge`, `subtract`, `rangeset_subtract`, `rangeset_add_singleton`, `rangeset_domain_initialise`, `rangeset_domain_destroy`, `rangeset_swap`, `print_limit`, `rangeset_printk`, `rangeset_domain_printk`) are unreachable by untrusted domains under Qubes defaults (`CONFIG_XEN_GUEST` unset, `X86_EMU_VPCI` restricted to PVH dom0, `HVM_PARAM_ALTP2M` disabled and read-only, `NDEBUG` defined, or dom0/boot/debug-key only).
  - In `xen/common/rcupdate.c`, 18 of 26 functions are reachable on normal guest/stubdom/driver-domain execution (via `call_rcu` callers and every pCPU's `RCU_SOFTIRQ` and idle entry/exit), while 8 functions (`rcu_barrier_callback`, `rcu_barrier_action`, `rcu_barrier`, `rcu_move_batch`, `rcu_offline_cpu`, `rcu_init_percpu_data`, `cpu_callback`, `rcu_init`) are restricted to dom0/boot/CPU hotplug.

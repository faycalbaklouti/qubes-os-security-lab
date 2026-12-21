# Chunk X44-0208 Bug-Class Checklist

Scope: `xen/include/xen/sched.h:1-1344` (39 functions, structs, and macros) and `xen/include/xen/seqcount.h:1-139` (7 functions and macros) in tree `r44` (Xen 4.22.0 + Qubes patch queue).

## a. Sizes, counts, and indices from a guest
- Checked `domain_tot_pages()` (`xen/include/xen/sched.h:693-698`): performs 32-bit unsigned subtraction `d->tot_pages - d->extra_pages` on two separate `unsigned int` fields without synchronization; racing `assign_pages()` (`xen/common/page_alloc.c:2611` incrementing `d->extra_pages` before line `2648` increments `d->tot_pages`) when `d->tot_pages == d->extra_pages` underflows to `0xffffffff` in release builds.
- Checked `domain_vcpu()` (`xen/include/xen/sched.h:1091-1097`): compares unsigned 32-bit `vcpu_id >= d->max_vcpus` before indexing `d->vcpu[idx]`; verified all guest-reachable callers (`xen/arch/x86/domain.c:1678`, `xen/arch/x86/x86_64/domain.c:38`, `xen/arch/x86/hvm/hvm.c:4112,4886`, `xen/common/event_channel.c:497,568,1198`, `xen/common/event_fifo.c:587`) pass 32-bit `vcpu_id` values with no 64-to-32 truncation.
- Checked `is_system_domain()` (`xen/include/xen/sched.h:708-711`): unsigned comparison of `uint16_t d->domain_id >= DOMID_FIRST_RESERVED` (`0x7FF0U`).
- Checked `is_vcpu_dirty_cpu()` (`xen/include/xen/sched.h:1040-1044`): `BUILD_BUG_ON(NR_CPUS >= VCPU_CPU_CLEAN)` prevents `~0u` sentinel collision with `NR_CPUS = 256`.
- Checked event-channel sizing macros (`xen/include/xen/sched.h:69-83`): `struct evtchn` is 64-byte aligned, `next_power_of_2(sizeof(struct evtchn))` is 64, `EVTCHNS_PER_BUCKET = 64`, `BUCKETS_PER_GROUP = 512`, `EVTCHNS_PER_GROUP = 32768`, `NR_EVTCHN_GROUPS = 4`; no zero-division or integer overflow.
- Checked `d->refcnt` arithmetic in `get_domain()` (`721-733`) and `get_knownalive_domain()` (`739-743`): `DOMAIN_DESTROYED` is `(1u << 31)`; references are bounded far below `2^31 - 1` (single reference for `tot_pages > 0`, single reference for `xenheap_pages > 0`, plus bounded per-vCPU, per-ioreq-server, per-PIRQ, and per-evtchn references).
- Checked `vcpu_runnable()` (`1033-1038`): bitwise OR of `unsigned long v->pause_flags`, `int atomic_read(&v->pause_count)`, and `int atomic_read(&v->domain->pause_count)` evaluates true iff all three are zero.
- Checked `struct seqcount` (`xen/include/xen/seqcount.h:24-26`) and `add_sized(&s->sequence, 1)` (`106,117`): unsigned 32-bit counter wraps modulo `2^32` preserving even/odd parity; `2^31` updates during a single non-preemptible `vcpu_runstate_get()` read is infeasible.
- Leads produced: `X44-0208-01`.

## b. Guest-controlled array indices and speculative execution hardening
- Checked `domain_vcpu()` (`xen/include/xen/sched.h:1094`): applies `array_index_nospec(vcpu_id, d->max_vcpus)` (x86 `cmp`/`sbb` mask under `CONFIG_SPECULATIVE_HARDEN_ARRAY=y`).
- Checked privilege and domain-type predicates (`xen/include/xen/sched.h:1155-1282`): `is_hardware_domain()` (`1160`), `is_control_domain()` (`1169`), `is_pv_domain()` (`1177`), `is_hvm_domain()` (`1219`), `hap_enabled()` (`1231`), and `is_iommu_enabled()` (`1252`) all wrap their condition in `evaluate_nospec()` (`lfence` under `CONFIG_SPECULATIVE_HARDEN_BRANCH=y`). `is_pv_vcpu()`, `is_hvm_vcpu()`, `is_pv_64bit_domain()`, `is_hwdom_pinned_vcpu()`, and `is_cpufreq_controller()` delegate to these hardened predicates before branching on union or privileged state.
- Checked `is_xenstore_domain()` (`xen/include/xen/sched.h:1245-1248`): does not call `evaluate_nospec()` internally, but its sole guest-reachable privilege check in `xen/include/xsm/dummy.h:90` wraps `evaluate_nospec(is_xenstore_domain(src))`; other x86 callers (`common/domctl.c:90`, `common/domain.c:206`) are dom0-only info queries.
- Checked `read_seqcount_begin()` (`xen/include/xen/seqcount.h:61`) and `read_seqcount_retry()` (`87`): apply `block_lock_speculation()` and `lock_evaluate_nospec()` (`lfence` under `CONFIG_SPECULATIVE_HARDEN_LOCK=y`).
- Leads produced: none.

## c. Guest memory reads (double fetch, unchecked handles)
- Checked all 1,344 lines of `xen/include/xen/sched.h` and 139 lines of `xen/include/xen/seqcount.h`: neither header invokes `copy_from_guest`, `copy_to_guest`, `__copy_*`, or `guest_handle_okay`. `sched.h` only declares guest handle types and struct fields (`lines 36, 186, 204-212`).
- Leads produced: none.

## d. Locking, RCU, races with vCPU or domain teardown, and use after free
- Checked `domain_tot_pages()` (`xen/include/xen/sched.h:693-698`) and `struct domain` locking comments (`407-425`): `d->page_alloc_lock` protects `d->tot_pages` and `d->extra_pages`, yet `domain_tot_pages()` does not assert or require the lock and is called unlocked from `XENMEM_current_reservation` (`xen/common/memory.c:1674`), `getdomaininfo()` (`xen/common/domctl.c:96`), `p2m_pod_set_mem_target()` (`xen/arch/x86/mm/p2m-pod.c:315,327`), `gnttab_transfer()` (`xen/common/grant_table.c:2424`), `dump_pageframe_info()` (`xen/arch/x86/domain.c:212`), `numa.c:755`, and `keyhandler.c:289`, racing `assign_pages()` (`xen/common/page_alloc.c:2611` vs `2648`).
- Checked `page_to_list()` (`xen/include/xen/sched.h:680-690`): all callers (`assign_pages` at `page_alloc.c:2660`, `arch_free_heap_page` via `free_domheap_pages` at `page_alloc.c:2755,2782`) hold `d->page_alloc_lock`, and `PGC_xen_heap`/`PGC_extra` are immutable while the page is assigned.
- Checked `rcu_lock_domain()`, `rcu_unlock_domain()`, `rcu_lock_current_domain()`, and `put_pg_owner()` (`800-829`): symmetric skipping of `rcu_read_{lock,unlock}` when `d == current->domain`; verified all callers of `rcu_lock_domain()` (`domain.c:1251`, `event_channel.c:786,881`, `grant_table.c:1623`, `page_alloc.c:2929,2933`, `p2m.c:1916`, `vtd/iommu.c:1534`) hold an outer RCU lock, a live domain reference, or pass static `dom_io`/`dom_xen`.
- Checked `first_domain_in_cpupool()` and `next_domain_in_cpupool()` (`972-985`): use `rcu_dereference` on `domain_list` and `d->next_in_list`; all 4 callers (`sched/core.c:1234,1305`, `cpupool.c:434,545`) hold `domlist_read_lock`.
- Checked `domain_vcpu()` (`1091-1097`) against domain creation/teardown: `d->vcpu[]` and `d->max_vcpus` are initialized before inserting `d` into `domlist` (`domain.c`) and `d->vcpu` is freed only in `complete_domain_destroy()` (`domain.c:1537`) after the RCU grace period.
- Checked `vcpu_cpu_dirty()` (`1046-1049`) and `is_vcpu_online()` (`1240-1243`): use `read_atomic(&v->dirty_cpu)` and `test_bit(_VPF_down, &v->pause_flags)`.
- Checked `seqcount.h` (`24-127`): `seqprop_sequence()` uses `ACCESS_ONCE`, `_read_seqcount_begin()` and `_read_seqcount_retry()` use `smp_rmb()`, `write_seqcount_begin()` and `write_seqcount_end()` use `add_sized()` + `smp_wmb()`. Verified sole writer `vcpu_runstate_change()` (`xen/common/sched/core.c:268,285`) holds `schedule_lock` with interrupts disabled and has no `break`/`return`/`goto` inside `with_seq_write()`. Verified `vcpu_runstate_get()` / `vcpu_runstate_get_running()` (`sched/core.c:314-315,330-331`) substitute a local `SEQCNT_ZERO()` when `v == current` to prevent self-deadlock.
- Checked `put_domain(_d)` macro (`xen/include/xen/sched.h:714-715`): lacks `do { ... } while (0)` and references `_d` twice; grepped all callers across `r44/xen/` and confirmed none have a dangling `else` or side-effecting argument.
- Leads produced: `X44-0208-01`.

## e. Reference counts
- Checked `get_domain()` (`xen/include/xen/sched.h:721-733`) and `put_domain()` (`714-715`) against `domain_destroy()` (`xen/common/domain.c:1547-1562`): `get_domain()` uses an `atomic_cmpxchg` loop rejecting `DOMAIN_DESTROYED`, synchronizing with `domain_destroy()`'s `atomic_cmpxchg(&d->refcnt, 0, DOMAIN_DESTROYED)` so `0 -> 1` resurrection vs destruction is race-free.
- Checked `get_knownalive_domain()` (`xen/include/xen/sched.h:739-743`) across all x86 callers (`page_alloc.c:2649`, `grant_table.c:2432`, `ioreq.c:586`, `domain.c:2494`, `wait.c:271`, `x86/mm.c:507`, `passthrough/x86/hvm.c:80`): every caller either operates on `current->domain`, holds an existing domain reference, or checked `!d->is_dying` under `d->page_alloc_lock` and RCU before `domain_kill()` drops the base domain reference.
- Checked `rcu_lock_domain()`, `rcu_unlock_domain()`, `rcu_lock_current_domain()`, and `put_pg_owner()` (`800-829`): verified balanced RCU lock/unlock pairing with `get_pg_owner()` (`page_alloc.c:2916-2944`) and `rcu_lock_domain_by_*id()` (`domain.c:1243-1305`).
- Leads produced: none.

## f. Error paths leaving state half-updated
- Checked every function in `sched.h` and `seqcount.h`: `get_domain()` leaves `d->refcnt` unchanged when returning `false` on `DOMAIN_DESTROYED`; `domain_vcpu()` returns `NULL` without side effects; `hypercall_cancel_continuation()` clears only `v->hcall_preempted`; `write_seqcount_begin()` and `write_seqcount_end()` are paired via `with_seq_write()` in `vcpu_runstate_change()` (`sched/core.c:285-294`) with no error return path inside the write section.
- Leads produced: none.

## g. Hypercall continuations and preemption
- Checked `hypercall_cancel_continuation()` (`xen/include/xen/sched.h:944-947`) and both callers (`xen/common/multicall.c:106`, `xen/arch/x86/x86_64/compat/mm.c:91`) against `hypercall_create_continuation()` (`xen/arch/x86/hypercall.c:26-90`): clearing `v->hcall_preempted = false` stops `pv_hypercall()` / `hvm_hypercall()` from rewinding guest RIP; `do_multicall()` clears `mcs->flags = 0` and returns `-EFAULT`; `compat_arch_memory_op()` had already translated the continuation handle back to `arg` before `__copy_to_guest()` faulted and returns `-EFAULT`.
- Checked `hypercall_preempt_check()` (`954-957`) and `general_preempt_check()` (`964-967`): test `softirq_pending(smp_processor_id())` and `local_events_need_delivery()`.
- Checked `_read_seqcount_begin()` spin loop (`xen/include/xen/seqcount.h:49-50`): spins with `cpu_relax()` only while `s->sequence & 1`; sole writer (`vcpu_runstate_change`) runs O(1) instructions with IRQs disabled under `schedule_lock`, so no guest can hold the sequence counter odd across preemption or indefinitely.
- Leads produced: none.

## h. ASSERT-only checks, BUG/BUG_ON, domain_crash, and panic paths
- Checked `domain_tot_pages()` (`xen/include/xen/sched.h:695`): `ASSERT(d->extra_pages <= d->tot_pages)` is compiled out under Qubes release config (`# CONFIG_DEBUG is not set`); unlocked callers racing `assign_pages()` trip this `ASSERT` in debug builds and silently underflow `d->tot_pages - d->extra_pages` in release builds.
- Checked `get_knownalive_domain()` (`742`): `ASSERT(!(atomic_read(&d->refcnt) & DOMAIN_DESTROYED))` — verified callers always hold a live domain reference or checked `!d->is_dying`.
- Checked `is_vcpu_dirty_cpu()` (`1042`): `BUILD_BUG_ON(NR_CPUS >= VCPU_CPU_CLEAN)` is compile-time only.
- Checked `domain_crash()` macro (`852-860`): logging + `__domain_crash(d)` wrapper only; no inline function in either header invokes `BUG()`, `BUG_ON()`, `panic()`, or `domain_crash()`.
- Leads produced: `X44-0208-01`.

## i. Uninitialised data copied to a guest
- Checked all structs and inline functions in `xen/include/xen/sched.h` and `xen/include/xen/seqcount.h`: neither header copies data to guest memory. Checked `SEQCNT_ZERO()` (`seqcount.h:32`) initializes `sequence = 0`.
- Leads produced: none.

## j. 32-bit compat translation; PV/HVM/PVH differences; other vCPUs
- Checked `CONFIG_PV32` (disabled in Qubes `xen/.config`) and `CONFIG_COMPAT` (enabled for 32-bit HVM guests): `is_pv_32bit_domain()` (`1185-1192`) and `is_pv_32bit_vcpu()` (`1194-1197`) compile to constant `false`; `is_pv_64bit_domain()` (`1199-1209`) reduces to `is_pv_domain()`; `is_pv_64bit_vcpu()` (`1211-1214`) is not built.
- Checked `BITS_PER_EVTCHN_WORD(d)` (`66`), `runstate_guest` native/compat union (`206-210`), `hcall_compat` (`238`), `runstate_guest_area_compat` (`240`), and `hypercall_cancel_continuation()` in `xen/arch/x86/x86_64/compat/mm.c:91`.
- Checked cross-vCPU readers and writers: `vcpu_runnable()` (`1033-1038`), `is_vcpu_online()` (`1240-1243`), `vcpu_cpu_dirty()` (`1046-1049`), `domain_vcpu()` (`1091-1097`), and `seqcount.h` (`v->runstate_seq` read from one vCPU while another vCPU transitions runstate on another pCPU).
- Leads produced: none.

## k. XSM checks
- Checked `is_hardware_domain()` (`1155-1161`), `is_control_domain()` (`1164-1170`), `is_xenstore_domain()` (`1245-1248`), `is_hwdom_pinned_vcpu()` (`1234-1238`), and `is_cpufreq_controller()` (`1268-1282`) together with `xen/include/xsm/dummy.h` (`# CONFIG_XSM is not set` under Qubes defaults).
- Verified XSM hooks along the `X44-0208-01` stubdom/guest call paths in `xen/include/xsm/dummy.h`: `xsm_memory_adjust_reservation(XSM_TARGET)` (`243-248`), `xsm_memory_stat_reservation(XSM_TARGET)` (`250-255`), `xsm_dm_op(XSM_DM_PRIV)` (`712-716`), and `xsm_domain_resource_map(XSM_DM_PRIV)` (`779-784`) all permit a PV64 stub domain targeting its HVM domain (`src->target == target`).
- Leads produced: `X44-0208-01`.

## l. Chunk XSA history
- `XSA-45` (`4939f9a6dee4`): added `_VPF_in_reset` / `VPF_in_reset` (`sched.h:1027-1028`), checked by `vcpu_runnable()` (`1035`). Fix present and complete in this chunk.
- `XSA-60` (`62652c00efa5`): added `domain_pause_nosync()` declaration (`sched.h:1063`). Fix present in this chunk.
- `XSA-228` (`02cbeeb62075`): added per-vCPU `maptrack_freelist_lock` (`sched.h:280`). Fix present in this chunk.
- `XSA-275`: speculative execution hardening across `sched.h` (`domain_vcpu` `array_index_nospec`, privilege/domain-type `evaluate_nospec`) and `seqcount.h` (`block_lock_speculation`, `lock_evaluate_nospec`). Checked all predicates including `is_xenstore_domain()` (`1245-1248`, wrapped by caller `xsm/dummy.h:90`).
- `XSA-342` / `XSA-343` (`62bcdc4edbf6`): removed `d->max_evtchns` from `struct domain` so 2L bounds are derived dynamically from `BITS_PER_EVTCHN_WORD(d)` (`sched.h:66`). Fix present and complete in this chunk.
- `XSA-344` (`8fe7b5f9960f`): changed `evtchn_destroy()` declaration to return `int` for preemption (`sched.h:153`). Fix present in this chunk.
- `XSA-492` (`960713dfd4a4`, `1dc4d5d81822`): added `d->caps_lock` (`sched.h:554`) and `xen/include/xen/seqcount.h` + `v->runstate_seq` (`sched.h:214`) so `XEN_DOMCTL_getdomaininfo` can run unlocked without taking the scheduler lock. Verified `seqcount.h` itself has no defect, while noting that running `getdomaininfo()` (`xen/common/domctl.c:96`) unlocked without the domctl lock exposes its unlocked `domain_tot_pages(d)` call to concurrent `assign_pages()` (`X44-0208-01`).
- Leads produced: `X44-0208-01`.

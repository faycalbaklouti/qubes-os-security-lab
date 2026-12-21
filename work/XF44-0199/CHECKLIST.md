# Bug-Class Sweep Checklist - Chunk X44-0199

Scope reviewed: `xen/common/time.c:1-175`, `xen/common/timer.c:1-712`, `xen/common/virtual_region.c:1-183`, `xen/common/vmap.c:1-428` (tree `r44`).

## a. Sizes, counts, and indices from a guest (overflow, truncation, signedness, off-by-one, missing upper bound)
- `xen/common/time.c:57-86` (`gmtime`): checked arbitrary 64-bit `t` influenced by HVM `d->time_offset.seconds` via `rtc_set_time` (`rtc.c:601`). Bit-39 loop terminates in at most 44 iterations (`146097 * 86400 < 2^39`), `t &= (1UL << 40) - 1` bounds `days <= 6362914`, year loop terminates in at most 17,421 iterations, `y` stays well within `int`, and `days < year_days` keeps `__mon_lengths[__isleap(y)][0..11]` in bounds.
- `xen/common/time.c:143-154` (`get_localtime`, `get_localtime_us`): checked `d->time_offset.seconds` arithmetic and constant non-zero divisors (`1000000000ULL`, `1000UL`); all `get_localtime_us` callers (`rtc.c:190,309,644`) reduce the `uint64_t` return modulo `USEC_PER_SEC`.
- `xen/common/timer.c:54-146,474-495` (`heap_metadata`, `down_heap`, `up_heap`, `remove_from_heap`, `add_to_heap`, `timer_softirq_action`): checked `uint16_t size, limit` arithmetic. `pos << 1` and `nxt + 1` in `down_heap` cannot overflow `unsigned int` since `sz <= 65535`. Heap growth checks `new_limit == (typeof(heap_metadata(heap)->limit))new_limit && new_limit + 1` (`timer.c:479-480`) before allocating `new_limit + 1` pointers. Per-guest timer count is bounded to ~15 + 8*vCPUs, far below 65,535.
- `xen/common/timer.c:314-329,528-538` (`set_timer`, `timer_softirq_action`): checked guest-controlled `expires` arriving via `VCPUOP_set_singleshot_timer` (`domain.c:2275`), `SCHEDOP_poll` (`sched/core.c:1509`), `SCHEDOP_watchdog` (`sched/core.c:1575,1596`), `vlapic_tdt_msr_set` (`vlapic.c:1236`), and `start_stimer` (`viridian/time.c:223`). `timer_softirq_action` only treats `deadline == STIME_MAX` as disabled and passes any smaller huge `deadline` to `reprogram_timer()` -> `stime2tsc()`, where `scale_delta()` left-shifts/multiplies and wraps the 64-bit TSC deadline into the past. Produced lead: `X44-0199-01`.
- `xen/common/timer.c:543-549` (`align_timer`): checked `period == 0` guard (`timer.c:545`) and `(firsttick - 1) % period` signed-to-unsigned promotion; all guest-reachable callers (`vpt.c:532` via `hpet.c`, `vlapic.c`, `emul-i8254.c`, `rtc.c`) supply positive `firsttick` and bounded `delta`/`period` well below `STIME_MAX` (`hpet_tick_to_ns` shifts right by 10).
- `xen/common/vmap.c:89-101,151-161` (`vm_alloc`): checked `start + nr` 32-bit `unsigned int` additions (`vmap.c:92,98,151`) and `nr == 0`. Both are unchecked inside `vm_alloc`, and `__vmap` (`vmap.c:228`) computes `nr * granularity` in 32-bit `unsigned int`. Traced every caller in `r44`: all pass either `nr == 1` or `granularity == 1`, non-zero sizes, and bounded page counts (`hvmemul_map_linear_addr` <= `ARRAY_SIZE(mfn)`, `hvmemul_rep_movs/stos` <= 32 KiB / 8 pages, `VCPUOP_initialise` = `sizeof(struct vcpu_guest_context)`, `vpci/msix.c` `ioremap` = 1 page, `vmalloc_type` <= `UINT_MAX / sizeof(mfn_t)` via `xmalloc_array`).
- `xen/common/vmap.c:279-288` (`vmalloc_type`): checked `PFN_UP(size)` 64-bit wrap and truncation to `unsigned int pages`; `if ( PFN_DOWN(size) > pages ) return NULL;` catches both wraparound (`size >= SIZE_MAX - 4094`) and `pages >= 2^32`.
- `xen/common/vmap.c:324-336` (`vzalloc`): checked clear loop (`int i; for ( i = 0; i < size; i += PAGE_SIZE )`); signed 32-bit `int i` overflows at `size > 2 GiB`, terminating clearing early (`(size_t)(int)0x80000000` > `size`). Traced all x86 callers of `vzalloc` and `_xvzalloc`: all are boot-only or dom0-only (`hap.c`, `altp2m.c`, `xstate.c`, `grant_table.c`, `domain.c`, `efi/runtime.c`, `pmstat.c`, `lfb.c`, `cpufreq.c`, `core_parking.c`, `page_alloc.c`).
- `xen/common/vmap.c:388-428` (`_xvrealloc`): checked `PFN_UP(size)` at lines 413 and 423; for `size >= SIZE_MAX - PAGE_SIZE + 2`, `PFN_UP(size)` wraps 64-bit `size_t` to 0 so `_xvmalloc()` fails with NULL and `else if ( pages > PFN_UP(size) )` evaluates true and returns the smaller existing buffer `va`. Traced all references in `r44/xen/`: zero callers exist.
- Leads produced: `X44-0199-01`.

## b. Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`
- `xen/common/time.c:82` (`gmtime`): `__mon_lengths[__isleap(y)]` uses boolean result (0 or 1) to select between two static 24-byte month-length arrays; `ip[y]` iterates `y = 0..11` bounded by `days < year_days`.
- `xen/common/timer.c:258,273` (`timer_lock_unsafe`, `timer_lock_irqsave`): `per_cpu(timers, cpu)` uses internal `timer->cpu`; `timer_lock_irqsave` applies `block_lock_speculation()` inline after `timer_lock_unsafe`. `migrate_timer`, `dump_timerq`, `migrate_timers_from_cpu`, and `timer_softirq_action` use `spin_lock*` wrappers carrying `block_lock_speculation()`.
- `xen/common/virtual_region.c:79-96`: linked-list walk, no array indexing from guest values.
- `xen/common/vmap.c:70-180`: `vm_base[t]`, `vm_top[t]`, `vm_end[t]`, `vm_low[t]` indexed only by internal `enum vmap_region` constants (`VMAP_DEFAULT`, `VMAP_XEN`).
- Leads produced: none.

## c. Guest memory read twice (double fetch) or unchecked guest handles
- Searched all 4 files for `copy_from_guest`, `copy_to_guest`, `__copy_*`, `guest_handle_okay`, and guest pointer dereferences: none exist in this chunk.
- `xen/common/time.c:99-116` (`update_domain_wallclock_time`): reads and increments guest-writable `shared_info(d, wc_version)` via `version_update_begin`/`version_update_end`; Xen never branches on or trusts the value read back, and all writes stay within the domain's own `shared_info` page.
- Leads produced: none.

## d. Locking, lock ordering, RCU, teardown races, and use-after-free
- `xen/common/time.c:43,97-118,131-139`: `wc_lock` is a leaf spinlock (never acquires another lock, never acquired in IRQ/softirq context). `do_settime` drops `wc_lock` before taking `rcu_read_lock(&domlist_read_lock)` and calling `update_domain_wallclock_time`; `d->shared_info` is allocated in `arch_domain_create` before `domlist_insert` and freed in `complete_domain_destroy` after `domlist_remove` + `call_rcu` (`domain.c:1034,1076,1510,1558-1561`). `rtc_set_time` calls `update_domain_wallclock_time` under `s->lock` (`s->lock -> wc_lock`), with no inverse order anywhere.
- `xen/common/timer.c:243-285,360-458`: `timer_lock_unsafe` and `migrate_timer` hold `rcu_read_lock(&timer_cpu_read_lock)` while reading `timer->cpu` atomically and re-validate `timer->cpu == cpu` after taking the lock. `migrate_timer` and `migrate_timers_from_cpu` order locks by `old_cpu < new_cpu`. `timer_softirq_action` (`timer.c:487-494`) swaps `ts->heap` under `ts->lock` before calling `xfree(heap)`, and only the local CPU runs `timer_softirq_action`.
- `xen/common/timer.c:419-442` (`kill_timer`): checked early return at line 426-427 (`if ( !timer_lock_irqsave(timer, flags) ) return;`), which skips the `for_each_online_cpu` `running == timer` wait loop (lines 439-441) if a second caller concurrently invokes `kill_timer` while a first caller has set `TIMER_CPU_status_killed` and is still waiting for `execute_timer` to finish. Audited all 22 callers of `kill_timer` across `r44/xen/`: every guest-reachable caller serializes via an external lock (`h->lock`, `s->lock`, `pit->lock`, `desc->lock`), runs only on `current` (`vlapic`), or runs under `vcpu_pause`/`domain_pause`/single-run teardown (`hvm_vcpu_down`, `hvm_s3_suspend`, `complete_domain_destroy`). Also checked memory ordering between `execute_timer` (`ts->running = t; spin_unlock_irq`) and `kill_timer` (`for_each_online_cpu` wait).
- `xen/common/virtual_region.c:79-96` (`find_text_region`): releases `rcu_read_unlock(&rcu_virtual_region_lock)` before returning `region`. Checked all callers (`x86/extable.c`, `bug.c`, `symbols.c`): under Qubes defaults (`!CONFIG_LIVEPATCH`), only the permanent static `core` region remains on `virtual_region_list` after `__init unregister_init_virtual_region()`, so no UAF is possible.
- `xen/common/vmap.c:12,74-159,164-222,263-274,338-356`: `vm_lock` is a non-IRQ spinlock (`spin_lock`, not `spin_lock_irqsave`). Audited all callers of `vmap`, `vunmap`, `vmalloc`, `vfree`, `_xvmalloc`, `xvfree`, `ioremap`, `map_domain_page_global`, and `unmap_domain_page_global` across `r44/xen/`: none run in hard IRQ context. `vm_index`/`vm_size` read `vm_top` and `vm_bitmap` without `vm_lock`, safe on x86 TSO because `vm_top` grows monotonically after `clear_page((void *)va)` (`vmap.c:131-132`) and an active allocation's bits and guard bits remain unchanged while owned by the caller. `vunmap` unmaps PTEs before `vm_free` releases bitmap slots, and `_vfree` calls `vunmap` before `free_domheap_page`.
- Leads produced: none.

## e. Reference counts and resource leaks on error paths
- `xen/common/vmap.c:116-148` (`vm_alloc`): if `alloc_domheap_page` succeeds and the thread loses the `vm_top` growth race or `map_pages_to_xen` fails, line 139-142 frees the page via `init_boot_pages` or `free_domheap_page`.
- `xen/common/vmap.c:233-237` (`__vmap`): on `map_pages_to_xen` failure, calls `vunmap(va)` to unmap already-mapped pages and release bitmap slots.
- `xen/common/vmap.c:292-311` (`vmalloc_type`): on `alloc_domheap_page` or `__vmap` failure, `error:` frees all `i` allocated domheap pages and `xfree(mfn)`.
- `xen/common/vmap.c:338-356` (`_vfree`): collects all `pages` `page_info`s before `vunmap`, then frees every page from `pg_list`.
- `xen/common/time.c`, `xen/common/timer.c`, `xen/common/virtual_region.c`: do not manage page, domain, or grant refcounts.
- Leads produced: none.

## f. Error paths leaving state half-updated
- `xen/common/timer.c:471-496` (`timer_softirq_action`): if `xmalloc_array` fails or heap limit is reached, `ts->heap` remains untouched and timers remain intact on `ts->list` (re-added via `add_entry` at lines 518-525).
- `xen/common/vmap.c:125-148` (`vm_alloc`): `vm_top[t]` is incremented only after `map_pages_to_xen` succeeds and `clear_page` completes.
- `xen/common/vmap.c:224-241` (`__vmap`): partial `map_pages_to_xen` failure rolls back via `vunmap(va)` and returns NULL.
- `xen/common/vmap.c:276-312` (`vmalloc_type`): partial page allocation or `__vmap` failure frees all pages and `mfn` array before returning NULL.
- `xen/common/vmap.c:388-428` (`_xvrealloc`): on allocation failure for `size >= SIZE_MAX - PAGE_SIZE + 2`, line 423 returns `va` instead of NULL (zero callers in `r44`).
- Leads produced: none.

## g. Hypercall continuations and preemption (guest-controlled counters, unbounded work)
- `xen/common/time.c:57-78` (`gmtime`): worst-case 44 + 17,421 short arithmetic loop iterations (~10-20 us), bounded regardless of guest `d->time_offset.seconds`.
- `xen/common/time.c:136-139` (`do_settime`): `for_each_domain` without preemption, but dom0-only (`XSM_PRIV`).
- `xen/common/timer.c:503-525` (`timer_softirq_action`): loops over ready timers (`expires < now`) and overflow list; checked timer callbacks (`pt_timer_fn`, `vcpu_singleshot_timer_fn`, `rtc_update_timer*`, `pmt_timer_callback`, `stimer_expire`) and confirmed none re-arm themselves with `expires < now` inside `execute_timer`. However, a far future deadline `< STIME_MAX` stays un-expired while `reprogram_timer()` -> `stime2tsc()` wraps into the past, causing repeated APIC timer interrupts / softirq re-entry (`X44-0199-01`).
- `xen/common/vmap.c:292-298` (`vmalloc_type`): page allocation loop has no preemption, but guest-reachable callers cap allocation size to at most 8 pages (`hvmemul_rep_movs`/`hvmemul_rep_stos` <= 32 KiB, `VCPUOP_initialise` = 2 pages).
- Leads produced: `X44-0199-01`.

## h. Debug-only `ASSERT()` checks, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- Enumerated all 27 `ASSERT`/`BUG`/`BUG_ON`/`WARN_ON` sites across all 4 files (Qubes `xen/.config` has `# CONFIG_DEBUG is not set`, so all `ASSERT`s are compiled out):
  - `timer.c:61`: `BUILD_BUG_ON` (compile-time).
  - `timer.c:198` (`remove_entry`): `BUG()` only if `t->status` is neither `in_heap` nor `in_list`, guarded by `active_timer()` in all callers.
  - `timer.c:308` (`init_timer`): `BUG()` only if `cpu == TIMER_CPU_status_killed` (`0xffff`); all callers pass valid Xen-chosen CPU IDs `< NR_CPUS` (256).
  - `timer.c:424` (`kill_timer`): `BUG_ON(this_cpu(timers).running == timer)`; no timer callback calls `kill_timer` on itself.
  - `virtual_region.c:170`: `BUG_ON(system_state != SYS_STATE_active)` in boot-only `__init`.
  - `vmap.c:46,50`: `BUG_ON(!pg)`, `BUG_ON(rc)` in boot-only `__init vm_init_type`.
  - `vmap.c:283` (`vmalloc_type`): `ASSERT(size)` is compiled out in release builds; checked all callers — `_xvmalloc`/`_xvzalloc` handle `size <= PAGE_SIZE` (including 0) via `_xmalloc`/`_xzalloc`, and direct `vmalloc`/`vzalloc` callers pass non-zero sizes (`alloc_vcpu_guest_context` = `sizeof(struct vcpu_guest_context)`).
  - `vmap.c:344,349` (`_vfree`): `ASSERT(pages)` and `ASSERT(pg)` compiled out in release; callers pass valid `vmalloc` pointers or guard `pages != 0` (`xvfree`), and `vfree(NULL)` returns early (`vmap.c:360`).
  - `vmap.c:378,384,393`: `ASSERT(align <= PAGE_SIZE)` compiled out in release; all callers pass `__alignof__(type) <= 64`.
- Leads produced: none.

## i. Data copied to a guest that was not fully initialized
- `xen/common/time.c:45-90` (`gmtime`): explicitly assigns all 9 `int` fields of `struct tm` (`tm_sec` through `tm_isdst`); `struct tm` has no padding.
- `xen/common/time.c:92-119` (`update_domain_wallclock_time`): writes only explicit wallclock fields (`wc_version`, `wc_sec`, `wc_nsec`, `wc_sec_hi`) in guest `shared_info`.
- `xen/common/vmap.c:324-336` (`vzalloc`): signed 32-bit `int i` stops zeroing past 2 GiB (unreachable by untrusted domains).
- `xen/common/vmap.c:409` (`_xvrealloc`): `memcpy(ptr, va, PAGE_SIZE - PAGE_OFFSET(va))` copies tail bytes from the `xmalloc` slab page (including neighboring Xen heap objects) past the old allocation into the new `vmalloc` buffer (zero callers in `r44`).
- Leads produced: none.

## j. 32-bit compat translation; PV vs HVM vs PVH differences; state of other vCPUs
- `xen/common/time.c:106-111` (`update_domain_wallclock_time`): `CONFIG_COMPAT=y` selects `d->shared_info->compat.arch.wc_sec_hi` vs `native.wc_sec_hi` via `has_32bit_shinfo(d)`; both reside inside the guest's single 4 KiB `shared_info` page even if `hvm_latch_shinfo_size` flips `has_32bit_shinfo` concurrently.
- `xen/common/timer.c:314,534` (`set_timer`, `timer_softirq_action`): both native `do_vcpu_op` (`domain.c:2253`) and 32-bit `compat_vcpu_op` (`compat/domain.c:119-130`, `XLAT_vcpu_set_singleshot_timer`) forward uncapped 64-bit `timeout_abs_ns` into `set_timer()` for PV, PVH, and HVM guests (`X44-0199-01`). `do_set_timer_op` (`sched/core.c:2044`) and `compat_set_timer_op` clamp `timeout < 0` and `(timeout - NOW()) >> 50 != 0` to `NOW() + 100ms`, whereas `VCPUOP_set_singleshot_timer` and `SCHEDOP_poll` do not.
- `xen/common/timer.c:258,378-410,439-441`: cross-vCPU / cross-pCPU timer migration and killing synchronize via `timer_cpu_read_lock` RCU, canonical CPU lock ordering, and `per_cpu(timers, cpu).running`.
- Leads produced: `X44-0199-01`.

## k. XSM checks (privileged operations reachable by stub domains or driver domains)
- `xen/common/time.c:122` (`do_settime`): reachable via hypercall only from `do_platform_op` (`platform_hypercall.c:271,278`), which enforces `xsm_platform_op(XSM_PRIV, op->cmd)` at `platform_hypercall.c:254` (rejects stub domains and driver domains under dummy XSM policy).
- `xen/common/timer.c:557` (`dump_timerq`): reachable only via `XEN_SYSCTL_debug_keys` (dom0 `XSM_PRIV`) or serial console.
- No privileged operations are exposed without XSM checks in `time.c`, `timer.c`, `virtual_region.c`, or `vmap.c`.
- Leads produced: none.

## l. Chunk XSA history (regression or incomplete fix check)
- `xsa-history.tsv` lists one XSA for this chunk: `XSA-453` (`197ecd838a2a` + 4 commits, CVE-2024-2193) on `xen/common/timer.c`.
- Checked commit `197ecd838a2a` and `xen/common/timer.c:243-285`: `timer_lock` was renamed `timer_lock_unsafe` using `_spin_lock`, and `timer_lock_irqsave` (a macro, always inlined at every call site) calls `block_lock_speculation()` right after `timer_lock_unsafe(t)`.
- Checked every other lock acquisition in `xen/common/timer.c` (`migrate_timer:380-386`, `execute_timer:456`, `timer_softirq_action:487,498`, `dump_timerq:572`, `migrate_timers_from_cpu:595-601`), `xen/common/time.c` (`wc_lock` at lines 97, 131), `xen/common/virtual_region.c` (`virtual_region_lock` at lines 106, 116), and `xen/common/vmap.c` (`vm_lock` at lines 74, 123, 211): all call standard inline `spin_lock`/`spin_lock_irq`/`spin_lock_irqsave` wrappers which carry `block_lock_speculation()`. Fix is complete across this chunk.
- Leads produced: none.

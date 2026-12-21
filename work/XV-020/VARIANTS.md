# XV-020 variants

For every lead I ran `xenidx.py similar` on the lead's function and two `query` runs that describe its pattern (45 runs, top 15 hits each, all in `XENIDX-RUNS.txt`), then read the top hits. Four new locations follow, then a table of the hits that add nothing.

## LEAD V-020-01 | xen/arch/x86/hpet.c:167 | far-future deadlines wrap ns2ticks(), and on the HPET broadcast entry path a wrapped count of 0 never leaves the retry loop
VERDICT V-020-01: needs-lab

Found from X44-0186-01 (`similar` on `stime2tsc`, then the first `query`, where `ns2ticks` is hit 2). XF44-0186 mentioned the multiply in its variant notes but didn't make it a lead.

What the code does. `reprogram_hpet_evt_channel()` converts `expire - now` to HPET ticks with `ns2ticks()`, which computes `(nsec * mult) >> shift` in 64 bits (hpet.c:118-124, 158-167). Every channel uses `shift = 32`, `mult = (rate << 32) / 10^9` and the 32-bit comparator mode (hpet.c:625-636). Upstream 5eedd1fa1d (22 Jan 2026, "x86/HPET: don't arbitrarily cap delta in reprogram_hpet_evt_channel()") removed the 10 s cap that r43 still has (`MAX_DELTA_NS`, r43 hpet.c:24 and 170). In its place it added `if ( delta > UINT32_MAX )`, meant to program a full 32-bit cycle (hpet.c:169-173).

The defect. With `shift == 32`, `nsec * mult` reaches 2^64 exactly when the tick count reaches 2^32, so the multiply wraps first and the check above can never be true. For a deadline more than 2^32 ticks away (about 300 s with a 14.318 MHz HPET), `delta` becomes the tick count modulo 2^32. When that is 0, `hpet_next_event(0)` always reports a missed deadline (`(cmp + 2 - cnt) > 0`, hpet.c:126-140). The force loop `do { ret = hpet_next_event(delta, ch->idx); delta += delta; } while ( ret && force );` then keeps `delta` at 0 forever (hpet.c:175-178).

Reach. The force path is `hpet_broadcast_enter()`. It runs with interrupts off and `ch->lock` held when a CPU enters a deep C-state with a deadline earlier than the channel's (hpet.c:747-763). The deadline is `per_cpu(timer_deadline)`, the CPU's earliest timer, and a guest sets far-future timers with `VCPUOP_set_singleshot_timer`, `SCHEDOP_poll` or the vLAPIC TSC-deadline MSR. HPET broadcast is used only on CPUs without an always-running APIC timer (`!X86_FEATURE_XEN_ARAT`, acpi/cpu_idle.c:113-127), which mostly means older hardware. The non-force path in `handle_hpet_broadcast()` re-reads `NOW()` and retries (hpet.c:203-232), so it recovers.

Effect. When the wrapped count is 0 at entry, the CPU spins forever with interrupts off and the channel lock held, and CPUs that share the channel then spin on that lock: a host hang. A non-zero wrapped value only makes the HPET fire early, and Xen re-arms it.

What a test should observe. Use a host or nested setup where Xen uses HPET broadcast. A vCPU blocks with a single-shot deadline chosen so that `(deadline - NOW()) * mult mod 2^64 < 2^32` at its CPU's idle entry. That CPU should then stay in `reprogram_hpet_evt_channel()`, calling `hpet_next_event()` again and again with a delta of 0. The window is about 70 ns of deadline in each ~300 s cycle, so the test would sweep the deadline over many block and wake cycles. A simpler deterministic check: for a deadline more than 2^32 ticks away, `ns2ticks()` returns less than `UINT32_MAX`, so the branch at hpet.c:169 never runs.

Newer code and earlier reports. dev-qubes has the same code. r43 keeps the 10 s cap and isn't affected. hpet.c is in chunk X44-0277, which is classed D0 and has no reviewer lane yet; guest timer deadlines do reach this function through `hpet_broadcast_enter()`. Nothing in the tracker or in earlier verifier lanes.

## LEAD V-020-02 | xen/common/sched/rt.c:778 | rt_deinit_pdata() kills the RTDS replenishment timer while holding the lock its handler takes
VERDICT V-020-02: code-note

Found from X44-0193-02 (the second `query` returns `rt_deinit_pdata` first). It is the same pattern. `rt_deinit_pdata()` takes `prv->lock` and calls `move_repl_timer()` (rt.c:788-799). When no CPU of the pool is left, that calls `kill_timer(&prv->repl_timer)` (rt.c:776-780), which spins until the handler isn't running (timer.c:439-441). The handler, `repl_timer_handler()`, starts with `spin_lock_irq(&prv->lock)` (rt.c:1539-1550). The timer lives on the CPU being removed (rt.c:795), and the removal runs on another CPU (cpupool.c:623-638). If the timer fires in that window, both CPUs wait for each other with interrupts off and the host hangs.

Reach: dom0 removes the last CPU of an RTDS pool, and RTDS is not a Qubes default. In r44 the NULL dereference of V-020-03 comes first on the same path. dev-qubes fixed that dereference, but its `move_repl_timer()` still kills the timer under `prv->lock`, so the deadlock window remains there.

## LEAD V-020-03 | xen/common/sched/rt.c:768 | move_repl_timer() dereferences the cpupool pointer that schedule_cpu_rm() already cleared
VERDICT V-020-03: duplicate upstream f294e3abe4 (stable-4.22 75c4992c38, in 4.22.1; listed in the tracker's stable-4.22 comparison, row 5)

Found from X44-0193-03 (same removal order). `schedule_cpu_rm()` sets `sr->cpupool = NULL` before it calls `sched_deinit_pdata()` (core.c:3383, 3391). Whenever the replenishment timer lives on the removed CPU, `rt_deinit_pdata()` calls `move_repl_timer()`, which reads `get_sched_res(old_cpu)->cpupool->res_valid` (rt.c:768). So removing that CPU from an RTDS pool faults on NULL plus an offset. This is dom0-only, and RTDS is not a default. Fixed upstream by f294e3abe4 ("xen/sched: rt: fix NULL cpupool dereference in move_repl_timer()", 21 Jul 2026), and on stable-4.22 as 75c4992c38. r44 and r43 have the old code.

## LEAD V-020-04 | xen/common/sched/null.c:969 | null_dump_pcpu() dereferences the NULL sched_priv of a free CPU
VERDICT V-020-04: duplicate upstream f38e8cb85a (stable-4.22 fe13e27783, in 4.22.1)

Found from X44-0193-07 (`null_dump_pcpu` in all three runs). It is the same case for the null scheduler. With `sched=null` as the boot default, `schedule_dump(NULL)` calls `null_dump_pcpu()` for free CPUs (core.c:3455-3456, 3477). That function reads `get_sched_res(cpu)->sched_priv`, which is NULL for a free CPU, and dereferences it (null.c:959, 969). It needs a dom0 debug key and a non-default scheduler. The upstream fix for X44-0193-07 covers it, since `schedule_dump()` now uses `sched_idle_ops` for free CPUs, and the commit message names null. The RTDS dumper reads only the current unit and is safe (rt.c:357-372). The code is unchanged in dev-qubes, where the caller no longer reaches it.

## Hits checked that add nothing

| Lead | Hits read | Why nothing new |
|---|---|---|
| X44-0186-01 | `cstate_restore_tsc`, `get_s_time_fixed`, `gtsc_to_gtime`, `gtime_to_gtsc`, viridian `trc_val`, `do_set_timer_op`, `reprogram_timer` | Host-only inputs, or the `stime2tsc()` sink that is already reported (EXP-U19-02, XV-002 V-002-03). `do_set_timer_op()` clamps far deadlines. The HPET conversion is V-020-01. |
| X44-0187-01 | `force_update_secondary_system_time`, `time_area_populate`, `map_guest_area`, `unmap_guest_area`, `hvm_set_guest_time` | Covered by XSA-552, or run only for `v == current` (vpt.c:63-64). |
| X44-0190-01 | `rangeset_add_range`, `rangeset_remove_singleton`, `subtract`, `e820_add_range`, `_handle_iomem_range` | `rangeset_add_range()` uses `x->e + 1` only after `x->e < s` or when a range follows `x` (rangeset.c:130, 154, 172), so it can't wrap. Singleton removal takes the single-range branch. |
| X44-0190-02 | `rcu_idle_timer_start`, `rcu_check_quiescent_state`, `force_quiescent_state`, `process_pending_softirqs`, the radix-tree lookups | Parts of the same window, or readers the lead already names. No other x86 code calls `rcu_idle_enter()`; the Arm idle loop has the same order but isn't built. |
| X44-0192-01 | credit2 `runq_insert`, RTDS `runq_insert` and `deadline_queue_insert`, `csched_runq_sort` | None reads the iterator after the loop (credit2.c:1454-1463, rt.c:515-522). |
| X44-0193-01 | credit2, RTDS and null `unit_remove`, `vcpu_unpause`, `vm_event_vcpu_unpause` | credit2 parks with `_VPF_parked` under the runqueue lock. RTDS and null have no park flag. |
| X44-0193-02 | credit2 `csched2_deinit_pdata`, `free_percpu_timers`, `rt_deinit_pdata` | credit2 kills no timer under its lock. RTDS is V-020-02. |
| X44-0193-03 | `s_timer_fn`, `sched_rm_cpu`, `rt_switch_sched`, `move_repl_timer` | credit2 has no per-CPU tick. RTDS is V-020-03. |
| X44-0193-04 | `csched_runq_steal`, `_csched_cpu_pick`, credit2 `get_fallback_cpu`, `runq_tickle` | They read other CPUs' state under the runqueue or `prv` lock. |
| X44-0193-05 | credit2 `runq_remove`, `_runq_deassign`, RTDS `rt_unit_remove` | No equivalent of the dropped-unit counter. |
| X44-0193-06 | `csched2_runtime`, `CSCHED2_MIN_TIMER` users | credit2 uses `MICROSECS(500)` (credit2.c:234, 3308). |
| X44-0193-07 | credit2 `dump_pcpu`, `rt_dump_pcpu`, `null_dump_pcpu` | credit2 registers no `dump_cpu_state` callback, and RTDS reads only the current unit. Null is V-020-04. |
| X44-0195-01 | RTDS `runq_pick`, null `pick_res`, `init_cpu_runqueue`, credit2 `migrate` | No second runqueue minimum. `migrate()` takes its CPU from `trqd` itself (credit2.c:2662-2667). |
| X44-0195-02 | `update_runq_load`, `consider`, `csched2_res_pick` | The use of `svc->migrate_rqd` in `csched2_res_pick()` is already part of the lead. |
| X44-0195-03 | `vcpu_urgent_count_update`, `sched_destroy_vcpu`, `pt_adjust_vcpu`, null `null_unit_migrate` | Covered by XV-003 (V-003-01, V-003-02, X44-0021-02). Null is not a Qubes default. |

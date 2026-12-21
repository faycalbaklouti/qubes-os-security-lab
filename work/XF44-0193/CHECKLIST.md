# Bug-Class Checklist: X44-0193 (`xen/common/sched/credit.c:1377-2318`, tree `r44`)

Scope checked: `xen/common/sched/credit.c` lines 1377-2318 (11 functions: `csched_acct`, `csched_tick`, `csched_runq_steal`, `csched_load_balance`, `csched_schedule`, `csched_dump_unit`, `csched_dump_pcpu`, `csched_dump`, `csched_global_init`, `csched_init`, `csched_deinit`, plus `sched_credit_def` and `REGISTER_SCHEDULER`), cross-referenced with caller and helper sites in `xen/common/sched/credit.c`, `xen/common/sched/core.c`, `xen/common/sched/cpupool.c`, `xen/common/sched/private.h`, `xen/common/domain.c`, and `xen/common/timer.c`.

Note on `scope.tsv` reachability: `scope.tsv` assigns `xen/common/sched/credit.c` to class `G` with the generic core-services note. In `trees/r44/xen/.config` (and `r43`), `CONFIG_SCHED_CREDIT=y` is compiled in, `CONFIG_SCHED_CREDIT2_DEFAULT=y`, and `CONFIG_SCHED_DEFAULT="credit2"`. No Qubes OS repository (`qubes-vmm-xen`, `qubes-anaconda`, `qubes-grub2`, `qubes-core-admin`, `qubes-core-libvirt`, `qubes-release-configs`) overrides `sched=` to `credit` or creates a credit cpupool, and guests cannot invoke `XEN_SYSCTL_cpupool_op` (`XSM_PRIV` / dom0-only). Under Qubes defaults, `csched_global_init` runs once during early boot (`scheduler_init`, `core.c:3039`) and is freed from `.init.text`, while the remaining 10 functions are inactive unless dom0 selects `sched=credit` or creates a credit cpupool.

## a. Sizes, counts, and indices from a guest (overflow, truncation, signedness, off-by-one, missing upper bound)
- Checked all credit and weight arithmetic in `csched_acct` (`1399-1573`):
  - `credit_total -= prv->credit_balance` (`1405`): `uint32_t` minus negative `int` adds `|credit_balance|`.
  - `(-prv->credit_balance * sdom->weight * sdom->active_unit_count) + (weight_total - 1)` (`1446-1450`): signed 32-bit `int` multiplication can overflow `INT_MAX` under extreme active vCPU counts or large dom0-configured `sdom->weight` (`uint16_t`).
  - `(credit_total * sdom->weight * sdom->active_unit_count) + (weight_total - 1)` (`1464-1468`) and `((credit_fair - credit_peak) * weight_total) + (weight_left - 1)` (`1479-1482`): `uint32_t` multiplication can wrap with large dom0-configured `weight`, `tslice_ms`, and `ncpus`. Resulting `svc->credit` is bounded afterward at `1532-1536` and `1557-1563` without memory corruption or panic.
  - Checked signed-vs-unsigned comparisons `credit < -credit_cap` (`1524`), `credit < -prv->credits_per_tslice` (`1532`), and `credit > prv->credits_per_tslice` (`1557`): inside `credit < 0` (`1518`), `1 <= credit_cap < 2^31` and `10 <= credits_per_tslice <= 10000`, so modulo-`2^32` unsigned comparison preserves signed `<`; line `1557` runs only when `credit >= 0`.
- Checked `prv->balance_bias[peer_node]` indexing in `csched_load_balance` (`1754, 1826`) against allocation `xzalloc_array(uint32_t, MAX_NUMNODES)` in `csched_init` (`2228`).
- Checked time and counter arithmetic in `csched_schedule` (`1881-1883, 1934-1936, 1964, 1967-1995, 2027-2028`): `runtime < 0` clamped to `0`; `prv->tick_period_us >= 1000` prevents divide-by-zero at `2028`. Found `CSCHED_MIN_TIMER` nanosecond-vs-microsecond unit mismatch and inverted `runtime < CSCHED_MIN_TIMER` check (`59, 1935`), and unbounded increment leak of `spc->nr_runnable` when `!unit_runnable_state(snext->unit)` drops a unit (`1990-1995`).
- Checked boot-parameter range validation in `csched_global_init` (`2184-2214`) and `csched_init` (`2249-2258`).
- Leads produced: `X44-0193-05`, `X44-0193-06`.

## b. Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`
- Checked every indexing expression in `1377-2318`: `prv->balance_bias[peer_node]` (`1754, 1826`), `get_sched_res(cpu)` / `CSCHED_PCPU(cpu)` / `CSCHED_PCPU(peer_cpu)` (`1587-1588, 1618, 1620, 1710, 1717, 1788, 1856, 2086`), and `per_cpu(cpu_sibling_mask / cpu_core_mask, cpu)` (`2091-2092`).
- Every index comes from Xen-internal physical CPU numbers (`smp_processor_id()`, `cpumask_cycle()`, timer callback `cpu`, `schedule_dump` loop index `i`) or NUMA node IDs (`cpu_to_node()`, `cycle_node()`). No guest-controlled array index exists in this chunk.
- Leads produced: none.

## c. Guest memory double-fetch, post-check reuse, unchecked guest handles (`copy_from_guest`, `copy_to_guest`, `__copy_*`, `guest_handle_okay`)
- Checked all 942 lines (`1377-2318`): no guest memory accesses, no `copy_from_guest`/`copy_to_guest` calls, and no guest handles exist in this chunk.
- Leads produced: none.

## d. Locking, lock order, dropped locks, RCU, teardown races, and use-after-free
- Checked the credit scheduler lock hierarchy (`cpupool_lock` -> `prv->lock` -> per-CPU `schedule_lock`) across every function in `1377-2318`:
  - `csched_acct` (`1397-1575`): holds `prv->lock` while calling `sched_unit_pause_nosync` (`1528`) and `sched_unit_unpause` (`1552`), which acquire `unit_schedule_lock` in the valid order. However, `csched_unit_remove` (`1074-1078`) reads/clears `CSCHED_FLAG_UNIT_PARKED` and calls `sched_unit_unpause()` outside `prv->lock`, racing with `csched_acct` (`1523-1554`). In addition, `csched_deinit_pdata` (`551, 570`) holds `prv->lock` while calling `kill_timer(&prv->master_ticker)`, which spins in `timer.c:440` waiting for `csched_acct` to exit while `csched_acct` spins on `prv->lock` at `1397`.
  - `csched_tick` (`1584-1613`): executes without `pcpu_schedule_lock` or `rcu_read_lock`, racing with `schedule_cpu_rm` (`core.c:3380-3381`) writing `sr->scheduler = &sched_idle_ops` (`sched_data == NULL`) and `sr->sched_priv = NULL` prior to `kill_timer(&spc->ticker)` (`core.c:3391`, `credit.c:568`). `csched_tick` can observe non-NULL `spc` with `prv == NULL` (`1588-1592`), and `csched_runq_sort` (`1610 -> 1337`) re-reads `CSCHED_PCPU(cpu)` (`NULL`) and dereferences `spc->runq_sort_last` (`1345`).
  - `csched_runq_steal` (`1616-1696`): called only from `csched_load_balance` (`1814`) while holding both `cpu` and `peer_cpu` schedule locks and after `cpumask_test_cpu(peer_cpu, online)` (`1813`).
  - `csched_load_balance` (`1707-1844`): dereferences `CSCHED_PCPU(peer_cpu)->nr_runnable` (`1788`) before `pcpu_schedule_trylock(peer_cpu)` (`1801`) and before re-checking `cpumask_test_cpu(peer_cpu, online)` (`1813`), racing with `schedule_cpu_rm` clearing `sr->sched_priv = NULL` (`core.c:3381`) and `csched_free_pdata` calling `xfree(pcpu)` immediately without RCU (`core.c:3395`, `credit.c:530`).
  - `csched_schedule` (`1850-2031`): called under `pcpu_schedule_lock_irq` and `rcu_read_lock(&sched_res_rculock)`. Concurrent `VCPUOP_down` (`domain.c:2213`) or `domain_pause()` updates `pause_flags`/`pause_count` before taking `schedule_lock`, triggering the `!unit_runnable_state(snext->unit)` retry path (`1995`).
  - `csched_dump_pcpu` (`2065-2115`): acquires `prv->lock` then `pcpu_schedule_lock(cpu)` (`2083-2084`), respecting lock order, but `schedule_dump(NULL)` (`core.c:3455, 3477`) calls it on `cpupool_free_cpus` where `sr->sched_priv` is `NULL`, dereferencing `spc` at `2090`.
  - `csched_dump` (`2118-2179`): called only when `c != NULL` (`core.c:3446-3451`) under `cpupool_lock`; acquires `prv->lock` (`2125`) before `unit_schedule_lock` (`2169`).
  - `csched_init` / `csched_deinit` (`2220-2277`): invoked during boot or under `cpupool_lock`; `cpupool_destroy` verifies zero CPUs and zero domains before calling `csched_deinit`.
- Leads produced: `X44-0193-01`, `X44-0193-02`, `X44-0193-03`, `X44-0193-04`, `X44-0193-05`, `X44-0193-07`.

## e. Reference counts and paired state counters (leaks and underflows on every path)
- Checked all 942 lines (`1377-2318`): no page, domain, RCU domain, or grant-table reference counts are acquired or released in this chunk.
- Checked `v->pause_count` pairing via `sched_unit_pause_nosync()` (`1528`) and `sched_unit_unpause()` (`1552`) against `csched_unit_remove()` (`1077`): race allows double decrement (`v->pause_count == -1`) or missed unpark (`v->pause_count == +1`).
- Checked `spc->nr_runnable` pairing across `csched_runq_steal` (`1682, 1689`) and `csched_schedule` (`1964, 1990-1995`): loop drop path fails to call `dec_nr_runnable(sched_cpu)`.
- Leads produced: `X44-0193-01`, `X44-0193-05`.

## f. Error paths leaving state half-updated
- Checked `csched_init` (`2224-2242`): failure on `prv`, `prv->balance_bias`, `prv->cpus`, or `prv->idlers` frees all prior allocations before returning `-ENOMEM` and leaves `ops->sched_data` untouched (`NULL`).
- Checked `csched_schedule` (`1967-2021`): when `!unit_runnable_state(snext->unit)` rejects a dequeued or stolen unit, the retry path does not decrement `spc->nr_runnable`, does not reset `migrated` to `false` before the next iteration (`2021`), and leaves a stolen unit whose `res` changed (`1683`) without running `vcpu_move_irqs()`.
- Leads produced: `X44-0193-05`.

## g. Hypercall continuations and preemption (guest-controlled counters, unbounded work)
- Checked all loops in `1377-2318`: no hypercall entry points or continuations exist in this chunk.
  - `csched_acct` (`1424, 1505`): bounded by active domains and units in the cpupool.
  - `csched_runq_steal` (`1634`): bounded by `peer_pcpu->runq`, terminates early when `speer->pri <= pri` (`1642`).
  - `csched_load_balance` (`1737, 1747, 1758`): bounded by 2 affinity steps x online NUMA nodes x online non-idle CPUs in pool.
  - `csched_schedule` (`1967-1995`): removes one unit per iteration; `sched_idle_unit(sched_cpu)` is always at the runq tail and always returns `true` from `unit_runnable_state()` (`private.h:132`), guaranteeing termination.
  - `csched_dump_pcpu` (`2103`) and `csched_dump` (`2157, 2163`): diagnostic `'r'` debug key dumps bounded by active/queued units.
- Leads produced: none.

## h. `ASSERT()`-only checks (absent in release builds) and reachable `BUG()`/`BUG_ON()`/`domain_crash()`/`panic()`
- Checked all `ASSERT()` and `BUG_ON()` macros in `1377-2318` (Qubes release config has `# CONFIG_DEBUG is not set`, compiling out `ASSERT()` and `CSCHED_UNIT_CHECK()`):
  - `csched_acct`: `BUG_ON` at `1428` (`is_idle_domain`), `1429` (`active_unit_count == 0`), `1430` (`weight == 0`), `1431` (`weight * active_unit_count > weight_left`), and `1508` (`sdom != svc->sdom`). Checked against `__csched_unit_acct_start`, `__csched_unit_acct_stop_locked`, `csched_alloc_domdata`, and `csched_dom_cntl`: `1431` could only be violated if dom0 created enough huge-weight vCPUs to wrap `uint32_t prv->weight`.
  - `csched_runq_steal`: `ASSERT(peer_pcpu != NULL)` (`1625`, guarded by `pcpu_schedule_trylock` + `online` check in caller `1813`); `BUG_ON(is_idle_unit(unit))` (`1654`, prevented by `speer->pri <= pri` break at `1642`).
  - `csched_load_balance`: `BUG_ON(get_sched_res(cpu) != snext->unit->res)` (`1717`, `snext` came from `cpu`'s own runq under `cpu`'s schedule lock).
  - `csched_schedule`: `CSCHED_UNIT_CHECK` (`1865, 2030`, compiled out in release); `BUG_ON(is_idle_unit(unit) || list_empty(runq))` (`1962`, only reached when `!unit_runnable(unit)`, so `unit` is non-idle and `idle_unit` is on `runq`); `dec_nr_runnable` (`277`) has `ASSERT(nr_runnable >= 1)` which only applies to debug builds after 32-bit wrap via `X44-0193-05`.
- Leads produced: none (debug-only `ASSERT` wrap interaction noted in `X44-0193-05`).

## i. Uninitialized data copied to a guest (padding, partial structures)
- Checked all 942 lines (`1377-2318`): no data is copied to a guest. The xentrace structs in `csched_schedule` (`1869-1876`, `1939-1946`) are dom0 tracebuffer payloads with no padding holes and full designated initialization.
- Leads produced: none.

## j. 32-bit compat translation; PV/HVM/PVH differences; state of other vCPUs
- Checked all 942 lines (`1377-2318`): no 32-bit compat translation; `credit.c` operates uniformly on `struct sched_unit` across PV, HVM, and PVH.
- Checked cross-vCPU state interactions:
  - Another vCPU calling `VCPUOP_down` (`domain.c:2213`) sets `_VPF_down` asynchronously before taking the target CPU's schedule lock, hitting `!unit_runnable_state(snext->unit)` in `csched_schedule` (`1995`).
  - Noted cross-scheduler `sched-gran > 1` interaction at `csched_runq_steal:1683` (`sched_set_res()` moving a unit whose blocked sibling has `v->is_urgent == 1` without transferring `sched_urgent_count`), already tracked in `/srv/qubes-lab/tracker/work/XF44-0021/FINDINGS.md:205` (Qubes defaults to `sched-gran=cpu`, i.e., 1).
- Leads produced: `X44-0193-05`.

## k. XSM checks (privileged operations reachable by stubdom or driver domain)
- Checked all entry points reaching `credit.c:1377-2318` under Qubes dummy policy (`# CONFIG_XSM is not set`):
  - `csched_global_init` (`2182`): boot-only (`__init`).
  - `csched_init` / `csched_deinit` (`2220, 2264`): boot or `XEN_SYSCTL_cpupool_op` (`xsm_sysctl(XSM_PRIV)` -> dom0 only).
  - `csched_dump*` (`2034, 2065, 2118`): serial console `'r'` or `XEN_SYSCTL_debug_keys` (`xsm_sysctl(XSM_PRIV)` -> dom0 only).
  - `csched_acct` / `csched_tick` / `csched_runq_steal` / `csched_load_balance` / `csched_schedule`: timer and softirq callbacks active only when dom0 boots `sched=credit` or creates a credit cpupool.
- Leads produced: none.

## l. Chunk XSA history and completeness of prior fixes
- Checked `xsa-history.tsv`: `xen/common/sched/credit.c` has no historical XSAs (`-`). Neighboring `xen/common/sched/core.c` and `private.h` had XSA-9 (`8e66050e32`), XSA-221 (`e7719a0dfa`), XSA-342/343 (`62bcdc4edb`), XSA-453 (`197ecd838a`), XSA-492 (`3ba374d388`), and XSA-499 (`751e371c91`); checked `credit.c:1377-2318` for those bug classes (error returns, evtchn NULL deref / 32-bit limits, lock wrapper inlining, XSM scheduler_op hooks) and found no recurrence.
- Checked completeness of recent non-XSA fixes touching this chunk:
  - Commit `ea1d785a5f` ("xen/credit: fix race with schedule_cpu_rm() in csched_timer()", present in `r44`, absent in `r43`) added `if ( !spc ) return;` at `1591-1593` but left two NULL-dereference race windows open (`prv == NULL` at `1588-1592`, and re-fetched `spc == NULL` in `csched_runq_sort` at `1337`).
  - Upstream post-4.22 commit `314d360390` ("xen/credit: Uncount units dropped by csched_schedule()", absent in both `r44` and `r43`) fixed `dec_nr_runnable(sched_cpu)` at `1995`, but left stale `migrated = true` and skipped `vcpu_move_irqs()` for stolen-then-dropped units unfixed.
- Leads produced: `X44-0193-03`, `X44-0193-05`.

# Summary for XF44-0296 (`X44-0296`, `xen/common/sched/rt.c:1-1395`)

## Scope and Counts

- Chunk: `X44-0296` | tree `r44` (Xen 4.22.0 + qubes-vmm-xen `main` queue, 4.22.0-1) | `xen/common/sched/rt.c:1-1395`
- Initial class: `D0` | Final class: `D0` (**0 class changes**)
- Functions reviewed: **44**
  - `clean`: 0
  - `lead`: 3 (all `code-note`, D0-only; 0 security leads)
  - `unreachable`: 41
  - `not-built`: 0
- `ledger_check.py` result: `OK X44-0296 rows=44`

## Class Check Summary

All 44 functions remain `D0` (details in `CLASS.md`). In Qubes `xen/.config`, `CONFIG_SCHED_RTDS=y` is compiled in but `CONFIG_SCHED_DEFAULT="credit2"` (`CONFIG_SCHED_RTDS_DEFAULT` is unset), and `sched_rtds_def.global_init` is `NULL`. Activating RTDS requires dom0 boot parameter `sched=rtds` or dom0-only `XEN_SYSCTL_cpupool_op` (`xsm_sysctl(XSM_PRIV)` at `xen/common/sysctl.c:44`), and parameter tuning requires dom0-only `XEN_DOMCTL_scheduler_op` (`xsm_domctl(XSM_PRIV)` at `xen/common/domctl.c:553`). Debug dumps require serial console or `XEN_SYSCTL_debug_keys` (`XSM_PRIV`). No HVM/PVH qube, PV64 stub domain, xenstore domain, or driver domain reaches `rt.c` under Qubes defaults.

## Leads (`FINDINGS.md`)

| Lead | Location | Function | Kind | Ratings | Upstream (`04584da792`) / `r43` |
|---|---|---|---|---|---|
| `X44-0296-01` | `xen/common/sched/rt.c:768` | `move_repl_timer` | `code-note` | `defect: high`, `trigger under Qubes defaults: low` | Fixed post-4.22.0 in `f294e3abe4` (`stable-4.22` `75c4992c38`); present in `r44` and `r43` |
| `X44-0296-02` | `xen/common/sched/rt.c:1217` | `runq_tickle` | `code-note` | `defect: high`, `trigger under Qubes defaults: low` | Unfixed in `HEAD`, `r44`, and `r43` |
| `X44-0296-03` | `xen/common/sched/rt.c:421` | `rt_dump` | `code-note` | `defect: medium`, `trigger under Qubes defaults: low` | Unfixed in `HEAD`, `r44`, and `r43` |

## Non-Lead Observations (Logic Only, Not Memory Safety)

- `compare_unit_priority()` (`rt.c:302`): computes `int prio = v2->priority_level - v1->priority_level;` from `unsigned` fields saturated at `~0U`, which would flip sign if the difference exceeded `INT_MAX` (priority logic issue only; not reachable in a single domctl period from `burn_budget` alone since `uint32_t` us period is at most ~4295 s).
- `deadline_replq_insert()` (`rt.c:527`): orders `replq` via `compare_unit_priority()` (`priority_level` before `cur_deadline`), whereas `repl_timer_handler()` (`rt.c:1564`) breaks at the first entry with `now < svc->cur_deadline`, assuming `replq` is sorted by `cur_deadline`. An extratime unit with `priority_level > 0` that sleeps and wakes before its deadline is queued behind `priority_level == 0` units with later deadlines.

## Bug-Class Audit Notes (Items a-l)

- (a) Sizes/counts/overflows: `rt_validate_params()` scales `uint32_t` us via `MICROSECS()` (`* 1000ULL` <= 4.295e12 ns < `STIME_DELTA_MAX`), preventing `s_time_t` overflow and zero `period` in `rt_update_deadline()`.
- (b) Speculation / array indices: no guest-controlled array indices in chunk `X44-0296`.
- (c) Guest memory copies: none in lines 1-1395 (`copy_from_guest_offset`/`copy_to_guest_offset` are in `rt_dom_cntl()`, chunk `X44-0297`).
- (d) Locking, races, UAF: found `X44-0296-01` (`move_repl_timer` NULL `cpupool` deref after `schedule_cpu_rm` clears `sr->cpupool`), `X44-0296-02` (`runq_tickle` unlocked cross-cpupool race on `cpumask_scratch_cpu(smp_processor_id())`), and `X44-0296-03` (`rt_dump` traversing `sdom->dom->sched_unit_list` without locking against `sched_init_vcpu`/`sched_destroy_vcpu`).
- (e) Reference counts: no domain/page/grant refcount manipulation in `rt.c:1-1395`.
- (f) Error paths: `rt_init`, `rt_alloc_domdata`, and `rt_alloc_udata` handle allocation failure cleanly without leaks.
- (g) Continuations / preemption: none in lines 1-1395.
- (h) `ASSERT`/`BUG_ON`: `rt_dump_unit()` relies on `ASSERT(svc != NULL)` before dereferencing `svc->sdom` (captured in `X44-0296-03`); `BUG_ON(is_idle_unit(unit))` and `BUG_ON(sdom == NULL)` in `rt_unit_insert`/`rt_unit_remove`/`rt_unit_sleep`/`rt_unit_wake` hold under `core.c` invariants.
- (i) Uninitialized trace/output structures: trace records in `rt_update_deadline`, `burn_budget`, `runq_pick`, `rt_schedule`, and `runq_tickle` initialize all fields with no uninitialized padding (`__packed` used where fields are unaligned).
- (j) Compat / PV / HVM / PVH: scheduler code is guest-type agnostic.
- (k) XSM: all entry points (`XEN_SYSCTL_cpupool_op`, `XEN_SYSCTL_debug_keys`, `XEN_DOMCTL_scheduler_op`) enforce `XSM_PRIV` (`is_control_domain`).
- (l) XSA history: `xsa-history.tsv` has no XSAs touching `xen/common/sched/rt.c`.

## Model Record and Environment

- Finding, class check, caller/upstream/variant analysis, ledger, and deliverable writing: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`), verified from session transcript (100% of assistant messages; 0 refusal fallbacks).
- Hosts: `aws2` (`boot_id` `e8ad5338-df7d-4ce8-b79d-67546ebeb636`), `aws` (`boot_id` `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`).
- Constraints honored: source review only, no lab tests, no exploit/PoC code, no subagents, no GitHub/mail/Matrix posts.

# Summary: XF44-0196 (`X44-0196`, `xen/common/sched/credit2.c:2910-4272`)

## Counts

- Functions audited: 23
- `clean`: 5 (`csched2_free_domdata`, `csched2_free_udata`, `csched2_runtime`, `runq_candidate`, `csched2_schedule`)
- `lead`: 1 (`csched2_unit_remove`)
- `unreachable`: 17 (`csched2_dom_cntl`, `csched2_aff_cntl`, `csched2_sys_cntl`, `csched2_alloc_domdata`, `csched2_unit_insert`, `csched2_dump_unit`, `dump_pcpu`, `csched2_dump`, `csched2_alloc_pdata`, `init_cpu_runqueue`, `init_pdata`, `csched2_switch_sched`, `csched2_deinit_pdata`, `csched2_free_pdata`, `csched2_global_init`, `csched2_init`, `csched2_deinit`)
- `not-built`: 0

## Leads by confidence

- **High defect / Low trigger under Qubes defaults:**
  - `X44-0196-01` (`xen/common/sched/credit2.c:3259`, `csched2_unit_remove`): Fails to unlink `svc->parked_elem` from `sdom->parked_units`, clear `_VPF_parked`, or synchronize with `sdom->repl_timer` (`replenish_domain_budget` -> `unpark_parked_units`) before `csched2_free_udata()` and `sched_free_unit()` free `svc` and `unit`, while `csched2_free_domdata()` only kills `sdom->repl_timer` afterward. Causes UAF on `svc`/`unit` during domain teardown (`complete_domain_destroy`) or cpupool move (`sched_move_domain`), NULL `svc->rqd` dereference during cpupool move, and permanent `_VPF_parked` vCPU hang after cpupool move. Present identically in `r43`, `r44`, and newest upstream `QubesOS/xen` (`dev-qubes`). Requires a non-default Credit2 CPU cap (`sdom->cap != 0`) configured by dom0 (or cpupool migration of a capped domain).

## `scope.tsv` reachability check

`scope.tsv` assigns `xen/common/sched/credit2.c` class `G` with the generic G10 note ("core services every hypercall and exit path uses..."). For the file overall, class `G` is accurate because `csched2_schedule`, `runq_candidate`, and `csched2_runtime` execute on every guest scheduling event (yields, blocking, wakeups, timer ticks). Within chunk `X44-0196`, however, 17 of the 23 functions are boot-only, physical CPU hotplug/cpupool-only, debug-key-only (`XEN_SYSCTL_debug_keys`), or dom0 control operations gated by `XSM_PRIV` / `is_hardware_domain`, unreachable by untrusted HVM/PVH qubes, stub domains, or driver domains under Qubes defaults; `csched2_unit_remove`, `csched2_free_udata`, and `csched2_free_domdata` are reached only during domain teardown (indirectly triggerable by a guest via `SCHEDOP_shutdown` under Qubes' `<on_poweroff>destroy</on_poweroff>` / `<on_crash>destroy</on_crash>` defaults) or dom0 cpupool migration.

## Models used (from session transcript)

- Full audit (chunk reading, caller/input tracing, `LEDGER.tsv`, `CHECKLIST.md`, `FINDINGS.md`, duplicate/variant/default checks, `SUMMARY.md`): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; 100% of assistant turns in session transcript, no refusal fallback invoked).

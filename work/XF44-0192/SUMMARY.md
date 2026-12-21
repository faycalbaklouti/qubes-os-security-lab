# Summary for XF44-0192 (Chunk X44-0192: `xen/common/sched/credit.c:1-1376`, tree `r44`)

## Counts

- Total functions in chunk: 39
- `clean`: 0
- `lead`: 1
- `unreachable`: 37
- `not-built`: 1 (`__csched_unit_check`, lines 665-683, compiled out because `# CONFIG_DEBUG is not set` defines `NDEBUG`)

## Leads by Confidence

- **Medium defect / Low trigger under Qubes defaults (1):**
  - `X44-0192-01` (`xen/common/sched/credit.c:301`, `__runq_insert`): Missing `iter != runq` guard before `__runq_elem(iter)->pri > CSCHED_PRI_IDLE` causes type-confused dereference of `struct csched_pcpu` as `struct csched_unit` (reading bytes 60..63 inside `spc->ticker`) and possible runqueue-head misinsertion when `CSCHED_FLAG_UNIT_YIELD` persists across a `SCHEDOP_yield` + `VCPUOP_down` race and the unit wakes on an idle pCPU. Introduced by commit `e282067cf298`, present identically in `r43`, `r44`, and newest upstream (`119f9b8f47`). Unreachable under Qubes defaults because `credit2` is active instead of `credit`.

## Reachability and `scope.tsv` Assessment

`scope.tsv` assigns `xen/common/sched/credit.c` class `G` with the generic core-services reachability note ("core services every hypercall and exit path uses ..."). That classification overstates default reachability under Qubes OS:

- `r44/xen/.config:94-98` and `qubes-vmm-xen/config:98` build `credit` (`CONFIG_SCHED_CREDIT=y`) but select `CONFIG_SCHED_CREDIT2_DEFAULT=y` and `CONFIG_SCHED_DEFAULT="credit2"`.
- `qubes-anaconda/qubesos.conf:56` sets `GRUB_CMDLINE_XEN_DEFAULT="console=none dom0_mem=min:1024M dom0_mem=max:4096M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096"` with no `sched=` override.
- `qubes-core-admin` runs all domains in `cpupool` 0 (`credit2`), and creating a `credit` cpupool or issuing scheduler domctl/sysctl operations requires `XSM_PRIV` (`xen/include/xsm/dummy.h:151-182`, dom0 only).
- Under Qubes defaults, only `csched_global_init()` (`credit.c:2182`, outside this chunk) executes at boot; none of the 39 functions in `X44-0192` execute unless dom0 opts into `sched=credit` or creates a `credit` cpupool.

## Clear Dom0-Only / Non-Security Bugs Noted

Per the threat model (dom0 and the toolstack are trusted; note only clear bugs), the following defects were identified during the exhaustive audit of lines 1-1376 (all require dom0 privileges and an active `credit` cpupool, and remain unfixed at upstream `119f9b8f47`):

1. **`csched_deinit_pdata` (`credit.c:551,568-570`) AB-BA timer deadlock:** Holds `prv->lock` across `kill_timer(&spc->ticker)` and `if ( prv->ncpus == 0 ) kill_timer(&prv->master_ticker)`. `kill_timer()` (`xen/common/timer.c:439-441`) spins until a running callback finishes, while `csched_acct()` (`credit.c:1398`, `master_ticker`'s callback, firing every 30 ms even when idle) unconditionally acquires `prv->lock`. Removing the last CPU from a `credit` cpupool (`schedule_cpu_rm()`, `core.c:3391`) from another CPU while `csched_acct()` is executing deadlocks both CPUs permanently.
2. **`csched_deinit_pdata` (`credit.c:564`) and `init_pdata` (`credit.c:606`) unlocked `cpumask_scratch` writes:** Both write to `cpumask_scratch` (`&this_cpu(cpumask_scratch)`) without holding `get_sched_res(smp_processor_id())->schedule_lock` (and even when `this_cpu` belongs to another scheduler such as `credit2` in `cpupool0`), violating `xen/common/sched/private.h:201-209` and racing with concurrent users of `cpumask_scratch_cpu(this_cpu)`.
3. **`csched_unit_remove` (`credit.c:1074-1085`) vs `csched_acct` (`credit.c:1523-1554`) `CSCHED_FLAG_UNIT_PARKED` race:** `csched_unit_remove()` tests/clears `CSCHED_FLAG_UNIT_PARKED` and calls `sched_unit_unpause()` *before* taking `prv->lock` and removing `svc` from `sdom->active_unit`. Racing with `csched_acct()` (holding `prv->lock`) during `sched_move_domain()` of a capped `credit` domain can either double-call `sched_unit_unpause()` (underflowing `v->pause_count` to `-1`) or let `csched_acct()` re-park `svc` after line 1074 (leaking `v->pause_count` permanently).
4. **`__runq_tickle` (`credit.c:457`) dead migration-kick check:** In the `new_idlers_empty && new->pri > cur->pri` branch (after `BALANCE_HARD_AFFINITY` confirmed `unit->cpu_hard_affinity & idle_mask` is empty), line 457 checks `cpumask_intersects(unit->cpu_hard_affinity, &idle_mask)` instead of `cur->unit->cpu_hard_affinity`, making lines 459-462 dead code (scheduling logic bug only, no security impact).

## Model Used

From session transcript (`/root/.omo/agent/sessions/--srv-lanes-XF44-0192--/2026-12-21T03-38-46-149Z_01a296ae-2a05-71aa-ac9e-85365413aab0.jsonl`):
- Source review, ledger auditing, bug-class checklist, duplicate/variant checks, and deliverable writing: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`). No other models or refusal fallbacks were invoked.

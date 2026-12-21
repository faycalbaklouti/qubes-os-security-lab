# Summary for XF44-0295 (Chunk X44-0295: `xen/common/sched/null.c`)

- **Chunk:** `X44-0295` | tree `r44` (Xen 4.22.0 + Qubes queue) | class `D0` | `xen/common/sched/null.c:1-1071`
- **Functions reviewed:** 28 total
  - `clean`: 0
  - `lead`: 5 (all `code-note`, dom0-only memory-safety defects)
  - `unreachable`: 22 (dom0 only under Qubes OS defaults)
  - `not-built`: 1 (`null_unit_check`, `#ifndef NDEBUG` with `CONFIG_DEBUG` unset)
- **Class changes:** 0 (all 28 functions remain **D0** under Qubes OS defaults; `CONFIG_SCHED_DEFAULT="credit2"`, `XEN_SYSCTL_CPUPOOL_OP_CREATE` requires `XSM_PRIV` / dom0).
- **`ledger_check.py`:** `OK X44-0295 rows=28` (exit 0).

## Leads (all `code-note`, non-security under Qubes defaults)

| Lead ID | Location | Summary | `defect` | `trigger under Qubes defaults` | Upstream (`dev-qubes`) / Tracker status |
|---|---|---|---|---|---|
| `X44-0295-01` | `xen/common/sched/null.c:421` | `unit_deassign()` steals `wvc` from `prv->waitq` and calls `unit_assign()` without locking `wvc->unit`'s schedule lock -> UAF with `null_unit_remove()` | high | low | Unfixed upstream; new |
| `X44-0295-02` | `xen/common/sched/null.c:902` | `null_schedule()` calls `pcpu_schedule_trylock(sched_unit_master(wvc->unit))` without rechecking `unit->res`, racing `null_unit_migrate()` -> UAF with `null_unit_remove()` | high | low | Unfixed upstream; new |
| `X44-0295-03` | `xen/common/sched/null.c:480` | `null_unit_insert()` caches `cpu`/`npc` across unlock/relock, racing `vcpu_set_affinity()` -> unlocked `npc`/scratch writes, dual-pCPU assignment UAF, `prv->waitq` list corruption | medium | low | Unfixed upstream; new |
| `X44-0295-04` | `xen/common/sched/null.c:1006` | `null_dump()` walks `for_each_sched_unit(ndom->dom, unit)` without locking against `sched_init_vcpu()` / `sched_destroy_vcpu()` -> NULL deref and UAF | medium | low | Unfixed upstream; sibling of `XF44-0296-03` (`rt_dump`) and `csched2_dump` |
| `X44-0295-05` | `xen/common/sched/null.c:969` | `null_dump_pcpu()` dereferences `npc->unit` on `cpupool_free_cpus` (`npc == NULL`) via `schedule_dump(NULL)` when `sched=null` | high | low | Duplicate of `XV-020` `V-020-04` (`X44-0193-07`); fixed upstream in `core.c` commit `f38e8cb85a` (present in `r44` 4.22.0 and `r43` 4.19.6-9) |

## Non-Memory-Safety Notes (Not Reported as Leads)

- **Soft-affinity infinite `SCHEDULE_SOFTIRQ` livelock (`null_unit_wake:610-640` + `null_schedule:902-930`):** When an offline unit wakes on a free pCPU matching its hard affinity but not its soft affinity, `null_unit_wake()` parks it on `prv->waitq` with `unit->res == cpu` and raises `SCHEDULE_SOFTIRQ` on `cpu`; `null_schedule()` on `cpu` then repeatedly fails `pcpu_schedule_trylock(cpu)` (self-lock) and re-raises `SCHEDULE_SOFTIRQ` on `cur_cpu` indefinitely.
- **`pick_res()` fallback (`null.c:322-341`):** Relies on `core.c:1244`/`1413` maintaining a non-empty `cpupool_domain_master_cpumask(d) & cpu_hard_affinity` (same invariant assumed by `credit2` and `rt`); `core.c:1244` tests `c->cpu_valid` instead of `c->res_valid` when `sched-gran > 1`.

## Model Record (from session transcript)

- **All steps** (discovery, D0 class verification, 28-function source audit, `LEDGER.tsv`/`LEDGER.times`, upstream/tracker duplicate checks, `xenidx.py` variant analysis, `FINDINGS.md`, `CLASS.md`, `SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`), verified from `PI_SESSION_FILE` (no refusal fallback occurred).

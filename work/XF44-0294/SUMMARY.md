# Summary: XF44-0294 (`xen/common/sched/cpupool.c:1-1348`)

## Counts

- **Chunk:** `X44-0294` (`r44`, original class `D0`, `xen/common/sched/cpupool.c:1-1348`)
- **Total functions:** 49
  - `lead`: **5** (1 G-class lead, 4 D0-class `code-note` memory-safety leads)
  - `unreachable`: **42** (dom0/boot/console/hotplug only)
  - `not-built`: **2** (`sched_gran_get` lines 103-107 under `#elif defined(CONFIG_HYPFS)` when `CONFIG_HAS_SCHED_GRANULARITY=y`; `cpupool_hypfs_init` lines 1286-1288 under `#else /* CONFIG_HYPFS */` when `CONFIG_HYPFS=y`)
  - `clean`: **0**
- **Class changes:** **1** (`cpupool_get_id`: `D0 -> G`, reachable by PV64 stub domains via `do_domctl(XEN_DOMCTL_getdomaininfo)` under dummy XSM `XSM_DM_PRIV` fallthrough)
- **Ledger gate:** `python3 /srv/lanes/xenwave/ledger_check.py X44-0294 LEDGER.tsv` -> `OK X44-0294 rows=49`

## Leads Overview

| Lead ID | Location | Class | Defect | Trigger (Qubes defaults) | Confidence | Summary |
|---|---|---|---|---|---|---|
| `X44-0294-01` | `cpupool.c:988` | `G` (reclassified) | low | low | high | Unsynchronized `d->cpupool->cpupool_id` dereference in stubdom-reachable `cpupool_get_id()` vs synchronous `xfree()` in `cpupool_destroy()` |
| `X44-0294-02` | `cpupool.c:1130` | `code-note` (D0) | medium | low | high | `cpupool_dir_getsize()` passes `&cpupool_dir.e` (`"cpupool"`) instead of `&cpupool_pooldir.e` (`"%u"`), causing OOB `copy_to_guest` past `ulen` in `cpupool_dir_read()` and heap OOB read in `xenhypfs_readdir()` |
| `X44-0294-03` | `cpupool.c:906` | `code-note` (D0) | medium | low | high | `XEN_SYSCTL_CPUPOOL_OP_ADDCPU` omits `cpumask_weight(cpus) == cpupool_get_granularity(c)`, causing `v->processor = nr_cpu_ids` OOB `per_cpu` access in `sched_set_res()` |
| `X44-0294-04` | `cpupool.c:496` | `code-note` (D0) | high | low | high | `cpupool_unassign_cpu_finish()` sets `cpupool_free_cpus` even when `cpu_disable_scheduler()` fails and skips `schedule_cpu_rm()`, causing live `sched_resource` UAF + repeated `call_rcu()` (`gran > 1`) or Credit2 lock-order inversion (`gran == 1`) on `ADDCPU` repair |
| `X44-0294-05` | `cpupool.c:1040` | `code-note` (D0) | high | low | high | `cpu_callback(CPU_DOWN_FAILED)` frees live `ppriv_old`/`vpriv_old` via `free_cpu_rm_data()` (UAF), leaks `mem->sr[]`, and re-runs `schedule_cpu_add()` on an unremoved CPU (Credit2 deadlock); cross-ref `XF44-0023` |

## Additional Non-Memory-Safety D0 Notes (Not Filed as Leads)

Documented in `LEDGER.tsv` and `CHECKLIST.md`:
- `cpupool_unassign_cpu_start()` (`532-562`): re-increments `c->refcnt` on retry (`cpu == cpupool_moving_cpu`) and omits `c != cpupool_cpu_moving` check (dom0-only refcount leak / pool overwrite).
- `cpupool_assign_cpu_locked()` (`454,463`): compares `cpupool_moving_cpu == cpu` instead of `cpumask_first(cpus)` for `gran > 1` (dom0-only leak).
- `cpupool_unassign_cpu()` (`620`): checks `(!c->cpupool_id && !cpu)` before `master_cpu = sched_get_resource_cpu(cpu)`, allowing CPU 0 removal from `cpupool0` when `gran > 1`.
- `cpupool_cpu_remove_prologue()` (`767-784`): leaves `cpu` stuck in `cpupool_locked_cpus` when returning `-ENODEV`/`-EBUSY` (or on `alloc_cpu_rm_data` `-ENOMEM`).
- `cpupool_unassign_cpu_helper()` (`580`): `debugtrace_printk` dereferences `cpupool_cpu_moving` outside `cpupool_lock` if `CONFIG_DEBUG_TRACE=y` (disabled in Qubes).
- `cpupool_gran_write()` (`1227`): `name + ulen - 1` forms a one-before-start pointer when `ulen == 0` (C UB, returns `-EINVAL`).

## Models Used

Recorded directly from this session's transcript (`PI_PROVIDER=ai-gateway`, `PI_MODEL=gemini/gemini-4-neon`, `PI_REASONING_LEVEL=xhigh`; no refusal fallbacks occurred):
- **Source reading & call-graph / XSM class check:** `ai-gateway/gemini/gemini-4-neon` (xhigh)
- **Per-function ledger & 12-class bug review:** `ai-gateway/gemini/gemini-4-neon` (xhigh)
- **Variant (`xenidx.py`) & upstream/tracker duplicate verification:** `ai-gateway/gemini/gemini-4-neon` (xhigh)
- **Deliverables (`LEDGER.tsv`, `LEDGER.times`, `CLASS.md`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`):** `ai-gateway/gemini/gemini-4-neon` (xhigh)

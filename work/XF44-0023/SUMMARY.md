# Summary - XF44-0023 (`X44-0023`)

Chunk: `X44-0023` | tree `r44` | class `G` | `xen/common/sched/core.c:2944-3514` (571 lines, 17 functions).

## Function Counts

| Category | Count |
|---|---:|
| Total functions | 17 |
| clean | 0 |
| lead | 0 |
| unreachable | 17 |
| not-built | 0 |

Ledger gate: `python3 /srv/lanes/xenwave/ledger_check.py X44-0023 LEDGER.tsv` -> `OK X44-0023 rows=17`.

## Leads by Confidence

- High: 0
- Medium: 0
- Low: 0

No security leads were found. All 17 functions in `xen/common/sched/core.c:2944-3514` are unreachable by an untrusted HVM/PVH qube, stub domain, or driver domain under Qubes OS defaults (`CONFIG_XSM` off -> dummy policy `XSM_PRIV` gates `do_sysctl`, `do_hypfs_op`, `do_platform_op`, and `XEN_DOMCTL_vm_event_op`; `CONFIG_PV_SHIM`, `CONFIG_MEM_PAGING`, and `CONFIG_MEM_SHARING` are off; five functions are boot-only `__init`).

## Reachability Note (`scope.tsv`)

`scope.tsv` classifies `xen/common/sched/core.c` as `G` because its earlier chunks (`X44-0021`, `X44-0022`) contain guest-reachable `do_sched_op`, `do_poll`, `do_set_timer_op`, and scheduler runtime paths. The tail slice reviewed here (`2944-3514`) contains only boot initialization, dom0 cpupool/CPU-hotplug administration, host ACPI sleep/resume hooks, the `'r'` debug keyhandler dump, and `wait()` (used solely by `vm_event_wait_slot()`, which cannot be reached without a dom0-attached `vm_event` ring).

## Non-Security / Dom0-Only Defects Noted

Three clear non-security bugs outside the threat model are documented in `FINDINGS.md` (not queued as security leads):
1. `free_cpu_rm_data()` (`core.c:3300-3307`) called on `CPU_DOWN_FAILED` (`cpupool.c:1040`) frees still-active `ppriv_old`/`vpriv_old` without `deinit_pdata()` and leaks `mem->sr[]` if `cpu_down()` fails after `cpupool.c`'s `CPU_DOWN_PREPARE` succeeded (dom0 CPU hotplug only; present in `r43`, `r44`, and upstream `HEAD`).
2. `alloc_cpu_rm_data()` (`core.c:3277-3284`) OOM unwind when `sr->granularity > 1` calls `sched_res_free()` -> `sched_free_unit_mem()` on a `sched_unit` whose `domain` is still `NULL`, dereferencing `NULL` at `core.c:401` (dom0 CPU hotplug/cpupool unassign with non-default granularity under OOM; present in `r43`, `r44`, and upstream `HEAD`).
3. `scheduler_init()` (`core.c:3021-3044`) misses `continue` after setting `schedulers[i] = NULL` on a missing mandatory callback (boot-only, unreachable with Qubes' built-in schedulers, already fixed upstream in commit `dd8d3dc9fa`).

## Model Record

All steps in this session (metadata inspection, source reading, caller/XSM tracing, ledger authoring, bug-class audit pass, upstream/r43 comparison, and summary/report writing) ran on:
- `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`; verified from session transcript, no refusal fallbacks occurred).

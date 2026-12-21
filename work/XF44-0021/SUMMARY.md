# Summary: XF44-0021 (`X44-0021`, `xen/common/sched/core.c:1-1447`)

## Counts
- Chunk: `X44-0021` (`r44`, class `G`, `xen/common/sched/core.c:1-1447`)
- Functions reviewed: 51
  - `clean`: 26
  - `lead`: 2
  - `unreachable`: 23
  - `not-built`: 0
- `ledger_check.py` result: `OK X44-0021 rows=51` (exit 0)
- `LEDGER.times`: 51 incremental UTC timestamps recorded (`2026-12-21T00:15:53Z` through `2026-12-21T00:38:54Z`).

## Leads by confidence
1. **High defect / Low trigger under Qubes defaults — `X44-0021-01` (`xen/common/sched/core.c:1429`, `vcpu_block`):** `vcpu_block()` (and accomplice `do_poll()` at `core.c:1468`, outside this chunk) calls `arch_vcpu_block(v)` -> `vmx_vcpu_block(v)` without undoing it on the abort path (`local_events_need_delivery()` or `do_poll` error). A single `HYPERVISOR_multicall` (`[SCHEDOP_poll(invalid_port), SCHEDOP_block]`) from an HVM/PVH driver domain with Intel VT-d posted interrupts (`iommu=intpost`) invokes `vmx_vcpu_block()` twice before `vmx_vmenter_helper()` (`vmx_pi_do_resume`), hitting `ASSERT(old_lock == NULL)` on debug builds or executing `list_add_tail()` on an already-linked node on release builds, corrupting `per_cpu(vmx_pi_blocking, cpu).list` into a self-loop / poisoned head pointer and causing a host hypervisor crash or hard IRQ-context hang. Low Qubes-default trigger rating because `iommu=intpost` is disabled by default in Xen and Qubes OS (`qubes-anaconda/qubesos.conf`). Unfixed in newest upstream Xen (`dev-qubes` / 4.23-unstable) and present identically in `r43`.
2. **High defect / Medium trigger under Qubes defaults (low severity impact) — `X44-0021-02` (`xen/common/sched/core.c:1054`, `sched_unit_move_locked`):** `sched_unit_move_locked()` transfers per-CPU `sched_urgent_count` from `unit->res->master_cpu` to `new_cpu` before `sched_migrate()`. Under Xen/Qubes' default `credit2` scheduler with >= 2 runqueues (>16 online pCPUs or multi-socket), `csched2_unit_migrate()` -> `migrate()` ignores `new_cpu` and places the unit on the next pCPU via `cpumask_cycle(trqd->pick_bias, ...)`, so subsequent wakeup/teardown decrements `sched_urgent_count` on the wrong pCPU; under `sched-gran > 1`, secondary vCPUs' `v->processor` values are ignored altogether. Because `sched_has_urgent_vcpu()` treats any non-zero count (including negative underflow) as true, affected pCPUs are permanently barred from entering C-states deeper than C1 for the rest of host uptime (power/thermal impact only; no crash or memory corruption). Also noted a related variant in `credit2.c:2648-2680` (`migrate()` non-running path). Unfixed in newest upstream Xen and present identically in `r43`.

## Additional dom0-only non-security bugs observed (unreachable by guests, recorded in ledger)
- `sched_alloc_unit_mem` (`core.c:472`) -> `sched_free_unit_mem` (`core.c:401`): under `NR_CPUS=256`, `zalloc_cpumask_var()` OOM failure passes `unit` with `unit->domain == NULL` into `sched_free_unit_mem()`, causing a NULL dereference (same in `alloc_cpu_rm_data` -> `sched_res_free` at `core.c:2788,3280`).
- `sched_move_domain_cleanup` (`core.c:679`): calls `xfree(old_unit)` without freeing the three dynamically allocated `cpumask_var_t` masks (`NR_CPUS=256 > 128`).
- `sched_destroy_vcpu` (`core.c:863-869`) -> `sched_free_unit` (`core.c:428-439`): under `sched-gran > 1`, `complete_domain_destroy` does not unlink `v->next_in_list`, so `sched_free_unit` counts higher vCPUs (`cnt > 0`) and leaks `struct sched_unit` and its 3 cpumasks.
- `sched_domain_insert_unit` (`core.c:487-488`): loop checks `(*prev_unit)->next_in_list->unit_id` instead of `(*prev_unit)->unit_id` (already fixed in newest upstream commit `999c22e481`).

## Scope note review (`scope.tsv`)
`scope.tsv` correctly classifies `xen/common/sched/core.c` as `G`. However, its generic `G01` note mentions hypercall dispatch and guest-memory copy helpers, which live in later chunks (`X44-0022` / `X44-0023`); lines `1-1447` contain no direct guest-memory copies or hypercall dispatchers, and instead contain 28 guest-reachable scheduling/runstate/blocking/migration helpers plus 23 dom0/boot-only helpers.

## Models used
- Source audit, caller/input tracing, 12-class checklist, duplicate/variant analysis, ledger validation, and report generation: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, 100% of assistant turns in session transcript; no refusal fallbacks occurred).
- Note: Per standing rules, no fix code or public prose was written in this lane (defensive source audit only).

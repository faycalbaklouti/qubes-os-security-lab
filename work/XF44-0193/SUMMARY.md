# Summary: XF44-0193 (Chunk X44-0193)

Chunk: `X44-0193` | tree `r44` | `xen/common/sched/credit.c:1377-2318` (942 lines, 11 functions)

## Function Counts (`LEDGER.tsv`)

- Functions reviewed: 11 / 11 (`ledger_check.py`: `OK X44-0193 rows=11`)
- `clean`: 0
- `lead`: 5 (`csched_acct`, `csched_tick`, `csched_load_balance`, `csched_schedule`, `csched_dump_pcpu`)
- `unreachable`: 6 (`csched_runq_steal`, `csched_dump_unit`, `csched_dump`, `csched_global_init`, `csched_init`, `csched_deinit`)
- `not-built`: 0

## Scope and Reachability Finding (`scope.tsv`)

`scope.tsv` lists `xen/common/sched/credit.c` as class `G`, but both `trees/r44/xen/.config` and `trees/r43/xen/.config` set `CONFIG_SCHED_CREDIT2_DEFAULT=y` and `CONFIG_SCHED_DEFAULT="credit2"`. No Qubes OS repository overrides `sched=` to `credit` or creates a credit cpupool, and guests cannot call `XEN_SYSCTL_cpupool_op` (`XSM_PRIV` / dom0-only). Under Qubes defaults, `csched_global_init` is boot-only (`__init`), `csched_init`/`csched_deinit`/`csched_dump*` are dom0-only, and the runtime credit scheduler is inactive unless dom0 explicitly selects `sched=credit` or creates a credit cpupool.

## Leads by Confidence (7 leads across 5 functions)

All 7 leads have `trigger under Qubes defaults: low` because `credit` is inactive under Qubes defaults (`CONFIG_SCHED_DEFAULT="credit2"`). Six of the seven also require dom0 actions (cpupool CPU removal, cap + cpupool move, or debug key `'r'`); only `X44-0193-05` is directly guest-triggerable (via `VCPUOP_down`) once `sched=credit` is enabled.

### High defect confidence (5 leads)
1. `X44-0193-07` (`xen/common/sched/credit.c:2086`, `csched_dump_pcpu`) — `defect: high`, `trigger under Qubes defaults: low`: deterministic hypervisor NULL-pointer dereference when debug key `'r'` (`schedule_dump(NULL)`) runs on a `sched=credit` host with any free CPU in `cpupool_free_cpus` (`sr->sched_priv == NULL`). Unfixed in `r44`, `r43`, and upstream 4.23-unstable; identical variant exists in `null_dump_pcpu` (`null.c:959, 969`).
2. `X44-0193-02` (`xen/common/sched/credit.c:1397`, `csched_acct`) — `defect: high`, `trigger under Qubes defaults: low`: AB-BA hard deadlock with IRQs disabled when `csched_deinit_pdata` (`551, 570`) calls `kill_timer(&prv->master_ticker)` while holding `prv->lock` and `csched_acct` runs on the removed last pCPU waiting for `prv->lock`. Unfixed in `r44`, `r43`, and upstream 4.23-unstable; same variant exists in `rt.c:rt_deinit_pdata` -> `move_repl_timer` (`777`).
3. `X44-0193-03` (`xen/common/sched/credit.c:1588`, `csched_tick`) — `defect: high`, `trigger under Qubes defaults: low`: incomplete race fix (`ea1d785a5f`, absent in `r43`) against `schedule_cpu_rm` (`core.c:3380-3381`) leaves two hypervisor NULL-pointer dereference windows (`prv == NULL` after `if (!spc)` at `1588-1592`, and re-fetched `spc == NULL` in `csched_runq_sort` at `1337, 1345`). Unfixed in `r44`, `r43`, and upstream 4.23-unstable.
4. `X44-0193-04` (`xen/common/sched/credit.c:1788`, `csched_load_balance`) — `defect: high`, `trigger under Qubes defaults: low`: unlocked dereference of `CSCHED_PCPU(peer_cpu)->nr_runnable` before `pcpu_schedule_trylock` (`1801`) and `online` re-check (`1813`) races with `schedule_cpu_rm` clearing `sr->sched_priv = NULL` and calling `xfree(pcpu)` without RCU (`core.c:3381, 3395`), causing hypervisor NULL dereference / UAF read / type confusion. Unfixed in `r44`, `r43`, and upstream 4.23-unstable.
5. `X44-0193-01` (`xen/common/sched/credit.c:1544`, `csched_acct`) — `defect: high`, `trigger under Qubes defaults: low`: unlocked `test_and_clear_bit(CSCHED_FLAG_UNIT_PARKED)` + `sched_unit_unpause()` in `csched_unit_remove` (`1074-1078`) races with `csched_acct` (`1523-1554`) under `prv->lock`, allowing double `sched_unit_unpause()` (`v->pause_count == -1`) or leaked pause (`+1`) during `sched_move_domain` of a capped domain. Unfixed in `r44`, `r43`, and upstream 4.23-unstable.

### Medium defect confidence (1 lead)
6. `X44-0193-05` (`xen/common/sched/credit.c:1993`, `csched_schedule`) — `defect: medium`, `trigger under Qubes defaults: low`: when `!unit_runnable_state(snext->unit)` drops a dequeued/stolen unit (guest-triggerable via `VCPUOP_down` if `sched=credit` is active), `spc->nr_runnable` leaks (+1 per hit; fixed post-4.22 in upstream `314d360390`, still present in `r44` and `r43`) and `migrated = true` is not reset across loop iterations (misapplying `migrated` to the next unit while skipping `vcpu_move_irqs()` for the stolen unit; still unfixed in `r44`, `r43`, and upstream 4.23-unstable).

### Low defect confidence (1 lead)
7. `X44-0193-06` (`xen/common/sched/credit.c:1935`, `csched_schedule`) — `defect: low`, `trigger under Qubes defaults: low`: `CSCHED_MIN_TIMER` (`credit.c:59`) uses raw `100` (ns instead of `MICROSECS(100)`) and line `1935` compares `runtime < CSCHED_MIN_TIMER` instead of `tslice < CSCHED_MIN_TIMER`, cutting ratelimit timers short to 100 ns when `runtime < 100 ns` and failing to clamp short `prv->ratelimit - runtime`. Unfixed in `r44`, `r43`, and upstream 4.23-unstable.

## Model Record (from session transcript)

- Session transcript: `/root/.omo/agent/sessions/--srv-lanes-XF44-0193--/2026-12-21T03-38-50-147Z_01a296ae-39a3-70fc-840f-26fad1d1feb8.jsonl`
- Finding, source review, caller/variant/duplicate verification, ledger/checklist/findings/summary authoring: `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; 100% of assistant messages, no refusal fallbacks).
- Patch, public text, lab tests: none (source-review-only lane; no patches or public submissions produced).

# Summary - XF44-0195 (`X44-0195`)

Chunk: `X44-0195` | tree `r44` | class `G` | `xen/common/sched/credit2.c:1496-2909` (1,414 lines, 23 functions).

## Function Counts

| Category | Count |
|---|---:|
| Total functions | 23 |
| clean | 18 |
| lead | 3 |
| unreachable | 1 |
| not-built | 1 |

- `not-built` (1): `csched2_unit_check` (guarded by `#ifndef NDEBUG`, compiled out since `# CONFIG_DEBUG is not set`).
- `unreachable` (1): `csched2_alloc_udata` (invoked only during dom0 domain/vCPU creation, cpupool moves, and pCPU bringup).
- `clean` (18): `is_preemptable`, `tickle_score`, `runq_tickle`, `reset_credit`, `burn_credits`, `park_unit`, `unit_grab_budget`, `unit_return_budget`, `unpark_parked_units`, `do_replenish`, `replenish_domain_budget`, `csched2_unit_sleep`, `csched2_unit_wake`, `csched2_unit_yield`, `csched2_context_saved`, `consider`, `unit_is_migrateable`, `csched2_unit_migrate`.
- `lead` (3): `csched2_res_pick` (`X44-0195-01`, `X44-0195-02`), `migrate` (`X44-0195-02`, `X44-0195-03`), `balance_load` (`X44-0195-02`).

Ledger gate: `python3 /srv/lanes/xenwave/ledger_check.py X44-0195 LEDGER.tsv` -> `OK X44-0195 rows=23`.

## Leads by Confidence

- **High defect, Low trigger under Qubes defaults (2):**
  - `X44-0195-01` (`xen/common/sched/credit2.c:2545`): `csched2_res_pick()` omits `min_rqd = min_s_rqd` in its soft-affinity branch (`2497-2518`), causing line `2546` to overwrite a *different* runqueue's `pick_bias` with a CPU belonging to `min_s_rqd`. Because `cpu_runqueue_match()` uses `rqd->pick_bias` as the runqueue's topology representative and `csched2_deinit_pdata()` only resets `pick_bias` on the offlined CPU's own runqueue, subsequent dom0 CPU offlining + re-addition triggers `BUG_ON(cpu_to_socket(peer_cpu) == XEN_INVALID_SOCKET_ID)` at `credit2.c:871`. Unfixed in `r43`, `r44`, and upstream `HEAD` (`119f9b8f47`). Requires soft affinity + multi-runqueue host; host-crash escalation requires dom0 CPU hotplug.
  - `X44-0195-02` (`xen/common/sched/credit2.c:2765`): `balance_load()` drops `read_unlock(&prv->lock)` (`2755`), reads stale last-iterated `st.orqd` (not `max_delta_rqd`) unlocked at `2765-2777`, then trylocks `max_delta_rqd->lock` (`2805`) and checks `st.orqd->id < 0` (`2809`), while `csched2_free_pdata()` (`4136-4144`) frees `rqd` synchronously with `xfree(rqd)` (no RCU) and never sets `rqd->id = -1`; likewise `migrate()` (`2642`) stores raw `trqd` in `svc->migrate_rqd`, which `csched2_res_pick()` (`2403`) later dereferences without checking whether `trqd` is still live. Unfixed in `r43`, `r44`, and upstream `HEAD` (`119f9b8f47`). UAF requires concurrent dom0 CPU offlining or cpupool CPU unassignment emptying a runqueue.
- **Medium defect, High trigger under Qubes defaults (1 — duplicate of XV-003 / V-003-01 & X44-0021-02):**
  - `X44-0195-03` (`xen/common/sched/credit2.c:2664`): `migrate()` moves non-running units to a pCPU picked by `cpumask_cycle(trqd->pick_bias, ...)` without updating `per_cpu(sched_urgent_count)` when called from `balance_load()`, and overrides `new_cpu` already committed to `trqd->pick_bias` when called from `sched_unit_move_locked()` -> `csched2_unit_migrate()`. Permanently drifts `sched_urgent_count` to `+1`/`-1`, preventing deep C-states on affected CPUs (power/latency only, no crash or isolation impact). Duplicate of `X44-0021-02` / `V-003-01` (already `confirmed-source`, non-security).

## Reachability Note (`scope.tsv`)

`scope.tsv` classifies `xen/common/sched/credit2.c` as class `G` ("core services every hypercall and exit path uses..."). This matches the chunk: `credit2` is the Qubes default scheduler (`CONFIG_SCHED_DEFAULT="credit2"`), and 21 of the 23 functions in `1496-2909` are built and reachable on guest execution/scheduling paths (`csched2_unit_check` is not built in release builds; `csched2_alloc_udata` is dom0/boot-only; the 6 CPU-cap budget functions `park_unit`, `unit_grab_budget`, `unit_return_budget`, `unpark_parked_units`, `do_replenish`, `replenish_domain_budget` are built and guest-driven once a cap exists, though Qubes defaults do not configure CPU caps).

## Non-Security / Dom0-Only Notes

Two dom0-only CPU-cap bugs outside the guest threat model are noted at the end of `FINDINGS.md`:
1. `replenish_domain_budget()` (`2153`) can re-arm `sdom->repl_timer` after `csched2_dom_cntl(cap=0)` calls `stop_timer()` (`3079`).
2. `csched2_unit_remove()` (`3259`) does not unlink `svc->parked_elem` from `sdom->parked_units` or clear `_VPF_parked` during dom0 `sched_move_domain()`, risking a UAF if `replenish_domain_budget()` runs before `csched2_free_domdata()` calls `kill_timer()`.

## Comparison with `r43`

Across lines `1496-2909` (`r43` lines `1489-2902`), the only difference between `r44` and `r43` is the `static` linkage qualifier added to `burn_credits()`. All findings apply identically to `r43`.

## Model Record

All steps in this session (metadata inspection, sequential source review, caller and locking analysis, `LEDGER.tsv` authoring, bug-class audit in `CHECKLIST.md`, duplicate/variant analysis via `xenidx.py` and upstream git history in `FINDINGS.md`, `ledger_check.py` verification, and `SUMMARY.md`/`STATUS` authoring) ran on:
- `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`; verified from session environment `PI_PROVIDER`/`PI_MODEL`/`PI_REASONING_LEVEL` and transcript, no refusal fallbacks occurred).

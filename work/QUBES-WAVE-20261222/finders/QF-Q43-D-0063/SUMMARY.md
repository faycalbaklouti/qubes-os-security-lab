# Audit Summary: Q43-D-0063

- **Chunk:** `Q43-D-0063` (`qubes-core-admin/qubes/qmemman/systemstate.py:1-559`, tree `r43`, class `R43D`)
- **Exact model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)

## Function Verdict Counts

| Category | Count |
|---|---:|
| Total functions | 17 |
| clean | 7 |
| lead | 10 |
| unreachable | 0 |
| not-built | 0 |

Clean functions (7): `SystemState.__init__`, `SystemState.init`, `SystemState.get_xs_path`, `SystemState.add_domain`, `SystemState.del_domain`, `SystemState.refresh_mem_actual`, `SystemState.inhibit_balloon_up` (dead condition noted as non-security logic bug).

Lead-associated functions (10): `SystemState.get_free_xen_mem`, `SystemState.clear_outdated_error_markers`, `SystemState.mem_set`, `SystemState.do_balloon`, `SystemState.do_balloon_dom`, `SystemState.refresh_meminfo`, `SystemState.is_balance_req_significant`, `SystemState.print_stats`, `SystemState.debug_stuck_balance`, `SystemState.do_balance`.

## Leads Grouped by Confidence

Total leads: **6** (all 6 also present in `r44`).

### High Confidence (4)
- **Q43-D-0063-01** (`systemstate.py:538`): Uncapped stuck-balance fallback raises `xc.domain_setmaxmem` above `dom.mem_max` (permanent `maxmem` bypass / host RAM theft) and can shrink acceptors including dom0 below `dom.mem_actual`, amplified by `MEM_OVERHEAD_FACTOR` scaling asymmetry in `get_free_xen_mem:89-100`. *(New security impact & `MEM_OVERHEAD_FACTOR` trigger; downward shrink previously in tracker-only `qmemman-balance-guards`, upward overshoot noted as benign glitch in `1006-withdraw`.)*
- **Q43-D-0063-02** (`systemstate.py:469`): Guest bypass of stuck-domain exclusion (`slow_memset_react` unused anywhere, exact-equality `prev_mem == dom.mem_actual` checks in `debug_stuck_balance` and `do_balloon`, and guest-resettable `no_progress` in `clear_outdated_error_markers`) enables persistent `GLOBAL_LOCK` starvation, VM-start DoS, stale `qmemman-avail-mem`, and dom0 syslog flooding at default `WARNING` level. *(New.)*
- **Q43-D-0063-03** (`systemstate.py:394`): Unbounded guest `memory/meminfo` integer causes persistent `OverflowError` across `do_balance`, `do_balloon`, `do_balloon_dom`, `clear_outdated_error_markers`, and `print_stats` (including eager evaluation for paused/`no_progress` domains), wedging `qmemman` system-wide; cross-repo sibling confirmed in `qubes/vm/qubesvm.py:2907-2925` (`QubesVM.get_pref_mem`). *(Duplicate of tracker `ADV:06`, still unfixed in `r43` and `r44`.)*
- **Q43-D-0063-04** (`systemstate.py:429`): Unthrottled guest `memory/meminfo` watch handler plus `is_balance_req_significant` surplus term (`abs(xenfree - 50 MiB) > 150 MiB`) allows continuous full `do_balance()` / `mem_set()` spam across all domains under `GLOBAL_LOCK`. *(Related to closed perf PR `qubes-core-admin#1006`; adversarial guest flood unfixed in `r43` and `r44`.)*

### Medium Confidence (2)
- **Q43-D-0063-05** (`systemstate.py:195`): Unclamped `mem_set` writes negative `memory/target` (and stores negative `last_target`, swallowing `xc` errors) when `algo.balloon` overshoots via `REQ_SAFETY_NET_FACTOR = 1.05` on high-actual/low-pref donors (occurs at default `maxmem = 4000 MiB`). *(New.)*
- **Q43-D-0063-06** (`systemstate.py:312`): `do_balloon_dom` divides `dom.mem_actual` before `refresh_mem_actual` (`TypeError` on `None` via ineffective `getattr(dom, "mem_actual", 0)`) and indexes `dom_dict[domid]` without presence check (`KeyError`). *(New — missed by tracker `qmemman-balance-guards`.)*

### Low Confidence (0)
- None.

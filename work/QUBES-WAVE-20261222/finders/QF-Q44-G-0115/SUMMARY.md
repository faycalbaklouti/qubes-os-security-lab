# Summary: QF-Q44-G-0115 (`Q44-G-0115`, `qubes-core-admin/qubes/qmemman/systemstate.py:1-633`, tree `r44`)

## Audit Counts

| Metric | Count |
|---|---:|
| Total functions in chunk | 20 |
| `clean` | 14 |
| `lead` (functions in `LEDGER.tsv`) | 6 |
| `unreachable` | 0 |
| `not-built` | 0 |
| Distinct leads in `FINDINGS.md` | 5 |

Note on function-to-lead mapping: the 6 `lead` rows in `LEDGER.tsv` map to 5 distinct leads in `FINDINGS.md`:
- `SystemState.refresh_meminfo` -> `Q44-G-0115-01`
- `SystemState.do_balance` -> `Q44-G-0115-02` (and shares `GLOBAL_LOCK` stall loop with `Q44-G-0115-04`)
- `SystemState.mem_set` -> `Q44-G-0115-03`
- `SystemState.clear_outdated_error_markers` + `SystemState.debug_stuck_balance` -> `Q44-G-0115-04`
- `SystemState.do_balloon` -> `Q44-G-0115-05`

## Leads Grouped by Confidence

### High Confidence (4)

| Lead ID | Location | Boundary | Status vs History / Tracker | Summary |
|---|---|---|---|---|
| `Q44-G-0115-01` | `qubes-core-admin/qubes/qmemman/systemstate.py:459` | `guest -> dom0` | Already in tracker (`ADV:06-LOW-DOS`); unfixed in `r44` and `r43` | Unbounded guest `memory/meminfo` (`>=306` digits) persists in `dom.mem_used` and causes `OverflowError` in `algo.pref_mem()` on all subsequent `do_balance()` and `do_balloon()` calls. |
| `Q44-G-0115-02` | `qubes-core-admin/qubes/qmemman/systemstate.py:612` | `guest -> dom0` | Partially in tracker (`qmemman-balance-guards`, `1006-withdraw` as reliability edge cases); unfixed in `r44` and `r43`; guest-timed `maxmem` bypass novel | Unclamped `do_balance()` timeout fallback (`get_free_xen_mem() + dom.mem_actual - XEN_FREE_MEM_LEFT`) can exceed `dom.mem_max` (raising Xen `xc.domain_setmaxmem()` past configured `maxmem` when a donor releases RAM during sleep #5) or shrink waiting acceptors (including `dom0`) below `mem_actual`. |
| `Q44-G-0115-04` | `qubes-core-admin/qubes/qmemman/systemstate.py:232` | `guest -> dom0` | New (unfixed in `r44` and `r43`) | Guest bypasses `no_progress` exclusion either by reporting high `meminfo` (`clear_outdated_error_markers:232`) or by releasing 4 KiB per balance cycle (hitting unused `slow_memset_react` in `debug_stuck_balance:561`), repeatedly holding `GLOBAL_LOCK` for 0.5 s and aborting balancing. |
| `Q44-G-0115-05` | `qubes-core-admin/qubes/qmemman/systemstate.py:318` | `guest -> dom0` | New (unfixed in `r44` and `r43`) | Exact-equality stuck check (`prev_mem == dom.mem_actual`) in `do_balloon()` lets a guest trickling 4 KiB per 0.1 s evade `no_progress`, diluting balloon requests to honest donors until `CHECK_DELTA` (300 MiB / 3 s) fails new VM starts. |

### Medium Confidence (1)

| Lead ID | Location | Boundary | Status vs History / Tracker | Summary |
|---|---|---|---|---|
| `Q44-G-0115-03` | `qubes-core-admin/qubes/qmemman/systemstate.py:247` | `guest -> dom0 -> peer qube` | New (unfixed in `r44` and `r43`) | `mem_set()` has no lower-bound clamp; when `algo.balloon()` applies `REQ_SAFETY_NET_FACTOR = 1.05` at `scale ~ 1.0` to a large idle donor (`>= 3880 MiB`), `val` drops below `16 MiB` (or `< 0` above `4200 MiB`), writing a negative `memory/target` to XenStore and setting near-zero/negative `maxmem`. |

### Low Confidence (0)

None.

## Notable Clean / Non-Security Observations

- `SystemState.save_mem` (`96-113`) and `SystemState.release_unclaimed_mem` (`131-140`), added in `r44` (PR #810), contain functional bugs (`int != str` at line 99 always returning `False`, list indexed by string `"maxmem_kb"` at line 102, and `%d` on string `domid` at line 138). Already documented in `proofs/QubesOS__qubes-core-admin__810-reboot-followup/`; no cross-boundary security impact.
- `SystemState.inhibit_balloon_up` (`270-281`) is dead code because `refresh_mem_actual()` sets `mem_actual = max(mem_current, last_target)`, so `mem_actual + 200 KiB < last_target` is always `False`; Xen memory overcommit is prevented independently by `get_free_xen_mem()` deducting `assigned_but_unused`.

## Verification & Model Info

- Ledger gate: `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0115 LEDGER.tsv` -> `OK Q44-G-0115 rows=20` (exit 0).
- Model run: `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`).

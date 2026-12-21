# Summary: XF44-0197 (`X44-0197`)

- **Chunk:** `X44-0197` | tree `r44` | class `G` | `xen/common/sched/private.h:1-673`
- **Status:** `done: 46 functions, 0 leads`

## Function Counts

| Category | Count |
|---|---:|
| Total functions | 46 |
| `clean` | 23 |
| `lead` | 0 |
| `unreachable` | 23 |
| `not-built` | 0 |

## Leads by Confidence

- **High:** 0
- **Medium:** 0
- **Low:** 0

No security leads were found in `xen/common/sched/private.h:1-673`.

## Key Audit Notes

- All 46 functions were audited in source order with per-function timestamps in `LEDGER.times` and passed `ledger_check.py X44-0197 LEDGER.tsv` (`OK X44-0197 rows=46`).
- All 12 bug classes (a-l) were checked and documented in `CHECKLIST.md`.
- **XSA-453 check (`197ecd838a`):** All 6 `sched_lock` variants retain `static always_inline` and `block_lock_speculation()`. `pcpu_schedule_trylock` (`private.h:285-295`) was not changed by XSA-453 (`static inline` instead of `always_inline`, though GCC 14.3.1 inlined it at both call sites per `meta/r44/build/dwarf-functions.tsv:8534-8535`, and lacks `lock_evaluate_nospec` on its secondary `lock == get_sched_res(cpu)->schedule_lock` check), but its only callers are `credit.c:1801` and `null.c:902` (both inactive under Qubes default `CONFIG_SCHED_DEFAULT="credit2"`) and `->schedule_lock` is rewritten only on boot/hotplug/dom0 cpupool ops (`core.c:2826,3213,3291,3375,3386`), so it is not a lead under the Qubes threat model.
- **`scope.tsv` reachability check:** Class `G` is accurate (23/46 functions run on guest scheduling paths in `core.c`/`credit2.c`), though the generic G10 note mentions console/guest debug output which does not apply to `private.h`, and `credit.c`-only helpers (`pcpu_schedule_lock`, `sched_unit_pause_nosync`, `sched_unit_unpause`) are unreachable under Qubes default `credit2` alongside `null.c`-only `is_unit_online`.
- **Comparison with `r43` and upstream `xen`:** `r43` differs only by `#ifdef CONFIG_SYSCTL` around `adjust_global` / `sched_adjust_cpupool`. Upstream `dev-qubes` refactors `struct scheduler` to split out `struct sched_ops` (`58db743e3b`) with no security fixes since XSA-453.

## Model Record (from session transcript)

- **Audit, caller tracing, bug-class verification, and internal lane artifacts (`LEDGER.tsv`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`):** `ai-gateway/gemini/gemini-4-neon` (`reasoning: xhigh`, 100% of turns, no refusal fallbacks; verified from session transcript `2026-12-21T03-44-25-130Z_01a296b3-562a-7d8b-9708-1a14459963de.jsonl`).

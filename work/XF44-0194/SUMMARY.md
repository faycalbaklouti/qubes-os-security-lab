# Summary — XF44-0194 (`X44-0194`, `xen/common/sched/credit2.c:1-1495`)

## Scope
- Chunk: `X44-0194` | tree `r44` (Xen 4.22.0 + Qubes `main` queue) | class `G` | `xen/common/sched/credit2.c:1-1495` (1,495 lines, 33 functions, all `built=yes`, no Qubes patches).
- Build config checked (`/srv/lanes/xenwave/trees/r44/xen/.config`): `CONFIG_SCHED_CREDIT2=y`, `CONFIG_SCHED_CREDIT2_DEFAULT=y`, `CONFIG_SCHED_DEFAULT="credit2"`, `CONFIG_HAS_SCHED_GRANULARITY=y`, `CONFIG_DEBUG` unset, `CONFIG_XSM` unset (dummy policy).

## Counts
- Total functions: `33`
- `clean`: `24`
- `lead`: `0`
- `unreachable`: `9` (`cpu_nr_siblings`, `parse_credit2_runqueue`, `csched2_dom`, `same_node`, `same_socket`, `same_core`, `cpu_runqueue_match`, `cpu_runqueue_siblings_match`, `cpu_add_to_runqueue`)
- `not-built`: `0`

## Leads by Confidence
- High: `0`
- Medium: `0`
- Low: `0`
- None (`No leads`).

## `scope.tsv` Reachability Check
- Class `G` is correct for `xen/common/sched/credit2.c` and for 24 of the 33 functions in lines 1-1495 because Credit2 is the default Qubes OS scheduler reached on guest VMEXITs, timers, event channels, and `SCHEDOP_*` calls.
- The generic `scope.tsv` note's trailing clause (`guest debug output reaches the console code`) does not apply to `credit2.c`.
- 9 of the 33 functions in lines 1-1495 are strictly boot, physical CPU hotplug, or dom0-only (`parse_credit2_runqueue`, release-build `csched2_dom`, and the 7 `csched2_alloc_pdata` -> `cpu_add_to_runqueue` topology helpers), and none of the 24 guest-reachable functions accept direct guest-supplied values.

## Comparison with `r43` and Upstream (`dev-qubes`)
- Diffing `r43` against `r44` on `xen/common/sched/credit2.c:1-1495` shows only header cleanup and moving `cpu_nr_siblings()` locally into `credit2.c` (upstream commit `188d568db8`); all other 32 functions in this chunk are identical.
- Recent upstream commits in `/srv/qubes-lab/repos/xen` (`dev-qubes`) include `e4da182973` (`runq_candidate` migration-resistance stall under nested virt, outside lines 1-1495) and `c38d91f173` (dropping `*_UNIT_CHECK()` macros); no defect in lines 1-1495 was missed.

## Verification
- `python3 /srv/lanes/xenwave/ledger_check.py X44-0194 /srv/lanes/XF44-0194/LEDGER.tsv` -> `OK X44-0194 rows=33` (exit 0).
- `LEDGER.times` records all 33 functions in exact source order with incremental UTC timestamps (`2026-12-21T03:45:18Z` through `2026-12-21T03:54:34Z`).
- Bug-class pass (`a`–`l`) recorded in `CHECKLIST.md`; zero leads recorded in `FINDINGS.md`.

## Model Record
- Source review, function ledgering, bug-class pass (`a`–`l`), `r43`/upstream comparison, verification, and lane summary: `ai-gateway/gemini/gemini-4-neon` (`reasoning: xhigh`, 100% of assistant turns from session transcript, no refusal fallbacks).
- No submitted code or public prose was produced (defensive source review lane only).

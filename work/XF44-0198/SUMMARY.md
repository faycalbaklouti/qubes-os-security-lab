# Summary — XF44-0198 (Chunk X44-0198)

## Scope
- Tree: `r44` (Xen 4.22.0 + Qubes `main` patch queue)
- Class: `G` (`G10 other guest-reachable core code`)
- Files reviewed (1,337 lines, 75 functions):
  - `xen/common/smp.c:1-114` (3 functions)
  - `xen/common/softirq.c:1-151` (9 functions)
  - `xen/common/spinlock.c:1-809` (51 functions)
  - `xen/common/tasklet.c:1-263` (12 functions)

## Counts
- Total functions: `75`
- `clean`: `42`
- `lead`: `0`
- `unreachable`: `13`
- `not-built`: `20`

## Leads by confidence
- High: `0`
- Medium: `0`
- Low: `0`

## Scope and verification notes
- `ledger_check.py X44-0198 LEDGER.tsv`: `OK X44-0198 rows=75` (`LEDGER.times` has 75 incremental UTC timestamps).
- `scope.tsv` class `G` matches the file-level reachability of all four files; within them, 20 `spinlock.c` functions are excluded from Qubes' `xen/.config` (`CONFIG_DEBUG_LOCKS` and `CONFIG_DEBUG_LOCK_PROFILE` unset), and 13 built functions are restricted to boot, host shutdown/crash, CPU hotplug, dom0-only paths, or have zero callers (`_nrspin_trylock`).
- No leads were found in built guest-, stub-domain-, or driver-domain-reachable code across bug classes a–l. (A minor uninitialized tail in `elem.name[40]` in `spinlock_profile_ucopy_elem()` at `spinlock.c:703-717` is both unbuilt and dom0-only under `XEN_SYSCTL_lockprof_op`, outside the threat model.)

## Model record
- Transcript: `/root/.omo/agent/sessions/--srv-lanes-XF44-0198--/2026-12-21T03-44-29-594Z_01a296b3-679a-731c-a081-51521fa66071.jsonl`
- Source reading, caller tracing, ledger authoring, bug-class analysis, checklist, findings, and summary: `ai-gateway/gemini/gemini-4-neon` (all assistant turns; no refusal fallback triggered).

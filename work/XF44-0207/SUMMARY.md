# Summary — XF44-0207 (Chunk X44-0207)

Chunk: `X44-0207` (`r44`, class `G`, 640 lines, 32 functions)
Files: `xen/include/xen/rcupdate.h:1-182`, `xen/include/xen/rwlock.h:1-458`

## Counts
- Functions reviewed: 32
- Clean: 21
- Lead: 2
- Unreachable: 0
- Not-built: 9 (`_read_lock_irq`, `_read_unlock_irq`, `_rw_is_locked`, `_write_lock_irq`, `_write_trylock`, `_write_unlock_irq`, `read_lock_irq`, `write_lock_irq`, `_percpu_rwlock_owner_check`)

## Leads by Confidence
- Defect high / Trigger under Qubes defaults low:
  - `X44-0207-01` (`xen/include/xen/rwlock.h:415`): `_percpu_read_unlock` places `smp_wmb()` after `this_cpu_ptr(per_cpudata) = NULL` with no preceding release barrier (missed by XSA-314).
  - `X44-0207-02` (`xen/include/xen/rwlock.h:431`): `_percpu_write_unlock` clears `percpu_rwlock->writer_activating = 0` before `write_unlock()` with no preceding release barrier (missed by XSA-314).

## Reachability (`scope.tsv`) Check
- `scope.tsv` class `G` is accurate for both headers: all 5 inline functions in `rcupdate.h` and 18 of 27 inline functions in `rwlock.h` are compiled into `r44` and reached on guest hypercall/MMIO/p2m/grant/scheduler paths; 9 inline functions in `rwlock.h` are uncompiled (`built=no`, unused or `NDEBUG`).

## Model Record
- Finding, source audit, checklist, duplicate/variant checks, and report writing: `ai-gateway/gemini/gemini-4-neon:xhigh` (no refusal fallbacks; no fix code or submission prose written).

# Findings — X44-0191 (`xen/common/rwlock.c:1-167`)

No leads.

## Why the bug-class pass found nothing

`xen/common/rwlock.c` contains only four internal synchronization primitives (`rspin_until_writer_unlock`, `queue_read_lock_slowpath`, `queue_write_lock_slowpath`, `_percpu_write_lock`) that take hypervisor lock pointers (`rwlock_t *`, `percpu_rwlock_t *`, `percpu_rwlock_t **`) and accept no guest-controlled data, sizes, handles, or indices.

- **Locking and memory ordering (x86_64 Qubes defaults):** Contended readers and writers serialize on the FIFO ticket spinlock `&lock->lock`, removing tentative `_QR_BIAS` while queued (`rwlock.c:33`), guarding against unfair stealing writers via `rspin_until_writer_unlock` (`rwlock.c:53-54`), and publishing `_QW_WAITING` before draining active readers (`rwlock.c:89-110`). `_percpu_write_lock` serializes writers via `_write_lock`, pairs `writer_activating = 1; smp_mb();` (`rwlock.c:140-141`) with `_percpu_read_lock`'s `smp_mb()` (`xen/include/xen/rwlock.h:369-372`), reloads remote per-CPU pointers across `cpu_relax()` (`pause` with memory clobber), and scans `cpu_online_map` safely while per-CPU area freeing is RCU-deferred (`xen/common/percpu.c:69`).
- **IRQ nesting (`ASSERT(!in_irq())` at `rwlock.c:144`):** Both users of `percpu_write_lock` (`grant_write_lock` in `xen/common/grant_table.c` and `_mm_write_lock`/`p2m_lock` in `xen/arch/x86/mm/mm-locks.h`) are invoked only from hypercall, VM-exit, or domain-management contexts, not hard IRQ handlers, so `this_cpu(percpu_rwlock_readers)` cannot nest in release builds where `ASSERT` is compiled out.
- **XSA-453 completeness:** Every caller of `queue_read_lock_slowpath`, `queue_write_lock_slowpath`, and `_percpu_write_lock` passes through `block_lock_speculation()` (`lfence` under `CONFIG_SPECULATIVE_HARDEN_LOCK=y`) in `xen/include/xen/rwlock.h` (or immediately via `spin_lock()` in `xen/arch/x86/hvm/vpt.c:177-178`).
- **Tree comparison:** `xen/common/rwlock.c` is byte-identical across `r43`, `r44`, and newest upstream `dev-qubes` (`/srv/qubes-lab/repos/xen`).

## `scope.tsv` reachability check

- **Class (`G`):** Accurate. HVM/PVH qubes, PV stub domains, and driver domains reach all four functions under Qubes defaults via contended `rwlock_t` operations (e.g., event channels, virq, HVM timers/IO/MMCFG, rangesets, credit2) and `percpu_rwlock_t` write locks (grant table ops and p2m/EPT updates).
- **Reachability note:** `scope.tsv` uses the generic G10 boilerplate note (mentioning RCU, timers, console debug output, etc.), which overstates scope for this specific file; `xen/common/rwlock.c` implements only rwlock slowpaths and `_percpu_write_lock`, with guests influencing contention timing only rather than passing untrusted data.

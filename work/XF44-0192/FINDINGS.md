## LEAD X44-0192-01 | xen/common/sched/credit.c:301 | __runq_insert dereferences list head as csched_unit when YIELD persists

- **Path from attacker to the line:**
  1. Unprivileged 2+ vCPU guest (PVH, HVM, or PV) runs in a `credit` scheduler cpupool (requires non-default `sched=credit` boot option or dom0-created `credit` cpupool).
  2. Guest vCPU 0 invokes `HYPERVISOR_sched_op(SCHEDOP_yield, NULL)` -> `do_sched_op()` (`xen/common/sched/core.c:1913`) -> `vcpu_yield()` (`xen/common/sched/core.c:1524-1542`) -> `sched_yield()` (`core.c:1532`) -> `csched_unit_yield()` (`xen/common/sched/credit.c:1177-1183`), which atomically sets `CSCHED_FLAG_UNIT_YIELD` on `svc->flags` (`credit.c:1182`), releases the schedule lock (`core.c:1533`), and raises `SCHEDULE_SOFTIRQ` (`core.c:1540`). (On HVM guests, `PAUSE` VMEXIT also invokes `vcpu_yield()`.)
  3. Before `SCHEDULE_SOFTIRQ` enters `csched_schedule()` on vCPU 0's pCPU `X`, guest vCPU 1 invokes `HYPERVISOR_vcpu_op(VCPUOP_down, 0, NULL)` -> `do_vcpu_op()` (`xen/common/domain.c:2191-2216`) -> `test_and_set_bit(_VPF_down, &v->pause_flags)` (`domain.c:2213`) -> `vcpu_sleep_nosync(v)` (`domain.c:2214`) -> `csched_unit_sleep()` (`xen/common/sched/credit.c:1091-1113`). Because `curr_on_cpu(X) == unit` (`credit.c:1101`), `csched_unit_sleep()` raises `SCHEDULE_SOFTIRQ` without calling `__runq_remove()` and leaves `CSCHED_FLAG_UNIT_YIELD` set.
  4. `SCHEDULE_SOFTIRQ` runs `csched_schedule()` (`xen/common/sched/credit.c:1850-2031`) on pCPU `X`. Because `unit_runnable(unit)` is false (`_VPF_down` set), line 1958 skips `__runq_insert(scurr)` and takes the `else` branch (`credit.c:1960-1965`), never calling `__runq_remove()`. `CSCHED_FLAG_UNIT_YIELD` remains set on `svc->flags`. When pCPU `X` switches to `idle_unit`, `__runq_remove(idle_unit)` (`credit.c:1993`) removes `idle_unit` from `RUNQ(X)`, leaving `RUNQ(X)` with no `CSCHED_PRI_IDLE` sentinel (empty if no other runnable unit is queued).
  5. Guest vCPU 1 invokes `HYPERVISOR_vcpu_op(VCPUOP_up, 0, NULL)` -> `vcpu_wake(v)` -> `csched_unit_wake()` (`xen/common/sched/credit.c:1116-1174`) -> `runq_insert(svc)` (`credit.c:1172`) -> `__runq_insert(svc)` (`xen/common/sched/credit.c:282-306`).

- **What the attacker controls and what goes wrong:**
  The attacker controls the `SCHEDOP_yield` and `VCPUOP_down`/`VCPUOP_up` hypercall sequence and timing across two vCPUs of the same domain. In `__runq_insert()` (`xen/common/sched/credit.c:282-306`):
  ```c
  static inline void
  __runq_insert(struct csched_unit *svc)
  {
      unsigned int cpu = sched_unit_master(svc->unit);
      const struct list_head * const runq = RUNQ(cpu);
      struct list_head *iter;

      BUG_ON( __unit_on_runq(svc) );

      list_for_each( iter, runq )
      {
          const struct csched_unit * const iter_svc = __runq_elem(iter);
          if ( svc->pri > iter_svc->pri )
              break;
      }

      /* If the unit yielded, try to put it behind one lower-priority
       * runnable unit if we can.  The next runq_sort will bring it forward
       * within 30ms if the queue too long. */
      if ( test_bit(CSCHED_FLAG_UNIT_YIELD, &svc->flags)
           && __runq_elem(iter)->pri > CSCHED_PRI_IDLE
           && iter->next != runq )
          iter=iter->next;

      list_add_tail(&svc->runq_elem, iter);
  }
  ```
  - **Consequence 1 (`shown`): Type-confused dereference of `struct csched_pcpu` as `struct csched_unit`.** When `idle_unit` is currently running on `cpu`, `idle_unit` is not on `runq`. If `runq` is empty, or contains only units with `pri >= svc->pri`, `list_for_each(iter, runq)` completes with `iter == runq` (`&spc->runq`, offset 0 of `struct csched_pcpu`). Line 300-301 tests `CSCHED_FLAG_UNIT_YIELD` and immediately evaluates `__runq_elem(iter)->pri > CSCHED_PRI_IDLE` without checking `iter != runq` (and before checking `iter->next != runq`). `__runq_elem(runq)` casts `struct csched_pcpu *spc` to `struct csched_unit *` and reads offset 60 (`offsetof(struct csched_unit, pri)` on x86-64 LP64), which actually lies inside `spc->ticker` (offset 48 + 12 = bytes 60..63 of the 96-byte `struct csched_pcpu`, the upper 32 bits of the union holding `heap_offset`/`list_next`/`inactive.next`).
  - **Consequence 2 (`shown`): Priority inversion / runqueue head misinsertion when `runq` is non-empty without an idle sentinel.** If `curr_on_cpu(cpu)` is `idle_unit` (e.g., running a tasklet or before `SCHEDULE_SOFTIRQ` runs on `cpu`) and another unit `B` with `B->pri >= svc->pri` is already queued on `runq`, then after the loop `iter == runq` and `iter->next != runq` (`runq->next == &B->runq_elem`) is true. Whenever the type-confused 32-bit `int` at bytes 60..63 of `struct csched_pcpu` is `> -64` (for instance `0` when `spc->ticker` is in `TIMER_STATUS_in_heap` and has never been linked onto `ts->inactive`), line 303 sets `iter = iter->next` (`&B->runq_elem`) and line 305 `list_add_tail(&svc->runq_elem, &B->runq_elem)` inserts the yielding unit at the head of `runq`, ahead of `B`.
  - **Consequence 3 (`inferred`): No direct memory corruption or page fault on x86-64.** Because `offsetof(struct csched_unit, pri)` (60) is smaller than `sizeof(struct csched_pcpu)` (96), the type-confused read remains within the allocated `struct csched_pcpu` object on x86-64 and does not write to `spc`, so it causes UB/type-confusion (detectable under UBSAN/KASAN-like type checks) and queue-ordering corruption rather than a hypervisor crash or guest-visible memory leak.

- **Preconditions under Qubes defaults:**
  - **Requires non-default scheduler:** `credit` scheduler must be active on the domain's cpupool (`sched=credit` on Xen command line or a dom0-created `credit` cpupool). Under Qubes defaults (`CONFIG_SCHED_DEFAULT="credit2"` in `r44/xen/.config:98` and `qubes-vmm-xen/config:98`, no `sched=` parameter in `qubes-anaconda/qubesos.conf:56`), `credit2` is active and `credit.c` is never invoked.
  - **Domain type:** Any unprivileged PVH, HVM, or PV guest with at least 2 vCPUs (default Qubes AppVMs have 2 vCPUs) can invoke `SCHEDOP_yield` and `VCPUOP_down`/`VCPUOP_up` without special privileges (XSM is off, `# CONFIG_XSM is not set`).
  - **Could not establish:** Whether any build/architecture configuration places `offsetof(struct csched_unit, pri)` beyond `sizeof(struct csched_pcpu)` (not applicable to Qubes x86-64 where `60 < 96`), and exact race win rate without running a live test.

- **Decisive observation for a lab test:**
  Boot Xen with `sched=credit` and an instrumented debug check (`BUG_ON(iter == runq)` or trace/UBSAN check placed immediately before `__runq_elem(iter)->pri` in `__runq_insert` when `test_bit(CSCHED_FLAG_UNIT_YIELD, &svc->flags)` is true). From a 2-vCPU unprivileged guest pinned or scheduled on the same credit cpupool, repeatedly yield on vCPU 0 while downing and re-upping vCPU 0 from vCPU 1; observe the `iter == runq` condition firing inside `__runq_insert()` during `csched_unit_wake()`, and when another unit `B` is simultaneously queued on an idle pCPU, observe the yielding unit inserted at `runq->next` ahead of `B`.

- **Duplicate search:**
  - `git log -L 281,306:xen/common/sched/credit.c` in newest upstream `/srv/qubes-lab/repos/xen` (`HEAD` `119f9b8f47`): bug was introduced by commit `e282067cf298` ("credit: Don't steal vcpus which have yielded", 2023-06-30), which moved `clear_bit(CSCHED_FLAG_UNIT_YIELD)` from `csched_schedule()` to `__runq_remove()`, removed `BUG_ON(iter == runq)`, and added `&& iter->next != runq` *after* `__runq_elem(iter)->pri > CSCHED_PRI_IDLE` without adding `iter != runq`. Still unfixed at `119f9b8f47` (`xen/common/sched/credit.c:282-306`).
  - `xsa-history.tsv`: no XSAs recorded for `xen/common/sched/credit.c`.
  - Tracker grep (`/srv/qubes-lab/tracker`): no existing advisory, finding, or issue references `__runq_insert` or this bug (only chunk metadata and an unrelated `credit.c:1683` reference in `XF44-0021/FINDINGS.md`).

- **Comparison with `r43`:**
  `r43` (`xen/common/sched/credit.c:282-306`) has the exact same code (`diff -u` shows zero differences in `__runq_insert`, `csched_unit_sleep`, `csched_unit_wake`, `csched_unit_yield`, or `csched_schedule`'s yield handling).

- **Variants checked:**
  - `xenidx.py similar r44:xen/common/sched/credit.c:__runq_insert -k 15`:
    - `xen/common/sched/credit2.c:runq_insert` (`1437-1478`): checked — calls `list_add_tail(&svc->runq_elem, iter)` directly after `list_for_each(iter, runq)` with no post-loop dereference of `iter`; `credit2` also unconditionally clears `__CSFLAG_unit_yield` in `runq_candidate()` (`credit2.c:3400`) and the tasklet branch (`credit2.c:3664`). Not affected.
    - `xen/common/sched/rt.c:deadline_queue_insert` (`508-524`) and `rt.c:runq_insert` (`569-584`): checked — calls `list_add_tail(elem, iter)` directly after `list_for_each(iter, queue)` with no post-loop dereference, and `rt` does not implement `.yield`. Not affected.
    - `xen/common/sched/credit.c:csched_runq_sort` (`1335-1376`): checked — checks `while (elem != runq)` before calling `__runq_elem(elem)`. Not affected.
  - `xenidx.py query --tree r44 "insert yielded vcpu or sched_unit onto scheduler runqueue" -k 10` and `xenidx.py query --tree r44 "list_for_each loop followed by list_entry dereference without checking iterator against list head" -k 15`:
    - Checked all other `list_for_each` loops in `xen/common/sched/credit.c` (`1424, 1505, 1634, 2103, 2157, 2163`) and `null.c` (no `.yield` hook): none dereference the loop iterator after loop exit.

- **Optional features / parameters reach depends on:**
  - `sched=credit` Xen boot option or `CONFIG_SCHED_CREDIT_DEFAULT=y` or a dom0-created `credit` cpupool: Qubes default is `CONFIG_SCHED_DEFAULT="credit2"` (`qubes-vmm-xen/config:98`, `r44/xen/.config:98`), `GRUB_CMDLINE_XEN_DEFAULT` sets no `sched=` parameter (`qubes-anaconda/qubesos.conf:56`), and `qubes-core-admin` places all domains in `cpupool` 0 (`credit2`). An untrusted guest cannot change the scheduler or create/move cpupools (`XEN_SYSCTL_cpupool_op` requires `XSM_PRIV`).

- **Ratings:**
  - `defect: medium` — Clear C type-confusion bug (invalid `container_of` dereference of `&spc->runq` as `struct csched_unit *`, plus runqueue head misinsertion on non-empty runqueues lacking an idle sentinel) directly caused by an incomplete fix in commit `e282067cf298`; rated medium rather than high because on x86-64 offset 60 stays within the 96-byte `struct csched_pcpu` without corrupting memory or crashing Xen.
  - `trigger under Qubes defaults: low` — Unreachable under Qubes OS defaults because `credit2` is the default scheduler and untrusted domains cannot activate `credit`; requires the administrator to explicitly boot with `sched=credit` or place an untrusted 2+ vCPU qube into a `credit` cpupool.

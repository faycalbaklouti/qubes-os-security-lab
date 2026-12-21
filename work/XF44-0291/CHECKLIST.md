# Bug-Class Checklist — X44-0291

Chunk: `X44-0291` (`r44` = Xen `4.22.0` + `qubes-vmm-xen` `main` `9b0525df4bcc`, 25 functions across `xen/common/core_parking.c:1-279`, `xen/common/cpu.c:1-249`, `xen/common/domid.c:1-104`).

Scope of this checklist:
- Full items `a`–`l` pass (per `XEN-FINDER.template.md` METHOD step 4) over the **4 functions moved to G-class** (`get_cpu_maps`, `put_cpu_maps`, `cpu_in_hotplug_context`, `domid_free`).
- Memory-safety audit across the remaining **21 D0/BOOT/not-built functions** to catch any clear dom0-only memory-safety bugs (`code-note`).

## a. Sizes, counts, and indices from a guest
- **G-class functions (`get_cpu_maps`, `put_cpu_maps`, `cpu_in_hotplug_context`, `domid_free`):**
  - `get_cpu_maps()`, `put_cpu_maps()`, `cpu_in_hotplug_context()` take `void` (no guest-supplied sizes, counts, or indices). Inside `rwlock.h:39-40,52`, `BUILD_BUG_ON((_QW_CPUMASK + 1) < NR_CPUS)` and `BUILD_BUG_ON(NR_CPUS * _QR_BIAS > INT_MAX)` plus `cnts <= INT_MAX` prevent reader-count overflow (`NR_CPUS = 256`, max per-CPU nesting depth <= 3 vs `INT_MAX >> 16 = 32767`).
  - `domid_free(domid_t domid)` receives `d->domain_id` from `_domain_destroy()` (`xen/common/domain.c:767`), which is hypervisor-assigned by `domid_alloc()` (`< DOMID_FIRST_RESERVED = 0x7FF0`), never guest-controlled.
- **D0/BOOT functions checked:**
  - `core_parking.c`: `core_parking_cpunum` is allocated with `nr_cpu_ids` elements (`core_parking.c:269`). Caller `do_platform_op(XENPF_core_parking)` clamps `idle_nums <= num_present_cpus() - 1 <= nr_cpu_ids - 1` (`platform_hypercall.c:802-803`), so `cur_idle_nums++` stays `< nr_cpu_ids` (guarded by `BUG_ON(cur_idle_nums >= nr_cpu_ids)` at `core_parking.c:191`). On decrement, `core_parking_helper()` and `smt_up_down_helper()` are strictly serialized on CPU 0 via VCPU-context `continue_hypercall_on_cpu(0, ...)` tasklets (`process_pending_softirqs()` excludes `SCHEDULE_SOFTIRQ`/`SCHED_SLAVE_SOFTIRQ` at `softirq.c:60-61`), so `cur_idle_nums > idle_nums >= 0` guarantees `cur_idle_nums >= 1` before `core_parking_cpunum[cur_idle_nums - 1]` (`core_parking.c:105,163`). `core_parking_remove()` shifts `core_parking_cpunum[i] = core_parking_cpunum[i + 1]` strictly within `i < cur_idle_nums` after `--cur_idle_nums` (`core_parking.c:225-235`).
  - `domid.c:domid_alloc()`: Qubes patch `1011` rejects all explicit `domid != 0 && domid != DOMID_ANY`. When `domid_last == DOMID_FIRST_RESERVED - 1` (`0x7FEF`), `find_next_zero_bit(domid_bitmap, 0x7FF0, 0x7FF0)` inspects word 511 (`32752 / 64 = 511 < 512` longs allocated by `DECLARE_BITMAP`), returns `0x7FF0`, and `domid_alloc()` returns `DOMID_INVALID` cleanly without OOB read.

## b. Speculation / `array_index_nospec()` / `evaluate_nospec()`
- **G-class functions:**
  - `get_cpu_maps()` calls `read_trylock(&cpu_add_remove_lock)` -> `lock_evaluate_nospec(_read_trylock(l))` (`xen/include/xen/rwlock.h:291`).
  - `cpu_in_hotplug_context()` calls `rw_is_write_locked_by_me(&cpu_add_remove_lock)` -> `lock_evaluate_nospec(_is_write_locked_by_me(...))` (`rwlock.h:319-320`).
  - `put_cpu_maps()` performs no conditional branch on attacker-controlled indices (`_read_unlock` release barrier + `atomic_sub`).
  - `domid_free()` indexes `domid_bitmap` with hypervisor-owned `d->domain_id` during RCU teardown, not a guest-supplied index.
- No missing speculation barrier found.

## c. Guest memory copies / double fetch / unchecked guest handles
- None of the 25 functions in `core_parking.c`, `cpu.c`, or `domid.c` access guest memory directly or use `copy_from_guest` / `copy_to_guest` / `guest_handle_okay`. All hypercall structures are copied by callers (`do_platform_op`, `do_sysctl`, `do_domctl`) before dispatch.

## d. Locking, RCU, races, and use-after-free
- **G-class functions:**
  - `get_cpu_maps()` / `put_cpu_maps()` / `cpu_in_hotplug_context()`:
    - Checked writer starvation: `cpu_hotplug_begin()` calls `write_lock(&cpu_add_remove_lock)`. In `queue_write_lock_slowpath()` (`xen/common/rwlock.c:91-95`), a waiting writer sets `_QW_WAITING`. `_can_read_lock()` (`rwlock.h:52-53`) immediately denies `_read_trylock` once `_QW_WAITING` is set (except for `_is_write_locked_by_me`), so guests flooding `send_IPI_mask()` cannot starve CPU hotplug writers.
    - Checked IRQ safety and lock ordering: `send_IPI_mask()` (`smp.c:74,95`) bypasses `get_cpu_maps()` in IRQ/NMI/#MC context and whenever `!local_irq_is_enabled()`. In `flush_area_mask()` (`smp.c:284-292`), `flush_lock` is held across `send_IPI_mask()`, but `get_cpu_maps()` is a non-blocking trylock and `put_cpu_maps()` runs before `flush_area_mask()` spins waiting on `flush_cpumask`, preventing AB-BA deadlock with `cpu_add_remove_lock`.
    - Checked `preempt_disable()` / `preempt_enable()` balance across `_read_trylock` (both true and false returns) and `_read_unlock`: balanced on all paths.
  - `domid_free()`:
    - `domain_destroy()` (`xen/common/domain.c:1552-1561`) atomically transitions `d->refcnt` from `0` to `DOMAIN_DESTROYED` via `atomic_cmpxchg`, removes `d` from `domlist`, and defers `_domain_destroy(d)` to `call_rcu(&d->rcu, complete_domain_destroy)`. `domid_free()` executes at most once per domain after the RCU grace period under `spin_lock(&domid_lock)`.
- **D0/BOOT functions — CLEAR MEMORY-SAFETY DEFECT FOUND (`code-note` `X44-0291-01`):**
  - `cpu_up()` (`xen/common/cpu.c:151-186`) passes `&nb` to `cpu_notifier_call_chain(cpu, CPU_UP_PREPARE, &nb, false)` (`cpu.c:166`) and reuses `nb` on `fail:` for `cpu_notifier_call_chain(cpu, CPU_UP_CANCELED, &nb, true)` (`cpu.c:182`) if `__cpu_up(cpu)` fails (`cpu.c:170-172`). Because upstream commit `98e6f19b2283` changed `notifier_call_chain()` (`xen/common/notifier.c:80-88`) so that reaching `&nh->head` breaks without clearing `nb = NULL`, `*pcursor` remains pointing to the last notifier in `cpu_chain`. The reverse `CPU_UP_CANCELED` unwind starts at `nb->chain.prev` and **skips the last notifier completely**.
  - When `watchdog` (`opt_watchdog`) is enabled (`setup.c:2175-2176`, registered after `do_initcalls()` at priority `0`, making `cpu_nmi_nfb` the last notifier in `cpu_chain` when `opt_psr == 0`), skipping `cpu_nmi_callback(CPU_UP_CANCELED)` skips `kill_timer(&per_cpu(nmi_timer, cpu))` (`nmi.c:437`). `timer.c`'s `CPU_UP_CANCELED` (`priority = 99`) then migrates `&per_cpu(nmi_timer, cpu)` onto CPU 0's active timer heap/list (and after `execute_timer()` it remains linked on CPU 0's `per_cpu(timers, 0).inactive` list). Under `mce=0` (`!park_offline_cpus`), `percpu.c`'s `CPU_UP_CANCELED` (`priority = 100`) frees the per-CPU allocation via RCU while `&per_cpu(nmi_timer, cpu)` is still linked in CPU 0's timer structures (**hypervisor use-after-free**). Even with default `park_offline_cpus == true`, any subsequent `cpu_up(cpu)` retry calls `init_timer(&per_cpu(nmi_timer, cpu), ...)` which `memset`s the still-linked `struct timer` to zero in place (**active/inactive timer list corruption**).
  - `cpu_down()` (`xen/common/cpu.c:125-145`) has the identical stale-`nb` cursor pattern on its `stop_machine_run()` failure path (`cpu.c:131-132`), currently mitigated because `cpu_hotplug_begin()` holds `write_lock(&cpu_add_remove_lock)` (preventing `stop_machine_run()` contention) and `take_cpu_down()` always returns `0`.

## e. Reference counts
- **G-class functions:**
  - `cpu_add_remove_lock` reader count (`_QR_BIAS` increments/decrements via `get_cpu_maps()` / `put_cpu_maps()`): verified every caller (`smp.c:95,103,115`, `rcupdate.c:215,222,240`, `stop_machine.c:86,96,139`, `platform_hypercall.c:640,663,673,698,709,727`, `amd.c:857,860`, `microcode/core.c:499,625`) pairs every successful `get_cpu_maps()` with exactly one `put_cpu_maps()`.
  - `domid_free()`: called only once `d->refcnt == DOMAIN_DESTROYED` (`BUG_ON` at `domain.c:752`) or on `domain_create()`'s `fail:` path before publication.
- **Note outside chunk (dom0-only, previously tracked in `XF44-0016`):** `do_domctl(XEN_DOMCTL_createdomain)` (`domctl.c:676-690`) does not call `domid_free(domid)` when `domain_create()` returns early before `fail:` (`domain.c:884,887,923`); under Qubes patch `1011`, domids are never reused anyway, and this is outside chunk `X44-0291` and not a memory-safety bug.

## f. Error paths leaving state half-updated
- **G-class functions:** `get_cpu_maps()` restores `preempt_enable()` and leaves `cnts` unchanged on trylock failure (`rwlock.h:80-83`). `put_cpu_maps()`, `cpu_in_hotplug_context()`, and `domid_free()` have no failure branches.
- **D0/BOOT functions:**
  - `cpu_up()` (`xen/common/cpu.c:166-182`) error path on `__cpu_up(cpu) < 0` leaves the last CPU notifier's `CPU_UP_PREPARE` state un-unwound (`code-note` `X44-0291-01` above).
  - `core_parking_helper()`: if dom0 manually onlines a parked CPU via `XENPF_cpu_online`, `core_parking_cpunum[]` retains the stale entry and subsequent `XENPF_core_parking` decrement returns `-EEXIST` from `cpu_up()` without removing it (dom0-only functional quirk, no memory-safety defect).

## g. Hypercall continuations and preemption
- **G-class functions:** All 4 (`get_cpu_maps`, `put_cpu_maps`, `cpu_in_hotplug_context`, `domid_free`) are O(1) with no loops and no unbounded work.
- **D0/BOOT functions:** `core_parking_helper()` and `cpu_up()`/`cpu_down()` run inside `continue_hypercall_on_cpu(0, ...)` bounded by `nr_cpu_ids` (`<= 256`) and are dom0-only.

## h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- **G-class functions:**
  - `get_cpu_maps()`, `put_cpu_maps()`, `cpu_in_hotplug_context()`: no `BUG()`/`BUG_ON()`/`panic()` reachable at runtime (compile-time `BUILD_BUG_ON` only; lock debug checks compiled out since `# CONFIG_DEBUG_LOCKS is not set`).
  - `domid_free()`: `ASSERT(domid <= DOMID_FIRST_RESERVED)` (`domid.c:87`) and `ASSERT(rc)` (`domid.c:93`) are compiled out in the Qubes release build (`# CONFIG_DEBUG is not set`). Note: line 87 uses `<=` instead of `<` (off-by-one against `DOMID_FIRST_RESERVED`, though `DECLARE_BITMAP(domid_bitmap, 0x7FF0)` rounds up to 512 longs = 32768 bits `0..0x7FFF` on x86_64, and runtime domains always satisfy `domid < DOMID_FIRST_RESERVED`).
- **D0/BOOT functions:** `BUG_ON(cur_idle_nums >= nr_cpu_ids)` (`core_parking.c:191`, prevented by caller's `num_present_cpus() - 1` clamp), `BUG_ON(ret && nofail)` (`cpu.c:93`), `BUG_ON(err)` (`cpu.c:136`), `BUG_ON(smp_processor_id() != 0)` / `BUG_ON(error == -EBUSY)` / `BUG_ON(!error && num_online_cpus() != 1)` (`cpu.c:199,213,220,238`) — all dom0/boot-only.

## i. Uninitialized memory copied to a guest
- None of the 25 functions copy data to guest memory.

## j. 32-bit compat translation; PV / HVM / PVH differences; other vCPUs
- `CONFIG_PV32` is disabled in Qubes `xen/.config`. `compat_platform_op()` (`xen/arch/x86/x86_64/platform_hypercall.c`) includes `../platform_hypercall.c` and applies the same `xsm_platform_op(XSM_PRIV)` gate before any `core_parking` / `cpu_up` / `cpu_down` / `get_cpu_maps` call.
- Guest paths into `send_IPI_mask()` -> `cpu_in_hotplug_context()` / `get_cpu_maps()` / `put_cpu_maps()` were checked for HVM, PVH, and PV64 stub domains; all execute the identical x86_64 `send_IPI_mask()` path.

## k. XSM checks
- `# CONFIG_XSM is not set` in Qubes `xen/.config` (dummy policy in `xen/include/xsm/dummy.h`).
- Verified every privileged entry point reaching `core_parking.c`, `cpu.c` hotplug/suspend, and `domid_alloc`:
  - `do_platform_op()` -> `xsm_platform_op(XSM_PRIV, op->cmd)` (`platform_hypercall.c:254`, `dummy.h:606-610`, dom0 only).
  - `do_sysctl()` -> `xsm_sysctl(XSM_PRIV, op)` (`common/sysctl.c:45`, `dummy.h:177-182`, dom0 only).
  - `do_domctl(XEN_DOMCTL_createdomain)` -> `xsm_domctl(XSM_PRIV, d, op)` (`common/domctl.c:550`, `dummy.h:151-175`, dom0 only).
- No stub domain (`XSM_DM_PRIV`) or driver domain can bypass any of these gates.

## l. Chunk's own XSA history
- `xsa-history.tsv` lists no XSAs touching `xen/common/core_parking.c`, `xen/common/cpu.c`, `xen/common/domid.c`, or `xen/common/notifier.c`.
- Checked Qubes patch `1011` (`1011-Always-allocate-domid-sequentially-and-do-not-reuse-.patch`) on `xen/common/domid.c`: properly rejects explicit `domid != 0 && domid != DOMID_ANY`, refuses wraparound reuse under `domid_lock`, and returns `DOMID_INVALID` cleanly on exhaustion (matching `N1-xen-fresh/dev-qubes-review.md:25`).

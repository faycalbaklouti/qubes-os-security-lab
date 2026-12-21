# Findings — X44-0291

**Security leads (guest-reachable):** 0.
**Dom0/boot-only `code-note` leads (clear memory-safety bugs, not security):** 1 (`X44-0291-01`).

## LEAD X44-0291-01 | xen/common/cpu.c:182 | cpu_up() unwinds CPU_UP_CANCELED with stale notifier cursor, skipping last notifier and causing timer UAF or list corruption (code-note)

- **Category:** `code-note` (clear memory-safety bug, dom0/boot only — **not a security issue** under the Qubes OS / Xen threat model).
- **Affected functions:** `cpu_up()` (`xen/common/cpu.c:151-186`, primary trigger site at lines 166–182), interacting with `notifier_call_chain()` (`xen/common/notifier.c:68-91`); the identical stale-cursor pattern also appears in `cpu_down()` (`xen/common/cpu.c:125-145`).

### Path from caller to defect

Only boot code and privileged dom0 hypercalls (`XSM_PRIV`) reach `cpu_up()`:
1. Dom0 runtime CPU online / core parking / S3 resume (all gated by `xsm_platform_op(XSM_PRIV)` at `xen/arch/x86/platform_hypercall.c:254` or `xsm_sysctl(XSM_PRIV)` at `xen/common/sysctl.c:45`):
   - `do_platform_op(XENPF_cpu_online)` (`xen/arch/x86/platform_hypercall.c:734-753`) or `arch_do_sysctl(XEN_SYSCTL_cpu_hotplug)` (`xen/arch/x86/sysctl.c:116-160`) -> `continue_hypercall_on_cpu(0, cpu_up_helper / smt_up_down_helper, ...)` -> `cpu_up_helper()` (`xen/arch/x86/smp.c:421-442`) -> `cpu_up(cpu)` (`xen/common/cpu.c:151`).
   - `do_platform_op(XENPF_core_parking, XEN_CORE_PARKING_SET)` (`platform_hypercall.c:801-807`) -> `core_parking_helper()` (`xen/common/core_parking.c:201`) -> `cpu_up(cpu)`.
   - `do_platform_op(XENPF_enter_acpi_sleep)` (`platform_hypercall.c:502`) -> `acpi_enter_sleep()` (`xen/arch/x86/acpi/power.c:330-382`) -> `enter_state()` (`power.c:308`) -> `enable_nonboot_cpus()` (`xen/common/cpu.c:235`) -> `cpu_up(cpu)`.
   - Also boot AP startup in `__start_xen()` (`xen/arch/x86/setup.c:2150`, before `watchdog_setup()` runs at line 2176).
2. Inside `cpu_up(cpu)` (`xen/common/cpu.c:166-182`):
   - `cpu_notifier_call_chain(cpu, CPU_UP_PREPARE, &nb, false)` (`cpu.c:166`) -> `notifier_call_chain(&cpu_chain, CPU_UP_PREPARE, hcpu, &nb)` (`xen/common/notifier.c:68-91`).
   - `__cpu_up(cpu)` (`cpu.c:170`) -> returns `< 0` (`xen/arch/x86/smpboot.c:1410-1422`, e.g., `BAD_APICID` -> `-ENODEV`, unsupported xAPIC APIC ID `>= APIC_ALL_CPUS` without full intremap -> `-EINVAL`, or `do_boot_cpu()` failure -> `-EIO` / `cpu_error`).
   - `goto fail;` (`cpu.c:172`) -> `cpu_notifier_call_chain(cpu, CPU_UP_CANCELED, &nb, true)` (`cpu.c:182`) -> `notifier_call_chain(&cpu_chain, CPU_UP_CANCELED, hcpu, &nb)` (`notifier.c:68-91`).

### What goes wrong

In `xen/common/cpu.c:166-185`:

```c
    err = cpu_notifier_call_chain(cpu, CPU_UP_PREPARE, &nb, false);
    if ( err )
        goto fail;

    err = __cpu_up(cpu);
    if ( err < 0 )
        goto fail;

    cpu_notifier_call_chain(cpu, CPU_ONLINE, NULL, true);

    send_global_virq(VIRQ_PCPU_STATE);

    cpu_hotplug_done();
    return 0;

 fail:
    cpu_notifier_call_chain(cpu, CPU_UP_CANCELED, &nb, true);
 out:
    cpu_hotplug_done();
    return err;
```

In `xen/common/notifier.c:77-90`:

```c
    cursor = pcursor && *pcursor ? &(*pcursor)->chain : &nh->head;

    do {
        cursor = reverse ? cursor->prev : cursor->next;
        if ( cursor == &nh->head )
            break;
        nb = list_entry(cursor, struct notifier_block, chain);
        ret = nb->notifier_call(nb, val, v);
    } while ( !(ret & NOTIFY_STOP_MASK) );

    if ( pcursor )
        *pcursor = nb;

    return ret;
```

Before upstream commit `98e6f19b2283` ("notifier: refine 'notifier_head', use 'list_head' directly", 2019-06-03), `nh->head` was itself a `struct notifier_block` and `nb = list_entry(cursor, ...)` ran *before* `if ( cursor == &nh->head.chain ) break;`, so reaching the end of the chain set `*pcursor = &nh->head`. Commit `98e6f19b2283` changed `nh->head` to a `struct list_head` and moved `nb = list_entry(...)` *after* the `break;` without setting `nb = NULL` when `cursor == &nh->head`.

As a result, when all `CPU_UP_PREPARE` (`NOTIFY_FORWARD`) notifiers succeed, `notifier_call_chain()` leaves `*pcursor` (`cpu_up`'s `nb`) pointing to the **last** `notifier_block` in `cpu_chain` instead of `NULL`. When `__cpu_up(cpu)` then fails and jumps to `fail:`, `cpu_up()` passes that stale `&nb` to `CPU_UP_CANCELED` (`NOTIFY_REVERSE`). `notifier_call_chain()` sets `cursor = &last_notifier->chain` and immediately executes `cursor = cursor->prev`, **completely skipping the last notifier in `cpu_chain`**.

Concrete memory-safety consequences when `watchdog` (`opt_watchdog`) is enabled (and `opt_psr == 0`, the default):
1. `watchdog_setup()` runs at `xen/arch/x86/setup.c:2176`, *after* `do_initcalls()` (`setup.c:2173`), and registers `cpu_nmi_nfb` (`xen/arch/x86/nmi.c:446,480`) with default `.priority = 0`. Because `notifier_chain_register()` (`xen/common/notifier.c:27-35`) appends equal-priority entries at the tail, `cpu_nmi_nfb` is the **last** entry in `cpu_chain`.
2. During `CPU_UP_PREPARE`, `cpu_nmi_callback()` (`xen/arch/x86/nmi.c:431-434`) initializes and arms `&per_cpu(nmi_timer, cpu)`:
   ```c
   case CPU_UP_PREPARE:
       init_timer(&per_cpu(nmi_timer, cpu), nmi_timer_fn, NULL, cpu);
       set_timer(&per_cpu(nmi_timer, cpu), NOW());
       break;
   ```
3. When `__cpu_up(cpu)` fails, `CPU_UP_CANCELED` skips `cpu_nmi_nfb`, so `kill_timer(&per_cpu(nmi_timer, cpu))` (`nmi.c:437`) is never called.
4. `timer.c:cpu_callback()` (`.priority = 99`, `xen/common/timer.c:666-673`) then runs `migrate_timers_from_cpu(cpu)` (`timer.c:604-618`), moving `&per_cpu(nmi_timer, cpu)` into CPU 0's active timer heap/list (`per_cpu(timers, 0)`). Once `TIMER_SOFTIRQ` runs `execute_timer()` (`timer.c:445-458`), `&per_cpu(nmi_timer, cpu)` is linked onto CPU 0's doubly-linked `per_cpu(timers, 0).inactive` list (`nmi_timer_fn()` at `nmi.c:209-213` re-arms `this_cpu(nmi_timer)`, leaving `per_cpu(nmi_timer, cpu)` permanently linked on `per_cpu(timers, 0).inactive`).
5. **Use-after-free under `mce=0` (`!park_offline_cpus`):** `percpu.c:cpu_percpu_callback()` (`.priority = 100`, `xen/common/percpu.c:84-89`) calls `free_percpu_area(cpu)` -> `call_rcu(_free_percpu_area)` -> `free_xenheap_pages(p, PERCPU_ORDER)` (`percpu.c:60`), freeing the per-CPU allocation containing `&per_cpu(nmi_timer, cpu)` while that `struct timer` is still linked in CPU 0's active timer heap/list or `per_cpu(timers, 0).inactive` list (with `CONFIG_SCRUB_DEBUG=y`, which is enabled in Qubes `xen/.config`, freeing immediately poisons the memory).
6. **In-place timer list corruption even under default `park_offline_cpus == true`:** Because `&per_cpu(nmi_timer, cpu)` stays linked on CPU 0's `per_cpu(timers, 0).inactive` list (or active heap before softirq execution), any subsequent `cpu_up(cpu)` retry calls `init_timer(&per_cpu(nmi_timer, cpu), ...)` (`timer.c:302`), which executes `memset(timer, 0, sizeof(*timer))` without unlinking `timer` from CPU 0's list, zeroing `timer->inactive.next`/`prev` in place and corrupting CPU 0's `timers.inactive` doubly-linked list (or active timer heap).

Additionally, when `opt_psr != 0`, `psr.c:cpu_nfb` (`xen/arch/x86/psr.c:1691`, `.priority = -1`) is the last entry in `cpu_chain`, so `psr_cpu_fini(cpu)` is skipped on `__cpu_up()` failure.

### Same pattern in `cpu_down()`

`cpu_down()` (`xen/common/cpu.c:125-145`) has the identical stale-cursor pattern: if `CPU_DOWN_PREPARE` (`NOTIFY_REVERSE`) succeeds across all notifiers, `nb` is left pointing to the first (highest-priority) notifier (`cpu_percpu_nfb`, `.priority = 100`), so a subsequent `stop_machine_run()` failure jumping to `fail:` would start `CPU_DOWN_FAILED` (`NOTIFY_FORWARD`) at `nb->chain.next` and skip the first notifier. Today this path is mitigated because `cpu_hotplug_begin()` holds `write_lock(&cpu_add_remove_lock)` (blocking other `stop_machine_run()` callers from holding `stopmachine_lock`), `take_cpu_down()` always returns `0`, and `cpu_percpu_nfb` does not act on `CPU_DOWN_FAILED`.

Fixing `notifier_call_chain()` (`if ( cursor == &nh->head ) { nb = NULL; break; }`) and/or resetting `nb = NULL` in `cpu_up()` and `cpu_down()` after `CPU_*_PREPARE` succeeds resolves both sites.

### Preconditions (with Qubes OS defaults)

- **Privilege / reach:** Dom0 or boot only (no untrusted guest, PV64 stub domain, or driver domain can invoke `cpu_up()`; `# CONFIG_XSM is not set` in Qubes `xen/.config`, so dummy policy restricts `do_platform_op` and `do_sysctl` to `XSM_PRIV` dom0).
- **`__cpu_up(cpu)` failure:** Requires a physical AP bringup failure during dom0 runtime CPU online (`XENPF_cpu_online`, `XEN_SYSCTL_cpu_hotplug`, `XENPF_core_parking`) or ACPI S3 resume (`enable_nonboot_cpus()`), such as a hot-added CPU with unsupported xAPIC ID or an AP failing `do_boot_cpu()`.
- **`opt_watchdog` (`watchdog` Xen cmdline option):** Required for `cpu_nmi_nfb` to be registered as the last notifier in `cpu_chain`. **Qubes default:** off (`opt_watchdog` defaults to `false` in `xen/arch/x86/nmi.c:46`; Qubes GRUB/EFI config does not enable `watchdog` by default).
- **`opt_psr` (`psr=` Xen cmdline option):** **Qubes default:** off (`opt_psr = 0` in `xen/arch/x86/psr.c:183`).
- **`park_offline_cpus` (`opt_mce`):** **Qubes default:** `true` (`opt_mce = true`, `xen/arch/x86/cpu/common.c:436`). Immediate per-CPU UAF requires `mce=0` (`!park_offline_cpus`), whereas the `init_timer()` in-place `memset` corruption of CPU 0's `timers.inactive` list on retry occurs even with default `park_offline_cpus == true`.
- **`CONFIG_SCRUB_DEBUG`:** `y` in Qubes `xen/.config`.

### Duplicate search and cross-tree status

- **Newest upstream tree (`/srv/qubes-lab/repos/xen`, `dev-qubes` HEAD `119f9b8f47`):** Unfixed. `xen/common/cpu.c` is byte-identical to `r44`, and `xen/common/notifier.c` has had no functional change since commit `98e6f19b2283` (only `bool_t -> bool` cleanup `e0d0961f3f`).
- **`r43` (Xen `4.19.6` + `release4.3`):** Identical bug present (`r43/xen/common/notifier.c` is byte-identical to `r44`; `r43/xen/common/cpu.c:150-185` and `109-148` have the exact same code).
- **`xsa-history.tsv`:** No XSAs listed for `xen/common/cpu.c` or `xen/common/notifier.c`.
- **Tracker (`/srv/qubes-lab/tracker`) and sibling lanes:** Zero hits for `notifier_call_chain` cursor rewind or `CPU_UP_CANCELED` skipping the last notifier. Sibling lane `XF44-0189` audited `xen/common/notifier.c:notifier_call_chain` as `unreachable` and did not report this defect.
- **Variants:** Full-tree `rg notifier_call_chain` confirms `xen/common/cpu.c:cpu_notifier_call_chain()` is the sole caller of `notifier_call_chain()` in Xen. `xenidx.py similar r44:xen/common/cpu.c:cpu_up -k 10` and `xenidx.py query --tree r44 "notifier_call_chain cursor rewind on error path" -k 10` confirmed only `cpu_up()` (`cpu.c:166-182`) and `cpu_down()` (`cpu.c:125-145`) use `pcursor` for error-path unwind.

### Ratings

- `defect: high` — Clear hypervisor memory-safety defect: skipping `CPU_UP_CANCELED` on the last notifier causes a deterministic use-after-free of `&per_cpu(nmi_timer, cpu)` in CPU 0's timer structures under `watchdog` + `mce=0`, and deterministic in-place `memset` corruption of CPU 0's `timers.inactive` doubly-linked list on `cpu_up()` retry under `watchdog` even with default `park_offline_cpus == true`.
- `trigger under Qubes defaults: low` — Strictly dom0/boot-only (not guest-reachable), requires an AP bringup failure inside `__cpu_up()` during runtime hotplug or S3 resume, and requires the non-default `watchdog` Xen boot parameter for the `cpu_nmi_nfb` memory-safety path.

---

## Why No Guest-Reachable Leads Were Found

The 4 functions moved from `D0` to `G` (`get_cpu_maps`, `put_cpu_maps`, `cpu_in_hotplug_context` in `xen/common/cpu.c`, and `domid_free` in `xen/common/domid.c`) were audited across all bug classes `a`–`l` (details in `CHECKLIST.md`) with zero security defects:
- `get_cpu_maps()`, `put_cpu_maps()`, and `cpu_in_hotplug_context()` take no guest parameters, execute in O(1) with `lock_evaluate_nospec` barriers, balance `preempt_disable`/`preempt_enable` and `_QR_BIAS` on all `send_IPI_mask()` branches, and cannot starve hotplug writers because `_QW_WAITING` blocks new trylock readers.
- `domid_free()` receives only hypervisor-assigned `d->domain_id` (`< DOMID_FIRST_RESERVED`), runs at most once post-RCU due to `domain_destroy()`'s `atomic_cmpxchg(&d->refcnt, 0, DOMAIN_DESTROYED)`, and serializes `__test_and_clear_bit()` under `domid_lock`. (The off-by-one debug `ASSERT(domid <= DOMID_FIRST_RESERVED)` at `domid.c:87` is compiled out in release builds and does not cause OOB access because `DECLARE_BITMAP(domid_bitmap, 0x7FF0)` allocates 512 longs = 32768 bits `0..0x7FFF` and only non-system domains `0..0x7FEF` reach `_domain_destroy()` at runtime.)

Non-memory-safety dom0-only observations not filed as leads:
- `xen/common/core_parking.c:201` (`core_parking_helper`): if dom0 manually brings a parked CPU online via `XENPF_cpu_online`, `core_parking_cpunum[]` retains the entry and subsequent core-parking decrement fails with `-EEXIST` (functional quirk only; no OOB read/write).
- `xen/common/domctl.c:676-690` / `xen/common/domain.c:884,887,923` (outside chunk `X44-0291`, already noted in `XF44-0016`): early `domain_create()` failures before `fail:` do not call `domid_free(domid)` (non-memory-safety dom0 leak; no effect on Qubes patch `1011` which never reuses domids).

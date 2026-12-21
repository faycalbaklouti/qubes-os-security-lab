# Findings — X44-0017 (`xen/common/domain.c:1478-2559`)

## LEAD X44-0017-01 | xen/common/domain.c:1944 | Remote vCPU guest-area replacement and unlocked time-area update race (XSA-552 unpatched in r44)

### Entry point and call chain
1. Guest executes `HYPERVISOR_vcpu_op` (`__HYPERVISOR_vcpu_op`, `xen/include/hypercall-defs.c:260`).
2. Dispatched to `do_vcpu_op()` (`xen/arch/x86/domain.c:1672`) or `compat_vcpu_op()` (`xen/arch/x86/x86_64/domain.c:32`), which looks up any target vCPU `v = domain_vcpu(d, vcpuid)` of the calling domain (`arch/x86/domain.c:1678`, `arch/x86/x86_64/domain.c:38`).
3. Two unguarded paths in chunk X44-0017 (plus the sibling time-area handlers in `xen/arch/x86/domain.c:1691-1731` and `xen/arch/x86/x86_64/domain.c:77-114`):
   - `common_vcpu_op()` (`xen/common/domain.c:2288-2316`, `VCPUOP_register_vcpu_info`) -> `map_guest_area()` (`xen/common/domain.c:1848-1958`) -> `force_update_vcpu_system_time(v)` (`xen/common/domain.c:1944`) -> `__update_vcpu_system_time(v, 1)` (`xen/arch/x86/time.c:1757`) -> `update_secondary_system_time(v, &_u)` (`xen/arch/x86/time.c:1803`) -> `write_time_guest_area(map, u)` (`xen/arch/x86/time.c:1812`).
   - `common_vcpu_op()` (`xen/common/domain.c:2346-2367`, `VCPUOP_register_runstate_phys_area`) -> `map_guest_area()` (`xen/common/domain.c:1848-1958`) with `v != current` allowed.

### Attacker-controlled inputs and defect
A multi-vCPU guest controls `vcpuid` (selecting another vCPU `v != current`) and the guest-physical address `gaddr` (`~0ULL` to unmap, or a valid GFN+offset to replace).

In `xen/common/domain.c:1907-1956` (`r44`), `map_guest_area()` releases `domain_lock(d)` at line 1921 and then unconditionally calls `force_update_vcpu_system_time(v)` at line 1944 even when `v != current`:

```c
    domain_lock(d);

    /* No re-registration of the vCPU info area. */
    if ( area != &v->vcpu_info_area || !area->pg )
    {
        if ( map && populate )
            populate(map, v);

        SWAP(area->pg, pg);
        SWAP(area->map, map);
    }
    else
        rc = -EBUSY;

    domain_unlock(d);

    /* Set pending flags /after/ new vcpu_info pointer was set. */
    if ( area == &v->vcpu_info_area && !rc )
    {
        ...
        vcpu_mark_events_pending(v);

        force_update_vcpu_system_time(v);
    }

    if ( v != current )
        vcpu_unpause(v);

 unmap:
    if ( pg )
    {
        unmap_domain_page_global((void *)((unsigned long)map & PAGE_MASK));
        put_page_and_type(pg);
    }
```

And in `xen/common/domain.c:2346-2367` (`r44`), `VCPUOP_register_runstate_phys_area` does not restrict registration/unregistration to `v == current` (nor do the sibling `VCPUOP_register_vcpu_time_phys_area` and `compat_vcpu_op` handlers):

```c
    case VCPUOP_register_runstate_phys_area:
    {
        struct vcpu_register_runstate_memory_area area;

        rc = -ENOSYS;
        if ( 0 /* TODO: Dom's XENFEAT_runstate_phys_area setting */ )
            break;

        rc = -EFAULT;
        if ( copy_from_guest(&area.addr.p, arg, 1) )
            break;

        rc = map_guest_area(v, area.addr.p,
                            sizeof(struct vcpu_runstate_info),
                            &v->runstate_guest_area,
                            runstate_area_populate);
```

Because `map_guest_area()` only pauses the target `v` (not a third vCPU calling `VCPUOP_register_vcpu_time_phys_area` or `VCPUOP_register_vcpu_time_memory_area` on `v`), and holds `domain_lock(d)` only across the `SWAP`, a concurrent writer reading `v->arch.time_guest_area.map` without locking races with `map_guest_area()` unmapping and releasing the previous `area->pg`.

Consequences:
- **shown**: `force_update_vcpu_system_time(v)` -> `update_secondary_system_time(v, &_u)` loads `v->arch.time_guest_area.map` without holding `domain_lock(d)` and writes `struct vcpu_time_info` through `map` while a concurrent `map_guest_area()` on another vCPU can swap out `area->map`, call `unmap_domain_page_global()`, and drop the page and `PGT_writable_page` references via `put_page_and_type(pg)`.
- **shown**: In `VCPUOP_register_runstate_phys_area`, permitting `v != current` lets a remote vCPU replace/unmap `v->runstate_guest_area` across vCPUs, matching the exact cross-vCPU teardown race addressed by XSA-552 patch 1.
- **inferred**: On debug builds (where `map_domain_page_global()` uses `vmap`), writing after `unmap_domain_page_global()` triggers a fatal hypervisor page fault; on release builds (directmap), the write lands on a page whose `PGT_writable_page` and page references were already released (potentially reused as a PV page table or reallocated to another domain/Xen).

### Preconditions under Qubes defaults
- Domain type: Any multi-vCPU HVM, PVH, or PV guest (Qubes default `vcpus = 2` in `qubes-core-admin/qubes/vm/qubesvm.py:903`).
- Config: Present in `r44` (`Xen 4.22.0` + `qubes-vmm-xen` `main` `9b0525df4bcc`, release build); no special Xen or XSM configuration needed.
- Note: Qubes R4.4 is unreleased as of 2026-12-20 (`qubes-vmm-xen` `main` has not yet pulled post-4.22.0 XSA patches); Qubes R4.3 (`r43`, `xen-4.19.6-9`) already carries XSA-552.

### Decisive observation for a lab test
In a 2-vCPU guest running on the `r44` hypervisor, have vCPU0 repeatedly register/unregister `vcpu1`'s secondary time physical area (`VCPUOP_register_vcpu_time_phys_area` with a guest page and `~0ULL`) while another vCPU triggers `force_update_vcpu_system_time(vcpu1)` (via `VCPUOP_register_vcpu_info` or `VCPUOP_register_vcpu_time_memory_area`). On an unpatched debug build, observe a hypervisor `FATAL PAGE FAULT` in `update_secondary_system_time()` at the unmapped vmap address; on a patched build (with XSA-552), remote `VCPUOP_register_*_phys_area` returns `-EXDEV` and `map_guest_area()` skips `force_update_vcpu_system_time()` when `v != current`.

### Duplicate search
- **XSA history**: **XSA-552 / CVE-2026-142569** (`xsa-history.tsv:395`, published 2026-12-15; fixed in upstream `stable-4.22` and `xen-unstable`, and backported to `r43` as `0513-xsa552-4.19-1.patch` and `0514-xsa552-4.19-2.patch`).
- **Newest `dev-qubes` tree** (`ssh aws` `/srv/qubes-lab/repos/xen` at `119f9b8f47`): `git log -L 1924,1958:xen/common/domain.c` and `git log -L 2346,2368:xen/common/domain.c` show the latest commits touching those lines are `6ba8384592` and `48a3fd1432` — XSA-552 is not yet merged into `dev-qubes` at `119f9b8f47`, though it is fixed on upstream Xen `stable-4.22` (`59e7e3917930`) and `staging` (`63ff34b475b8`).
- **Tracker** (`/srv/qubes-lab/tracker`): Known duplicate of XSA-552 and already documented as informational note `work/EXP-U67-ver/tracker-notes/EXP-U67-N01-r44-xsa552.md` (and `work/XK-e2e2/kits/02-vcpu-time-remote-update/`).

### Comparison with r43
`r43` (`xen-4.19.6-9`) does **not** have this defect: patches `0513-xsa552-4.19-1.patch` and `0514-xsa552-4.19-2.patch` added `if ( v != current ) break;` (`-EXDEV`) to `VCPUOP_register_runstate_phys_area` (`r43/xen/common/domain.c:2052-2054`) and `if ( v == current )` before `force_update_vcpu_system_time(v)` (`r43/xen/common/domain.c:1641-1642`).

### Variants checked
Ran `xenidx.py similar r44:xen/common/domain.c:map_guest_area` and `xenidx.py query --tree r44 "guest registers physical memory area for another vcpu without lock causing race on unmap"`:
- `xen/arch/x86/domain.c:do_vcpu_op` (`VCPUOP_register_vcpu_time_phys_area` and `VCPUOP_register_vcpu_time_memory_area`, lines 1691-1731) and `xen/arch/x86/x86_64/domain.c:compat_vcpu_op` (`VCPUOP_register_runstate_phys_area` and `VCPUOP_register_vcpu_time_memory_area`, lines 77-114): same unpatched XSA-552 defect in `r44`, fixed together with `domain.c` by XSA-552 patches 1 and 2.
- `xen/common/event_fifo.c:map_guest_page` / `unmap_guest_page` (lines 423-458): protected by `d->event_lock` (`evtchn_fifo_init_control` / `evtchn_fifo_destroy`); no remote unlocked unmap race.
- `xen/arch/x86/hvm/viridian/viridian.c:viridian_map_guest_page` / `viridian_unmap_guest_page` (lines 1047-1093): protected by `vd->lock` / `vv->lock` or domain teardown.
- `xen/arch/x86/hvm/hvm.c:_hvm_map_guest_frame` / `hvm_unmap_guest_frame` (lines 2706-2795): maps frames for current domain / ioreq / viridian with caller synchronization.

### Feature / mode defaults under Qubes
- Multi-vCPU guest: Qubes default `vcpus = 2` (`qubes-core-admin/qubes/vm/qubesvm.py:903`, `templates/libvirt/xen.xml:20`); guest cannot increase `max_vcpus` beyond toolstack config, but 2 vCPUs are already enabled by default.
- `VCPUOP_register_vcpu_info`, `VCPUOP_register_runstate_phys_area`, `VCPUOP_register_vcpu_time_phys_area`, `VCPUOP_register_vcpu_time_memory_area`: unconditionally enabled in Xen 4.22.0 for all HVM, PVH, and PV guests (the `if ( 0 /* TODO ... */ )` check never disables them).

### Ratings
- `defect: high` — Confirmed use-after-free / stale-vmap write race (XSA-552) still present in the `r44` tree.
- `trigger under Qubes defaults: high` (on `r44` branch as built; `low`/not applicable on released Qubes R4.3 `r43` which is already patched, and R4.4 is not yet released).

---

## LEAD X44-0017-02 | xen/common/domain.c:2275 | Unbounded `timeout_abs_ns` in `VCPUOP_set_singleshot_timer` overflows `stime2tsc()` and stalls a host pCPU

### Entry point and call chain
1. Any HVM, PVH, or PV guest invokes `HYPERVISOR_vcpu_op(VCPUOP_set_singleshot_timer, vcpuid, &set)` (`xen/include/hypercall-defs.c:260`).
2. `do_vcpu_op()` (`xen/arch/x86/domain.c:1672`) or `compat_vcpu_op()` (`xen/arch/x86/x86_64/domain.c:32`) -> `compat_common_vcpu_op()` (`xen/common/compat/domain.c:119-130`) -> `common_vcpu_op()` (`xen/common/domain.c:2253-2278`).
3. `common_vcpu_op()` calls `set_timer(&v->singleshot_timer, set.timeout_abs_ns)` (`xen/common/domain.c:2275`) -> `activate_timer()` (`xen/common/timer.c:326`) -> `timer_softirq_action()` (`xen/common/timer.c:528-538`) -> `reprogram_timer(this_cpu(timer_deadline))` (`xen/arch/x86/apic.c:1211-1223`) -> `stime2tsc(timeout)` (`xen/arch/x86/time.c:1179-1195`) -> `scale_delta(stime_delta, &sys_to_tsc)` (`xen/arch/x86/time.c:136-151`).

### Attacker-controlled inputs and defect
The guest controls the 64-bit `set.timeout_abs_ns` field of `struct vcpu_set_singleshot_timer`. Unlike `VCPUOP_set_periodic_timer` directly above it (`domain.c:2241`, which enforces `set.period_ns > STIME_DELTA_MAX` from XSA-20) and `do_set_timer_op()` (`xen/common/sched/core.c:2053-2069`, which clamps negative and `offset >> 50` timeouts), `VCPUOP_set_singleshot_timer` enforces no upper bound on `set.timeout_abs_ns`:

```c
    case VCPUOP_set_singleshot_timer:
    {
        struct vcpu_set_singleshot_timer set;

        if ( v != current )
            return -EINVAL;

        if ( copy_from_guest(&set, arg, 1) )
            return -EFAULT;

        if ( set.timeout_abs_ns < NOW() )
        {
            /*
             * Simplify the logic if the timeout has already expired and just
             * inject the event.
             */
            stop_timer(&v->singleshot_timer);
            send_timer_event(v);
            break;
        }

        migrate_timer(&v->singleshot_timer, smp_processor_id());
        set_timer(&v->singleshot_timer, set.timeout_abs_ns);

        break;
    }
```

When the guest passes a positive 64-bit deadline `set.timeout_abs_ns` between `NOW() + (1ULL << (64 - sys_to_tsc.shift))` and `STIME_MAX - 1` (for example `0x4000000000000020ULL` on a 2-4 GHz CPU where `sys_to_tsc.shift == 2`, or `0x2000000000000020ULL` on a 4-8 GHz CPU where `sys_to_tsc.shift == 3`):
- **shown**: `common_vcpu_op()` passes `set.timeout_abs_ns` verbatim to `set_timer(&v->singleshot_timer, set.timeout_abs_ns)` (`domain.c:2275`), installing `timer->expires` as a far-future `s_time_t` in the pCPU's timer heap (`timer.c:324`).
- **shown**: When this timer becomes the earliest non-`STIME_MAX` deadline on the pCPU (after stopping the periodic timer via `VCPUOP_stop_periodic_timer` or when no shorter timer is active), `timer_softirq_action()` (`timer.c:534-537`) passes it to `reprogram_timer()` (`apic.c:1222`), which executes `wrmsrl(MSR_IA32_TSC_DEADLINE, stime2tsc(timeout))` whenever `tdt_enabled` is true.
- **shown**: Inside `stime2tsc()` (`arch/x86/time.c:1195`) -> `scale_delta()` (`arch/x86/time.c:143`), `delta <<= scale->shift` shifts out the top bits of `stime_delta` without saturation, returning a TSC deadline at or near `t->stamp.local_tsc` (in the past).
- **shown**: Because the hardware TSC-deadline APIC timer fires immediately for a past TSC value, while `timer->expires` in Xen's timer heap is still `>= now` (~146 years in the future), `timer_softirq_action()` does not retire the timer and reprograms the same overflowing deadline on every interrupt, causing a continuous hard-IRQ / `TIMER_SOFTIRQ` storm on that host pCPU (DoS).
- **shown (secondary minor bug)**: At line 2263, `set.timeout_abs_ns < NOW()` compares `uint64_t` with `s_time_t` (`int64_t`), performing unsigned comparison; values with bit 63 set (`>= 0x8000000000000000ULL`) bypass the `< NOW()` branch and are converted to negative `s_time_t` in `set_timer()`, though `timer_softirq_action()` immediately retires a negative `expires < now` once rather than looping.

### Preconditions under Qubes defaults
- Domain type: Any unprivileged PV, PVH, or HVM qube kernel (including default Qubes AppVMs, `sys-net`, `sys-usb`, and PV64 stub domains); single vCPU suffices.
- Host hardware/config: Any modern x86_64 host CPU with `X86_FEATURE_TSC_DEADLINE` and TSC frequency >= 2 GHz (`sys_to_tsc.shift >= 2`, or >= 1 GHz for `shift >= 1` with `0x4000000000000000`+ / `t->stamp.local_tsc + delta` wrap), running with Xen's default `tdt=1` (`xen/arch/x86/apic.c:49`, `tdt_enable = true`).

### Decisive observation for a lab test
On an x86_64 host with TSC-deadline APIC enabled (`tdt_enabled`), run an unprivileged guest that calls `VCPUOP_stop_periodic_timer` and then `VCPUOP_set_singleshot_timer` with `timeout_abs_ns` chosen so `((timeout_abs_ns - local_stime) << sys_to_tsc.shift)` wraps near 0 (e.g., `0x4000000000000020ULL` on a 2-4 GHz CPU). Observe that the host pCPU enters a continuous APIC timer IRQ / `TIMER_SOFTIRQ` storm and starves other vCPUs pinned to that pCPU until the guest's timer is cancelled or preempted by a shorter timer.

### Duplicate search
- **XSA history**: No XSA yet in `xsa-history.tsv` (XSA-20 fixed `VCPUOP_set_periodic_timer` only).
- **Newest `dev-qubes` tree** (`ssh aws` `/srv/qubes-lab/repos/xen` at `119f9b8f47`): `git log -L 2253,2278:xen/common/domain.c` shows the latest commit touching `VCPUOP_set_singleshot_timer` is `19c6cbd909` (`xen/vcpu: ignore VCPU_SSHOTTMR_future`), with no upper-bound check.
- **Tracker** (`/srv/qubes-lab/tracker`): **Already found and reported by this audit** as `EXP-U19-02` / `XEN-KITS-stime2tsc` (`proofs/xenproject__xen__kits-2026-12-15/README.md`, `work/EXP-U19/finding-02/report.md`, sent to `security@xenproject.org` on 2026-12-16).

### Comparison with r43
`r43` (`xen/common/domain.c:1951-1976`) has the **exact same code** in `VCPUOP_set_singleshot_timer`, with no upper bound on `set.timeout_abs_ns`.

### Variants checked
Ran `xenidx.py similar r44:xen/common/domain.c:common_vcpu_op` and `xenidx.py query --tree r44 "guest supplied timer expiry passed to set_timer without upper bound check"`:
- `xen/common/sched/core.c:do_set_timer_op` (lines 2044-2078): explicitly checks `timeout < 0` and `(offset > 0) && ((uint32_t)(offset >> 50) != 0)`, clamping to `NOW() + MILLISECS(100)` — not vulnerable.
- `xen/common/domain.c:common_vcpu_op` `VCPUOP_set_periodic_timer` (lines 2231-2247): explicitly bounds `set.period_ns` in `[MILLISECS(1), STIME_DELTA_MAX]` — not vulnerable to `scale_delta` wrap.
- `xen/arch/x86/hvm/vlapic.c:vlapic_tdt_msr_set` (outside this chunk, noted in `EXP-U19-02`): another entry point reaching `stime2tsc()` with an unclamped far-future `set_timer()` expiry; fixing/saturating `stime2tsc()` covers all callers.

### Feature / mode defaults under Qubes
- TSC-deadline APIC timer (`tdt`): enabled by default in Xen (`xen/arch/x86/apic.c:49`, `static bool __initdata tdt_enable = true;`), not disabled by Qubes Xen command line; guest cannot change it.
- `VCPUOP_set_singleshot_timer`: unconditionally available to all PV, PVH, and HVM guests via `HYPERVISOR_vcpu_op`.

### Ratings
- `defect: high` — Unbounded guest-controlled deadline overflows `stime2tsc()` shift arithmetic and causes a persistent host pCPU APIC timer interrupt storm (confirmed in `EXP-U19-02` / `XEN-KITS-stime2tsc` on release builds).
- `trigger under Qubes defaults: high` — Reachable from any default unprivileged PV, PVH, or HVM qube on modern x86_64 Qubes hosts with TSC-deadline APIC enabled.

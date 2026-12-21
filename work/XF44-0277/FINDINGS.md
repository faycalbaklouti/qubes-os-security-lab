# Findings for chunk X44-0277

Chunk: `X44-0277` | tree: `r44` | initial class: `D0` (6 functions in `xen/arch/x86/hpet.c` moved to `G`) | 40 functions | `xen/arch/x86/gdbsx.c:1-256`; `xen/arch/x86/hpet.c:1-1002`.

Summary of leads: 1 guest-reachable security lead (`X44-0277-01`) and 3 non-security `code-note` memory-safety leads (`X44-0277-02`, `X44-0277-03`, `X44-0277-04`).

---

## LEAD X44-0277-01 | xen/arch/x86/hpet.c:118 | ns2ticks 64-bit multiplication overflow breaks UINT32_MAX check and causes infinite loop with IRQs off in reprogram_hpet_evt_channel

- **Class:** Security (G-class; moved `D0 -> G`)
- **Affected functions:** `ns2ticks()` (`xen/arch/x86/hpet.c:118-124`) and `reprogram_hpet_evt_channel()` (`xen/arch/x86/hpet.c:142-181`)

### Path from attacker
1. An unprivileged HVM, PVH, or PV guest (or stub/driver domain) invokes `HYPERVISOR_vcpu_op(VCPUOP_set_singleshot_timer, vcpuid, &set)` (`xen/common/domain.c:2253-2278`), which accepts any positive 64-bit `set.timeout_abs_ns >= NOW()` up to `INT64_MAX` with no upper cap and schedules `set_timer(&v->singleshot_timer, set.timeout_abs_ns)`. Alternatively, a PV guest can call `HYPERVISOR_set_timer_op(timeout)` (`xen/common/sched/core.c:2044-2078`) for timeouts up to `NOW() + 2^50` ns (~13 days), or an HVM guest can program an emulated timer.
2. The guest vCPU blocks (`SCHEDOP_block` or `HLT`) on a physical CPU (for example an AP `cpu >= 1`, where `calibration_timer`, `plt_overflow_timer`, `mce_timer`, and `irq_ratelimit_timer` do not run). `timer_softirq_action()` (`xen/common/timer.c:528-535`) sets `this_cpu(timer_deadline)` directly to `MAX(deadline, now + timer_slop)` = the guest-chosen `timeout_abs_ns` without rounding or capping.
3. When the physical CPU enters a deep C-state (`acpi_processor_idle()` at `xen/arch/x86/acpi/cpu_idle.c:805` or `mwait_idle()` at `xen/arch/x86/cpu/mwait-idle.c:1110`), if HPET broadcast is active (`lapic_timer_off == hpet_broadcast_enter`), Xen runs `hpet_broadcast_enter()` (`xen/arch/x86/hpet.c:735-764`) with local IRQs disabled (`ASSERT(!local_irq_is_enabled())` at line 747), acquires `spin_lock(&ch->lock)` (line 756), and calls `reprogram_hpet_evt_channel(ch, deadline, NOW(), 1)` (line 762).
4. `reprogram_hpet_evt_channel()` computes `delta = expire - now`, clamps only the lower bound (`MIN_DELTA_NS`), calls `ns2ticks(delta, ch->shift, ch->mult)` (`hpet.c:167`), and executes the `force` retry loop (`hpet.c:175-178`).

### Defect in plain code terms
In `hpet_broadcast_init()` (`hpet.c:634-636`), every broadcast channel sets `ch->shift = 32` and `ch->mult = div_sc((unsigned long)hpet_rate, 1000000000UL, 32)`.

`ns2ticks()` (`hpet.c:118-124`) performs 64-bit multiplication before shifting right by `32`:
```c
static inline unsigned long ns2ticks(unsigned long nsec, int shift,
                                     unsigned long factor)
{
    uint64_t tmp = ((uint64_t)nsec * factor) >> shift;

    return (unsigned long) tmp;
}
```
And `reprogram_hpet_evt_channel()` (`hpet.c:166-179`) does:
```c
    delta = max_t(int64_t, delta, MIN_DELTA_NS);
    delta = ns2ticks(delta, ch->shift, ch->mult);

    if ( delta > UINT32_MAX )
    {
        hpet_write32(hpet_read32(HPET_COUNTER), HPET_Tn_CMP(ch->idx));
        return 0;
    }

    do {
        ret = hpet_next_event(delta, ch->idx);
        delta += delta;
    } while ( ret && force );
```
Three faults combine here:
1. Because `ch->shift == 32`, `((uint64_t)nsec * factor) >> 32` is bounded above by `UINT64_MAX >> 32 == UINT32_MAX`. The `if ( delta > UINT32_MAX )` branch added by commit `5eedd1fa1d` (which removed `MAX_DELTA_NS = 10 s`) is dead code and can never execute.
2. For any `delta >= ceil(2^64 / ch->mult)`, `(uint64_t)delta * ch->mult` silently overflows 64 bits modulo `2^64`. For common HPET frequencies, overflow starts at small idle durations: ~42.95 s at 100 MHz (`mult = 429496729`), ~178.96 s at 24 MHz (`mult = 103079215`), ~223.70 s at 19.2 MHz (`mult = 82463372`), ~299.97 s at 14.31818 MHz (`mult = 61496114`), and ~429.50 s at 10 MHz (`mult = 42949672`).
3. Whenever the wrapped 64-bit product lands in `[0, 2^32 - 1]` — a contiguous window of `floor(2^32 / ch->mult)` nanoseconds (10 ns at 100 MHz, 41 ns at 24 MHz, 69 ns at 14.318 MHz, 100 ns at 10 MHz) repeating at every multiple `k * 2^64 / ch->mult` — `ns2ticks()` returns `0`. With `delta == 0` and `force == 1` (always passed by `hpet_broadcast_enter()`), `hpet_next_event(0, ch->idx)` writes `HPET_Tn_CMP = cnt`, evaluates `(uint32_t)(cmp + 2 - cnt) > 0` as true, and returns `-ETIME`. Then `delta += delta` remains `0`, so `while ( ret && force )` spins forever with local interrupts disabled and `ch->lock` held. Any other CPU sharing `ch->lock` or waiting on this CPU for an IPI, TLB shootdown, or RCU grace period deadlocks, hanging the host.

(When called from `handle_hpet_broadcast()` at `hpet.c:231` with `force == 0`, `reprogram_hpet_evt_channel()` returns `-ETIME`, causing `goto again` to re-read `NOW()`, so that call path terminates once `NOW()` moves past the zero-window, though wrapped non-zero deltas still program spurious early wakeups.)

### Preconditions and Qubes defaults
- Requires HPET broadcast mode to be active, which requires `!boot_cpu_has(X86_FEATURE_XEN_ARAT)`, `hpet_broadcast_is_available()`, and deep C-states enabled (`xen_cpuidle != 0`; default `-1` = enabled).
- Under Qubes OS defaults, `opt_arat` is `true` (`xen/arch/x86/cpu/common.c:31`), `xen_cpuidle` is `-1` (`xen/arch/x86/setup.c:99`), and `opt_watchdog` is `false` (`xen/arch/x86/nmi.c:46`). Modern bare-metal Intel CPUs (with CPUID ARAT) and AMD CPUs (family > `0x11`) set `X86_FEATURE_XEN_ARAT`, installing `lapic_timer_nop` instead of `hpet_broadcast_enter`.
- Reachable whenever Xen is booted with `arat=0`/`no-arat`, on CPUs lacking ARAT (older Intel/AMD hardware or nested/virtualized Xen without CPUID ARAT), or on platforms where ARAT is unavailable. Note that Xen 4.22 HPET broadcast was actively exercised by Qubes maintainers on real hardware (commit `c4d5119195`, April 2026).

### Decisive observation for verification
On a Xen 4.22 (`r44`) host with HPET broadcast active (`arat=0` or non-ARAT CPU), observing a physical CPU enter `hpet_broadcast_enter()` with `per_cpu(timer_deadline, cpu) - NOW()` inside the `ns2ticks() == 0` wrap window (e.g., `~42.949673021 s` on a 100 MHz HPET or `~299.966012060 s` on a 14.318 MHz HPET) permanently locks that pCPU inside `reprogram_hpet_evt_channel()` with IRQs disabled and `ch->lock` held (triggering NMI watchdog panic if `watchdog=1`, or a host hang).

### Duplicate search and tree comparison
- **Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`):** Identical to `r44` (`diff` empty). `git log -L 118,181:xen/arch/x86/hpet.c` shows this defect was introduced on 2026-01-22 by commit `5eedd1fa1d` ("x86/HPET: don't arbitrarily cap delta in reprogram_hpet_evt_channel()") and has not been fixed since.
- **`xsa-history.tsv`:** No XSAs listed for `xen/arch/x86/hpet.c`.
- **Tracker (`/srv/qubes-lab/tracker`):** No hits for `reprogram_hpet_evt_channel`, `ns2ticks`, or `hpet_broadcast`.
- **Other tree (`r43`, Xen 4.19.6):** `r43` still has `delta = min_t(int64_t, delta, MAX_DELTA_NS);` with `MAX_DELTA_NS = MILLISECS(10*1000)` (10 s). In `r43`, `10^10 * mult` cannot overflow 64 bits for any HPET frequency below ~429.5 MHz (so standard 10–100 MHz HPETs are not affected in `r43`, though `hpet_setup()` allows up to 10 GHz where `10^10 * mult` still overflows). The regression affecting standard HPET frequencies is specific to `r44` / Xen 4.22+.
- **Variants (`xenidx.py similar` / `query`):** Checked `scale_delta()` (`arch/x86/time.c:136-151`), `mul_frac()` (`arch/x86/time.c:122-130`), `tsc_ticks2ns()` (`arch/x86/time.c:1682-1687`), `acpi_pm_tick_to_ns()` (`arch/x86/time.c:643-646`), and `stime_tick_to_ns()` (`arch/x86/acpi/cpu_idle.c:346-349`). Those helpers use 128-bit `mulq`/`shrd` (`scale_delta`) rather than 64-bit multiplication and do not have this bug.

### Ratings
- `defect: high` — Deterministic infinite loop in Xen hypervisor context with local IRQs disabled and a broadcast channel spinlock held, escalating to a full host hang; also renders the `delta > UINT32_MAX` guard dead code and corrupts all HPET broadcast timeouts >= ~43–430 s.
- `trigger under Qubes defaults: low` — `opt_arat` defaults to `true`, so modern bare-metal Intel/AMD Qubes hosts do not enable HPET broadcast unless `arat=0` is set or the CPU lacks ARAT; on hosts where HPET broadcast is active, any unprivileged guest reaches it directly with no special privileges.

---

## LEAD X44-0277-02 | xen/arch/x86/gdbsx.c:102 | code-note: dbg_pv_va2mfn omits _PAGE_PRESENT, page-owner, and mfn_valid checks, allowing arbitrary host MFN read/write and unmapped directmap fault

- **Class:** `code-note` (not security under Qubes defaults; D0 dom0-only)
- **Affected function:** `dbg_pv_va2mfn()` (`xen/arch/x86/gdbsx.c:68-109`)

### Path
`do_domctl(XEN_DOMCTL_gdbsx_guestmemio)` (`xen/common/domctl.c:315,951`) -> `xsm_domctl(XSM_PRIV, d, op)` (`xen/common/domctl.c:550`, dom0 only) -> `arch_do_domctl()` (`xen/arch/x86/domctl.c:938`) -> `gdbsx_domctl()` (`xen/arch/x86/gdbsx.c:190`) -> `gdbsx_guest_mem_io()` (`gdbsx.c:160`) -> `dbg_rw_guest_mem()` (`gdbsx.c:130`) -> `dbg_pv_va2mfn()` (`gdbsx.c:68`).

### Defect in plain code terms
1. **Missing `_PAGE_PRESENT`, owner, writable-type, and refcount validation on L1 PTEs (`gdbsx.c:102-108`):**
   ```c
   l1t = map_domain_page(mfn);
   l1e = l1t[l1_table_offset(vaddr)];
   unmap_domain_page(l1t);
   mfn = l1e_get_mfn(l1e);

   return mfn_valid(mfn) ? mfn : INVALID_MFN;
   ```
   Unlike the L4, L3, and L2 steps above, L1 never checks `l1e_get_flags(l1e) & _PAGE_PRESENT`. In Xen PV guests, `promote_l1_table()` (`xen/arch/x86/mm.c:1328`) and `mod_l1_entry()` (`xen/arch/x86/mm.c:2163`) allow arbitrary non-present L1 PTE bit patterns (such as zeroed PTEs or guest OS swap/protnone entries). Because `mfn_valid(_mfn(0))` is true and any in-RAM MFN passes `mfn_valid(mfn)`, reading or writing an unmapped/swapped PV virtual address via `gdbsx` reads or overwrites host physical page 0 or an arbitrary host RAM MFN chosen by the non-present PTE (including Xen memory or another domain's memory). Furthermore, `dbg_pv_va2mfn()` does not restrict L4 slots with `is_guest_l4_slot()` (allowing walks into Xen's own hypervisor L4 slots), does not verify `page_get_owner(mfn_to_page(mfn)) == dp`, does not check `_PAGE_RW` / `PGT_writable_page` on writes (allowing writes directly into validated PV page-table pages), and holds no page reference while `gdbsx_guest_mem_io()` does not require `dp` to be paused.
2. **Missing `mfn_valid(mfn)` check before `map_domain_page(mfn)` (`gdbsx.c:76-94`):** When `pgd3val != 0`, `mfn = maddr_to_mfn(cr3_pa(pgd3val))` is passed directly to `map_domain_page(mfn)` at line 94 without `mfn_valid(mfn)`. Passing an out-of-range `pgd3val` maps an unbacked directmap/mapcache virtual address and causes a hypervisor `#PF` on `l2t[l2_table_offset(vaddr)]`. When `pgd3val == 0` and `dp->vcpu[0]->arch.cr3 == 0` (uninitialized PV vCPU), `mfn = 0` walks host physical page 0 as an L4 table.

### Preconditions and Qubes defaults
- `CONFIG_GDBSX=y` is enabled in Qubes `r44` and `r43` (`xen/.config`).
- `XEN_DOMCTL_gdbsx_guestmemio` is gated by `xsm_domctl(XSM_PRIV, d, op)` (`xen/common/domctl.c:550`), which under Qubes default `!CONFIG_XSM` requires `is_control_domain(current->domain)` (dom0 only). Stub domains (`XSM_DM_PRIV`) and normal qubes cannot invoke it.
- Qubes OS does not invoke `gdbsx` under normal operation. Only a dom0 administrator manually debugging a PV guest (e.g., a PV stubdom) via `gdbsx` triggers this code; in that non-default case, the target PV guest controls non-present L1 PTE values and thus the host MFN accessed by Xen.

### Duplicate search and tree comparison
- **Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`):** Identical to `r44`. Last touching commit on lines 31–153 is `ef20ffd13d` ("x86/gdbsx: convert 'user' to 'guest' accesses").
- **`xsa-history.tsv`:** No XSAs listed for `xen/arch/x86/gdbsx.c`.
- **Tracker (`/srv/qubes-lab/tracker`):** No hits for `dbg_pv_va2mfn` or `gdbsx`.
- **Other tree (`r43`):** Identical (`0.0%` diff).

### Ratings
- `defect: high` — Unchecked non-present L1 PTEs and missing ownership/writable checks permit arbitrary host physical memory read/write (including Xen memory) and unchecked `pgd3val` permits a hypervisor `#PF`.
- `trigger under Qubes defaults: low` — `code-note`; strictly dom0-only (`XSM_PRIV`), and `gdbsx` is a manual developer tool never run under Qubes defaults.

---

## LEAD X44-0277-03 | xen/arch/x86/gdbsx.c:37 | code-note: dbg_hvm_va2mfn and dbg_pv_va2mfn dereference dp->vcpu[0] without checking dp->vcpu/max_vcpus, and dbg_hvm_va2mfn returns non-RAM p2m_mmio_direct MFNs

- **Class:** `code-note` (not security under Qubes defaults; D0 dom0-only)
- **Affected functions:** `dbg_hvm_va2mfn()` (`xen/arch/x86/gdbsx.c:31-52`) and `dbg_pv_va2mfn()` (`xen/arch/x86/gdbsx.c:68-109`)

### Path
`do_domctl(XEN_DOMCTL_gdbsx_guestmemio)` (`xen/common/domctl.c:315,951`) -> `xsm_domctl(XSM_PRIV, d, op)` (`xen/common/domctl.c:550`, dom0 only) -> `arch_do_domctl()` (`xen/arch/x86/domctl.c:938`) -> `gdbsx_domctl()` (`gdbsx.c:190`) -> `gdbsx_guest_mem_io()` (`gdbsx.c:160`) -> `dbg_rw_guest_mem()` (`gdbsx.c:128-130`) -> `dbg_hvm_va2mfn()` (`gdbsx.c:37`) / `dbg_pv_va2mfn()` (`gdbsx.c:75`).

### Defect in plain code terms
1. **Unchecked `dp->vcpu[0]` NULL pointer dereference:** `gdbsx_guest_mem_io()` (`gdbsx.c:158`) checks only `if ( d && !d->is_dying )`, not whether `d->vcpu` has been allocated (`XEN_DOMCTL_max_vcpus`) or `d->vcpu[0]` is non-NULL. Unlike `gdbsx_domctl()`'s `pausevcpu`/`unpausevcpu` (which use `domain_vcpu()`) and `domstatus` (which uses `for_each_vcpu()`), both `dbg_hvm_va2mfn()` (`gdbsx.c:37`: `paging_gva_to_gfn(dp->vcpu[0], vaddr, &pfec)`) and `dbg_pv_va2mfn()` (`gdbsx.c:75`: `dp->vcpu[0]->arch.cr3` when `pgd3val == 0`) unconditionally index `dp->vcpu[0]` and dereference it (`paging_gva_to_gfn()` immediately dereferences `v->domain` at `xen/arch/x86/mm/p2m.c:1636`). Calling `XEN_DOMCTL_gdbsx_guestmemio` on a newly created domain with `d->vcpu == NULL` (or `d->vcpu[0] == NULL`) causes a hypervisor NULL pointer dereference.
2. **Missing `p2m_is_ram()` / `mfn_valid()` check in `dbg_hvm_va2mfn()` (`gdbsx.c:41-49`):** `get_gfn(dp, gfn_x(*gfn), &gfntype)` only rejects `p2m_is_readonly(gfntype) && toaddr` and `mfn_eq(mfn, INVALID_MFN)`. For a `p2m_mmio_direct` mapping (such as a passthrough PCI BAR in a driver domain), `get_gfn()` returns the physical MMIO MFN without validating `p2m_is_ram(gfntype)` or `mfn_valid(mfn)`. `dbg_rw_guest_mem()` then maps that MMIO MFN via `map_domain_page(mfn)` (which uses the WB directmap/mapcache and can fault if the MMIO address lies beyond the directmap) and reads or writes it.

### Preconditions and Qubes defaults
- `CONFIG_GDBSX=y` is enabled in Qubes `r44` and `r43`.
- Strictly dom0-only via `xsm_domctl(XSM_PRIV, d, op)` (`xen/common/domctl.c:550`); `gdbsx` is not invoked under Qubes defaults.

### Duplicate search and tree comparison
- **Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`):** Identical to `r44`.
- **`xsa-history.tsv`:** No XSAs listed for `xen/arch/x86/gdbsx.c`.
- **Tracker (`/srv/qubes-lab/tracker`):** No hits for `dbg_hvm_va2mfn` or `gdbsx`.
- **Other tree (`r43`):** Identical (`0.0%` diff).

### Ratings
- `defect: medium` — Deterministic hypervisor NULL pointer dereference when `d->vcpu == NULL` or `d->vcpu[0] == NULL`, plus missing RAM/MFN validation on `p2m_mmio_direct` mappings before `map_domain_page()`.
- `trigger under Qubes defaults: low` — `code-note`; strictly dom0-only (`XSM_PRIV`) and `gdbsx` is unused by Qubes defaults.

---

## LEAD X44-0277-04 | xen/arch/x86/hpet.c:600 | code-note: hpet_broadcast_init leaves hpet_events allocated with msi.irq >= 0 on failure, causing NULL dereference in hpet_broadcast_resume on S3 resume

- **Class:** `code-note` (not security; boot/firmware + dom0 S3 resume only)
- **Affected functions:** `hpet_broadcast_init()` (`xen/arch/x86/hpet.c:579-648`) and `hpet_broadcast_resume()` (`xen/arch/x86/hpet.c:656-706`) (with secondary boot-OOM path in `hpet_setup_msi_irq()` at `hpet.c:353-355`)

### Path
1. At boot on a `!X86_FEATURE_XEN_ARAT` system with HPET present and `cpuidle=1` (`xen_cpuidle > 0`), `_disable_pit_irq(true)` (`xen/arch/x86/time.c:2686`) calls `hpet_broadcast_init()`.
2. `hpet_broadcast_init()` calls `hpet_fsb_cap_lookup()` (`hpet.c:590`), which allocates `hpet_events = xzalloc_array(struct hpet_event_channel, num_chs)` (`hpet.c:399`). If no timer advertises `HPET_TN_FSB_CAP` or every `hpet_assign_irq()` fails, `hpet_fsb_cap_lookup()` returns with `num_hpets_used == 0` without freeing `hpet_events`. Thus `hpet_events != NULL`, `hpet_events[0].flags == 0`, and `hpet_events[0].msi.irq` is either `0` (zero-initialized) or the destroyed IRQ number left behind by `hpet_assign_irq()` (`hpet.c:376`).
3. Back in `hpet_broadcast_init()` (`hpet.c:599-607`), if `!(hpet_id & HPET_ID_LEGSUP)` (line 600) or `!zalloc_cpumask_var(&hpet_events->cpumask)` (line 605), the function returns early without freeing `hpet_events` and before setting `hpet_events->msi.irq = -1` (line 607).
4. Because `xen_cpuidle > 0`, `_disable_pit_irq(true)` returns `-1` (`time.c:2693`), so `disable_pit_irq()` (`time.c:2710`) does NOT clear `xen_cpuidle`.
5. When dom0 later performs ACPI S3 suspend/resume (`XENPF_enter_acpi_sleep` -> `time_resume()` at `time.c:2772` -> `_disable_pit_irq(false)` at `time.c:2686` -> `hpet_broadcast_resume()` at `hpet.c:656`), `hpet_broadcast_resume()` sees `hpet_events != NULL`, `num_hpets_used == 0`, `!(hpet_events->flags & HPET_EVT_DISABLE)`, sets `n = 1`, sees `hpet_events[0].msi.irq >= 0` (`0` or destroyed IRQ), and calls `__hpet_setup_msi_irq(irq_to_desc(hpet_events[0].msi.irq))` (`hpet.c:693`).
6. `__hpet_setup_msi_irq()` (`hpet.c:321`) calls `hpet_msi_write(desc->action->dev_id, &msg)`. For IRQ 0 (`irq0` at `xen/arch/x86/time.c:238-240`), `desc->action->dev_id` is `NULL`, so `hpet_msi_write()` dereferences NULL at `ch->msi.msg = *msg` (`hpet.c:281`). For a destroyed IRQ (`destroy_irq()` at `xen/arch/x86/irq.c:349`), `desc->action` itself is `NULL`, so `desc->action->dev_id` at `hpet.c:321` dereferences NULL.
7. (Related boot-OOM defect in the same init path: in `hpet_setup_msi_irq()` at `hpet.c:353-355`, `desc->handler = &hpet_msi_type` is assigned before `request_irq()`. If `request_irq()` returns `-ENOMEM` at `arch/x86/irq.c:1067` leaving `desc->action == NULL`, caller `hpet_assign_irq()` calls `destroy_irq(irq)` -> `desc->handler->shutdown(desc)` = `hpet_msi_mask(desc)` (`hpet.c:271`), which dereferences `desc->action->dev_id` on NULL `desc->action`.)

### Preconditions and Qubes defaults
- Boot/firmware and dom0-only S3 resume path; no untrusted guest can trigger or influence it.
- Requires `!X86_FEATURE_XEN_ARAT`, `cpuidle=1` (`xen_cpuidle > 0`; default is `-1`), an HPET with neither usable FSB/MSI timers nor `HPET_ID_LEGSUP` (or boot OOM on `zalloc_cpumask_var`), followed by dom0 S3 suspend/resume.

### Duplicate search and tree comparison
- **Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`):** Identical to `r44`. Commit `c4d5119195` ("x86/HPET: channel handling in hpet_broadcast_resume()") touched `hpet_broadcast_resume()` on 2026-04-16 without fixing the leaked `hpet_events` state from failed `hpet_broadcast_init()`.
- **`xsa-history.tsv`:** No XSAs listed for `xen/arch/x86/hpet.c`.
- **Tracker (`/srv/qubes-lab/tracker`):** No hits for `hpet_broadcast_init` or `hpet_broadcast_resume`.
- **Other tree (`r43`):** Same unfreed `hpet_events` and `hpet_broadcast_resume()` check exist in `r43`.

### Ratings
- `defect: medium` — Clear NULL pointer dereference in `hpet_msi_write()` / `__hpet_setup_msi_irq()` on S3 resume (and in `hpet_msi_mask()` on boot `request_irq` OOM).
- `trigger under Qubes defaults: low` — `code-note`; no guest path, requires non-default `!XEN_ARAT` + `cpuidle=1` + non-legacy/non-MSI HPET (or boot OOM) + dom0 S3 resume.

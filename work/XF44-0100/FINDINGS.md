# Findings - X44-0100 (`xen/arch/x86/include/asm/event.h:1-55`)

No leads.

## Why the bug-class pass found nothing

`xen/arch/x86/include/asm/event.h` (55 lines in `r44`, byte-for-byte identical to upstream `/srv/qubes-lab/repos/xen` `dev-qubes`) contains only five 1-5 line `static inline` helpers, two extern prototypes (`vcpu_mark_events_pending`, `hvm_local_events_need_delivery`), and one `#ifdef CONFIG_PV_SHIM` macro (`arch_evtchn_is_special`) that is not compiled in Qubes' `xen/.config`:

- `vcpu_event_delivery_is_enabled()` (lines 16-19): only called on x86 by dom0-only `dump_domains()` (`xen/common/keyhandler.c:339`, reached via physical serial debug key `'q'`, `XEN_SYSCTL_debug_keys` behind `xsm_sysctl(XSM_PRIV, op)`, or host crash actions). Untrusted qubes, stub domains, and driver domains cannot trigger it.
- `local_events_need_delivery()` (lines 22-31): O(1) read-only boolean query on `current` dispatching HVM/PVH vCPUs to `hvm_local_events_need_delivery(v)` and PV vCPUs to two single-byte `uint8_t` flags in `vcpu_info` (`evtchn_upcall_pending` and `evtchn_upcall_mask`). All non-idle vCPUs have a non-NULL `v->vcpu_info_area.map` initialized by `vcpu_info_reset()` (`xen/common/domain.c:498`), `general_preempt_check()` guards `!is_idle_vcpu(current)`, and PV vCPUs cannot initialize on `dummy_vcpu_info` (`xen/common/domain.c:2160`). Guest modification of its own `vcpu_info` flags can only toggle self-wakeup or self-preemption.
- `local_event_delivery_disable()` (lines 33-36): unused `static inline` with zero callers in `r44` (`built=no`; the only `r43` caller in `svm.c` was removed before `r44`).
- `local_event_delivery_enable()` (lines 38-41): writes constant `0` to `current`'s `evtchn_upcall_mask` byte from `vcpu_block_enable_events()` (`SCHEDOP_block` and `hvm_hlt()`). Custom `vcpu_info` pages are validated as single-page, aligned, and `PGT_writable_page` in `map_guest_area()` (`xen/common/domain.c:1863-1883`). For unregistered HVM/PVH vCPUs `>= 32`, writing `0` to `dummy_vcpu_info.evtchn_upcall_mask` is observable-state-preserving because no path in Xen can set `dummy_vcpu_info.evtchn_upcall_mask` to a non-zero value and HVM/PVH does not read it.
- `arch_get_virq_type()` (lines 44-47): ignores `virq` and unconditionally returns `VIRQ_GLOBAL`, matching x86's only architecture-specific VIRQ (`VIRQ_MCA = VIRQ_ARCH_0`) and failing closed (`-EBUSY` in `evtchn_bind_virq()` at `xen/common/event_channel.c:502`) for every untrusted domain across `VIRQ_ARCH_0..VIRQ_ARCH_7`.
- `arch_evtchn_is_special()` (lines 49-53, added by `XSA-343` commit `e045199c7c9c`): compiled out because `CONFIG_PV_SHIM` is not set in Qubes' `xen/.config`.

Note on adjacent out-of-chunk findings already tracked in `/srv/qubes-lab/tracker/work/`:
- Cross-domain mutation of global `dummy_vcpu_info.evtchn_upcall_pending` resides in `vcpu_mark_events_pending()` (`xen/arch/x86/domain.c:2646`, tracked in `XF44-0004`), not in `asm/event.h`.
- Failure to undo `arch_vcpu_block(v)` when `local_events_need_delivery()` returns true resides in `vcpu_block()` / `do_poll()` (`xen/common/sched/core.c:1429-1435,1468-1488`, tracked in `XF44-0021` / `XF44-0058`), not in `asm/event.h`.

## Comparison with `r43` and upstream

- `r43` (`Xen 4.19.6-9`) differs from `r44` (`Xen 4.22.0-1`) only in: (1) `void vcpu_kick(struct vcpu *v);` moved out to `<xen/event.h>` (`9dfcbabb68`), (2) `arch_virq_is_global()` returning `bool` (`true`) replaced by `arch_get_virq_type()` returning `enum virq_type` (`VIRQ_GLOBAL`) (`bb1accab69`), and (3) `local_event_delivery_disable()` was compiled in `r43` (`svm.c`) but has zero callers in `r44`. Neither difference introduces a defect in `r44` or `r43`.
- Newest upstream (`ssh aws` `/srv/qubes-lab/repos/xen`, `dev-qubes`): identical to `r44`.

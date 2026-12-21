# Findings: X43-0058

## LEAD X43-0058-01 | xen/arch/x86/time.c:1634 | `__update_vcpu_system_time()` accesses host-global `dummy_vcpu_info` and propagates its shared `version` counter into guest secondary time areas for unregistered HVM/PVH vCPUs >= 32

### Path from the attacker to the line
1. An HVM or PVH domain is configured with `vcpus >= 33` (`v->vcpu_id >= XEN_LEGACY_MAX_VCPUS`, where `XEN_LEGACY_MAX_VCPUS == 32`). During vCPU creation, `vcpu_info_reset()` (`xen/common/domain.c:126-134`) sets `v->vcpu_info_area.map = &dummy_vcpu_info` (`xen/common/domain.c:82`, single host-global static `vcpu_info_t`).
2. Unlike PV domains — which `common_vcpu_op()` (`xen/common/domain.c:1858`) and `compat_common_vcpu_op()` (`xen/common/compat/domain.c:52`) reject with `-EINVAL` if `v->vcpu_info_area.map == &dummy_vcpu_info` — an HVM or PVH guest brings up vCPU `>= 32` (via `VCPUOP_initialise`/`VCPUOP_up` or LAPIC SIPI) without calling `VCPUOP_register_vcpu_info`.
3. Optionally, the guest registers a secondary time area on that vCPU via `HYPERVISOR_vcpu_op(VCPUOP_register_vcpu_time_phys_area, ...)` (`xen/arch/x86/domain.c:1647-1672`) or `HYPERVISOR_vcpu_op(VCPUOP_register_vcpu_time_memory_area, ...)` (`xen/arch/x86/domain.c:1629-1645` / `xen/arch/x86/x86_64/domain.c:100-119`), neither of which requires `v->vcpu_info_area.map != &dummy_vcpu_info`.
4. Whenever that vCPU runs any time update trigger — scheduling in via `context_switch()` (`xen/arch/x86/domain.c:2173`), periodic `TIME_CALIBRATE_SOFTIRQ` -> `local_time_calibration()` (`xen/arch/x86/time.c:1827, 1925`), writing `MSR_IA32_TSC` -> `hvm_set_guest_tsc_msr()` (`xen/arch/x86/hvm/hvm.c:417`), writing `MSR_IA32_TSC_ADJUST` -> `hvm_set_guest_tsc_adjust()` (`xen/arch/x86/hvm/hvm.c:426`), or re-calling `VCPUOP_register_vcpu_time_memory_area` -> `update_vcpu_time_handle()` (`xen/arch/x86/domain.c:1605`) — Xen invokes `update_vcpu_system_time(v)` (`xen/arch/x86/time.c:1712`) or `force_update_vcpu_system_time(v)` (`xen/arch/x86/time.c:1717`) -> `__update_vcpu_system_time(v, force)` (`xen/arch/x86/time.c:1629-1658`).

### What the attacker controls and what goes wrong
The guest chooses to omit `VCPUOP_register_vcpu_info` on vCPU `>= 32`, controls when `__update_vcpu_system_time()` executes (e.g., on demand via `WRMSR MSR_IA32_TSC_ADJUST` or `VCPUOP_register_vcpu_time_memory_area`), and controls whether to register a guest-readable secondary time area (`time_guest_area` or `time_info_guest`).

In `xen/arch/x86/time.c:1629-1658`:

```c
static void __update_vcpu_system_time(struct vcpu *v, int force)
{
    struct vcpu_time_info *u, _u;
    const struct domain *d = v->domain;

    if ( !v->vcpu_info_area.map )
        return;

    u = &vcpu_info(v, time);

    collect_time_info(v, &_u);

    /* Don't bother unless timestamp record has changed or we are forced. */
    _u.version = u->version; /* make versions match for memcmp test */
    if ( !force && !memcmp(u, &_u, sizeof(_u)) )
        return;

    /* 1. Update guest kernel version. */
    _u.version = u->version = version_update_begin(u->version);
    smp_wmb();
    /* 2. Update all other guest kernel fields. */
    *u = _u;
    smp_wmb();
    /* 3. Update guest kernel version. */
    u->version = version_update_end(u->version);

    if ( !update_secondary_system_time(v, &_u) && is_pv_domain(d) &&
         !is_pv_32bit_domain(d) && !(v->arch.flags & TF_kernel_mode) )
        v->arch.pv.pending_system_time = _u;
}
```

Line `1634` checks only `!v->vcpu_info_area.map` and misses `v->vcpu_info_area.map == &dummy_vcpu_info` (unlike `vcpu_info_populate()` at `xen/common/domain.c:1818`). Because `&dummy_vcpu_info` is non-NULL, `u` aliases the single host-global `dummy_vcpu_info.native.time` shared by every unregistered vCPU `>= 32` across all domains.

Consequences:
- **Unsynchronized cross-domain data race on global `dummy_vcpu_info.native.time` (`shown`)**: Lines `1642-1653` read `u->version`, run `memcmp(u, &_u, sizeof(_u))`, and perform non-atomic multi-word stores (`u->version = ...`, `*u = _u`, `u->version = ...`) on the host-global `dummy_vcpu_info` concurrently from multiple pCPUs and across domains, tearing `dummy_vcpu_info.native.time` and bouncing its cache line.
- **Cross-domain leakage of the shared 32-bit `dummy_vcpu_info.native.time.version` counter into guest memory (`shown`)**: Line `1647` loads `u->version` from host-global `dummy_vcpu_info.native.time.version` into `_u.version = version_update_begin(u->version)`, and line `1655` passes `&_u` directly to `update_secondary_system_time(v, &_u)`, which writes `_u.version` and `version_update_end(_u.version)` into the guest's registered secondary time area (`write_time_guest_area()` at `time.c:1660-1673` or `__copy_field_to_guest()`/`__copy_to_guest()` at `time.c:1694-1705`). Thus, if two HVM/PVH domains each have an unregistered vCPU `>= 32`, one domain reading its own secondary time area observes increments (+2 per update) triggered by the other domain's `__update_vcpu_system_time()` calls (a cross-domain counter covert/side channel).
- **Spurious skip or non-monotonic/torn secondary time version updates (`inferred`)**: When another vCPU or domain concurrently writes `dummy_vcpu_info.native.time`, the `memcmp(u, &_u, sizeof(_u))` check at line `1643` compares against another vCPU's timestamp record, and concurrent updates to `u->version` at lines `1647`/`1653` can cause lost increments or duplicate `version` values delivered to a guest's secondary time area.
- **No out-of-bounds memory corruption or Xen crash (`shown`)**: `dummy_vcpu_info` is a valid `vcpu_info_t` in Xen `.bss`, `collect_time_info()` zeroes `_u`, all accesses stay within `sizeof(struct vcpu_time_info)` (32 bytes), guests cannot map `dummy_vcpu_info`, and `vcpu_info_populate()` zeroes newly registered `vcpu_info_area` pages instead of copying `dummy_vcpu_info`.

### Preconditions under Qubes defaults
- Domain type: HVM or PVH qube (`is_hvm_domain(d)`), since PV domains cannot initialize vCPUs `>= 32` without first calling `VCPUOP_register_vcpu_info` (`xen/common/domain.c:1858`).
- Configuration: The qube must be configured with `vcpus >= 33` (which requires a host with `>= 33` logical CPUs or over-provisioned vCPUs and explicit user override of `qvm-prefs <vm> vcpus`). Under Qubes OS defaults, `vcpus` defaults to `2` (`qubes-core-admin/qubes/vm/qubesvm.py:899-906`), so no default qube ever reaches `vcpu_id >= 32`.
- Cross-domain counter leak precondition: Requires a second HVM/PVH domain also configured with `vcpus >= 33` whose guest OS leaves `VCPUOP_register_vcpu_info` unregistered on at least one vCPU `>= 32` (standard Linux kernels call `VCPUOP_register_vcpu_info` on every vCPU at bringup, so a Linux victim domain would only leave it unregistered briefly or if modified/custom; dom0 Linux also registers `vcpu_info`).
- XSM: Works with Qubes default dummy XSM (`CONFIG_XSM` unset); `VCPUOP_register_vcpu_time_{phys,memory}_area` and TSC MSR writes require no special privileges.
- What could not be established from source alone: Whether any non-Linux HVM guest OS commonly run on Qubes (e.g., Windows without Xen PV drivers, or BSD guests) brings up vCPUs `>= 32` without calling `VCPUOP_register_vcpu_info` when given `>= 33` vCPUs, and whether `dummy_vcpu_info.native.time` cache-line contention measurably degrades other domains on high-core-count systems.

### Decisive observation for a lab test
On a host running two HVM/PVH test domains configured with `>= 33` vCPUs where both domains bring up vCPU 32 without calling `VCPUOP_register_vcpu_info` and Domain A registers a secondary time area on vCPU 32 (`VCPUOP_register_vcpu_time_phys_area` or `VCPUOP_register_vcpu_time_memory_area`), record `version` in Domain A's secondary time area before and after Domain B triggers `__update_vcpu_system_time()` on its vCPU 32 (for example via `WRMSR MSR_IA32_TSC_ADJUST`) while Domain A triggers one forced update; before a fix, Domain A observes `version` jumping by more than 2 (reflecting Domain B's increments of global `dummy_vcpu_info.native.time.version`), whereas after skipping `dummy_vcpu_info` (or tracking per-vCPU version independently of `dummy_vcpu_info`), Domain B's updates do not change Domain A's secondary time area `version` and global `dummy_vcpu_info.native.time` is never written.

### Duplicate search
- Newest upstream (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47a2`, 2026-11-22): `git log -L :__update_vcpu_system_time:xen/arch/x86/time.c` shows the last change was `801b804945` ("x86/time: Fix UBSAN failure in __update_vcpu_system_time()"), which moved `u = &vcpu_info(v, time)` below `if ( !v->vcpu_info_area.map ) return;`. The function at `xen/arch/x86/time.c:1831-1860` is unchanged and still omits any `== &dummy_vcpu_info` check.
- `xsa-history.tsv`: no entries (`-`) for `xen/arch/x86/time.c`.
- Tracker (`/srv/qubes-lab/tracker` on `aws`): previously recorded as a variant in `work/XV-011/VARIANTS.md:17` (`LEAD V-011-02 | xen/arch/x86/time.c:1765 | __update_vcpu_system_time() writes non-atomically to global dummy_vcpu_info.time across domains for unregistered HVM/PVH vCPUs >= 32`), linked to `X44-0004-01` (`vcpu_mark_events_pending`) and `X44-0101-01`. Note that `XV-011/VARIANTS.md:25` stated Xen never consumes `dummy_vcpu_info.time` for guest-visible outputs; this review additionally shows that line `1647`/`1655` propagates `dummy_vcpu_info.native.time.version` directly into guest memory via `update_secondary_system_time(v, &_u)`.

### Comparison with `r44`
Identical code exists in `r44` at `/srv/lanes/xenwave/trees/r44/xen/arch/x86/time.c:1757-1786` (`if ( !v->vcpu_info_area.map ) return;` at line `1762`, `u = &vcpu_info(v, time);` at line `1765`, `update_secondary_system_time(v, &_u)` at line `1783`).

### Variants
- `xenidx.py similar r43:xen/arch/x86/time.c:__update_vcpu_system_time -k 15`:
  - `force_update_vcpu_system_time` (`time.c:1717`), `update_vcpu_system_time` (`time.c:1712`): wrappers directly calling `__update_vcpu_system_time`.
  - `force_update_secondary_system_time` (`time.c:1722`), `update_secondary_system_time` (`time.c:1675`), `write_time_guest_area` (`time.c:1660`): do not touch `v->vcpu_info_area.map` or `dummy_vcpu_info`; `force_update_secondary_system_time` uses `u.version = -1`, while `update_secondary_system_time` consumes the `u->version` passed in from `__update_vcpu_system_time`.
  - `update_vcpu_time_handle` (`xen/arch/x86/domain.c:1585`), `time_area_populate` (`xen/arch/x86/domain.c:1568`): manage `time_info_guest`/`time_guest_area`; do not check `dummy_vcpu_info` (which is what allows an unregistered vCPU `>= 32` to register a secondary time area).
  - `collect_time_info` (`time.c:1561`), `hvm_set_guest_time` (`vpt.c:51`), `update_domain_wallclock_time` (`common/time.c:97`), `hvm_get_guest_time_fixed` (`vpt.c:28`), `hvm_init_guest_time` (`vpt.c:19`), `pmt_update_time` (`hvm/pmtimer.c:87`), `do_settime` (`common/time.c:127`): do not access `v->vcpu_info_area.map` or `dummy_vcpu_info`.
- `xenidx.py query --tree r43 "writing to vcpu_info_area.map or dummy_vcpu_info without checking dummy_vcpu_info" -k 15` (plus grep of `vcpu_info_area.map` across `r43`):
  - `vcpu_info_populate` (`xen/common/domain.c:1814-1827`): properly checks `v->vcpu_info_area.map == &dummy_vcpu_info` and zeroes `info` rather than copying `dummy_vcpu_info`.
  - `vcpu_info_reset` (`xen/common/domain.c:126-134`): assigns `&dummy_vcpu_info` when `v->vcpu_id >= XEN_LEGACY_MAX_VCPUS`.
  - `common_vcpu_op` (`xen/common/domain.c:1858`) and `compat_common_vcpu_op` (`xen/common/compat/domain.c:52`): reject `VCPUOP_initialise` on `dummy_vcpu_info` only for `is_pv_domain(d)`, allowing HVM/PVH domains to proceed.
  - `map_guest_area` (`xen/common/domain.c:1545-1656`), `unmap_guest_area` (`xen/common/domain.c:1663-1687`), `runstate_area_populate` (`xen/common/domain.c:1830`, `xen/arch/x86/x86_64/domain.c:16`), `arch_dump_vcpu_info` (`xen/arch/x86/domain.c:2553`): do not mutate `dummy_vcpu_info`.
  - Related cross-file variant found via `vcpu_info()` grep: `vcpu_mark_events_pending()` (`xen/arch/x86/domain.c:2578-2590`, outside this chunk; already tracked as `X44-0004-01`) mutates `dummy_vcpu_info.native.evtchn_upcall_pending` via `test_and_set_bit(0, &vcpu_info(v, evtchn_upcall_pending))` without checking `== &dummy_vcpu_info`.

### Optional features, modes, and parameters
- `vcpus` (qube vCPU count >= 33): Qubes default is `2`, set in `qubes-core-admin/qubes/vm/qubesvm.py:899-906` (`default=default_with_template("vcpus", 2, active=False)`) and rendered into libvirt XML at `qubes-core-admin/templates/libvirt/xen.xml:20` (`<vcpu placement="static">{{ vm.vcpus }}</vcpu>`). `libxl` defaults `max_vcpus` to `1` (`tools/libs/light/libxl_create.c:191-192`). An untrusted guest **cannot** change its own `vcpus` count.
- `VCPUOP_register_vcpu_info` omission on HVM/PVH: controlled entirely by the guest kernel/code.
- `VCPUOP_register_vcpu_time_memory_area` / `VCPUOP_register_vcpu_time_phys_area`: enabled unconditionally for all HVM/PVH guests in `do_vcpu_op()` (`xen/arch/x86/domain.c:1629-1672`; line `1652` has `if ( 0 /* TODO: ... */ )`); controlled entirely by the guest.

### Ratings
- `defect: medium` — `__update_vcpu_system_time()` performs unsynchronized cross-domain writes to host-global `dummy_vcpu_info.native.time` and copies `dummy_vcpu_info.native.time.version` into guest-readable secondary time areas via `update_secondary_system_time()`, creating a real cross-domain data race and counter leak (though no host memory corruption or crash).
- `trigger under Qubes defaults: low` — Qubes OS defaults to 2 vCPUs per qube (`qubesvm.py:903`), far below `XEN_LEGACY_MAX_VCPUS` (`32`), and guests cannot raise their own vCPU count; reaching the code requires a host/config with `>= 33` vCPUs assigned to an HVM/PVH qube, and cross-domain observation further requires a second domain with an unregistered vCPU `>= 32`.

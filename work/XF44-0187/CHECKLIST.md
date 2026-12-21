# Bug-Class Checklist: X44-0187 (`xen/arch/x86/time.c:1491-2930`, tree `r44`)

Scope note check against `scope.tsv`: `scope.tsv` assigns class `G` to `xen/arch/x86/time.c` with a generic G10 reachability note ("core services every hypercall and exit path uses...; guest debug output reaches the console code"). In lines 1491-2930, class `G` is accurate, but untrusted domains reach this range through direct hypercall, trap, MSR, and CPUID paths (`__HYPERVISOR_vcpu_op`, PV I/O port 0x70-0x71 writes, HVM `MSR_IA32_TSC`/`MSR_IA32_TSC_ADJUST`/`MSR_IA32_TSC_DEADLINE` writes, PV `RDTSC` emulation, and `CPUID` leaf `0x40000003`), while 25 of the 49 functions are strictly boot-only (`__init`/`__initcall`/`custom_param`), dom0-only (`XSM_PRIV` / `is_hardware_domain`), or host S3 suspend/resume and AP hotplug routines.

## a. Sizes, counts, and indices from a guest (overflow, truncation, signedness, off-by-one, missing upper bound)
- Checked `rtc_guest_write` (`time.c:1492-1541`): `port` is restricted to `RTC_PORT(0)` (`0x70`) or `RTC_PORT(1)` (`0x71`) for non-hardware domains by `is_cmos_port()` (`time.c:1417-1418`); `cmos_alias_mask` only sets bits `{2, 4}` (`time.c:1373`), so `port & ~cmos_alias_mask` matches `0x70`/`0x71` and `port - 1` cannot underflow; `data` is masked to 7 bits for port `0x70` (`time.c:1508`).
- Checked `get_s_time_fixed` (`time.c:1659-1675`): computes unsigned difference in both branches (`tsc >= local_tsc` vs `local_tsc > tsc`) before calling `scale_delta()`. No guest controls `at_tsc`.
- Checked `collect_time_info` (`time.c:1689-1755`): lines 1706-1713 add `pl->stime_offset + v->arch.hvm.stime_offset` (not directly guest-arbitrary) and branch on `stime >= 0` before calling `gtime_to_gtsc()`. Line 1754 adds `v->arch.hvm.cache_tsc_offset` with intentional modular 64-bit unsigned wraparound.
- Checked `gtime_to_gtsc` (`time.c:2863-2873`) and `gtsc_to_gtime` (`time.c:2876-2880`): `gtime_to_gtsc()` handles `time < d->arch.vtsc_offset` without unsigned underflow (`time.c:2867-2870`). `gtsc_to_gtime()` receives guest-controlled 64-bit `value - guest_tsc` from `vlapic_tdt_msr_set()` (`xen/arch/x86/hvm/vlapic.c:1227`), which validates `value > guest_tsc` (`vlapic.c:1225`) and clamps negative signed results via `max_t(int64_t, delta, 0)` (`vlapic.c:1228`); `scale_delta()` (`time.c:136-151`) uses shift, `mulq`, and `shrd` with no division or trap.
- Checked `local_time_calibration` (`time.c:1922-2061`), `check_tsc_warp` (`time.c:2071-2123`), `time_calibration_tsc_rendezvous` (`time.c:2187-2273`), and `tsc_get_info` (`time.c:2897-2930`): none accept guest-controlled sizes, counts, or indices.
- Leads produced: none.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Grepped all array index expressions `[` in `xen/arch/x86/time.c:1491-2930`. The only array accesses are `socket_cpumask[socket]` (`time.c:2383`) and `tsc_adjust[socket]` (`time.c:2401,2403,2407`) inside `init_percpu_time()`, where `socket = cpu_to_socket(smp_processor_id())` is host topology data in a boot/hotplug/S3-resume routine unreachable by guests.
- No guest-controlled array indexing occurs in this chunk.
- Leads produced: none.

## c. Guest memory double fetch, unchecked `__copy_*` handles, and `guest_handle_okay`
- Checked `__update_vcpu_system_time` (`time.c:1757-1786`): `u = &vcpu_info(v, time)` points into guest-writable shared memory. `u->version` is read at line 1770 (`_u.version = u->version`), compared in `memcmp(u, &_u, sizeof(_u))` at line 1771, read again at line 1775 (`version_update_begin(u->version)`), and read again at line 1781 (`version_update_end(u->version)`). The guest can mutate `u->version` concurrently, making `_u.version` guest-controlled; on the normal `vcpu_info` path this only writes back to the guest's own time area, while in combination with `X44-0187-01` it places guest-chosen 32-bit values into the post-unmap write.
- Checked `update_secondary_system_time` (`time.c:1803-1838`): uses `__copy_field_to_guest(user_u, u, version)` (`time.c:1822,1833`) and `__copy_to_guest(user_u, u, 1)` (`time.c:1829`). `v->arch.time_info_guest` is pre-validated by `guest_handle_okay(area.addr.h, 1)` in `do_vcpu_op()` (`xen/arch/x86/domain.c:1699`) and `compat_handle_okay(area.addr.h, 1)` in `compat_vcpu_op()` (`xen/arch/x86/x86_64/domain.c:105`); for HVM/PVH domains, `__raw_copy_to_guest` routes through `copy_to_user_hvm()` which walks guest page tables. Line 1822 checks `== sizeof(u->version)` rather than `!= 0`, so a partial copy (1-3 bytes uncopied on a straddling unmapped boundary) continues to lines 1829 and 1833 without faulting Xen. When `force_update_vcpu_system_time(v)` is invoked with `v != current`, these `__copy_*` calls write into `current`'s virtual address space rather than `v`'s (same domain).
- Checked `write_time_guest_area` (`time.c:1788-1801`): writes directly through a Xen kernel mapping (`v->arch.time_guest_area.map`) rather than copy-to-guest helpers; caller synchronization is audited under class d.
- Leads produced: `X44-0187-01` (interacts with guest-controlled `u->version` double fetch and remote `v != current` call).

## d. Locking, lock ordering, dropped locks, RCU, vCPU/domain teardown races, and use-after-free
- Checked `update_secondary_system_time` (`time.c:1803-1838`), `write_time_guest_area` (`time.c:1788-1801`), `__update_vcpu_system_time` (`time.c:1757-1786`), `force_update_vcpu_system_time` (`time.c:1845-1848`), `update_vcpu_system_time` (`time.c:1840-1843`), and `force_update_secondary_system_time` (`time.c:1850-1858`) against `map_guest_area()` and `unmap_guest_area()` (`xen/common/domain.c:1848-1989`):
  - `update_secondary_system_time()` (`time.c:1807`) reads `v->arch.time_guest_area.map` without holding `domain_lock(d)` and without enforcing `v == current`, then passes `map` to `write_time_guest_area(map, u)` (`time.c:1812`).
  - All `update_vcpu_system_time(v)` callers (`arch/x86/domain.c:2239`, `hvm/hvm.c:428,437`, `hvm/vpt.c:64`, `time.c:1906,1955,2053,2782`) and `_toggle_guest_pt()` (`pv/domain.c:511`) pass `v == current`, which is serialized against remote `map_guest_area()` via `vcpu_pause(v)` (`xen/common/domain.c:1902`). `force_update_secondary_system_time()` (`time.c:1850`) runs only inside `map_guest_area()`'s `populate` callback under `domain_lock(d)` with a private freshly pinned `map`.
  - However, `force_update_vcpu_system_time(v)` (`time.c:1845`) is called for arbitrary remote `v != current` without `domain_lock(d)` from: (1) `do_vcpu_op()` (`xen/arch/x86/domain.c:1705`) and `compat_vcpu_op()` (`xen/arch/x86/x86_64/domain.c:111`) for `VCPUOP_register_vcpu_time_memory_area` (no `vcpu_pause(v)` either), and (2) `map_guest_area()` (`xen/common/domain.c:1944`) for `VCPUOP_register_vcpu_info` after dropping `domain_lock(d)` at line 1921 (where a third vCPU calling `VCPUOP_register_vcpu_time_phys_area` passes `vcpu_pause(v)` immediately because `v` is already paused).
  - Concurrently, `VCPUOP_register_vcpu_time_phys_area` (`xen/arch/x86/domain.c:1722` -> `map_guest_area()`) can unmap (`gaddr == ~0ULL`) or replace `v->arch.time_guest_area`, executing `unmap_domain_page_global()` and `put_page_and_type(pg)` (`xen/common/domain.c:1953-1954`) before the remote caller executes `write_time_guest_area(map, u)`.
  - Checked `v->vcpu_info_area.map` in `__update_vcpu_system_time()` (`time.c:1762-1782`): `map_guest_area()` rejects re-registration once `v->vcpu_info_area.pg` is set (`xen/common/domain.c:1910`) and the initial mapping (`shared_info` or `&dummy_vcpu_info`) has `pg == NULL` and is never unmapped until domain teardown when all vCPUs are paused.
- Checked `rtc_guest_write` (`time.c:1527-1534`): acquires `rtc_lock` with `spin_lock_irqsave` around hardware port pair writes; reads `pv_rtc_handler` with `ACCESS_ONCE`.
- Checked `update_domain_rtc` (`time.c:1864-1870`): wraps `for_each_domain(d)` with `rcu_read_lock`/`rcu_read_unlock(&domlist_read_lock)`.
- Checked `cpu_frequency_change` (`time.c:1895-1904`), `local_time_calibration` (`time.c:1952-1954,1962-1964,2047-2051`), and `time_calibration*` (`time.c:2171-2341`): per-CPU `cpu_time`/`cpu_calibration` updates disable local IRQs or run in IPI context; `time_calibration()` passes `wait=1` to `on_selected_cpus()` so stack `r` outlives all callbacks.
- Leads produced: `X44-0187-01`.

## e. Reference counts (`get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain_by_id`, grants)
- No functions in `xen/arch/x86/time.c:1491-2930` directly acquire or release page, domain, or grant reference counts.
- Indirect interaction checked: `update_secondary_system_time()` (`time.c:1807-1812`) relies on the `PGT_writable_page` and page references held in `v->arch.time_guest_area.pg` by `map_guest_area()`, which can be released via `put_page_and_type(pg)` (`xen/common/domain.c:1954`) concurrently due to the missing synchronization in `X44-0187-01`.
- Leads produced: `X44-0187-01` (use of page after `put_page_and_type`).

## f. Error paths leaving state half-updated
- Checked `parse_wallclock` (`time.c:1571-1599`): resets `wallclock_source = WALLCLOCK_UNSET` before validation (boot-only).
- Checked `update_secondary_system_time` (`time.c:1822-1826`): on `__copy_field_to_guest` returning `sizeof(u->version)`, restores guest memory policy via `update_guest_memory_policy(v, &policy)` before returning `false`. On partial failure (1-3 bytes), copies continue and policy is still restored at line 1835.
- Checked `cpu_frequency_change` (`time.c:1888-1893`): returns `-EINVAL` before modifying `cpu_time`.
- Checked `tsc_parse` (`time.c:2844-2860`): returns `-EINVAL` without mutating state.
- Checked `hwdom_pit_access` (`time.c:2789-2833`) and `_disable_pit_irq` (`time.c:2671-2706`): dom0/boot-only.
- Leads produced: none.

## g. Hypercall continuations, preemption, and unbounded loops
- Checked every `for` and `while` loop in `xen/arch/x86/time.c:1491-2930`:
  - `local_time_calibration` (`time.c:2008,2019,2031`): bounded bit-shift loops on host hardware elapsed stime/TSC deltas (note: line 2031 requires `tsc_elapsed32 != 0` on `!CONSTANT_TSC` CPUs; host-only).
  - `check_tsc_warp` (`time.c:2085`), `tsc_check_slave` (`time.c:2132`), `tsc_check_reliability` (`time.c:2152`): boot/dom0 debug keyhandler only, with 10M iteration cap in `check_tsc_warp`.
  - `time_calibration_tsc_rendezvous` (`time.c:2195-2270`) and `time_calibration_std_rendezvous` (`time.c:2283,2295`): host IPI rendezvous barriers across online CPUs; not guest-triggered.
- No hypercall continuations are created inside this chunk (caller `do_vcpu_op` handles `-ERESTART` continuation for `map_guest_area()`).
- Leads produced: none.

## h. `ASSERT()`-only checks (compiled out in release builds) and guest-reachable `BUG()`/`BUG_ON()`/`domain_crash()`/`panic()`
- Checked all 11 `ASSERT`/`ASSERT_UNREACHABLE`/`BUG`/`panic` sites in `xen/arch/x86/time.c:1491-2930` (Qubes r44 `.config` has `# CONFIG_DEBUG is not set`, so `ASSERT`/`ASSERT_UNREACHABLE` are omitted in release builds):
  - `time.c:1538` (`rtc_guest_write`): `ASSERT_UNREACHABLE()` in `default:` — unreachable because `is_cmos_port()` (`time.c:1417-1441`) and `hw_rtc_io` registration (`hvm/rtc.c:859-861`) only permit `RTC_PORT(0)`/`RTC_PORT(1)` (and `cmos_alias_mask` aliases for hwdom); even if reached, breaks cleanly.
  - `time.c:1567,1579,1604,1622,1651` (`wallclock_*`, `probe_wallclock`, `get_wallclock_time`): boot or host S3 only; `panic()` at line 1622 is in `__init` `probe_wallclock()`.
  - `time.c:2026,2030` (`local_time_calibration`): host hardware `!CONSTANT_TSC` calibration only; not guest-controllable.
  - `time.c:2373` (`init_percpu_time`): boot/AP hotplug/S3 only.
  - `time.c:2773` (`time_resume`): `BUG()` only on dom0-privileged host S3 resume if `_disable_pit_irq(false)` fails.
  - `time.c:2878` (`gtsc_to_gtime`): `ASSERT(is_hvm_domain(d))` — only caller is `vlapic_tdt_msr_set()` (`hvm/vlapic.c:1227`), strictly HVM.
- Leads produced: none.

## i. Uninitialised data copied to a guest (padding, partial structures)
- Checked `collect_time_info` (`time.c:1689-1755`): line 1696 executes `memset(u, 0, sizeof(*u))` before populating fields, zeroing `pad0` and the 2 trailing padding bytes of `struct vcpu_time_info` (`xen/include/public/xen.h:667-695`).
- Checked `__update_vcpu_system_time` (`time.c:1757-1786`), `write_time_guest_area` (`time.c:1788-1801`), `update_secondary_system_time` (`time.c:1803-1838`), and `force_update_secondary_system_time` (`time.c:1850-1858`): all copy the `memset`-zeroed `struct vcpu_time_info` produced by `collect_time_info()`.
- Checked `tsc_get_info` (`time.c:2897-2930`): dom0-only (`XEN_DOMCTL_gettscinfo` / `mem_sharing` fork); `tsc_set_info()` only admits `DEFAULT`, `ALWAYS_EMULATE`, or `NEVER_EMULATE`, all three handled in the `switch` so output pointers are always assigned.
- Leads produced: none.

## j. 32-bit compat translation, PV/HVM/PVH differences, and state of other vCPUs
- Checked `compat_vcpu_op()` (`xen/arch/x86/x86_64/domain.c:96-120`): Qubes r44 has `CONFIG_COMPAT=y` (and `# CONFIG_PV32 is not set`), so 32-bit HVM/PVH guests reach `compat_vcpu_op()` -> `VCPUOP_register_vcpu_time_memory_area` -> `force_update_vcpu_system_time(v)` and `VCPUOP_register_vcpu_time_phys_area` -> `do_vcpu_op()`, exposing the exact same remote-vCPU race as 64-bit guests.
- Checked `vcpu_time_info` layout: identical in 32-bit compat and 64-bit native ABIs (`BUILD_BUG_ON` / explicit fixed-width fields).
- Checked state of other vCPUs: when `force_update_vcpu_system_time(v)` runs with `v != current`:
  1. `update_secondary_system_time(v, &_u)` accesses `v->arch.time_guest_area.map` without pausing `v` or holding `domain_lock(d)` (`X44-0187-01`).
  2. `collect_time_info(v, &_u)` reads `&this_cpu(cpu_time)` (`time.c:1692`) from `current`'s pCPU rather than `v`'s pCPU.
  3. On the legacy `time_info_guest` path, `update_secondary_system_time(v, &_u)` calls `update_guest_memory_policy(v, &policy)` (`time.c:1819,1824,1835`) on another vCPU (if `nested_hvm` were enabled, mutating `v`'s nested-guest mode without pausing `v`), copies into `current`'s address space instead of `v`'s, and `__update_vcpu_system_time()` (`time.c:1783-1785`) may write `v->arch.pv.pending_system_time` concurrently with `v` in `_toggle_guest_pt()`.
- Checked PV vs HVM/PVH differences in `rtc_guest_write()`, `collect_time_info()`, `gtime_to_gtsc()`, `gtsc_to_gtime()`: PV stubdoms lack port 0x70-0x71 I/O permissions; `gtsc_to_gtime()` is `#ifdef CONFIG_HVM` and only called by HVM `vlapic`.
- Leads produced: `X44-0187-01`.

## k. XSM checks (stub domain / driver domain reaching privileged operations)
- Checked every privileged entry point into this chunk under Qubes defaults (`# CONFIG_XSM is not set`, dummy policy in `xen/include/xsm/dummy.h`):
  - `domain_set_time_offset` (`time.c:1873`): called only from `XEN_DOMCTL_settimeoffset` (`xen/common/domctl.c:869`), gated by `xsm_domctl(XSM_PRIV, d, op)` -> dom0 only (stubdoms and driver domains denied).
  - `tsc_get_info` (`time.c:2897`): called only from `XEN_DOMCTL_gettscinfo` (`xen/arch/x86/domctl.c:889`) and `XEN_DOMCTL_mem_sharing_op` fork (`xen/arch/x86/mm/mem_sharing.c:1774`), both gated by `xsm_domctl(XSM_PRIV)` -> dom0 only.
  - `cpu_frequency_change` (`time.c:1882`): called only from `XENPF_change_freq` (`xen/arch/x86/platform_hypercall.c:512`), gated by `xsm_platform_op(XSM_PRIV)` -> dom0 only.
  - `time_suspend` / `time_resume` / `update_domain_rtc` / `get_wallclock_time` / `_disable_pit_irq`: called only from boot or dom0-privileged `XENPF_enter_acpi_sleep` / `XENPF_cpu_offline`.
  - `tsc_check_reliability`: called only from boot or `XEN_SYSCTL_debug_keys` (`XSM_PRIV`) / serial console.
  - `hwdom_pit_access` (`time.c:2789`): gated by `is_hardware_domain(current->domain)` at `xen/arch/x86/emul-i8254.c:590`.
  - `rtc_guest_write` (`time.c:1492`): physical `outb` and `pv_rtc_handler` gated by `ioports_access_permitted(currd, ...)` (`time.c:1517,1522`); untrusted PV stubdoms and driver domains do not have ports `0x70-0x71` granted.
- Leads produced: none.

## l. Chunk XSA history and fix completeness
- `xsa-history.tsv` lists no historical XSAs directly touching `xen/arch/x86/time.c` (`xen/arch/x86/time.c	-	-`).
- However, `r43`'s patch manifest (`meta/r43/patches.tsv`) includes `0513-xsa552-4.19-1.patch` and `0514-xsa552-4.19-2.patch` (XSA-552), which fixed the exact remote-vCPU race into `update_secondary_system_time()` by patching callers in `xen/arch/x86/domain.c`, `xen/arch/x86/x86_64/domain.c`, and `xen/common/domain.c`.
- Checked `r44`'s patch manifest (`meta/r44/patches.tsv`) and `r44` source: XSA-552 is **not applied** in `r44` (`qubes-vmm-xen` `main` `9b0525df4bcc`, 4.22.0-1), leaving `X44-0187-01` present and triggerable in `r44`.
- Leads produced: `X44-0187-01`.

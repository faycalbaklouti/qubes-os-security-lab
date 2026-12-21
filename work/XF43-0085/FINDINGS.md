# Findings - Chunk X43-0085

Chunk: `X43-0085` (`r43` = Xen `4.19.6` + `qubes-vmm-xen` `release4.3` rel 9 `60777e871b5a`, class `D0`, `xen/arch/x86/acpi/cpu_idle.c:1438-1723`, 286 lines, 8 functions, all `built=yes`).

No leads.

## Why No Leads Were Filed

1. **No guest/stubdom/driver-domain reachability (class check)**:
   All 8 functions remain `D0` / boot-only under Qubes OS defaults (`CONFIG_XSM` unset, dummy policy `is_control_domain(src)` for `XSM_PRIV`; `CONFIG_PV_SHIM` unset). Every runtime caller is gated by `xsm_sysctl(XSM_PRIV)` (`xen/common/sysctl.c:45`), `xsm_platform_op(XSM_PRIV)` (`xen/arch/x86/platform_hypercall.c:229`), or physical CMOS/RTC I/O port permissions `0x70-0x71` (`xen/arch/x86/time.c:1483`, `xen/arch/x86/hvm/rtc.c:850`) held exclusively by dom0. No toolstack component forwards untrusted guest data into `XEN_SYSCTL_get_pmstat` or `cpuidle`.

2. **No dom0-only memory-safety bugs found**:
   Every function in lines 1438-1723 was audited for out-of-bounds access, NULL dereference, uninitialized stack/struct disclosure, unchecked guest copies, and concurrency/lifetime hazards:
   - `pmstat_get_cx_nr()` and `pmstat_get_cx_stat()` receive `cpu < nr_cpu_ids <= NR_CPUS` with `cpu_online(cpu)` enforced by `do_get_pm_info()` (`xen/drivers/acpi/pmstat.c:54`) and NULL-check `processor_powers[cpu]`.
   - In `pmstat_get_cx_stat()`, stack arrays `usage[ACPI_PROCESSOR_MAX_POWER]` and `res[ACPI_PROCESSOR_MAX_POWER]` (size 12) are zero-initialized; all writers of `power->count` (`cpuidle_init_cpu`, `set_cx`, `amd_cpuidle_init`, `mwait_idle_cpu_init`) enforce `power->count <= ACPI_PROCESSOR_MAX_POWER`, so `nr = min(stat->nr, power->count) <= 12`. Every `power->states[k].idx` is initialized to `k` (`0..11`) and preserved across `amd_cpuidle_init`, bounding `last_state_idx` to `-1` or `0..11`. `hw_res` is zeroed by `memset()` in `get_hw_residencies()` (`cpu_idle.c:307`). All copies back to dom0 use checked `copy_to_guest_offset()` and `copy_to_guest()`. Tick callbacks (`cpuidle_get_tick`, `ticks_elapsed`, `tick_to_ns`) are initialized in `cpuidle_init_cpu(0)` before `xzalloc()` whenever `xen_cpuidle != 0` (the prerequisite for `XEN_PROCESSOR_PM_CX` at `xen/arch/x86/setup.c:2018`). `on_selected_cpus()` inside `get_hw_residencies()` cannot race with `cpu_down()` because Xen hypercalls are non-preemptible and `cpu_down()` uses `stop_machine_run()`.
   - `amd_cpuidle_init()` writes at most `ARRAY_SIZE(fam17) == 2` entries into `power->states[1..2]` (`ACPI_PROCESSOR_MAX_POWER == 12`) and restores `.idx = i + 1`.
   - `cpu_callback()` guards `cpuidle_current_governor->enable` (with `cpuidle_current_governor = &menu_governor` non-NULL) and checks `processor_powers[cpu]` non-NULL on `CPU_ONLINE`.
   - `cpuidle_presmp_init()` (touched by Qubes patch `0627-x86-mwait-idle-Use-ACPI-for-CPUs-without-hardcoded-C.patch` to pass `false` to `mwait_idle_init`) runs once at pre-SMP boot.
   - `pmstat_reset_cx_stat()`, `cpuidle_disable_deep_cstate()`, and `cpuidle_using_deep_cstate()` perform only scalar operations or locked HPET legacy broadcast disable.

3. **XSA history, upstream, and tracker cross-check**:
   - `xsa-history.tsv` lists `XSA-471` (`01429bbb0a61`, VERW placement ahead of MONITOR in `mwait_idle_with_hints()` at `cpu_idle.c:466-519`, outside this chunk); none of the 8 functions in `1438-1723` executes idle entry (`MONITOR`/`MWAIT`/`HALT`) or `spec_ctrl` hooks.
   - Compared against `r44` and newest upstream `QubesOS/xen` (`dev-qubes` HEAD `119f9b8f47`): changes in this span are refactorings (`max_cstate` split in `93acfeb78b`, dynamic `processor_powers` in `3a5de37037`, `CONFIG_PM_STATS` guard in `f1d4ca28de`, `intel_init_arat()` in `cpuidle_presmp_init`, and `cpuinfo_x86` field renames in `7f696351ce`).
   - Tracker grep (`/srv/qubes-lab/tracker`) showed no prior leads in lines 1438-1723.

## Non-Memory-Safety Notes (Not Filed as Leads)

- `amd_cpuidle_init()` (`cpu_idle.c:1467-1475`): `case 0x1a:` and `case 0x19:` (added in `fe36a173d1` and `f29cc14de1` and still present in `r44` and `119f9b8f47`) sit above `case 0x18: if ( boot_cpu_data.x86_vendor != X86_VENDOR_HYGON ) { default: vendor_override = -1; return; }`. As a result, AMD Fam19h and Fam1Ah CPUs always exit early with `vendor_override = -1` and fall back to dom0 ACPI C-state upload instead of using the built-in `fam17` table. Functional bug only; no memory-safety or security impact.
- `amd_cpuidle_init()` (`cpu_idle.c:1513`): calls `__init` `hpet_broadcast_init()` (`xen/arch/x86/hpet.c:593`) inside `if ( !vendor_override )`. During normal boot, `cpuidle_presmp_init()` always calls `amd_cpuidle_init(processor_powers[0])` before `.init.text` is freed and sets `vendor_override` to `1` or `-1` on every exit path. Only an early pre-SMP OOM in `cpuidle_init_cpu(0)` (whose return value `cpuidle_presmp_init()` ignores) could leave `vendor_override == 0` past boot; not realistically triggerable since early-boot OOM prevents Xen from booting dom0.
- `pmstat_get_cx_stat()` (`cpu_idle.c:1562-1609`): if dom0 supplies `stat->nr < power->count` while `last_state_idx >= nr`, the active state's tick delta is added to `usage[last_state_idx]`/`res[last_state_idx]` (in bounds of the 12-element arrays) without being summed into `idle_usage`/`idle_res`; and if `pm_idle_save == NULL` while `power->count > 2`, `copy_to_guest` copies `nr` elements (zero-filled beyond index 1) while returning `stat->nr = 2`. Stat-accounting edge cases only; memory-safe.

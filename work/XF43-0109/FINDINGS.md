No leads

## Review basis

All 7 functions and all preprocessor macros in `xen/arch/x86/include/asm/mach-generic/mach_apic.h:1-77` (tree `r43`, Xen 4.19.6 with qubes-vmm-xen `release4.3` rel 9) were audited for guest reachability and memory safety.

### Reachability summary
- None of the 7 `static inline` functions is reachable by an HVM or PVH qube, a stub domain, or a driver domain under Qubes OS defaults (`# CONFIG_XSM is not set`, `CONFIG_PV_SHIM` not set, `CONFIG_NR_CPUS=256`).
- Five functions (`enable_apic_mode`, `multi_timer_check`, `ioapic_phys_id_map`, `check_apicid_used`, `check_apicid_present`) are called solely from `__init` boot functions.
- Two functions (`apic_id_registered`, `set_apicid`) are also reachable post-boot through `do_platform_op()` / `compat_platform_op()` (`XENPF_cpu_online`, `XENPF_core_parking`, `XENPF_enter_acpi_sleep`, `XENPF_cpu_hotadd`) and `do_sysctl()` (`XEN_SYSCTL_cpu_hotplug`). Both hypercall entry points enforce `xsm_platform_op(XSM_PRIV, ...)` (`xen/arch/x86/platform_hypercall.c:228`) or `xsm_sysctl(XSM_PRIV, ...)` (`xen/common/sysctl.c:44`), which require `is_control_domain(current->domain)` (dom0 only) in `xen/include/xsm/dummy.h:94`. They are reclassified from `BOOT` to `D0` in `CLASS.md`.

### Bug-class checklist (a-l)
- **a. Sizes, counts, indices:** No guest-controlled values reach this file. Every dom0 and firmware APIC ID passed to `set_apicid()` or `check_apicid_used()` is bounded strictly below `MAX_APICS` (`MAX(256, 4 * NR_CPUS) = 1024`): `cpu_add()` checks `apic_id >= MAX_APICS` (`smpboot.c:1331`), `mp_register_lapic()` checks `MAX_APICS <= id` (`mpparse.c:811`), `MP_processor_info()` passes `unsigned char mpc_apicid` (`0..255`), and the IO-APIC callers bound IDs to 8-bit values (`0..255`).
- **b. Speculative bounds (`array_index_nospec`):** No guest-controlled array indexing. The `apicid_to_node(apicid)` macro at line 33 has no callers in `r43`.
- **c. Guest memory access / double fetch:** None; no guest handles are accessed.
- **d. Locking, RCU, teardown, UAF:** `set_apicid()` uses atomic `set_bit` (`lock; btsl`), and runtime `cpu_add()` holds `cpu_hotplug_begin()`/`cpu_hotplug_done()` (`smpboot.c:1334-1388`). No dynamic allocations or frees.
- **e. Reference counts:** None.
- **f. Partial error paths:** None; all 7 functions are trivial single-statement wrappers or stubs.
- **g. Hypercall continuations and preemption:** None; O(1) inline helpers.
- **h. `ASSERT`-only checks / `BUG()` / `panic()`:** None inside `mach_apic.h`. Caller `setup_local_APIC()` (`apic.c:497-498`) invokes `BUG()` if `!apic_id_registered()`, reachable only at boot or via dom0-only CPU online/resume paths.
- **i. Uninitialized memory disclosure to guest:** None.
- **j. 32-bit compat / PV vs HVM vs PVH:** `compat_platform_op` (`xen/arch/x86/x86_64/platform_hypercall.c`) compiles `platform_hypercall.c` with the same `xsm_platform_op(XSM_PRIV)` check before dispatching to `cpu_add()` or `cpu_up_helper()`.
- **k. XSM:** Under Qubes defaults (`# CONFIG_XSM is not set`), dummy `XSM_PRIV` rejects all non-dom0 callers (including stub domains and driver domains) with `-EPERM`.
- **l. XSA history:** `xsa-history.tsv` lists no XSAs for `mach_apic.h`, `apic.c`, `io_apic.c`, or `mpparse.c`.

### Notes checked and not filed as leads
- **Hardware BSP x2APIC ID in `check_apicid_present()` and `apic_id_registered()`:** `physid_isset()` (`test_bit` -> `btl`) does not itself check `apicid < MAX_APICS` (1024). On the BSP at boot, `smp_prepare_cpus()` passes hardware `boot_cpu_physical_apicid = get_apic_id()` to `check_apicid_present()` (`smpboot.c:1214`) and `setup_local_APIC(true)` calls `apic_id_registered()` (`apic.c:497`). This is not a lead because hardware/firmware are trusted under the threat model, neither dom0 nor any guest controls `get_apic_id()`, `CONFIG_KEXEC` is disabled in Qubes `xen/.config`, all APs are checked `< MAX_APICS` before SIPI, and upstream Xen deleted `mach_apic.h` in 4.20 (`b212fefc04`) while keeping the underlying `physid_isset()` calls in `apic.c` and `smpboot.c`.
- **Non-function macros in lines 10-25:** `INT_DELIVERY_MODE`, `INT_DEST_MODE`, `TARGET_CPUS`, `init_apic_ldr`, `cpu_mask_to_apicid`, and `vector_allocation_cpumask` are expanded in G-class `xen/arch/x86/irq.c` and `xen/arch/x86/msi.c`. Each macro is a single-expression `genapic` field or `alternative_call` wrapper (`cpu_mask_to_apicid` evaluates `mask` once via local `m_`), with no defects found; upstream moved them verbatim to `xen/arch/x86/include/asm/genapic.h` in commit `5eb9c14324`.

### Upstream and tracker duplicate check
- Newest upstream (`ssh aws /srv/qubes-lab/repos/xen`, `4.23-unstable`) and `r44` (`Xen 4.22.0`): `mach_apic.h` was deleted in commit `b212fefc04` (`x86: Delete mach_apic.h`) after its 7 functions were dropped (`a384eef9e3`, `bffc52ea26`, `9aa1e60b90`, `bdb509c382`, `b44d96ecb3`, `b212fefc04`) and its genapic macros moved to `genapic.h` (`5eb9c14324`).
- `xsa-history.tsv`: no entries for `mach_apic.h`.
- Tracker (`/srv/qubes-lab/tracker`): no mentions of `mach_apic`, `apic_id_registered`, `check_apicid_present`, or `set_apicid`.

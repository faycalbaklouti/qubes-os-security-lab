# Class Check — X44-0341 (`xen/arch/x86/smpboot.c:1-1493`)

- **Original chunk class (from `chunks.tsv` / `scope.tsv`):** `BOOT`
- **Functions moved to `G` (guest/stubdom/driver-domain reachable):** `0`
- **Functions moved `BOOT -> D0` (dom0 runtime reachable):** `25`
- **Functions remaining `BOOT` (boot-only `__init`):** `5`

## Why 0 functions move to `G`

Under Qubes OS defaults (`CONFIG_XSM` is not set in `xen/.config`, so dummy policy in `xen/include/xsm/dummy.h` applies; `CONFIG_PV_SHIM` is not set; `CONFIG_PV32` is not set):
- Runtime CPU hot-add (`XENPF_cpu_hotadd`), CPU online/offline (`XENPF_cpu_online`, `XENPF_cpu_offline`), core parking (`XENPF_core_parking`), and ACPI S3 suspend/resume (`XENPF_enter_acpi_sleep`) all enter via `do_platform_op()` (`xen/arch/x86/platform_hypercall.c:242`), which calls `xsm_platform_op(XSM_PRIV, op->cmd)` (`:254`) -> `xsm_default_action(XSM_PRIV, current->domain, NULL)` (`xen/include/xsm/dummy.h:97-100`, `is_control_domain(src)`) before dispatching any sub-op.
- Runtime CPU hotplug and SMT enable/disable (`XEN_SYSCTL_cpu_hotplug`) enter via `do_sysctl()` (`xen/common/sysctl.c:47`), which calls `xsm_sysctl(XSM_PRIV, op)` -> `is_control_domain(src)` before calling `arch_do_sysctl()`.
- `pv_shim_cpu_up()` / `pv_shim_cpu_down()` (`xen/arch/x86/pv/shim.c:866,899`) are not built (`CONFIG_PV_SHIM` is unset) and apply only when Xen itself runs inside an HVM container as a PV shim.
- No untrusted guest data (xenstore values, device-model requests, or guest-filled buffers) is forwarded by dom0 into physical CPU hotplug or S3 paths.
- While PV64 stub domains do execute on hardware using the per-CPU `root_pgt` (XPTI) and `stubs` pages set up by `setup_cpu_root_pgt()` / `assign_stub_page()`, those setup functions are invoked solely at boot or by dom0; we audited them against XPTI/stub isolation (items a-l and `XSA-244, 260, 305, 320, 446, 494, 534`) and confirmed `_PAGE_GLOBAL` is cleared (`clone_mapping:817`), stubs are mapped supervisor-only `PAGE_HYPERVISOR_RX` (no `_PAGE_USER`), ISTs are cleared before TSS setup (`cpu_smpboot_alloc:1109`), and `pgtable_vcpu` is initialized (`:1083`).

## Functions moved `BOOT -> D0` (25 functions)

All 25 functions below run post-boot when triggered by dom0 via `do_platform_op()` (`XENPF_cpu_hotadd`, `XENPF_cpu_online`, `XENPF_cpu_offline`, `XENPF_core_parking`, `XENPF_enter_acpi_sleep`) and/or `do_sysctl()` (`XEN_SYSCTL_cpu_hotplug`):

| Function | Lines | New class | Runtime dom0 path |
|---|---:|---|---|
| `initialize_cpu_data` | 95-103 | `D0` | `do_platform_op`/`do_sysctl` -> `cpu_up` -> `__cpu_up` -> `do_boot_cpu` -> AP `x86_64.S:98` -> `start_secondary:366` (when `system_state != SYS_STATE_resume`) |
| `smp_store_cpu_info` | 105-122 | `D0` | `do_platform_op`/`do_sysctl`/S3 resume -> `cpu_up` -> `start_secondary` -> `smp_callin:207` |
| `synchronize_tsc_master` | 134-156 | `D0` | `do_platform_op`/`do_sysctl`/S3 resume -> `cpu_up` -> `__cpu_up` -> `do_boot_cpu:609` |
| `synchronize_tsc_slave` | 158-182 | `D0` | `do_platform_op`/`do_sysctl`/S3 resume -> `cpu_up` -> `start_secondary` -> `smp_callin:235` |
| `smp_callin` | 184-240 | `D0` | `do_platform_op`/`do_sysctl`/S3 resume -> `cpu_up` -> `start_secondary:385` |
| `link_thread_siblings` | 245-251 | `D0` | `do_platform_op`/`do_sysctl`/S3 resume -> `cpu_up` -> `start_secondary` -> `set_cpu_sibling_map:274,280` |
| `set_cpu_sibling_map` | 253-327 | `D0` | `do_platform_op`/`do_sysctl`/S3 resume -> `cpu_up` -> `start_secondary:387` |
| `start_secondary` | 329-418 | `D0` | `do_platform_op`/`do_sysctl`/S3 resume -> `cpu_up` -> `__cpu_up` -> `do_boot_cpu` -> AP `x86_64.S:98` |
| `wakeup_secondary_cpu` | 420-547 | `D0` | `do_platform_op`/`do_sysctl`/S3 resume -> `cpu_up` -> `__cpu_up` -> `do_boot_cpu:588` |
| `alloc_cpu_id` | 549-557 | `D0` | `do_platform_op(XENPF_cpu_hotadd)` (`platform_hypercall.c:784`) -> `cpu_add:1368` -> `mp_register_lapic:824` -> `MP_processor_info_x:183` |
| `do_boot_cpu` | 559-643 | `D0` | `do_platform_op`/`do_sysctl`/S3 resume -> `cpu_up` -> `__cpu_up:1421` |
| `assign_stub_page` | 648-686 | `D0` | `do_platform_op`/`do_sysctl`/S3 resume -> `cpu_up` -> `cpu_smpboot_callback(CPU_UP_PREPARE)` -> `cpu_smpboot_alloc:1111` |
| `cpu_exit_clear` | 705-709 | `D0` | `do_platform_op`/`do_sysctl`/S3 suspend -> `cpu_down` -> `idle_loop` -> `play_dead` (`arch/x86/domain.c:134`); also `do_boot_cpu:634` on `cpu_up` failure |
| `clone_mapping` | 711-835 | `D0` | `do_platform_op`/`do_sysctl`/S3 resume -> `cpu_up` -> `cpu_smpboot_alloc` -> `setup_cpu_root_pgt:883,886,893,896` |
| `setup_cpu_root_pgt` | 843-899 | `D0` | `do_platform_op`/`do_sysctl`/S3 resume -> `cpu_up` -> `cpu_smpboot_callback(CPU_UP_PREPARE)` -> `cpu_smpboot_alloc:1114` |
| `cleanup_cpu_root_pgt` | 901-969 | `D0` | `do_platform_op`/`do_sysctl`/S3 -> `cpu_down`/`cpu_up` -> `cpu_smpboot_free:1011` |
| `cpu_smpboot_free` | 978-1039 | `D0` | `do_platform_op`/`do_sysctl`/S3 -> `cpu_down`/`cpu_up` -> `cpu_smpboot_callback(CPU_DEAD\|CPU_UP_CANCELED):1152` or `cpu_smpboot_alloc:1134` |
| `cpu_alloc_stack` | 1041-1056 | `D0` | `do_platform_op`/`do_sysctl` -> `cpu_up` -> `cpu_smpboot_callback(CPU_UP_PREPARE)` -> `cpu_smpboot_alloc:1070` |
| `cpu_smpboot_alloc` | 1058-1137 | `D0` | `do_platform_op`/`do_sysctl`/S3 resume -> `cpu_up` -> `cpu_smpboot_callback(CPU_UP_PREPARE):1148` |
| `cpu_smpboot_callback` | 1139-1160 | `D0` | `cpu_chain` notifier invoked by `cpu_up`/`cpu_down` (`common/cpu.c:138,166,182`) from `do_platform_op`/`do_sysctl`/S3 |
| `remove_siblinginfo` | 1275-1293 | `D0` | `do_platform_op`/`do_sysctl`/S3 suspend -> `cpu_down` -> `_take_cpu_down` -> `__cpu_disable:1310` |
| `__cpu_disable` | 1295-1316 | `D0` | `do_platform_op`/`do_sysctl`/S3 suspend -> `cpu_down` -> `_take_cpu_down` (`common/cpu.c:101`) |
| `__cpu_die` | 1318-1333 | `D0` | `do_platform_op`/`do_sysctl`/S3 suspend -> `cpu_down` (`common/cpu.c:134`) |
| `cpu_add` | 1335-1402 | `D0` | `do_platform_op(XENPF_cpu_hotadd)` (`platform_hypercall.c:784`; runtime-only, never called at boot) |
| `__cpu_up` | 1405-1442 | `D0` | `do_platform_op`/`do_sysctl`/S3 resume -> `cpu_up` (`common/cpu.c:170`) |

## Functions remaining `BOOT` (5 functions)

| Function | Lines | Class | Boot-only caller |
|---|---:|---|---|
| `init_stubs` | 688-703 | `BOOT` | `__init`, called solely by `__start_xen` (`arch/x86/setup.c:2092`) |
| `smp_prepare_cpus` | 1166-1255 | `BOOT` | `__init`, called solely by `__start_xen` (`arch/x86/setup.c:2112`) |
| `smp_prepare_boot_cpu` | 1257-1272 | `BOOT` | `__init`, called solely by `__start_xen` (`arch/x86/setup.c:1163`) |
| `smp_cpus_done` | 1445-1457 | `BOOT` | `__init`, called solely by `__start_xen` (`arch/x86/setup.c:2171`) |
| `smp_intr_init` | 1459-1493 | `BOOT` | `__init`, called solely by `apic_intr_init` (`arch/x86/apic.c:1334`, `__init`) <- `init_IRQ` <- `__start_xen` |

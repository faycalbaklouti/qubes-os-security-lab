# Reachability Class Check - X44-0339

Chunk `X44-0339` (`xen/arch/x86/setup.c:1-1129`, 29 functions, tree `r44`) was classed `BOOT` by the setup lane.

- **Moved to `G`:** `0` functions. No function in this chunk can be reached by an HVM or PVH qube, a PV64 stub domain, or a PCI-passthrough driver domain under Qubes OS defaults (`CONFIG_XSM` unset, dummy XSM policy in `xen/include/xsm/dummy.h`, `CONFIG_PV_SHIM` unset, `CONFIG_PV32` unset, `CONFIG_SHADOW_PAGING` unset, `CONFIG_KEXEC` unset).
- **Moved `BOOT -> D0`:** `2` functions (`srat_detect_node`, `xen_msr_s_cet_value`). Neither is marked `__init`, and both execute post-boot via dom0-only `XSM_PRIV` hypercalls.
- **Remain `BOOT`:** `27` functions (25 marked `__init` whose `.init.text` pages are zeroed, unmapped, and freed in `init_done()` at `setup.c:853-869` before any unprivileged guest runs, plus `init_done()` entered once at the end of boot and `using_2M_mapping()` called only from `__start_xen()` and `init_done()`).

**Total class changes:** `2` (`2` `BOOT -> D0`, `0` `BOOT -> G`).

---

## Functions Moved to Another Class (`BOOT -> D0`, 2 functions)

### 1. `xen/arch/x86/setup.c:srat_detect_node` (lines 415-429): `BOOT -> D0`

- **Justification and call path:** `srat_detect_node(int cpu)` is not marked `__init` and remains mapped after boot. In addition to its boot call from `__start_xen()` (`xen/arch/x86/setup.c:2143`), it is invoked at runtime on physical CPU hot-add:
  1. `do_platform_op()` (`xen/arch/x86/platform_hypercall.c:242`, and `compat_platform_op()` at `xen/arch/x86/x86_64/platform_hypercall.c:12`, unused on Qubes since `CONFIG_PV32` is unset) dispatches `case XENPF_cpu_hotadd:` (`platform_hypercall.c:783-786`) -> `cpu_add(apic_id, acpi_id, pxm)`.
  2. `cpu_add()` (`xen/arch/x86/smpboot.c:1335-1402`) validates `acpi_id`, `apic_id`, and `pxm`, registers the LAPIC via `mp_register_lapic()` (`smpboot.c:1367`, ensuring `0 <= cpu < NR_CPUS`), configures `apicid_to_node[apic_id]`, and calls `srat_detect_node(cpu)` at `smpboot.c:1396`.
- **Why not `G`:** `do_platform_op()` enforces `xsm_platform_op(XSM_PRIV, op->cmd)` at `xen/arch/x86/platform_hypercall.c:254` before entering the command `switch`. With `CONFIG_XSM` unset, `xsm_platform_op()` (`xen/include/xsm/dummy.h:606-610`) calls `xsm_default_action(XSM_PRIV, current->domain, NULL)` (`dummy.h:97-100`), which permits only `is_control_domain(current->domain)` (dom0). No toolstack daemon, stub domain, or driver domain forwards guest data into `XENPF_cpu_hotadd`.
- **Defect check (items a-l):** `cpu` is bounded to `[0, NR_CPUS)` by `mp_register_lapic()` and `for_each_present_cpu`; `apicid` is unsigned `u32` and checked `apicid < MAX_LOCAL_APIC` before indexing `apicid_to_node[]`; `setup_node()` bounds `node < MAX_NUMNODES` (`srat.c:60`) and `NUMA_NO_NODE` falls back to `0`. `cpu_add()` holds `cpu_hotplug_begin()`/`cpu_hotplug_done()` and `do_platform_op()` holds `xenpf_lock`. Verdict: `unreachable` (dom0 only).

### 2. `xen/arch/x86/setup.c:xen_msr_s_cet_value` (lines 888-892): `BOOT -> D0`

- **Justification and call path:** `xen_msr_s_cet_value()` is not marked `__init` (compiled whenever `CONFIG_XEN_SHSTK` or `CONFIG_XEN_IBT` is enabled; both are `y` in Qubes `r44`). In addition to BSP boot (`reinit_bsp_stack()` at `setup.c:918`) and initial AP bringup (`xen/arch/x86/boot/x86_64.S:41`), it is invoked at runtime on two dom0-triggered paths:
  1. **Runtime CPU online / AP bringup (`xen/arch/x86/boot/x86_64.S:41`):** `do_platform_op(XENPF_cpu_online)` (`platform_hypercall.c:734-753`), `do_platform_op(XENPF_core_parking)` (`platform_hypercall.c:806`), or `do_sysctl(XEN_SYSCTL_cpu_hotplug)` (`xen/arch/x86/sysctl.c:116-150`) -> `cpu_up_helper()` / `core_parking_helper()` -> `cpu_up()` -> `__cpu_up()` -> `do_boot_cpu()` -> trampoline -> `x86_64.S:41` -> `call xen_msr_s_cet_value`. (Also invoked via `enable_nonboot_cpus()` during S3 resume.)
  2. **ACPI S3 resume (`xen/arch/x86/acpi/wakeup_prot.S:78`):** `do_platform_op(XENPF_enter_acpi_sleep)` (`platform_hypercall.c:501-502`) -> `acpi_enter_sleep()` -> `enter_state()` (`xen/arch/x86/acpi/power.c:236`) -> `do_suspend_lowlevel()` -> firmware S3 waking vector -> `wakeup_prot.S:78` -> `call xen_msr_s_cet_value`.
- **Why not `G`:** Both `do_platform_op()` (`platform_hypercall.c:254`) and `do_sysctl()` (`xen/common/sysctl.c:45`) enforce `XSM_PRIV` (`is_control_domain(current->domain)` under the dummy XSM policy). The PV-shim `VCPUOP_up` -> `cpu_up_helper()` path (`xen/arch/x86/pv/shim.c:866`) is not built because `CONFIG_PV_SHIM` is unset in Qubes `xen/.config`.
- **Defect check (items a-l):** Takes no arguments, performs no memory writes or indexing, and returns a pure bitmask computed from `__ro_after_init` CPU feature bits `cpu_has_xen_shstk` and `cpu_has_xen_ibt`. Verdict: `unreachable` (dom0 only).

---

## Verification of Remaining `BOOT` Functions (27 functions)

All 27 remaining functions remain class `BOOT`:

- **Early boot command-line parameter callbacks (4 functions):** `parse_cet`, `parse_smep_param`, `parse_smap_param`, `parse_acpi_param`. Each is `static __init` and registered strictly via `custom_param()` (`.init.setup`, `xen/include/xen/param.h:47-52`), never `custom_runtime_param()`. Invoked solely by `cmdline_parse()` (`xen/common/kernel.c:210`) from `__start_xen()` (`setup.c:1218`), then zeroed and freed by `init_done()`.
- **Early boot module / relocation / memory / video / E820 / CPU setup helpers (20 functions):** `multiboot_fill_boot_info`, `initial_images_nrpages`, `release_boot_module`, `free_boot_modules`, `init_idle_domain`, `normalise_cpu_order`, `bootstrap_map_addr`, `bootstrap_map_bm`, `bootstrap_unmap`, `move_memory`, `move_xen`, `consider_modules`, `setup_max_pdx`, `parse_video_info`, `kexec_reserve_area` (body compiled out because `CONFIG_KEXEC` is unset), `loader_is_grub2`, `cmdline_cook`, `copy_bios_e820`, `domain_cmdline_size`, `create_dom0`. All 20 are marked `__init` and called solely during `__start_xen()` (including dom0 construction before dom0 is unpaused), then zeroed and unmapped by `init_done()`.
- **End-of-boot stack switch and init teardown (3 functions):** `reinit_bsp_stack` (`static __init noreturn`, jumped to once at `setup.c:2243`), `init_done` (`static noreturn`, entered once via `reset_stack_and_jump(init_done)` at `setup.c:946`, unpauses dom0, frees `.init`, and enters `startup_cpu_idle_loop()`), and `using_2M_mapping` (`static inline bool`, called solely at `setup.c:857, 1658, 1847`).

## Per-function class table

| Function | Lines | Setup class | Verified class | Reachability |
|---|---:|---|---|---|
| `parse_cet` | 115-160 | BOOT | BOOT | boot only (`custom_param("cet")` <- `__start_xen`) |
| `parse_smep_param` | 191-215 | BOOT | BOOT | boot only (`custom_param("smep")` <- `__start_xen`) |
| `parse_smap_param` | 222-246 | BOOT | BOOT | boot only (`custom_param("smap")` <- `__start_xen`) |
| `parse_acpi_param` | 253-288 | BOOT | BOOT | boot only (`custom_param("acpi")` <- `__start_xen`) |
| `multiboot_fill_boot_info` | 305-363 | BOOT | BOOT | boot only (`__start_xen`; `code-note` `LEAD X44-0339-01`) |
| `initial_images_nrpages` | 365-383 | BOOT | BOOT | boot only (`dom0_compute_nr_pages` <- `__start_xen`) |
| `release_boot_module` | 385-392 | BOOT | BOOT | boot only (`free_boot_modules`, `pv/dom0_build.c:644`) |
| `free_boot_modules` | 394-406 | BOOT | BOOT | boot only (`pv/dom0_build.c:862`, `hvm/dom0_build.c:781`) |
| `init_idle_domain` | 408-413 | BOOT | BOOT | boot only (`__start_xen:2090`) |
| `srat_detect_node` | 415-429 | BOOT | **D0** | dom0 runtime (`XENPF_cpu_hotadd` -> `cpu_add`, `XSM_PRIV`) + boot |
| `normalise_cpu_order` | 438-481 | BOOT | BOOT | boot only (`__start_xen:2030`) |
| `bootstrap_map_addr` | 490-521 | BOOT | BOOT | boot only (`bootstrap_map_bm`, `bootstrap_unmap`, `move_memory`) |
| `bootstrap_map_bm` | 523-526 | BOOT | BOOT | boot only (`__start_xen`, `early_microcode_load`, dom0 build) |
| `bootstrap_unmap` | 528-531 | BOOT | BOOT | boot only (`__start_xen`, `early_microcode_load`, dom0 build, `xsm_multiboot_init`) |
| `move_memory` | 533-570 | BOOT | BOOT | boot only (`__start_xen:1616`; `code-note` `LEAD X44-0339-02`) |
| `move_xen` | 572-688 | BOOT | BOOT | boot only (`__start_xen:1595`) |
| `consider_modules` | 692-722 | BOOT | BOOT | boot only (`__start_xen:1577,1608,1631`) |
| `setup_max_pdx` | 724-743 | BOOT | BOOT | boot only (`__start_xen:1673,1712`) |
| `parse_video_info` | 752-791 | BOOT | BOOT | boot/firmware only (`__start_xen:1229`) |
| `kexec_reserve_area` | 793-819 | BOOT | BOOT | boot only (`__start_xen:1499,1671`; `CONFIG_KEXEC` unset) |
| `using_2M_mapping` | 821-830 | BOOT | BOOT | boot only (`__start_xen:1658,1847`, `init_done:857`) |
| `init_done` | 832-878 | BOOT | BOOT | boot only (`reinit_bsp_stack:946` <- `__start_xen:2243`) |
| `xen_msr_s_cet_value` | 888-892 | BOOT | **D0** | dom0 runtime (`x86_64.S:41` CPU online, `wakeup_prot.S:78` S3 resume, `XSM_PRIV`) + boot |
| `reinit_bsp_stack` | 896-947 | BOOT | BOOT | boot only (`__start_xen:2243`) |
| `loader_is_grub2` | 964-969 | BOOT | BOOT | boot only (`cmdline_cook:988`) |
| `cmdline_cook` | 978-998 | BOOT | BOOT | boot only (`multiboot_fill_boot_info:318`, `create_dom0:1094`) |
| `copy_bios_e820` | 1000-1008 | BOOT | BOOT | boot/firmware only (`__start_xen:1356`) |
| `domain_cmdline_size` | 1016-1035 | BOOT | BOOT | boot only (`create_dom0:1086`) |
| `create_dom0` | 1037-1129 | BOOT | BOOT | boot only (`__start_xen:2212`) |

## Bug-class checklist pass (items a-l)

- **a. Sizes, counts, indices:** Found `LEAD X44-0339-01` (`multiboot_fill_boot_info()` leaves `bi->nr_modules` unclamped above `MAX_NR_BOOTMODS`) and secondary 32-bit `size` narrowing / `sz + size` overflow in `move_memory()` (`LEAD X44-0339-02`). Verified `srat_detect_node()`, `normalise_cpu_order()`, `copy_bios_e820()`, `parse_acpi_param()`, `consider_modules()`, `setup_max_pdx()`, `domain_cmdline_size()`, and `create_dom0()` bounds.
- **b. Speculative array indexing:** No attacker-controlled indices in chunk.
- **c. Guest memory copies / double fetch:** No `copy_from_guest` / `copy_to_guest` calls in chunk.
- **d. Locking / RCU / teardown / UAF:** 27 boot-only functions run single-threaded on BSP before dom0 starts; `srat_detect_node()` runs under `xenpf_lock` + `cpu_hotplug_begin()`/`done()` in `cpu_add()`; `xen_msr_s_cet_value()` reads `__ro_after_init` CPU feature bits.
- **e. Reference counts:** `create_dom0()` panics on any `domain_create()` / `construct_dom0()` error during boot; no runtime refcount paths.
- **f. Partial error / state corruption paths:** Found `LEAD X44-0339-02` (`move_memory()` corrupts overlapping physical moves via backward `memmove` on disjoint virtual aliases and forward chunk iteration).
- **g. Continuations / preemption:** None in chunk.
- **h. `ASSERT` / `BUG` / `BUG_ON` / `panic`:** `release_boot_module()` `ASSERT(!bm->arch.released)` is backed by explicit `bm->arch.released` check in `free_boot_modules()`; `normalise_cpu_order()` `BUG_ON` and `init_done()`/`reinit_bsp_stack()`/`create_dom0()` `panic()` calls are boot-only fatal init guards.
- **i. Uninitialized data copied to guest:** None.
- **j. 32-bit compat / PV vs HVM vs PVH:** `CONFIG_PV32` is unset; `compat_platform_op()` enforces the same `xsm_platform_op(XSM_PRIV, op->cmd)` gate.
- **k. XSM checks:** Both `BOOT -> D0` runtime functions sit behind `xsm_platform_op(XSM_PRIV)` (`platform_hypercall.c:254`) or `xsm_sysctl(XSM_PRIV)` (`sysctl.c:45`), permitting only dom0 under Qubes defaults; `init_done()` drops `DOMID_IDLE->is_privileged` via `xsm_set_system_active()`.
- **l. Chunk XSA history (`xsa-history.tsv`):** Checked all 9 historical XSAs on `xen/arch/x86/setup.c` (`XSA-9`, `67`, `254`, `273`, `293`, `305`, `451`, `455`, `492`). Only `XSA-9` (`IS_ERR(d)` in `create_dom0()`) and `XSA-451` (`stub_selftest()` with CET-SS in `init_done()`) fall in lines `1-1129`; both fixes remain intact.

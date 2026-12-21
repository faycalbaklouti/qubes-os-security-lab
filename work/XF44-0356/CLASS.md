# Class check for chunk X44-0356

Original chunk class: `BOOT` (`xen/common/lzo.c:1-332`, `xen/common/numa.c:1-842`, 23 functions).

Summary:
- **Moved to `G`:** 0 functions (no HVM/PVH qube, PV64 stub domain, or driver domain can reach any function in this chunk under Qubes OS defaults).
- **Moved `BOOT -> D0`:** 5 functions in `xen/common/numa.c` (compiled without `__init` and reachable at runtime by dom0 or physical serial console, not only at boot).
- **Unchanged (`BOOT`):** 18 functions (1 in `xen/common/lzo.c`, 17 in `xen/common/numa.c`, all `__init`).

## Functions moved from `BOOT` to `D0`

1. `xen/common/numa.c:numa_disabled` (lines 54-57) — `BOOT -> D0`
   - Runtime path: dom0 -> `do_platform_op()` (`xen/arch/x86/platform_hypercall.c:254`, `xsm_platform_op(XSM_PRIV, op->cmd)`) -> `case XENPF_cpu_hotadd` (`xen/arch/x86/platform_hypercall.c:784`) -> `cpu_add()` (`xen/arch/x86/smpboot.c:1368`) -> `numa_disabled()`.
   - Also called during boot from `xen/arch/x86/srat.c:151,187,222`.
   - Why not `G`: `xsm_platform_op(XSM_PRIV, ...)` calls `xsm_default_action(XSM_PRIV, current->domain, NULL)` (`xen/include/xsm/dummy.h:97-100,606-610`), allowing only `is_control_domain(current->domain)` (dom0).

2. `xen/common/numa.c:valid_numa_range` (lines 64-78) — `BOOT -> D0`
   - Runtime path: dom0 -> `do_platform_op()` (`xen/arch/x86/platform_hypercall.c:254`, `xsm_platform_op(XSM_PRIV, op->cmd)`) -> `case XENPF_mem_hotadd` (`xen/arch/x86/platform_hypercall.c:790`) -> `memory_add()` (`xen/arch/x86/x86_64/mm.c:1223`) -> `valid_numa_range()`.
   - Not called at boot at all; sole caller is runtime memory hotplug.
   - Why not `G`: gated by `xsm_platform_op(XSM_PRIV, ...)` (dom0 only).

3. `xen/common/numa.c:numa_set_node` (lines 572-575) — `BOOT -> D0`
   - Runtime path: dom0 -> `do_platform_op()` (`xen/arch/x86/platform_hypercall.c:254`, `xsm_platform_op(XSM_PRIV, op->cmd)`) -> `case XENPF_cpu_hotadd` (`xen/arch/x86/platform_hypercall.c:784`) -> `cpu_add()` (`xen/arch/x86/smpboot.c:1396`) -> `srat_detect_node()` (`xen/arch/x86/setup.c:425`) -> `numa_set_node()`.
   - Also called during boot from `numa_process_nodes`, `numa_init_array`, `numa_initmem_init`, `init_cpu_to_node`, and `__start_xen` -> `srat_detect_node`.
   - Why not `G`: runtime caller is gated by `xsm_platform_op(XSM_PRIV, ...)` (dom0 only).

4. `xen/common/numa.c:numa_add_cpu` (lines 673-676) — `BOOT -> D0`
   - Runtime path: dom0 -> `do_platform_op()` (`xen/arch/x86/platform_hypercall.c:254`, `xsm_platform_op(XSM_PRIV, op->cmd)`) -> `case XENPF_cpu_hotadd` (`xen/arch/x86/platform_hypercall.c:784`) -> `cpu_add()` (`xen/arch/x86/smpboot.c:1397`) -> `numa_add_cpu()`.
   - Also called during boot from `__start_xen` (`xen/arch/x86/setup.c:2145`).
   - Why not `G`: runtime caller is gated by `xsm_platform_op(XSM_PRIV, ...)` (dom0 only).

5. `xen/common/numa.c:dump_numa` (lines 701-834) — `BOOT -> D0`
   - Runtime paths (registered at boot by `register_numa_trigger` at `xen/common/numa.c:838` as keyhandler `'u'` with `diagnostic = 1`, so also invoked by `'*'` `run_all_keyhandlers` -> `run_all_nonirq_keyhandlers` at `xen/common/keyhandler.c:474`):
     1. dom0 -> `do_sysctl()` (`xen/common/sysctl.c:45`, `xsm_sysctl(XSM_PRIV, op)`) -> `case XEN_SYSCTL_debug_keys` (`xen/common/sysctl.c:133`) -> `handle_keypress()` (`xen/common/keyhandler.c:83`) -> `dump_numa()`.
     2. Hardware serial console -> `serial_rx_interrupt()` -> `serial_rx()` -> `__serial_rx()` (`xen/drivers/char/console.c:624`, when `console_rx == 0`) -> `handle_keypress()` -> `dump_numa()`.
     3. Crash action -> `keyhandler_crash_action()` (`xen/common/keyhandler.c:573`) -> `handle_keypress()` -> `dump_numa()`.
   - Not called at boot at all.
   - Why not `G`: `XEN_SYSCTL_debug_keys` is restricted to `is_control_domain(current->domain)` by `xsm_sysctl(XSM_PRIV, op)` (`xen/include/xsm/dummy.h:177-182`); hardware serial input is unreachable from guests; `d->vnuma` is writable only by dom0 (`XEN_DOMCTL_setvnumainfo`, `XSM_PRIV` in `dummy.h:151-175`); and `d->page_list` holds Xen-managed `struct page_info` entries whose node IDs come from Xen's boot-validated `memnodemap[]`.

## Checked and kept in `BOOT` (18 functions)

- `xen/common/lzo.c:lzo1x_decompress_safe` (109-332): `__init` (`xen/common/Makefile:67`, `lzo.init.o`), freed after boot; sole hypervisor caller is `unlzo` <- `decompress` <- `bzimage_parse` <- `dom0_construct_pv`/`dom0_construct_pvh` <- `__start_xen`. Note: `tools/libs/guest/xg_dom_decompress_unsafe_lzo1x.c:37` includes `../../xen/common/lzo.c`, but `tools/libs/guest/Makefile.common:58-66` builds it only under `CONFIG_LIBXC_MINIOS=y`, which Qubes does not ship (Qubes uses Linux PV64 stubdomains and boots qubes from dom0-supplied kernels).
- `xen/common/numa.c` `__init` functions (17): `numa_set_processor_nodes_parsed`, `conflicting_memblks`, `cutoff_node`, `numa_memblks_available`, `numa_update_node_memblks`, `nodes_cover_memory`, `numa_process_nodes`, `populate_memnodemap`, `allocate_cachealigned_memnodemap`, `extract_lsb_from_nodes`, `compute_hash_shift`, `setup_node_bootmem`, `numa_init_array`, `numa_emulation`, `numa_initmem_init`, `numa_setup`, `register_numa_trigger`. All are `__init` and invoked only during boot (`__start_xen`, `acpi_numa_init`, `do_initcalls`, or `custom_param` command-line parsing).

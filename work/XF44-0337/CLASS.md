# Reachability Class Check -- X44-0337

The setup lane classed both files in chunk `X44-0337` (`xen/arch/x86/mpparse.c:1-1110` and `xen/arch/x86/numa.c:1-128`, 35 functions) as `BOOT`.

After tracing every direct and transitive caller in `r44` (using `xenidx.py callers` and full-tree `rg` across `r44/xen/` and `r44/tools/`), **8 functions move to another class** under Qubes OS 4.4 defaults (`CONFIG_XSM` unset, dummy policy in `xen/include/xsm/dummy.h`, `CONFIG_PV_SHIM_EXCLUSIVE` unset, AppVMs as PVH, HVM qubes with PV64 stub domains, driver domains with PCI passthrough):
- **3 functions moved `BOOT` -> `G`** (reachable pre-XSM by any unprivileged PVH, HVM, or PV64 guest)
- **5 functions moved `BOOT` -> `D0`** (reachable at runtime by dom0 only)
- **27 functions remain `BOOT`** (22 in `xen/arch/x86/mpparse.c`, 5 in `xen/arch/x86/numa.c`)

## Functions moved `BOOT` -> `G` (3 functions)

Any unprivileged guest (PVH AppVM, HVM qube, PV64 stub domain, or driver domain) can invoke `__HYPERVISOR_domctl` (`xen/include/hypercall-defs.c:278`, enabled for `pv32`, `pv64`, `hvm32`, and `hvm64`) with `interface_version = XEN_DOMCTL_INTERFACE_VERSION`, `cmd = XEN_DOMCTL_gsi_permission`, `domain = 0` (dom0 always exists, or its own domid), `flags = 0`, and a guest-controlled `uint32_t gsi`.

1. `do_domctl()` (`xen/common/domctl.c:315-543`) copies `struct xen_domctl` from guest memory (`:322`), validates `interface_version` (`:325`), resolves `d = rcu_lock_domain_by_id(op->domain)` (`:370`), and dispatches `XEN_DOMCTL_gsi_permission` straight to `arch_do_domctl()` (`:538-542`) **before** `xsm_domctl(XSM_PRIV, d, op)` (`:550`).
2. `arch_do_domctl()` (`xen/arch/x86/domctl.c:291-311`) validates `flags` (`:299`) and calls `gsi_2_irq(gsi)` (`:302`) **before** `xsm_irq_permission(XSM_PRIV, d, irq, flags)` (`:309`).
3. `gsi_2_irq(gsi)` (`xen/arch/x86/io_apic.c:997-1014`) calls all three functions below on guest-triggered execution before any privilege check occurs:

- **`mp_find_ioapic`** (`xen/arch/x86/mpparse.c:851-865`) -- `BOOT` -> `G` (verdict: `lead`, `X44-0337-01`)
  - Path: `do_domctl()` (`common/domctl.c:538-542`) -> `arch_do_domctl(XEN_DOMCTL_gsi_permission)` (`arch/x86/domctl.c:302`) -> `gsi_2_irq(gsi)` (`io_apic.c:1005`) -> `mp_find_ioapic(gsi)`.
  - Receives guest-controlled `unsigned int gsi` (bounded only by `gsi <= highest_gsi()`).

- **`highest_gsi`** (`xen/arch/x86/mpparse.c:913-920`) -- `BOOT` -> `G` (verdict: `clean`)
  - Path: `do_domctl()` (`common/domctl.c:538-542`) -> `arch_do_domctl(XEN_DOMCTL_gsi_permission)` (`arch/x86/domctl.c:302`) -> `gsi_2_irq(gsi)` (`io_apic.c:1002`) -> `highest_gsi()`.
  - Triggered by any unprivileged guest on every `XEN_DOMCTL_gsi_permission` call with valid `flags` and existing `op->domain`.

- **`io_apic_gsi_base`** (`xen/arch/x86/mpparse.c:922-925`) -- `BOOT` -> `G` (verdict: `clean`)
  - Path: `do_domctl()` (`common/domctl.c:538-542`) -> `arch_do_domctl(XEN_DOMCTL_gsi_permission)` (`arch/x86/domctl.c:302`) -> `gsi_2_irq(gsi)` (`io_apic.c:1009`, and `:1011` -> `apic_pin_2_gsi_irq()` at `io_apic.c:2192`) -> `io_apic_gsi_base(ioapic)`.
  - Receives `ioapic` selected from guest-controlled `gsi` by `mp_find_ioapic(gsi)`.

Note: In `r43` (Xen 4.19.6), `XEN_DOMCTL_gsi_permission` does not exist; these three functions were boot/dom0-only there. Commit `d6e9a2aab3` added `XEN_DOMCTL_gsi_permission` and `gsi_2_irq()`, and commit `6b71151cd8` (part of XSA-492) moved `XEN_DOMCTL_gsi_permission` ahead of `xsm_domctl()` in `r44`.

## Functions moved `BOOT` -> `D0` (5 functions)

These five functions are compiled without `__init` and have runtime hypercall or hardware-domain MMIO entry points gated strictly to dom0 (`XSM_PRIV` or `is_hardware_domain(d)`), with no guest-controlled inputs forwarded by dom0 tools in `r44/tools/`:

- **`MP_processor_info_x`** (`xen/arch/x86/mpparse.c:134-202`) -- `BOOT` -> `D0` (verdict: `unreachable`)
  - Runtime path: `do_platform_op(XENPF_cpu_hotadd)` (`xen/arch/x86/platform_hypercall.c:784`, gated by `xsm_platform_op(XSM_PRIV)` at `:254`) -> `cpu_add()` (`xen/arch/x86/smpboot.c:1363`) -> `mp_register_lapic()` (`mpparse.c:824`) -> `MP_processor_info_x()`.

- **`mp_register_lapic`** (`xen/arch/x86/mpparse.c:806-825`) -- `BOOT` -> `D0` (verdict: `unreachable`)
  - Runtime path: `do_platform_op(XENPF_cpu_hotadd)` (`platform_hypercall.c:784`, `xsm_platform_op(XSM_PRIV)` at `:254`) -> `cpu_add()` (`smpboot.c:1363`) -> `mp_register_lapic()`.

- **`mp_unregister_lapic`** (`xen/arch/x86/mpparse.c:827-839`) -- `BOOT` -> `D0` (verdict: `unreachable`)
  - Runtime path (its sole caller; not called at boot): `do_platform_op(XENPF_cpu_hotadd)` (`platform_hypercall.c:784`, `xsm_platform_op(XSM_PRIV)` at `:254`) -> `cpu_add()` (`smpboot.c:1377`, error rollback when `setup_node(pxm) == NUMA_NO_NODE`) -> `mp_unregister_lapic()`.

- **`mp_register_gsi`** (`xen/arch/x86/mpparse.c:1038-1108`) -- `BOOT` -> `D0` (verdict: `lead`, `code-note` `X44-0337-02`)
  - Runtime paths (not called at boot):
    1. `do_physdev_op(PHYSDEVOP_setup_gsi)` (`xen/arch/x86/physdev.c:607`), gated by `xsm_resource_setup_gsi(XSM_PRIV, setup_gsi.gsi)` (`physdev.c:603`) and, for HVM/PVH callers, `is_hardware_domain(currd)` (`xen/arch/x86/hvm/hypercall.c:91`).
    2. `vioapic_write_redirent()` (`xen/arch/x86/hvm/vioapic.c:289-298`, gated by `is_hardware_domain(d)`) -> `vioapic_hwdom_map_gsi()` (`vioapic.c:181`) -> `mp_register_gsi()`.

- **`arch_numa_disabled`** (`xen/arch/x86/numa.c:44-47`) -- `BOOT` -> `D0` (verdict: `unreachable`)
  - Runtime path: `do_platform_op(XENPF_cpu_hotadd)` (`platform_hypercall.c:784`, `xsm_platform_op(XSM_PRIV)` at `:254`) -> `cpu_add()` (`smpboot.c:1368`) -> `numa_disabled()` (`xen/common/numa.c:56`) -> `arch_numa_disabled()`. (Also called at boot from `__init` SRAT parsers in `xen/arch/x86/srat.c:151,187,222`.)

## Functions remaining `BOOT` (27 functions)

- `xen/arch/x86/mpparse.c` (22 functions): `set_nr_cpu_ids`, `set_nr_sockets`, `mpf_checksum`, `MP_processor_info`, `MP_bus_info`, `MP_ioapic_info`, `MP_intsrc_info`, `MP_lintsrc_info`, `smp_read_mpc`, `ELCR_trigger`, `construct_default_ioirq_mptable`, `construct_default_ISA_mptable`, `efi_unmap_mpf`, `get_smp_config`, `smp_scan_config`, `efi_check_config`, `get_bios_ebda`, `find_smp_config`, `mp_register_lapic_address`, `mp_register_ioapic`, `mp_override_legacy_irq`, `mp_config_acpi_legacy_irqs`. All are `__init` functions or static helpers called exclusively from `__init` boot/ACPI/MP-table parsing (`__start_xen`, `smp_prepare_cpus`, `xen/arch/x86/acpi/boot.c`).
- `xen/arch/x86/numa.c` (5 functions): `arch_numa_setup`, `arch_numa_unavailable`, `init_cpu_to_node`, `arch_get_dma_bitsize`, `arch_get_ram_range`. All are `__init` functions called exclusively from boot parameter parsing (`numa_setup`), `__start_xen`, `end_boot_allocator`, and `__init` NUMA boot setup (`numa_process_nodes`, `nodes_cover_memory`, `setup_node_bootmem`).

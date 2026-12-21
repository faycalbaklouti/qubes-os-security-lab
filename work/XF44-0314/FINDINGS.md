# Findings — X44-0314 (r44)

No leads.

## Why the bug-class pass found nothing

Chunk X44-0314 consists of six core Xen headers (`bsearch.h`, `coverage.h`, `hypfs.h`, `smp.h`, `vm_event.h`, `vpci.h`; 739 lines, 18 inline functions). Every function in the chunk is either not compiled in the Qubes OS r44 x86 hypervisor configuration (`10` inactive `#else` stubs across `vm_event.h` and `vpci.h`, since `CONFIG_VM_EVENT=y` and `CONFIG_HAS_VPCI=y`) or unreachable by any untrusted domain in the Qubes OS threat model (`8` functions: `7` compiled functions gated by dom0-only `XSM_PRIV`/`is_hardware_domain`, boot-only `__init` callers, host MCE timers, or PVH-dom0-only `X86_EMU_VPCI`; plus `1` unused static inline `vm_event_claim_slot_nosleep` with zero callers in the tree).

Across all twelve bug classes (`a`–`l`), none of the 18 functions or surrounding header macros/structs access guest memory, handle untrusted counts/indices, omit locking or refcount cleanup, leak uninitialised memory, or expose a guest-reachable crash or privilege escalation path. Specifically:
- `bsearch` (`bsearch.h:28-48`) uses overflow-safe midpoint arithmetic (`start + (end - start) / 2`) and on x86 is called only by AMD microcode digest checking (`xen/arch/x86/cpu/microcode/amd.c:135`, boot/dom0 only).
- `sysctl_cov_op` (`coverage.h:12-15`) is an unconditional `return -EOPNOTSUPP;` stub (`CONFIG_COVERAGE` unset) called only from `do_sysctl` (`xen/common/sysctl.c:413`) after `xsm_sysctl(XSM_PRIV, op)` (line 45).
- `hypfs_string_set_reference` (`hypfs.h:125-130`) is called only during boot from `__init` functions (`xen/common/kernel.c:454,458-461,470`, `xen/common/sched/cpupool.c:1280` via line 1313) on internal strings, and `do_hypfs_op` enforces `xsm_hypfs_op(XSM_PRIV)` at `xen/common/hypfs.c:687` before reading guest arguments.
- `on_each_cpu` (`smp.h:57-63`) is a one-line wrapper around `on_selected_cpus(&cpu_online_map, ...)` whose six x86 callers (`amd.c:409`, `mce.c:1457,1566`, `mce_intel.c:610`, `amd_nonfatal.c:120`, `intel-nonfatal.c:64`) require dom0 (`is_hardware_domain`/`XSM_PRIV`/FADT `acpi_smi_cmd` ioport permission on AMD Fam 0x0f-0x11), CPU hotplug, or host MCE timers.
- `vm_event_claim_slot` (`vm_event.h:78-82`) is called only by `monitor_traps` (`xen/common/monitor.c:91`), which cannot be reached unless dom0 enables monitor flags or a `vm_event_monitor` ring via `XEN_DOMCTL_monitor_op`/`XEN_DOMCTL_vm_event_op` (`xsm_domctl(XSM_PRIV)` at `xen/common/domctl.c:550`). `vm_event_claim_slot_nosleep` has zero callers; the other three functions in `vm_event.h` are uncompiled `!CONFIG_VM_EVENT` stubs.
- `vmsix_entry_nr` (`vpci.h:187-191`) requires `has_vpci(d)`, which `emulation_flags_ok` (`xen/arch/x86/domain.c:766-795`) restricts exclusively to PVH dom0 (`CAP_HVM | CAP_HWDOM`). `vpci_reset_device` (`vpci.h:241-245`) is called only from `PHYSDEVOP_pci_device_reset` (`xen/drivers/pci/physdev.c:113`), gated by `is_hardware_domain(currd)` for HVM/PVH (`xen/arch/x86/hvm/hypercall.c:91`) and `xsm_resource_setup_pci(XSM_PRIV)` for PV (`xen/drivers/pci/physdev.c:92`), and both callees return immediately when `!has_vpci(pdev->domain)`. The other seven functions in `vpci.h` are uncompiled `!CONFIG_HAS_VPCI` stubs.

## Verification of `scope.tsv` reachability notes

All six `scope.tsv` entries were checked directly against the `r44` source:
- `xen/include/xen/bsearch.h` (`D0`): accurate; only x86 caller is `xen/arch/x86/cpu/microcode/amd.c:135`.
- `xen/include/xen/coverage.h` (`G`): class `G` comes only from the compile-unit header rule (`xen/common/sysctl.c` copies the hypercall struct before `xsm_sysctl`); `sysctl_cov_op` itself is after `xsm_sysctl(XSM_PRIV)` (`sysctl.c:45`) and unreachable by untrusted domains.
- `xen/include/xen/hypfs.h` (`D0`): accurate; `do_hypfs_op` checks `xsm_hypfs_op(XSM_PRIV)` first (`hypfs.c:687`), and `hypfs_string_set_reference` is `__init`-only.
- `xen/include/xen/smp.h` (`G`): class `G` comes only from the compile-unit header rule (`amd.c`, `mce_intel.c` contain other guest-reachable MSR paths); `on_each_cpu` itself is unreachable by untrusted domains under Qubes defaults.
- `xen/include/xen/vm_event.h` (`D0`): accurate for all ring/monitor setup and HVM exit checks, with one minor clarification: `XEN_DOMCTL_vm_event_op` with `op == XEN_VM_EVENT_GET_VERSION` (`xen/common/domctl.c:515-522`) deliberately skips `xsm_domctl` and calls out-of-line `xen/common/vm_event.c:595` `vm_event_domctl` to return `VM_EVENT_INTERFACE_VERSION` only (no ring/monitor state is modified, and the inline stub in `vm_event.h:101-105` is not built).
- `xen/include/xen/vpci.h` (`D0`): accurate; `emulation_flags_ok` (`xen/arch/x86/domain.c:766-795`) disallows `X86_EMU_VPCI` for every domU type on x86, and `CONFIG_HAS_VPCI_GUEST_SUPPORT` is unset.

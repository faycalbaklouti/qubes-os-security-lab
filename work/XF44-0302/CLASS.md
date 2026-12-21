# Class Check - X44-0302

No class changes (`0` functions moved to class `G`). Both functions in chunk `X44-0302` (`xen/drivers/char/ehci-dbgp.c:1486-1598`, tree `r44`) remain outside untrusted guest, stub-domain, and driver-domain reachability under Qubes OS defaults.

## Per-function reachability analysis

| Function | Lines | Setup class | Verified class | Reachability path and gate |
|---|---:|---|---|---|
| `ehci_dbgp_init` | 1488-1564 | D0 | D0 (boot only) | Marked `__init` (`.init.text`, freed and unmapped after boot). Called exclusively from `__start_xen()` at `xen/arch/x86/setup.c:1238` during early BSP boot before dom0 or any DomU exists. Consumes only the trusted Xen boot command line (`opt_dbgp` via `custom_param("dbgp", parse_ehci_dbgp)`) and host PCI config space. |
| `dbgp_op` | 1566-1598 | D0 | D0 (dom0 only) | Called exclusively from `do_physdev_op()` (`xen/arch/x86/physdev.c:650`) and its compat compilation `compat_physdev_op()` (`xen/arch/x86/x86_64/physdev.c:94`, unused under Qubes because `CONFIG_PV32` is not set) for `PHYSDEVOP_dbgp_op` (subop `29`). Both `hvm_physdev_op()` (`xen/arch/x86/hvm/hypercall.c:90-92`) and `do_physdev_op()` (`xen/arch/x86/physdev.c:645`) enforce `is_hardware_domain(currd)` (`evaluate_nospec(d == hardware_domain)`, `xen/include/xen/sched.h:1155-1161`) before `copy_from_guest(&op, arg, 1)` and before calling `dbgp_op()`. |

## Indirect reachability check

- Hardware domain boundary: Under Qubes OS defaults, `hardware_domain` is exclusively dom0 (`domid 0`). PVH AppVMs, PV64 stub domains, and HVM driver domains with PCI passthrough (`sys-net`, `sys-usb`) never satisfy `is_hardware_domain(currd)`.
- No guest-data forwarding: `PHYSDEVOP_dbgp_op` is only used by dom0's Linux EHCI driver (`drivers/xen/dbgp.c`) to coordinate EHCI host controller resets on a dom0-owned PCI controller. Neither Xenstore, QEMU device models, nor `xen-pciback` forward guest-controlled data into `PHYSDEVOP_dbgp_op`.
- PCI isolation when enabled: Under Qubes OS defaults (`console=none`, no `dbgp=ehci`), `opt_dbgp[0]` is zero and `ehci_dbgp.ehci_debug` remains `NULL`, so `dbgp_op()` returns `0` immediately at line 1568. Even if an administrator manually enables `dbgp=ehci console=dbgp`, `ehci_dbgp_init_postirq()` (`ehci-dbgp.c:1379`) calls `pci_hide_device()` to assign the debug EHCI controller to `dom_xen`, preventing passthrough to `sys-usb` or any other driver domain.

# Class Check - X44-0309

One class change (`1` function moved from `D0` to `G`): `pci_physdev_op()` in `xen/drivers/pci/physdev.c:11-131` (tree `r44`) is directly reachable by untrusted PV64 stub domains (`sys-net-dm`, `sys-usb-dm`, and every HVM qube's `-dm` device-model domain under Qubes OS defaults) before any XSM privilege check runs.

## Per-function class change

| Function | Lines | Setup class | Verified class | Reachability path and justification |
|---|---:|---|---|---|
| `pci_physdev_op` | 11-131 | D0 | G | Reached directly by PV64 stub domains via `__HYPERVISOR_physdev_op` (`xen/include/hypercall-defs.c:270`, `xen/arch/x86/pv/hypercall.c:45,107` -> `do_physdev_op()` at `xen/arch/x86/physdev.c:191`) and `__HYPERVISOR_physdev_op_compat` (`xen/include/hypercall-defs.c:251` -> `do_physdev_op_compat()` at `xen/arch/x86/compat.c:18-26` -> `do_physdev_op()`). `do_physdev_op()` performs no `is_hardware_domain()` or XSM check before its `default:` branch at `xen/arch/x86/physdev.c:655` calls `pci_physdev_op(cmd, arg)`. Inside `pci_physdev_op()`, both x86 guards `is_pci_passthrough_enabled()` (`xen/arch/x86/include/asm/pci.h:55-58`) and `arch_pci_device_physdevop()` (`xen/arch/x86/include/asm/pci.h:65-68`) unconditionally return `true`, so attacker-controlled `cmd` and `arg` are copied from guest memory and parsed before any `XSM_PRIV` check rejects non-dom0 callers. |

## Detailed reachability breakdown

1. **HVM and PVH guests (including HVM driver domains such as `sys-net` and `sys-usb`):**
   `xen/include/hypercall-defs.c:270` dispatches `physdev_op` for HVM/PVH domains to `hvm_physdev_op()` (`xen/arch/x86/hvm/hypercall.c:67-103`). Lines 87-91 check `if ( !is_hardware_domain(currd) ) return -ENOSYS;` for `PHYSDEVOP_pci_device_add`, `PHYSDEVOP_pci_device_remove`, and `PHYSDEVOP_pci_device_reset`, and `default:` returns `-ENOSYS`. Non-hardware HVM/PVH guests therefore never reach `pci_physdev_op()`.

2. **PV64 guests (Qubes OS PV64 Linux stub domains):**
   Under Qubes OS defaults, every HVM qube runs a PV64 stub domain (`-dm`), which is an untrusted attacker domain in the threat model. PV64 hypercalls bypass `hvm_physdev_op()` and enter `do_physdev_op()` directly (`xen/arch/x86/physdev.c:191-660`), falling through `default:` at line 655 into `pci_physdev_op(cmd, arg)`. The following pre-XSM code in `pci_physdev_op()` (and its immediate callees) executes on attacker-controlled inputs:
   - `PHYSDEVOP_pci_device_add` (`xen/drivers/pci/physdev.c:17-55`): executes `copy_from_guest(&add, arg, 1)` (`:26`), parses `add.flags` and `add.physfn.{bus,devfn}` (`:29-36`), and under `CONFIG_NUMA=y` (enabled in Qubes `xen/.config`) when `add.flags & XEN_PCI_DEV_PXM` is set, executes `copy_from_guest_offset(&pxm, arg, optarr_off, 1)` (`:46`) and `pxm_to_node(pxm)` (`:49`, `xen/arch/x86/srat.c:40-52`) before `pci_add_device()` enforces `xsm_resource_plug_pci(XSM_PRIV, ...)` (`xen/drivers/passthrough/pci.c:683`).
   - `PHYSDEVOP_pci_device_remove` (`xen/drivers/pci/physdev.c:57-69`): executes `copy_from_guest(&dev, arg, 1)` (`:64`) and enters `pci_remove_device()`, which runs `get_pseg(seg)` (`xen/drivers/passthrough/pci.c:836`) before `xsm_resource_unplug_pci(XSM_PRIV, ...)` (`pci.c:840`).
   - `PHYSDEVOP_pci_device_reset` (`xen/drivers/pci/physdev.c:71-123`): executes `copy_from_guest(&dev_reset, arg, 1)` (`:81`) and checks `dev_reset.flags & ~PCI_DEVICE_RESET_MASK` (`:85`, returning `-EINVAL`) before `xsm_resource_setup_pci(XSM_PRIV, sbdf.sbdf)` (`:92`).
   - Any other unrecognized `cmd` reaches `default: ret = -ENOSYS;` (`:125-127`).

3. **Alignment with wave classification criteria:**
   `/srv/lanes/xenwave/README.md` and `scope.tsv` classify `xen/common/sysctl.c` (`do_sysctl`) and `xen/arch/x86/platform_hypercall.c` (`do_platform_op`) as `G` because guests copy hypercall arguments and run argument validation before `XSM_PRIV` refuses non-dom0 callers. `xen/drivers/pci/physdev.c` (`pci_physdev_op`) matches that exact criterion for PV64 stub domains, so its class is updated from `D0` to `G`.

4. **Post-XSM privilege boundary:**
   Under Qubes OS defaults (`# CONFIG_XSM is not set`), `xsm_default_action(XSM_PRIV, current->domain, NULL)` (`xen/include/xsm/dummy.h:80-100`) permits only `is_control_domain(current->domain)` (dom0). None of `xsm_resource_plug_pci`, `xsm_resource_unplug_pci`, or `xsm_resource_setup_pci` grants `XSM_DM_PRIV` or `XSM_TARGET`, so all post-XSM PCI state mutations (`pci_add_device` past `pci.c:683`, `pci_remove_device` past `pci.c:840`, and `PHYSDEVOP_pci_device_reset` past `physdev.c:92`) remain dom0-only.

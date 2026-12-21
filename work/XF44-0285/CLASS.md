# Class Check - X44-0285

Chunk `X44-0285` (`r44`, initial class `D0`, 14 functions across `xen/arch/x86/monitor.c:1-381` and `xen/arch/x86/pci.c:1-166`).

**Class changes:** 3 functions moved from `D0` to `G` (all in `xen/arch/x86/pci.c`). The other 11 functions remain non-G (8 `D0` in `xen/arch/x86/monitor.c`, 2 `D0` and 1 boot-only `__init` in `xen/arch/x86/pci.c`).

## Functions Moved to G-Class (`D0 -> G`)

| Function | File:Lines | New Class | Verdict | Path Justifying G-Class |
|---|---|---|---|---|
| `pci_conf_read` | `xen/arch/x86/pci.c:17-47` | `G` | `clean` | Reached on segment 0 (`reg <= 255`) via `pci_conf_read8/16/32` (`xen/arch/x86/x86_64/pci.c:24,37,50`) from: (1) PV64 stubdom `PHYSDEVOP_map_pirq` / `PHYSDEVOP_unmap_pirq` (`xen/arch/x86/physdev.c:112,145`, `XSM_DM_PRIV`) -> `map_domain_pirq` / `unmap_domain_pirq` (`xen/arch/x86/irq.c:2264,2458`) -> `pci_enable_msi` / `pci_disable_msi`; (2) HVM driver domain MSI-X MMIO writes -> `msixtbl_write` (`xen/arch/x86/hvm/vmsi.c:481`) and stubdom `XEN_DOMCTL_bind_pt_irq` / `unbind_pt_irq` (`xen/arch/x86/domctl.c:624,662`, `XSM_DM_PRIV`) -> `guest_mask_msi_irq` -> `msi_set_mask_bit` (`xen/arch/x86/msi.c:315`); and (3) dom0 `xen-pciback` proxying guest/stubdom config reads through PV `guest_io_read` (`xen/arch/x86/pv/emul-priv-op.c:307`). |
| `pci_conf_write` | `xen/arch/x86/pci.c:49-73` | `G` | `clean` | Reached on segment 0 (`reg <= 255`) via `pci_conf_write8/16/32` (`xen/arch/x86/x86_64/pci.c:58,66,74`) from the same stubdom `PHYSDEVOP_map/unmap_pirq`, stubdom `bind/unbind_pt_irq`, and HVM driver-domain `msixtbl_write` -> `msi_set_mask_bit` paths, plus dom0 `xen-pciback` proxying guest/stubdom config writes via PV `guest_io_write` (`xen/arch/x86/pv/emul-priv-op.c:449`). |
| `pci_conf_write_intercept` | `xen/arch/x86/pci.c:75-103` | `G` | `clean` | Called from PV `pci_cfg_ok` (`xen/arch/x86/pv/emul-priv-op.c:264`) and `mmcfg_intercept_write` (`xen/arch/x86/pv/ro-page-fault.c:332`). While the direct trap caller is PV dom0, dom0 `xen-pciback` proxies guest/stubdom PCI config-space writes for passed-through devices (`sys-net`, `sys-usb`) into these paths with attacker-influenced `reg`, `size`, and `*data`. |

## Functions Remaining Non-G (11 functions)

- **`xen/arch/x86/monitor.c` (all 8 functions, remain `D0`):**
  - `arch_monitor_init_domain`, `arch_monitor_cleanup_domain`: called only from `vm_event_domctl` (`xen/common/vm_event.c:702,715`), gated by `xsm_domctl(XSM_PRIV)` (`xen/common/domctl.c:544`, dom0 only).
  - `arch_monitor_domctl_event`, `monitor_enable_msr`, `monitor_disable_msr`: called only from `monitor_domctl` (`xen/common/monitor.c:80`), gated by `xsm_domctl(XSM_PRIV)` (`domctl.c:544`, dom0 only).
  - `monitored_msr`, `monitored_msr_onchangeonly`, `monitor_bitmap_for_msr`: HVM paths reach `monitored_msr` (`vmx_clear_msr_intercept`, `svm_intercept_msr`; `hvm_msr_write_intercept` gates on `vm_event_is_enabled` first), but line 117 immediately returns `false` on `!d->arch.monitor.msr_bitmap` before inspecting `msr` because Qubes never enables `vm_event` monitor rings. Per `xenwave/README.md` and `scope.tsv`, such early-return guards stay `D0`.
- **`xen/arch/x86/pci.c` (3 functions, remain non-G):**
  - `pci_check_bar`, `pci_sanitize_bar_memory` (`D0`): called only from `xen/drivers/vpci/header.c` (`modify_decoding`, `modify_bars`). `emulation_flags_ok` (`xen/arch/x86/domain.c:775-795`) permits `X86_EMU_VPCI` exclusively for PVH hardware domain dom0, rejecting it for all PV, PVH, and HVM domUs.
  - `pci_setup` (boot-only `__init`, stays non-G): called once at hypervisor boot from `__start_xen` (`xen/arch/x86/setup.c:1978`).

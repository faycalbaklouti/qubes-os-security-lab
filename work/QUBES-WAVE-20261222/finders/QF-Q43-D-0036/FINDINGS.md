# Findings — Chunk Q43-D-0036 (`trees/r43`, `qubes-vmm-xen-stubdom-linux`)

---

## LEAD Q43-D-0036-01 | qubes-vmm-xen-stubdom-linux/qemu/patches/power_mgmt.patch:64 | Uncoordinated PCI_PM_CTRL PowerState passthrough with hardcoded No_Soft_Reset=1 lets an HVM guest break Xen MSI-X masking (D3hot) and trigger hardware reset clearing physical PCI_COMMAND_MEMORY/BARs under permissive=0 when suspend-s0ix is enabled

- **Trust boundary & call chain:**
  `guest -> stubdom -> dom0/Xen` (unprivileged HVM guest with a passed-through PCI device, such as `sys-net` or `sys-usb`, with default `permissive=False` and without stubdomain compromise, on a Qubes OS host where `dom0` has feature `suspend-s0ix` enabled):
  1. Dom0 enables `power_mgmt` for every PCI-passthrough HVM when `suspend-s0ix` is set: `qubes-core-admin/templates/libvirt/xen.xml:179-181` (and hot-attach `qubes-core-admin/qubes/ext/pci.py:463-465`) -> `qubes-core-admin/templates/libvirt/devices/pci.xml:10-12` (`powerManagementFiltering="no"`) -> `qubes-core-libvirt/0017-Add-powerManagementFiltering-for-PCI-PM-control.patch:82` (`pcidev->power_mgmt = true`) -> `qubes-vmm-xen/0628-libxl_pci-Pass-power_mgmt-via-QMP.patch` (`libxl_pci.c:1249-1250`, QMP `device_add` `"power_mgmt": true`).
  2. Stubdom QEMU sets `s->power_mgmt = true` via `DEFINE_PROP_BOOL("power_mgmt", XenPCIPassthroughState, power_mgmt, false)` (`power_mgmt.patch:9`). During `xen_pt_realize()` -> `xen_pt_config_init()` -> `xen_pt_config_reg_init()` (`qemu-9.0.2/hw/xen/xen_pt_config_init.c:1934-1945,2078-2090`), `xen_pt_pm_ctrl_reg_init_off()` (`power_mgmt.patch:21-30`) returns `*data = XEN_PT_INVALID_REG` (discarded) and `xen_pt_pm_ctrl_reg_init_on()` (`power_mgmt.patch:32-41`) registers the `power_mgmt = 1` `PCI_PM_CTRL` table entry (`power_mgmt.patch:64-78`).
  3. An untrusted HVM guest issues a 1-byte or 2-byte PCI configuration write to `PM_CAP + PCI_PM_CTRL` (offset `+4`) -> Xen traps to stubdom QEMU -> `xen_pt_pci_write_config()` (`qemu-9.0.2/hw/xen/xen_pt.c:246-425`) -> `xen_pt_word_reg_write()` (`qemu-9.0.2/hw/xen/xen_pt_config_init.c:190-208`) -> `xen_host_pci_set_block()` (`hw/xen/xen_pt.c:421`) -> stubdom `xen-pcifront` -> dom0 `xen-pciback` `pm_ctrl_write()` -> Linux `pci_set_power_state()`.
  4. Concurrently or subsequently, guest MSI-X disable/unmap or VM teardown invokes Xen `msi_set_mask_bit()` (`xen/arch/x86/msi.c:315-386`) and `memory_decoded()` (`xen/arch/x86/msi.c:129-139`), which inspects only `PCI_COMMAND & PCI_COMMAND_MEMORY` before issuing physical MSI-X table MMIO writes.

- **What the attacker controls, vulnerable code, and what goes wrong:**
  The untrusted HVM guest controls the 16-bit value written to `PM_CAP + PCI_PM_CTRL`, including `PowerState` bits 1:0 (`PCI_PM_CTRL_STATE_MASK = 0x0003`: `D0`, `D1`, `D2`, `D3hot`) and `PME_Status` bit 15 (`0x8000`).

  Vulnerable code (`qubes-vmm-xen-stubdom-linux/qemu/patches/power_mgmt.patch:32-41,64-78`):
  ```c
  static int xen_pt_pm_ctrl_reg_init_on(XenPCIPassthroughState *s, XenPTRegInfo *reg,
                                uint32_t real_offset, uint32_t *data) {
      if (!s->power_mgmt) {
          *data = XEN_PT_INVALID_REG;
          return 0;
      }

      XEN_PT_LOG(&s->dev, "PCI power management control passthrough is on\n");
      return xen_pt_common_reg_init(s, reg, real_offset, data);
  }
  ```
  ```c
      /* PCI Power Management Control/Status reg (power_mgmt = 1)*/
      {
          .offset     = PCI_PM_CTRL,
          .size       = 2,
          .init_val   = 0x0008,
          .res_mask   = 0x00F0,
          .ro_mask    = 0x610C,
          .rw1c_mask  = 0x8000,
          .emu_mask   = 0x0108,
          .init       = xen_pt_pm_ctrl_reg_init_on,
          .u.w.read   = xen_pt_word_reg_read,
          .u.w.write  = xen_pt_word_reg_write,
      },
  ```

  Upstream QEMU deliberately sets `.emu_mask = 0x810B` (`power_mgmt = 0`) so `PowerState` (`0x0003`) and `PME_Status` (`0x8000`) are emulated (`throughable_mask = 0x1E00`, only `Data_Select` passes through) and `No_Soft_Reset = 1` (`0x0008`) is safe because hardware never changes power state. When `power_mgmt = 1`, `power_mgmt.patch` changes `.emu_mask` to `0x0108` (`throughable_mask = ~(0x0108 | 0x610C) & ~0x00F0 = 0x9E03`), forwarding `PowerState` (`0x0003`) directly to real hardware through generic `xen_pt_word_reg_write` with no custom write handler, no QEMU/Xen synchronization, and `No_Soft_Reset` still hardcoded to `1` (`init_val = 0x0008`, `emu_mask = 0x0108`). As confirmed in `ref/tracker/work/XL-055/LAB.md:114,159-160`, dom0 `xen-pciback` `pm_ctrl_write()` forwards `PMCSR` `D3hot`/`D0` writes via `pci_set_power_state()` even under `permissive=0`, without calling `pci_restore_state()`.

  This causes two concrete cross-boundary breakdowns:
  1. **Silent MSI-X masking bypass & PCIe Unsupported Request in `D3hot` (affects both `NoSoftRst+` and `NoSoftRst-` hardware):** When the HVM guest writes `PCI_PM_CTRL = 0x0003` (`D3hot`), the physical PCIe function stops decoding Memory Space accesses (PCIe Base Spec §5.3.1.4.1: functions in `D3hot` must not respond to Memory/I/O transactions and return Unsupported Request / drop writes), while hardware `PCI_COMMAND_MEMORY` remains `1`. Xen's `memory_decoded()` (`xen/arch/x86/msi.c:129-139`) checks only `pci_conf_read16(sbdf, PCI_COMMAND) & PCI_COMMAND_MEMORY` and does not inspect `PCI_PM_CTRL`. When the guest then disables/unmaps MSI-X or tears down the VM while the device is in `D3hot`, Xen `msi_set_mask_bit()` (`xen/arch/x86/msi.c:350-354`) sees `memory_decoded(pdev) == true`, executes `writel(1, entry->mask_base + PCI_MSIX_ENTRY_VECTOR_CTRL_OFFSET); readl(...);` (dropped by the `D3hot` device; UR readback `0xFFFFFFFF` is discarded), and skips the `host_maskall = 1` fallback (`msi.c:363-376`). On a `NoSoftRst+` device, returning to `D0` leaves the freed physical MSI-X vector unmasked in hardware (triggering VT-d IRTE faults or spurious interrupts when the vector/device is reused), and the Ring 0 MMIO access to a `D3hot` device can raise PCIe UR/AER faults in dom0.
  2. **Unprivileged HVM-triggered `D3hot -> D0` internal reset on `NoSoftRst-` hardware (under `permissive=0`, without stubdom compromise):** On physical PCIe hardware whose `PMCSR.No_Soft_Reset == 0`, transitioning `D3hot -> D0` performs an internal soft reset (`D0uninitialized`) that clears hardware `PCI_COMMAND` (including `PCI_COMMAND_MEMORY = 0`), resets physical BARs to `0`, and resets hardware MSI/MSI-X control/registers. Because `power_mgmt.patch:68,72` still hardcodes `No_Soft_Reset = 1` (`init_val = 0x0008, emu_mask = 0x0108`), neither guest drivers nor QEMU expect or restore this reset; worse, QEMU `xen_pt` emulates BARs (`XEN_PT_BAR_MEM_EMU_MASK = 0xFFFFFFF0`) and `PCI_COMMAND_MEMORY` (`emu_mask = 0x0743`), so QEMU's cached state becomes permanently desynchronized from physical hardware until dom0 rebinds/resets the device. Crucially, this hands an ordinary HVM guest (`permissive=0`, no stubdom compromise) a direct way to clear physical `PCI_COMMAND_MEMORY = 0` (`memory_decoded(pdev) == false`), unlocking Xen decode-OFF MSI-X bugs (`X44-0147R-04` unmasked freed vector / VT-d IRTE fault and `X44-0147R-06` release Xen `BUG()` crash on `PHYSDEVOP_restore_msi`) that otherwise require `permissive=1` + FLR or stubdom compromise.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - **Precondition 1 (opt-in on Qubes OS 4.3):** Dom0 feature `suspend-s0ix` must be enabled (`qvm-features dom0 suspend-s0ix 1`), which is NOT set by default out of the box (`qubes-core-admin/linux/aux-tools/startup-misc.sh:58-59`: `# at this point $suspend_mode may still be empty as we don't enable s0ix implicitly (yet)`), though it is the standard documented Qubes configuration for modern S0ix-only laptops. When `suspend-s0ix` is unset, `s->power_mgmt` defaults to `false` and `xen_pt_pm_ctrl_reg_init_off()` preserves upstream `emu_mask = 0x810B`.
  - **Precondition 2:** Target qube must be an HVM with a passed-through PCI device (`sys-net`, `sys-usb`, etc.; default in Qubes).
  - **Unverified assumptions in this source-only audit:**
    1. Physical PCIe hardware behavior (`D3hot` dropping MSI-X table MMIO writes and `NoSoftRst-` clearing `PCI_COMMAND`/BARs on `D3hot -> D0`) was verified against PCIe Base Spec §5.3.1.4.1 and Xen `msi.c` source, not yet run on bare-metal physical PCIe hardware (note `XL-055/LAB.md` observed QEMU's emulated `e1000e`/`igb` do not reset `PCI_COMMAND` on `D3hot -> D0` despite advertising `NoSoftRst-`).
    2. `xen-pciback` `pm_ctrl_write()` forwarding under `permissive=0` without `pci_restore_state()` was confirmed on Debian 13 Linux `6.12.122` in `XL-055/LAB.md`; Qubes dom0 `qubes-linux-kernel` source (`drivers/xen/xen-pciback/conf_space_capability.c`) was not inside `/srv/lanes/qubeswave/trees/r43/` and should be confirmed during verification to ensure no Qubes-specific `xen-pciback` patch restricts `D3hot -> D0` or restores state on `NoSoftRst-` devices.

- **Decisive observation for verification:**
  On a bare-metal Qubes OS 4.3 host with `qvm-features dom0 suspend-s0ix 1` and an HVM qube (`permissive=False`) assigned a physical MSI-X PCIe device:
  1. Confirm via dom0 `lspci -vv` / `setpci` that an HVM guest write to `PM_CAP + PCI_PM_CTRL` changes the physical device's `PMCSR` from `D0` (`00`) to `D3hot` (`03`) and back to `D0` (`00`), while inside the guest `PMCSR` reads back `NoSoftRst+` (`bit 3 = 1`) even if physical `lspci` shows `NoSoftRst-`.
  2. For a physical `NoSoftRst-` device: observe that after the HVM guest writes `D3hot` then `D0`, dom0 `setpci` reads physical `PCI_COMMAND` with `PCI_COMMAND_MEMORY` cleared (`0`) and physical BARs reset to `0`, while QEMU/guest still view `PCI_COMMAND_MEMORY = 1` and mapped BARs.
  3. For a physical `NoSoftRst+` device with an unmasked MSI-X vector: put the device into `D3hot` from the HVM guest, trigger MSI-X disable/unmap (`xc_physdev_unmap_pirq` via guest disabling MSI-X), observe `xl dmesg` logs zero `"cannot mask IRQ"` warnings (proving `host_maskall` stayed `0`), return the device to `D0` from the guest, and verify via dom0 MMIO read of the MSI-X table entry vector control register that `MASKBIT` remained `0` (unmasked) or that a hardware interrupt triggers a VT-d IRTE fault.

- **Duplicate check (`history.tsv` & `ref/tracker/`):**
  - **New.** `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/qubes-secpack/` contain 0 entries mentioning `power_mgmt`, `PCI_PM_CTRL`, or `xen_pt_pm_ctrl`.
  - In `/srv/lanes/qubeswave/ref/tracker/`:
    - `work/EXP-U71/covered-clean.md:141` audited only `0626-libxl_pci-Pass-power_mgmt-via-QMP.patch` (libxl QMP bool plumbing), not QEMU's `power_mgmt.patch`.
    - `work/XL-055/LAB.md` (`X44-0147R-04`, `X44-0147R-06`) tested `xen-pciback` `pm_ctrl_write()` directly from a PV64 `xen-pcifront` domain (stubdom) and checked stock upstream QEMU without covering Qubes' `power_mgmt.patch` opening `PMCSR` to an unprivileged HVM guest under `suspend-s0ix`.
    - `proofs/t6-live__stubdom-xen-pt-patch0005/` (`QubesOS/qubes-issues#11403`) covers Qubes Patch `0005` (`hw/xen/xen_pt.c` save-back bug), which is a separate defect (though Patch `0005` additionally clobbers `d->config` with host-merged `val` on 2-byte `PCI_PM_CTRL` writes).

- **`r44` comparison:**
  **Same vulnerable code in `r44`.** `/srv/lanes/qubeswave/trees/r44/qubes-vmm-xen-stubdom-linux/qemu/patches/power_mgmt.patch:15-78` (`<patch:qemu/hw/xen/xen_pt_config_init.c>`, applied to QEMU 11.1.3 via `r44` `qemu/patches/series`) is byte-for-byte identical to `r43`, and `r44` `qubes-core-admin/templates/libvirt/xen.xml:181-183` and `qubes/ext/pci.py:473-475` wire `suspend-s0ix` identically.

- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r44:qubes-vmm-xen-stubdom-linux/qemu/patches/power_mgmt.patch:<patch:qemu/hw/xen/xen_pt_config_init.c> -k 10` and `r43:... -k 10`:
    - Checked `power_mgmt.patch` (`<patch:qemu/hw/xen/xen_pt.c>`, `<patch:qemu/hw/xen/xen_pt.h>`): property/struct declarations only.
    - Checked `0005-hw-xen-xen_pt-Save-back-data-only-for-declared-regis.patch` (`<patch:hw/xen/xen_pt.c>`): known bug `#11403`, no `emu_mask` weakening.
    - Checked `0007-Conditionally-disable-MSI-X-cap.patch` (`<patch:hw/xen/xen_pt_config_init.c>`): dead `#ifdef CONFIG_STUBDOM` code (documented in `exp-u47-2026-12-14.md`).
    - Checked `0008-xen-round-pci-region-sizes.patch`, `0017-IGD-improve-legacy-vbios-handling.patch`, `0002-xen-fix-stubdom-PCI-addr.patch`, `0014-pc_piix-init-fw_cfg.patch`: none weaken `xen_pt` config-register `emu_mask`.
  - `qubesidx.py query --tree all -k 12 "PCI config space passthrough emu_mask write filtering power management reset"`:
    - Top hits were `r44` and `r43` `power_mgmt.patch` (`score 0.7250`), `0005` (`0.6721`), `0014` (`0.6641`), `0020` (`0.6577`), `linux/patches/pci_op-cleanup.patch` (`0.6416`, PV MSI-X error return code fix only), and `0007` (`0.6350`). No other Qubes stubdom patch weakens `xen_pt` `emu_mask` or opens hardware PM/reset registers to HVM guests.

- **Confidence:** `medium`
  - **Why:** The source-level mechanism in `power_mgmt.patch:64-78` (`emu_mask = 0x0108`, hardcoded `No_Soft_Reset = 1`, raw `xen_pt_word_reg_write` passthrough of `PCI_PM_CTRL_STATE_MASK`), the `dom0` `suspend-s0ix` wiring in `qubes-core-admin`, and Xen's `memory_decoded()` (`xen/arch/x86/msi.c:129-139`) omitting `PCI_PM_CTRL` checks are all directly verified in source. Confidence is `medium` rather than `high` because (1) `suspend-s0ix` is opt-in rather than enabled out of the box in Qubes OS 4.3, (2) Qubes' `qubes-linux-kernel` `xen-pciback` `pm_ctrl_write()` source was not inside `trees/r43` to confirm whether any Qubes kernel patch mitigates `NoSoftRst-` or `D3hot`, and (3) the bare-metal PCIe `D3hot` MMIO-drop / `NoSoftRst-` reset behavior has not yet been live-tested on physical hardware.

# Whole-Chunk Bug-Class Sweep Checklist — Chunk Q43-D-0036

Scope (`trees/r43`, `qubes-vmm-xen-stubdom-linux`, QEMU 9.0.2, 258 lines, 13 functions):
- `qubes-vmm-xen-stubdom-linux/qemu/patches/0019-pc-bios-ignore-prebuilt-binaries.patch:1-79`
- `qubes-vmm-xen-stubdom-linux/qemu/patches/0020-Add-stubdom-xengt-support.patch:1-91`
- `qubes-vmm-xen-stubdom-linux/qemu/patches/power_mgmt.patch:1-88`

All three patches are active in `qubes-vmm-xen-stubdom-linux/qemu/patches/series` (`r43` lines 16, 17, 21) and applied during `Makefile.stubdom:191-195` (`build/qemu/.patched`).

## a. C memory & integer safety
- **Checked:**
  - `0019-pc-bios-ignore-prebuilt-binaries.patch:11-79`: Meson build script (`pc-bios/meson.build`) only; no C code.
  - `0020-Add-stubdom-xengt-support.patch:15-27` (`hw/pci/pci.c`): `if (vga_interface_type == VGA_VGT && devfn == 0x10) continue;` inside `for (devfn = bus->devfn_min; devfn < ARRAY_SIZE(bus->devices); devfn += PCI_FUNC_MAX)`. `0x10` is strictly within `bus->devices[256]`; no integer truncation, signedness issue, or OOB access.
  - `0020-Add-stubdom-xengt-support.patch:30-40` (`include/sysemu/sysemu.h`) and `:68-91` (`system/vl.c`): `VGA_VGT` is appended before `VGA_TYPE_MAX`, so `vga_interfaces[VGA_TYPE_MAX]` grows accordingly and existing enum indices are unchanged. All `vga_interface_type` switches in `i386-softmmu` (`hw/pci/pci.c:1907`, `hw/isa/isa-bus.c:188`) handle `VGA_VGT` via `default: return NULL`. `printf("%s vga is %s\n", __func__, ti->opt_name)` at `0020-...:88` uses a constant format string and a static non-NULL string literal verified by `if (ti->opt_name && ...)` at `system/vl.c:1048`.
  - `power_mgmt.patch:3-14` (`hw/xen/xen_pt.c`), `:15-78` (`hw/xen/xen_pt_config_init.c`), `:79-88` (`hw/xen/xen_pt.h`): `bool power_mgmt` is zero-initialized and defaulted to `false`. `xen_pt_pm_ctrl_reg_init_off()` (`:21-30`) and `xen_pt_pm_ctrl_reg_init_on()` (`:32-41`) are mutually exclusive on `s->power_mgmt`; the inactive one writes `*data = XEN_PT_INVALID_REG` (`0xFFFFFFFF`) and returns `0`, which `xen_pt_config_reg_init()` (`hw/xen/xen_pt_config_init.c:1941-1945`) frees cleanly without double-registration or memory leak. The active one calls `xen_pt_common_reg_init()` (`*data = 0x0008`, within `uint16_t` `size_mask = 0xFFFF`). `XEN_PT_LOG` uses constant format strings.
- **Found:** Clean for C memory/integer safety inside the three patch hunks. (Separately, sibling Qubes Patch `0005-hw-xen-xen_pt-Save-back-data-only-for-declared-regis.patch` in `hw/xen/xen_pt.c` has the already-known `emul_mask` shift/save-back bug `QubesOS/qubes-issues#11403`, which overwrites `d->config` with host-merged `val` after 2-byte `PCI_PM_CTRL` writes.)

## b. Shared memory & double-fetch
- **Checked:**
  - All three patches (`0019:1-79`, `0020:1-91`, `power_mgmt.patch:1-88`): no vchan rings, Xen grant pages, X11 SHM, or XenStore shared-memory TOCTOU reads are introduced.
  - `power_mgmt.patch:51-78` (`hw/xen/xen_pt_config_init.c`): `xen_pt_pci_write_config()` reads `read_val` from hardware once via `xen_host_pci_get_block()` (`hw/xen/xen_pt.c:294`), computes `val` via `xen_pt_word_reg_write()` (`hw/xen/xen_pt_config_init.c:190-208`), and writes back via `xen_host_pci_set_block()` (`hw/xen/xen_pt.c:421`). No shared-memory double-fetch; state desynchronization across hardware `D3hot`/reset is tracked under class (f).
- **Found:** Clean for shared-memory / double-fetch.

## c. Path, filename & filesystem safety
- **Checked:**
  - `0019-pc-bios-ignore-prebuilt-binaries.patch:13-79`: static filename list in `pc-bios/meson.build` executed only at package build time; `Makefile.stubdom:188` deletes prebuilt `*.{rom,bin,dtb}` and `rootfs/gen:76-79` explicitly copies only rebuilt `qemu-system-i386`, `linuxboot_dma.bin`, `vgabios-cirrus.bin`, and `vgabios-stdvga.bin`.
  - `0020-Add-stubdom-xengt-support.patch:1-91` and `power_mgmt.patch:1-88`: no filesystem paths, symlinks, temp files, or file opens are added.
- **Found:** Clean.

## d. Protocol framing & escaping
- **Checked:**
  - `0020-Add-stubdom-xengt-support.patch:88` (`system/vl.c`): verified whether `printf("%s vga is %s\n", __func__, ti->opt_name)` could corrupt QMP JSON framing. In `rootfs/init:189-192`, QMP runs over dedicated `-chardev pipe,path=/tmp/qmp/qemu` and `-chardev socket,path=/tmp/qemu.qmp`, while QEMU stdout goes to stubdom Xen console (`hvc0`), so QMP framing is unaffected.
  - `power_mgmt.patch:9` (`hw/xen/xen_pt.c`): QOM boolean property `"power_mgmt"` is marshaled as a JSON boolean from dom0 `libxl` (`0628-libxl_pci-Pass-power_mgmt-via-QMP.patch`).
- **Found:** Clean.

## e. Command & option injection (Shell/C/Python)
- **Checked:**
  - `0020-Add-stubdom-xengt-support.patch:43-65` (`qemu-options.hx`) and `:68-91` (`system/vl.c`): `-vga` takes `HAS_ARG` from dom0-owned XenStore `$vm_path/image/dm-argv` (`rootfs/init:19`, expanded with `IFS=$'\n' set -f` at `rootfs/init:187-188`). `select_vgahw()` (`system/vl.c:1048-1074`) matches against static `vga_interfaces[].opt_name` strings and rejects unrecognized trailing options.
  - `0019-pc-bios-ignore-prebuilt-binaries.patch` and `power_mgmt.patch`: no shell execution, command formatting, or environment variable parsing.
- **Found:** Clean.

## f. Policy, authorization & state machine
- **Checked:**
  - `power_mgmt.patch:15-78` (`hw/xen/xen_pt_config_init.c`) and callers (`qubes-core-admin/templates/libvirt/xen.xml:179-181`, `qubes-core-admin/qubes/ext/pci.py:463-465`, `qubes-core-libvirt/0017-Add-powerManagementFiltering-for-PCI-PM-control.patch:82`, `qubes-vmm-xen/0628-libxl_pci-Pass-power_mgmt-via-QMP.patch`, `xen-4.19.6-qubes/xen/arch/x86/msi.c:129-148,338-378`):
    - Verified `power_mgmt = false` (default when `dom0` feature `suspend-s0ix` is unset) uses `xen_pt_pm_ctrl_reg_init_off()` with upstream `.emu_mask = 0x810B`, keeping `PowerState` (`0x0003`), `No_Soft_Reset` (`0x0008`), `PME_En` (`0x0100`), and `PME_Status` (`0x8000`) emulated.
    - Verified `PME_En` (`0x0100`) stays in `emu_mask` (`0x0108`) and `ro_mask` (`0x610C`) even when `power_mgmt = true`, and `PCI_PM_PMC` masks `PME_Support` (`0xF800`) to `0`.
    - **Defect found (`LEAD Q43-D-0036-01`):** When `dom0` has `suspend-s0ix` enabled (`power_mgmt = true`), `xen_pt_pm_ctrl_reg_init_on()` activates the `PCI_PM_CTRL` entry at `power_mgmt.patch:64-78` with `.emu_mask = 0x0108`, `.init_val = 0x0008`, and plain `.u.w.write = xen_pt_word_reg_write`. This gives an unprivileged HVM guest (`permissive=0`, without stubdomain compromise) direct pass-through write access (`throughable_mask = 0x9E03`) to hardware `PCI_PM_CTRL_STATE_MASK` (`0x0003`, `D0..D3hot`) and `PCI_PM_CTRL_PME_STATUS` (`0x8000`) with:
      1. no coordination with Xen's `memory_decoded()` (`xen/arch/x86/msi.c:129-139`), which checks only `PCI_COMMAND_MEMORY` and ignores `D3hot` (where PCIe devices stop decoding MMIO and drop `msi_set_mask_bit()` MMIO mask writes with PCIe UR without setting `host_maskall`);
      2. hardcoded `PCI_PM_CTRL_NO_SOFT_RESET = 1` (`init_val = 0x0008`, `emu_mask = 0x0108`) and no config-space restore/sync on `D3hot -> D0` internal reset for physical `NoSoftRst-` devices, allowing an unprivileged HVM guest under `permissive=0` to wipe physical `PCI_COMMAND` (including `PCI_COMMAND_MEMORY = 0`), BARs, and MSI/MSI-X registers behind QEMU and Xen's back (also unlocking Xen decode-OFF MSI-X bugs without `permissive=1` or stubdom compromise).
  - `0020-Add-stubdom-xengt-support.patch:15-27` (`hw/pci/pci.c`): slot `00:02.0` (`devfn == 0x10`) is skipped only during auto-allocation (`devfn < 0`) when dom0 passes `-vga xengt`; explicit `devfn = 0x10` still registers normally.
- **Found:** 1 lead (`LEAD Q43-D-0036-01`, `medium` confidence).

## g. Network & firewall
- **Checked:** All three patches (`0019`, `0020`, `power_mgmt.patch`) modify QEMU build/VGA/PCI-PM config code only; no `vif+`, nftables/iptables, routing, DNS, or proxy rules exist in this chunk.
- **Found:** Clean (not applicable).

## h. Error paths & resource exhaustion
- **Checked:**
  - `power_mgmt.patch:21-41`: returning `*data = XEN_PT_INVALID_REG` frees `reg_entry` in `xen_pt_config_reg_init()` (`hw/xen/xen_pt_config_init.c:1941-1945`). Host read failure (`:1961`) and value overflow (`:1991`) free `reg_entry`, and `xen_pt_config_init()` calls `xen_pt_config_delete(s)` (`:2087`). No FD/lock/memory leak in QEMU.
  - `power_mgmt.patch:64-78`: repeated guest `PMCSR` writes serialize through QEMU's ioreq and `xen-pcifront`/`xen-pciback` single `pci_op` per device (no unbounded allocation, though each `D3hot->D0` write incurs PCI PM delay in dom0 `xen-pciback` `op_work`).
  - `0020-Add-stubdom-xengt-support.patch:15-27`: if all non-`0x10` PCI slots are exhausted during auto-allocation, `do_pci_register_device()` sets `errp` and returns `NULL` cleanly (`hw/pci/pci.c:1167-1169`).
- **Found:** Clean.

## i. Historical QSB & duplicate check
- **Checked:**
  - `/srv/lanes/qubeswave/history.tsv`: 0 matches for `power_mgmt`, `PCI_PM_CTRL`, `xengt`, or `pc-bios`; checked all `stubdom` (22), `xen_pt` (2), `qemu` (11), and `pci` (39) rows.
  - `/srv/lanes/qubeswave/ref/qubes-secpack/`: 0 QSBs cover `power_mgmt.patch`, `PCI_PM_CTRL`, or `xengt`.
  - `/srv/lanes/qubeswave/ref/tracker/`:
    - `work/EXP-U71/covered-clean.md:141` reviewed `0626-libxl_pci-Pass-power_mgmt-via-QMP.patch` (libxl QMP parameter pass-through only), not QEMU's `power_mgmt.patch`.
    - `work/XL-055/LAB.md` (`X44-0147R-04`, `X44-0147R-06`) confirmed live that dom0 `xen-pciback` `pm_ctrl_write()` forwards `PMCSR D3hot -> D0` via `pci_set_power_state()` without `pci_restore_state()` under `permissive=0`, but only tested PV64 `xen-pcifront` (stubdomain) and stock upstream QEMU (not Qubes' `power_mgmt.patch`).
    - `proofs/t6-live__stubdom-xen-pt-patch0005/` (`QubesOS/qubes-issues#11403`) covers Patch `0005` (`hw/xen/xen_pt.c` save-back bug), distinct from `power_mgmt.patch`.
    - `advisories/02-outside-threat-model-worth-fixing/30-...`, `38-...`, `46-...`, and `docs/audits/exp-u47-2026-12-14.md` cover LSI/IDE/rtl8139/xHCI/Patch 0005/Patch 0007/Patch 0017, not `power_mgmt.patch`.
  - `r44` comparison: `trees/r44/qubes-vmm-xen-stubdom-linux/qemu/patches/power_mgmt.patch:15-78` is byte-for-byte identical to `r43`. `0020-Add-stubdom-xengt-support.patch` was dropped in `r44`. `0019-pc-bios-ignore-prebuilt-binaries.patch` was updated in `r44` for QEMU 11.1.3 blobs.
- **Found:** `LEAD Q43-D-0036-01` is new (no prior QSB, advisory, or issue covers `power_mgmt.patch`'s uncoordinated `PCI_PM_CTRL` passthrough and hardcoded `No_Soft_Reset = 1`).

# Bug-Class Sweep Checklist — Chunk Q44-G-0084

Scope: 10 QEMU/SeaBIOS patch files in `r44/qubes-vmm-xen-stubdom-linux/qemu/patches/` (626 lines, 27 chunk entries; all 10 are listed in `qemu/patches/series` and applied to `qemu-11.1.3` by `Makefile.stubdom`).

## a. C memory & integer safety
- `0012-Register-ich6-ich9-soundhw.patch:24-38,63`: Checked `intel_ich9_and_codec_init()` (`g_autoptr(QDict)`, `qdev_device_add_from_qdict(..., &error_fatal)`, `qdev_realize_and_unref(..., &error_fatal)`, `object_unref(intel_hda)`) and static array expansion `audio_models[9]` -> `audio_models[11]` matching the 2 added static model registrations. Clean.
- `0013-pc_piix-suppress-vmdesc.patch:28`: Single boolean assignment `machine->suppress_vmdesc = true;`. Clean.
- `0014-pc_piix-init-fw_cfg.patch:36-45`: Calls `fw_cfg_init_io_dma(FW_CFG_IO_BASE, &address_space_memory)` and `rom_set_fw(fw_cfg)` with fixed constants; upstream `fw_cfg_init_io_dma` uses `&error_fatal` and never returns NULL. Clean.
- `0016-IGD-fix-undefined-behaviour.patch:61-70` (**LEAD Q44-G-0084-01**): On `!fread(ptr, 1, st.st_size, fp)`, calls `memory_region_unref(&dev->rom)` (line 67) instead of `object_unparent(OBJECT(&dev->rom))`. In QEMU `system/memory.c`, `memory_region_unref(mr)` calls `object_unref(mr->owner)`, which drops an unbalanced reference on `OBJECT(dev)` (`&s->dev`, `XenPCIPassthroughState`) without unparenting `&dev->rom` or freeing its `RAMBlock`. Also `!fread(...)` does not catch partial non-zero reads `< st.st_size`.
- `0017-IGD-improve-legacy-vbios-handling.patch:73-110,120-127` (**LEAD Q44-G-0084-02**):
  - `bios_size = 32 << XC_PAGE_SHIFT` (line 79, `0x20000` = 128 KiB) and `vbios_addr = 0xc0000` (line 80): no integer overflow.
  - `memory_region_init_ram(&s->dev.rom, OBJECT(&s->dev), "legacy_vbios.rom", bios_size, &error_abort)` (lines 96-97): re-initializes `&s->dev.rom` in place after `0016` failed to unparent it, leaking the first `RAMBlock`, corrupting the first QOM child property on `OBJECT(&s->dev)`, and adding a second QOM child property pointing to the same embedded `&s->dev.rom` (double-finalization / UAF on unrealize/detach).
  - `mmap(NULL, bios_size, PROT_READ, MAP_ANONYMOUS | MAP_PRIVATE, fd, vbios_addr)` (lines 87-88): `MAP_ANONYMOUS` ignores `fd` (`/dev/mem`) and `vbios_addr`, copying 128 KiB of zero bytes instead of host VBIOS.
  - `0017` `hw/xen/xen_pt.c:52` and `hw/xen/xen_pt_load_rom.c:146`: boolean guard `!(is_igd_vga_passthrough(d))` and symbolic constant `PCI_BASE_ADDRESS_SPACE_MEMORY` (`0x0`). Clean.
- `0018-IGD-move-enabling-opregion-access-to-libxl.patch:21-38`: Removes stubdom `xc_domain_iomem_permission()` call; preserves existing `igd_guest_opregion` mask/shift logic and `xc_domain_memory_mapping()` error handling. Clean.
- `0021-hw-xen-consider-PCI_CLASS_DISPLAY_OTHER-for-IGD-too.patch:28-31`: Unsigned `uint32_t` shift `dev->class_code >> 0x8` compared with `PCI_CLASS_DISPLAY_VGA` (`0x0300`) and `PCI_CLASS_DISPLAY_OTHER` (`0x0380`). Clean.
- `power_mgmt.patch:9,21-76,85`: Checked `PCI_PM_CTRL` 16-bit masks (`init_val=0x0008`, `res_mask=0x00F0`, `ro_mask=0x610C`, `rw1c_mask=0x8000`, `emu_mask=0x810B` off / `0x0108` on) and mutual-exclusion `XEN_PT_INVALID_REG` init functions (`xen_pt_pm_ctrl_reg_init_off`/`on`). No integer truncation, overflow, or invalid register duplication. Clean.
- `0019-pc-bios-ignore-prebuilt-binaries.patch` and `seabios-python3.patch`: Build-time only (Meson/Makefile); no C memory operations. Clean.

## b. Shared memory & double-fetch
- `0014-pc_piix-init-fw_cfg.patch:41`: Enables `fw_cfg` DMA on `&address_space_memory`; guest DMA descriptor is fetched once into local `FWCfgDmaAccess` in upstream `hw/nvram/fw_cfg.c` before validation. No patch-introduced double-fetch. Clean.
- `0017-IGD-improve-legacy-vbios-handling.patch:87-105`: Maps anonymous memory (buggy due to `MAP_ANONYMOUS`), `memcpy`s into `s->dev.rom` RAM, `munmap`s, then writes to guest GPA `0xc0000` via `physical_memory_write`. No guest-controlled shared-memory TOCTOU at realize time.
- `0018-IGD-move-enabling-opregion-access-to-libxl.patch:21-38`: Maps host OpRegion pages into guest P2M via Xen hypercall `xc_domain_memory_mapping`; no double-fetch in QEMU. Clean.
- Other patches (`0012`, `0013`, `0019`, `0021`, `power_mgmt.patch`, `seabios-python3.patch`): No shared-memory ring or grant-page double-fetch code. Clean.

## c. Path, filename & filesystem safety
- `0016-IGD-fix-undefined-behaviour.patch:44-56`: Uses `rom_file` (constructed in upstream `xen_pt_load_rom.c` from host PCI BDF `snprintf("/sys/bus/pci/devices/%04x:%02x:%02x.%x/rom", ...)`); patch only changes `error_report` to `warn_report`. No guest-controlled path. Clean.
- `0017-IGD-improve-legacy-vbios-handling.patch:82`: Hardcoded `open("/dev/mem", O_RDONLY)`. Note stubdom kernel config `linux/config/40-mem` has `CONFIG_DEVMEM=y` and `CONFIG_STRICT_DEVMEM=y` (under `STRICT_DEVMEM`, `0xc0000` is below 1 MiB so allowed if `MAP_ANONYMOUS` were removed, relying on dom0 libxl `1017-Fix-IGD-passthrough-with-linux-stubdomain.patch` mapping host `0xc0000` into the stubdom). Because `MAP_ANONYMOUS` is set, `/dev/mem` is opened and closed unused.
- `0019-pc-bios-ignore-prebuilt-binaries.patch:13-79` and `seabios-python3.patch:3-13`: Build-time file lists and Makefile variables only; no runtime filesystem operations. Clean.

## d. Protocol framing & escaping
- `0013-pc_piix-suppress-vmdesc.patch:28`: Suppresses optional `QEMU_VM_VMDESCRIPTION` JSON section at end of outgoing migration stream; does not affect incoming migration parsing or framing validation. Clean.
- `power_mgmt.patch:9`: Standard QEMU boolean QOM property `power_mgmt` parsed via QMP (`libxl__qmp_param_add_bool` in `0626-libxl_pci-Pass-power_mgmt-via-QMP.patch`). Clean.
- No Assuan, XML, desktop-file, X11, regex, or string-escaping code in this chunk. Clean.

## e. Command & option injection (Shell/C/Python)
- `0012-Register-ich6-ich9-soundhw.patch:30-35`: Hardcoded literals `"ich9-intel-hda"` and `"hda-duplex"`; `audiodev` comes from dom0/stubdom `rootfs/init` (`-audiodev pa,id=qemupa,...`). Checked `qubes/ext/windows.py:57` (guest `features-request` can only trigger hardcoded `"ich6"` default). Clean.
- `seabios-python3.patch:10`: Build-time Makefile variable `PYTHON=python3`; no shell command injection or runtime execution. Clean.
- No `system()`, `popen()`, `shell=True`, `eval`, or shell scripts in this chunk. Clean.

## f. Policy, authorization & state machine
- `0017-IGD-improve-legacy-vbios-handling.patch:52`: `!(is_igd_vga_passthrough(d))` skips direct host expansion ROM BAR mapping for IGD passthrough, preventing a guest from writing/tampering with host physical VBIOS ROM BAR. Clean.
- `0018-IGD-move-enabling-opregion-access-to-libxl.patch:21-38`: Removes `xc_domain_iomem_permission()` from unprivileged stubdom QEMU; IOMEM permissions remain strictly enforced by Xen based on dom0 libxl grants (`1017-Fix-IGD-passthrough-with-linux-stubdomain.patch`). Clean.
- `0021-hw-xen-consider-PCI_CLASS_DISPLAY_OTHER-for-IGD-too.patch:28-31`: Adds `PCI_CLASS_DISPLAY_OTHER` to `is_igd_vga_passthrough()`, gated by `xen_igd_gfx_pt_enabled()`. Cross-checked against libxl `0629-libxl-do-not-consider-IGD-VF-a-VGA-passthru.patch` (SR-IOV IGD VFs do not enable `gfx_passthru`, so `is_igd_vga_passthrough()` remains false for VFs). Clean.
- `power_mgmt.patch:21-76`: Default `power_mgmt=false` keeps `PCI_PM_CTRL` `PowerState` and `PME_Status` emulated (`emu_mask=0x810B`). Opt-in `power_mgmt=true` (only when dom0 has `suspend-s0ix` feature, `templates/libvirt/xen.xml:181-182` and `qubes/ext/pci.py:473-475`) sets `emu_mask=0x0108`, keeping `PME_En` (bit 8) and `No_Soft_Reset` (bit 3) emulated and read-only (`ro_mask=0x610C`), `res_mask=0x00F0`, `rw1c_mask=0x8000`. Hardware transitions pass through dom0 `xen-pciback` `pm_ctrl_write()` and affect only the qube's own assigned PCI device. Clean.

## g. Network & firewall
- Not applicable to chunk `Q44-G-0084`: none of the 10 patches touch network interfaces, routing, `nftables`, `iptables`, DNS, `qubesagent/firewall.py`, or `vif+` bridging. Checked `0019-pc-bios-ignore-prebuilt-binaries.patch` (removes prebuilt PXE/EFI NIC option ROMs from build, reducing attack surface). Clean.

## h. Error paths & resource exhaustion
- `0016-IGD-fix-undefined-behaviour.patch:61-70` (**LEAD Q44-G-0084-01**): Error path on `!fread(...)` executes `memory_region_unref(&dev->rom)`, dropping a reference on the owning `PCIDevice` (`&s->dev`) instead of unparenting `&dev->rom`, leaking `&dev->rom`'s `RAMBlock` and corrupting the device refcount.
- `0017-IGD-improve-legacy-vbios-handling.patch:82-104` (**LEAD Q44-G-0084-02**):
  - `open()` failure returns via `error_setg` without leaking `fd`.
  - `mmap()` failure happens after `close(fd)`, returning via `error_setg` without leaking `fd` (though `s->dev` already has the unbalanced refcount from `0016`).
  - Success path re-initializes `&s->dev.rom` in place via `memory_region_init_ram`, leaking the first `RAMBlock` allocated by `0016` and creating a duplicate QOM child property that causes double-finalization on detach/unrealize.
- `0012-Register-ich6-ich9-soundhw.patch:26-38`: Uses `g_autoptr(QDict)` and `&error_fatal` on realize failure; no leak. Clean.
- `power_mgmt.patch:21-41`: Returns `*data = XEN_PT_INVALID_REG; return 0;` for the inactive `PCI_PM_CTRL` entry, which upstream `xen_pt_config_reg_init()` frees immediately with `g_free(reg_entry)`. Clean.

## i. Historical QSB & duplicate check
- Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` for `qubes-vmm-xen-stubdom-linux`, all 10 patch filenames, `xen_pt_load_rom`, `xen_pt_graphics`, `xen_pt_direct_vbios_copy`, `memory_region_unref`, `QSTUB-08`, `power_mgmt`, `fw_cfg`, `soundhw`, `vmdesc`, and `seabios`.
- **QSBs:** No historical QSB covers these 10 patches (the only stubdom-related QSB in `history.tsv` is `QSB-105`, about KDE window decorations for stubdomain windows).
- **Prior advisories & tracker records:**
  - `0016` (`memory_region_unref(&dev->rom)`) and `0017` (`MAP_ANONYMOUS` on `/dev/mem` + re-init of `dev->rom`) are already recorded in `/srv/lanes/qubeswave/ref/tracker/audit/phase2/stubdom-virt.md` (F6), `/srv/lanes/qubeswave/ref/tracker/advisories/02-outside-threat-model-worth-fixing/10-LOW-dom0-libvirt-kernel-stubdom-stability.md:115` ("Not patched: `qemu/patches/0016`, `0017`"), and `/srv/lanes/qubeswave/ref/tracker/advisories/02-outside-threat-model-worth-fixing/30-MEDIUM-UPSTREAM-qemu-lsi-unplug-uaf-xen-pt-and-qubes-gui-stubdom.md:44,59,132` (`QSTUB-08`), and remain **unpatched** in both `r44` and `r43`.
  - Upstream QEMU `hw/xen/xen_pt_graphics.c` `rom->pcioffset` truncation (`QSTUB-08` / `ADV:38`) is outside the patched hunks of `0017` (in unpatched upstream QEMU code).
  - `0012`, `0013`, `0014`, `0018`, `0019`, `0021`, `power_mgmt.patch`, `seabios-python3.patch`: checked in `ref/tracker/work/EXP-U16/covered-clean.md` as clean; independently re-verified here against `r44` (`qemu-11.1.3`) and `r43` diffs (`0012`, `0014`, `0017`, `0019`, `power_mgmt.patch` were rebased/updated for QEMU 11.1.3 in `r44`; no regressions introduced by the `r44` rebase).

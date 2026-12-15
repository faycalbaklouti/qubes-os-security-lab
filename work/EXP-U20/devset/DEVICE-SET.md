# Device set of the QEMU in a Qubes OS 4.3.2 HVM stubdomain

Every HVM qube's emulated hardware comes from QEMU running in that qube's Linux stubdomain
(`<qube>-dm`). This page lists exactly which QEMU devices a guest gets, and which of them a
compromised guest can still reach after boot.

## Where this comes from

Recorded live on `perf3bm`, a bare-metal Qubes OS 4.3.2 host (KSM off), on 2026-12-13 between
00:01 and 00:03 UTC (dom0 boot_id `ef0697c8-6fe4-404b-a5cb-a2e10a927de9`), with throwaway qubes
`e2e-exp-u20-*` that were removed afterwards. Installed versions (`live-perf3bm/live-devset.log`):

| Package | Version |
|---|---|
| `xen` | 4.19.6-7.fc41 |
| `xen-hvm-stubdom-linux` and `-full` | 4.3.4-1.fc41 (QEMU 9.0.2, `qubes-vmm-xen-stubdom-linux` `release4.3` `45b6b86`) |
| `qubes-core-dom0` | 4.3.53-1.fc41 |
| `libvirt-daemon-driver-libxl` | 10.5.0-3.fc41 |

Per variant, `live-perf3bm/<variant>/` holds three independent views of the same device model:

- `dm-argv.txt`: the argument list libxl writes to xenstore (`/vm/<uuid>/image/dm-argv`), read
  in the same order as the stubdom init script reads it.
- `stubdom-qemu-cmdline.txt`: the `qemu` command line the stubdom init echoed (`set -x`) into
  `/var/log/xen/console/guest-<qube>-dm.log`.
- `hmp-info_qtree.txt`, `hmp-info_mtree_-f.txt`, `hmp-info_pci.txt`: QEMU's own device tree, memory
  map and PCI list, read from the running stubdom with `xl qemu-monitor-command <domid> "info ..."`.
  `info version` reports `9.0.2`.

The script that produced them is `live-perf3bm/live-devset.sh` (`live-devset.run1-failed.log` is a
first attempt that created nothing because of a wrong `qvm-create` option).

| Variant | Qube | What it represents |
|---|---|---|
| `v1-hvm-default` | StandaloneVM, `virt_mode=hvm`, `kernel=''`, with a netvm | A Windows or other-OS HVM with default settings |
| `v2-hvm-full-audio-qrexec` | v1 + `audio-model=ich6` + `stubdom-qrexec=1` | Opt-in audio and the "full" stubdomain |
| `v3-hvm-cdrom` | v1 started with `qvm-start --cdrom` | Installing an OS from an ISO |
| `v4-appvm-hvm-kernel` | AppVM on `fedora-44-xfce`, `virt_mode=hvm`, dom0-provided kernel | The default `sys-net` / `sys-usb` setup |
| `v5-hvm-cirrus` | v1 + `video-model=cirrus` | Opt-in Cirrus graphics |

## The devices

| QEMU device (as in `info qtree`) | How it gets there | Which HVMs | Reachable by a compromised guest after boot? |
|---|---|---|---|
| `i440FX`, `PIIX3` (incl. reset control at port 0xcf9), `piix3-ide` controller, `PIIX4_PM` + SMBus + 8 `smbus-eeprom`, `isa-fdc` (no drives), 2x `i8257`, `i8042` + `ps2-kbd` + `ps2-mouse`, `port92` | the `xenfv` machine itself (`-machine xenfv,suppress-vmdesc=on`, `-nodefaults`) | all | yes |
| `fw_cfg_io`: control/data ports 0x510-0x511 on every HVM; the DMA interface (0x514-0x51b) only on HVMs that boot the dom0-provided kernel | HVMs without a dom0 kernel: Qubes patch `0014-pc_piix-init-fw_cfg` (`fw_cfg_init_io`, no DMA, v1 `hmp-info_mtree_-f.txt`). HVMs with the dom0 kernel: upstream `xen_load_linux()`, which adds `fwcfg.dma` (v4 `hmp-info_mtree_-f.txt`) | all | yes (DMA interface: default `sys-net`/`sys-usb` and other kernel-booted HVMs) |
| `xen-platform` | `xenfv` | all | yes (the PV unplug and log ports) |
| `mc146818rtc`, `hpet`, `ioapic` | `xenfv` | all | no: Xen emulates the RTC, HPET, IOAPIC, PIT and PIC in the hypervisor, so these ports never reach QEMU |
| `VGA` (std VGA + Bochs VBE + QEMU extended registers + EDID), 16 MiB | `-device VGA,vgamem_mb=16` (`video-model` default `vga`) | all (v1-v4) | yes, never unplugged |
| `cirrus-vga`, 8 MiB | `-device cirrus-vga,vgamem_mb=8` | only with `video-model=cirrus` (v5) | yes |
| `usb-ehci` + `usb-tablet` | `-device usb-ehci,id=ehci -device usb-tablet,bus=ehci.0` (Qubes libxl patch `1006`) | all | yes, never unplugged |
| `rtl8139` + tap netdev | libxl's default NIC model for each vif | HVMs with a netvm (v1-v5) | StandaloneVM HVMs: yes. PV-aware guests (dom0-provided kernel, Windows PV drivers) unplug it at boot (absent from the v4 qtree) |
| `ide-hd` on `piix3-ide` | `-drive file=/dev/xvd[a-c],if=ide,index=0..2` | all | StandaloneVM HVMs: yes. Unplugged at boot by PV-aware guests (absent from the v4 qtree; the `piix3-ide` controller itself stays) |
| `ide-cd` (read-only) | `qvm-start --cdrom` (`-device ide-cd,...,bus=ide.1,unit=1`) | opt-in per start (v3) | yes (CD-ROMs are not unplugged) |
| `lsi53c895a` + `scsi-hd` (read-only `xvdd`) | Qubes libxl patch `1008` emulates read-only disks as SCSI | HVMs that boot the dom0-provided kernel (v4, i.e. default `sys-net` / `sys-usb`) | no in the default setup: the dom0-provided kernel unplugs them at the start of boot, before any guest code runs (present in v4 `dm-argv`, absent from the v4 qtree) |
| `intel-hda` + `hda-duplex` | `audio-model=ich6` (`-device intel-hda -device hda-duplex`, audiodev added by the stubdom init) | opt-in (v2) | yes |
| `nec-usb-xhci` (and `usb-host` for each `qvm-usb` device) | added by the "full" stubdom init (`-device nec-usb-xhci,id=xhci`) | opt-in: `audio-model` or `stubdom-qrexec` (v2) | yes |

Notes:
- `xen_pt` (PCI passthrough, e.g. the NIC of `sys-net`) is also part of the device model for
  qubes with PCI devices, but it cannot run without real Xen and real hardware and is covered by
  `qubes-issues#11403` and lane EXP-U16. It was not fuzzed here.
- Disks and NICs that a guest unplugs are destroyed in QEMU (`object_unparent`) and cannot come
  back while the stubdomain runs; a guest reboot destroys the whole domain (`on_reboot=destroy`).

## Mapping to the fuzz targets

| Fuzz target (`../campaign/scripts/targets.sh`) | Devices |
|---|---|
| `vga-std` | `VGA,vgamem_mb=16`, with display refreshes (see SUMMARY.md, "Harness") |
| `ehci-tablet` | `usb-ehci` + `usb-tablet` |
| `pc-misc` | `isa-fdc`, `i8257`, `i8042`, fw_cfg control/data ports (wave 1) plus the fw_cfg DMA interface (waves 2-3), `port92`, `PIIX4_PM` (ACPI + SMBus), PIIX3 reset control, `piix3-ide` controller |
| `rtl8139` | `rtl8139` |
| `ide-hd` | `piix3-ide` + 3x `ide-hd` |
| `ide-cd` | `piix3-ide` + `ide-hd` + read-only `ide-cd` |
| `lsi-scsi` | `lsi53c895a` + read-only `scsi-hd` |
| `intel-hda` | `intel-hda` + `hda-duplex` (stubdom audiodev timing options) |
| `xhci` | `nec-usb-xhci` + `usb-tablet` + `usb-storage` (stand-ins for `usb-host`) |
| `cirrus` | `cirrus-vga,vgamem_mb=8`, with display refreshes |

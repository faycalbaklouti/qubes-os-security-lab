# EXP-U47 generic-fuzz targets. ide-hd, ide-cd and default-all are EXP-U20's
# targets unchanged (campaign/scripts/targets.sh); the others are new.
# ENVS holds per-target harness switches (see expu47_harness.py), FLAGS extra
# libFuzzer flags.
declare -A ARGS OBJS ENVS FLAGS
U=${EXPU47_ROOT:-/srv/e2e/u47}
NULLD='file=null-co://,file.read-zeroes=on,if=none,format=raw'
IDE3="-drive $NULLD,id=d0 -device ide-hd,drive=d0,bus=ide.0,unit=0 -drive $NULLD,id=d1 -device ide-hd,drive=d1,bus=ide.0,unit=1 -drive $NULLD,id=d2 -device ide-hd,drive=d2,bus=ide.1,unit=0"

ARGS[ide-hd]="-machine pc -nodefaults $IDE3"
OBJS[ide-hd]="*ide* *bmdma*"
ENVS[ide-hd]="EXPU47_WATCHDOG=60"

ARGS[ide-cd]="-machine pc -nodefaults -drive $NULLD,id=d0 -device ide-hd,drive=d0,bus=ide.0,unit=0 -drive $NULLD,readonly=on,id=cd0 -device ide-cd,drive=cd0,bus=ide.1,unit=1"
OBJS[ide-cd]="*ide* *bmdma*"
ENVS[ide-cd]="EXPU47_WATCHDOG=60"

ARGS[default-all]="-machine pc,vmport=off -nodefaults -device VGA,vgamem_mb=16 -device usb-ehci,id=ehci -device usb-tablet,bus=ehci.0 -device rtl8139,netdev=net0 -netdev user,id=net0 $IDE3"
OBJS[default-all]="VGA vga* bochs* qemu* edid usb-ehci *ehci* capabilities operational ports usb-tablet rtl8139 *ide* *bmdma* isa-fdc fdc* i8257 dma-* i8042 i8042-* fwcfg fwcfg.dma port92 PIIX4_PM piix4* pm-* acpi-* smbus* piix-reset-control"
ENVS[default-all]="EXPU20_GFX_UPDATE=1 EXPU47_WATCHDOG=60"

# xen-platform with every device class its unplug port removes (StandaloneVM
# HVM set plus the opt-in CD-ROM and the read-only SCSI disk).
ARGS[xenplat]="-machine pc -nodefaults -device xen-platform $IDE3 -drive $NULLD,readonly=on,id=cd0 -device ide-cd,drive=cd0,bus=ide.1,unit=1 -device rtl8139,netdev=net0 -netdev user,id=net0 -device lsi53c895a -drive $NULLD,readonly=on,id=s0 -device scsi-hd,drive=s0,scsi-id=3"
OBJS[xenplat]="xen-platform xen-fixed xen-pci xen-mmio *ide* *bmdma* rtl8139 lsi53c895a *lsi*"
ENVS[xenplat]="EXPU47_XEN_PLATFORM=1 EXPU47_FORK=1"

# QSTUB-02: lsi53c895a SCRIPTS with both unplug paths (xen-platform port 0x10,
# ACPI PCI hotplug eject at 0xae08) in the I/O set.
ARGS[lsi-unplug]="-machine pc -nodefaults -device xen-platform -device lsi53c895a -drive $NULLD,readonly=on,id=s0 -device scsi-hd,drive=s0,scsi-id=3"
OBJS[lsi-unplug]="lsi53c895a *lsi* xen-fixed* acpi-pci-hotplug*"
ENVS[lsi-unplug]="EXPU47_XEN_PLATFORM=1 EXPU47_FORK=1"
FLAGS[lsi-unplug]="-use_value_profile=1"

# xen-pci-passthrough over a fake host device captured from perf3bm.
ARGS[xenpt-xhci]="-machine pc -nodefaults -device xen-pci-passthrough,hostaddr=0000:00:14.0"
OBJS[xenpt-xhci]="xen-pci-passthrough"
ENVS[xenpt-xhci]="EXPU47_FORK=1 EXPU47_FAKE_SYSFS=$U/fakedev/xhci"

ARGS[xenpt-x550]="-machine pc -nodefaults -device xen-pci-passthrough,hostaddr=0000:03:00.0"
OBJS[xenpt-x550]="xen-pci-passthrough"
ENVS[xenpt-x550]="EXPU47_FORK=1 EXPU47_FAKE_SYSFS=$U/fakedev/x550"

ARGS[xenpt-x550-perm]="-machine pc -nodefaults -device xen-pci-passthrough,hostaddr=0000:03:00.0,permissive=on,power_mgmt=on"
OBJS[xenpt-x550-perm]="xen-pci-passthrough"
ENVS[xenpt-x550-perm]="EXPU47_FORK=1 EXPU47_FAKE_SYSFS=$U/fakedev/x550"

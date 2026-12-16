# qemu-fuzz generic-fuzz targets that mirror the device set a Qubes OS 4.3.2 HVM gets from
# its Linux stubdomain (recorded live on baremetal-host-1, see devset/). xenfv needs Xen, so the
# targets use the same i440FX/PIIX3 "pc" machine that xenfv is built on.
# Devices that Xen emulates itself (RTC, HPET, PIT, PIC, IOAPIC, LAPIC, PM timer) are not
# fuzz objects: their ports never reach QEMU in a Xen HVM.
declare -A ARGS OBJS GFX

NULLD='file=null-co://,file.read-zeroes=on,if=none,format=raw'

ARGS[rtl8139]="-machine pc -nodefaults -device rtl8139,netdev=net0 -netdev user,id=net0"
OBJS[rtl8139]="rtl8139"

ARGS[ide-hd]="-machine pc -nodefaults -drive $NULLD,id=d0 -device ide-hd,drive=d0,bus=ide.0,unit=0 -drive $NULLD,id=d1 -device ide-hd,drive=d1,bus=ide.0,unit=1 -drive $NULLD,id=d2 -device ide-hd,drive=d2,bus=ide.1,unit=0"
OBJS[ide-hd]="*ide* *bmdma*"

ARGS[vga-std]="-machine pc -nodefaults -device VGA,vgamem_mb=16"
OBJS[vga-std]="VGA vga* bochs* qemu* edid"
GFX[vga-std]=1

ARGS[ehci-tablet]="-machine pc -nodefaults -device usb-ehci,id=ehci -device usb-tablet,bus=ehci.0"
OBJS[ehci-tablet]="usb-ehci *ehci* capabilities operational ports usb-tablet"

ARGS[pc-misc]="-machine pc,vmport=off -nodefaults"
OBJS[pc-misc]="isa-fdc fdc* i8257 dma-* i8042 i8042-* fwcfg fwcfg.dma port92 PIIX4_PM piix4* pm-* acpi-* smbus* piix-reset-control piix3-ide"

ARGS[intel-hda]="-machine pc -nodefaults -audiodev none,id=snd0,timer-period=1000,out.buffer-length=8000 -device intel-hda -device hda-duplex,audiodev=snd0"
OBJS[intel-hda]="intel-hda hda* intel-hda*"

ARGS[xhci]="-machine pc -nodefaults -device nec-usb-xhci,id=xhci -device usb-tablet,bus=xhci.0 -drive $NULLD,id=u0 -device usb-storage,drive=u0,bus=xhci.0"
OBJS[xhci]="nec-usb-xhci *xhci* usb-*"

ARGS[cirrus]="-machine pc -nodefaults -device cirrus-vga,vgamem_mb=8"
OBJS[cirrus]="cirrus-vga cirrus* vga*"
GFX[cirrus]=1

ARGS[ide-cd]="-machine pc -nodefaults -drive $NULLD,id=d0 -device ide-hd,drive=d0,bus=ide.0,unit=0 -drive $NULLD,readonly=on,id=cd0 -device ide-cd,drive=cd0,bus=ide.1,unit=1"
OBJS[ide-cd]="*ide* *bmdma*"

ARGS[lsi-scsi]="-machine pc -nodefaults -device lsi53c895a -drive $NULLD,readonly=on,id=s0 -device scsi-hd,drive=s0,scsi-id=3"
OBJS[lsi-scsi]="lsi53c895a *lsi*"

ARGS[default-all]="-machine pc,vmport=off -nodefaults -device VGA,vgamem_mb=16 -device usb-ehci,id=ehci -device usb-tablet,bus=ehci.0 -device rtl8139,netdev=net0 -netdev user,id=net0 -drive $NULLD,id=d0 -device ide-hd,drive=d0,bus=ide.0,unit=0 -drive $NULLD,id=d1 -device ide-hd,drive=d1,bus=ide.0,unit=1 -drive $NULLD,id=d2 -device ide-hd,drive=d2,bus=ide.1,unit=0"
OBJS[default-all]="VGA vga* bochs* qemu* edid usb-ehci *ehci* capabilities operational ports usb-tablet rtl8139 *ide* *bmdma* isa-fdc fdc* i8257 dma-* i8042 i8042-* fwcfg fwcfg.dma port92 PIIX4_PM piix4* pm-* acpi-* smbus* piix-reset-control"
GFX[default-all]=1

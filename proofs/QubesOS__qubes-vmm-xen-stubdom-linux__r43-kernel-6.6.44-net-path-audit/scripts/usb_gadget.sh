#!/bin/bash
set -euo pipefail
ACTION="${1:-setup}"
G=/sys/kernel/config/usb_gadget/labmsd
IMG=/tmp/lab-usb.img

teardown_gadget() {
    if [ -d "$G" ]; then
        echo "" > "$G/UDC" 2>/dev/null || true
        rm -f "$G/configs/c.1/mass_storage.0" 2>/dev/null || true
        rmdir "$G/configs/c.1/strings/0x409" 2>/dev/null || true
        rmdir "$G/configs/c.1" 2>/dev/null || true
        rmdir "$G/functions/mass_storage.0" 2>/dev/null || true
        rmdir "$G/strings/0x409" 2>/dev/null || true
        rmdir "$G" 2>/dev/null || true
    fi
    rm -f "$IMG"
}

if [ "$ACTION" = "teardown" ]; then
    teardown_gadget
    echo "usb_gadget_teardown=ok"
    exit 0
fi

teardown_gadget
modprobe dummy_hcd
modprobe libcomposite
modprobe usb_f_mass_storage
modprobe usbip_core
modprobe usbip_host
mountpoint -q /sys/kernel/config || mount -t configfs none /sys/kernel/config

dd if=/dev/zero of="$IMG" bs=1M count=16 status=none
printf 'LAB-RUN-USB-PASSTHROUGH-OK\n' | dd of="$IMG" conv=notrunc status=none
sync

mkdir -p "$G/strings/0x409" "$G/configs/c.1/strings/0x409" "$G/functions/mass_storage.0"
echo 0x1d6b > "$G/idVendor"
echo 0x0104 > "$G/idProduct"
echo 0x0200 > "$G/bcdUSB"
echo 0x0100 > "$G/bcdDevice"
echo "LABMSD0001" > "$G/strings/0x409/serialnumber"
echo "QubesAudit" > "$G/strings/0x409/manufacturer"
echo "LABMassStorage" > "$G/strings/0x409/product"
echo "Config1" > "$G/configs/c.1/strings/0x409/configuration"
echo 1 > "$G/functions/mass_storage.0/lun.0/removable"
echo 1 > "$G/functions/mass_storage.0/lun.0/ro"
echo "$IMG" > "$G/functions/mass_storage.0/lun.0/file"
ln -s "$G/functions/mass_storage.0" "$G/configs/c.1/mass_storage.0"

UDC_NAME=$(ls /sys/class/udc | head -n 1)
if [ -z "$UDC_NAME" ]; then
    echo "ERROR: no UDC found after modprobe dummy_hcd" >&2
    exit 1
fi
echo "$UDC_NAME" > "$G/UDC"
udevadm trigger --subsystem-match=usb --action=add || true
udevadm settle || true
sleep 1
echo "usb_gadget_bound_udc=$UDC_NAME"
lsusb | grep -i "1d6b:0104" || lsusb
qubesdb-multiread /qubes-usb-devices/ 2>/dev/null || true

#!/bin/sh
# Runs as root in sys-usb: a USB device with two interfaces, mass storage and a boot keyboard,
# on the dummy_hcd virtual host controller (stands in for a malicious USB stick).
set -e
modprobe dummy_hcd
modprobe libcomposite
mountpoint -q /sys/kernel/config || mount -t configfs none /sys/kernel/config
G=/sys/kernel/config/usb_gadget/u37v
mkdir -p "$G"
cd "$G"
echo 0x1d6b > idVendor
echo 0x0104 > idProduct
echo 0x0200 > bcdUSB
mkdir -p strings/0x409 configs/c.1/strings/0x409
echo u37v0001 > strings/0x409/serialnumber
echo "U37V lab" > strings/0x409/manufacturer
echo "U37V storage plus keyboard" > strings/0x409/product
echo "storage+keyboard" > configs/c.1/strings/0x409/configuration
dd if=/dev/zero of=/root/u37v-lun.img bs=1M count=16 status=none
mkdir -p functions/mass_storage.0 functions/hid.0
echo /root/u37v-lun.img > functions/mass_storage.0/lun.0/file
echo 1 > functions/mass_storage.0/lun.0/removable
echo 1 > functions/hid.0/protocol
echo 1 > functions/hid.0/subclass
echo 8 > functions/hid.0/report_length
printf '\005\001\011\006\241\001\005\007\031\340\051\347\025\000\045\001\165\001\225\010\201\002\225\001\165\010\201\003\225\005\165\001\005\010\031\001\051\005\221\002\225\001\165\003\221\003\225\006\165\010\025\000\045\145\005\007\031\000\051\145\201\000\300' > functions/hid.0/report_desc
ln -sf "$G/functions/mass_storage.0" configs/c.1/
ln -sf "$G/functions/hid.0" configs/c.1/
echo dummy_udc.0 > UDC
sleep 3
echo "gadget bound to $(cat UDC)"
for d in /sys/bus/usb/devices/*; do
  [ -f "$d/idVendor" ] && [ "$(cat "$d/idVendor")" = 1d6b ] && [ "$(cat "$d/idProduct")" = 0104 ] && echo "enumerated in sys-usb as $(basename "$d"): $(cat "$d/product")"
done
ls -l /dev/hidg0

#!/bin/sh
# inside the throwaway USB backend qube (root): a USB mass-storage stick made of dummy_hcd + configfs gadget
set -e
modprobe dummy_hcd
modprobe libcomposite
mountpoint -q /sys/kernel/config || mount -t configfs none /sys/kernel/config
truncate -s 16M /root/stick.img
G=/sys/kernel/config/usb_gadget/v3
mkdir -p $G; cd $G
echo 0x1d6b > idVendor; echo 0x0104 > idProduct
mkdir -p strings/0x409; echo V3-0001 > strings/0x409/serialnumber
echo "Lane V3" > strings/0x409/manufacturer; echo "Test Stick" > strings/0x409/product
mkdir -p configs/c.1 functions/mass_storage.0
echo /root/stick.img > functions/mass_storage.0/lun.0/file
ln -sf $G/functions/mass_storage.0 configs/c.1/
ls /sys/class/udc | head -1 > UDC
sleep 3
lsusb | grep -i 1d6b:0104

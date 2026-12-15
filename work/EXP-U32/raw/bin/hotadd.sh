#!/bin/bash
# EXP-U32 (runs on aws4): hot-add PCIe devices to the running u32 lab through QMP and record what dom0 does, then a
# control run: a manual PCI rescan as root in dom0 (something no attacker can trigger) to show what the devices
# would get if dom0 did enumerate them.  Usage: hotadd.sh <tag>
set -u
TAG=${1:?tag}
B=/srv/e2e/u32; OUT=$B/logs/hotadd-$TAG; mkdir -p "$OUT"
DB=/root/completion-20261212/EXP-U32
q() { $B/bin/qmpc.py "$@"; }
d0() { timeout 900 $B/bin/d0.sh "$@"; }
VIEW='echo "boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"; echo "### lspci -nnk (bus 01-04 = the spare root ports)"; lspci -nnk | grep -A3 -E "^0[1-4]:"; lspci | wc -l; echo "### network interfaces"; ip -br link; echo "### block devices"; lsblk -d -o NAME,SIZE,TYPE,TRAN; echo "### USB buses"; ls /sys/bus/usb/devices/ 2>&1 | head; echo "### LVM"; pvs 2>&1; echo "### kernel log, last 2 minutes"; journalctl -k --since -2min --no-pager | grep -v -E "audit" | tail -25'
echo "HOTADD_START $TAG $(date -u +%FT%TZ) qemu=$(qemu-system-x86_64 --version | head -1)"
d0 "$DB/bin/u32-arm.sh hotadd-$TAG >/dev/null; $VIEW; ls /sys/bus/pci/slots/; for s in /sys/bus/pci/slots/*; do echo \"\$s \$(cat \$s/address)\"; done" > "$OUT/1-before.txt" 2>&1
q '{"execute":"netdev_add","arguments":{"type":"user","id":"hpnet0"}}' \
  '{"execute":"device_add","arguments":{"driver":"e1000e","id":"hpnic0","bus":"rp1","netdev":"hpnet0"}}' \
  '{"execute":"blockdev-add","arguments":{"driver":"raw","node-name":"hpnvme0","file":{"driver":"file","filename":"/srv/e2e/u32/cards/hp-nvme.img"}}}' \
  '{"execute":"device_add","arguments":{"driver":"nvme","id":"hpnvmectl0","bus":"rp2","serial":"u32hotadd","drive":"hpnvme0"}}' \
  '{"execute":"device_add","arguments":{"driver":"qemu-xhci","id":"hpxhci0","bus":"rp3"}}' \
  '{"execute":"blockdev-add","arguments":{"driver":"raw","node-name":"hpusb0","file":{"driver":"file","filename":"/srv/e2e/u32/cards/hp-usbstick.img"}}}' \
  '{"execute":"device_add","arguments":{"driver":"usb-storage","id":"hpstick0","bus":"hpxhci0.0","drive":"hpusb0"}}' \
  '{"execute":"device_add","arguments":{"driver":"sdhci-pci","id":"hpsdhci0","bus":"rp4"}}' > "$OUT/2-qmp-hotadd.txt" 2>&1
cat "$OUT/2-qmp-hotadd.txt"
sleep 45
q '{"execute":"query-pci"}' | grep -o '"bus": [0-9]*, "qdev_id": "[^"]*"\|"qdev_id": "hp[^"]*"' | sort -u > "$OUT/3-qemu-sees.txt"
d0 "$VIEW; echo '### udev events for new devices'; systemctl stop u32-udevmon.service; grep -c -E '^UDEV' $DB/hotadd-$TAG/udev-monitor.txt" > "$OUT/4-dom0-after-hotadd.txt" 2>&1
cat "$OUT/4-dom0-after-hotadd.txt"
echo "### control: manual PCI rescan as root in dom0 $(date -u +%FT%TZ)"
d0 "echo 1 > /sys/bus/pci/rescan; sleep 15; udevadm settle -t 180; $VIEW; echo '### drivers bound to the new devices'; for d in /sys/bus/pci/devices/0000:0[1-4]:*; do echo \"\$d -> \$(basename \$(readlink \$d/driver 2>/dev/null) 2>/dev/null)\"; done; echo '### usbguard'; systemctl is-active usbguard; echo '### xen view'; xl pci-assignable-list; xl dmesg | tail -8" > "$OUT/5-dom0-after-rescan.txt" 2>&1
cat "$OUT/5-dom0-after-rescan.txt"
echo "HOTADD_DONE $TAG $(date -u +%FT%TZ)"

#!/bin/bash
# L4 lane, PR QubesOS/qubes-app-linux-usb-proxy#65 (dom0 extension). Virtual USB stick:
# dummy_hcd + libcomposite mass-storage gadget inside a throwaway backend qube, attached
# with qvm-usb to a throwaway frontend qube; then qubesd restart and qvm-usb detach.
# usage: s65.sh <label> <qubes-usb-proxy-dom0 rpm>
set -u
source /root/completion-20261212/L4/lib.sh
LABEL=$1 RPM=$2
B=e2e-l4-ub F=e2e-l4-uf
ts() { date -u +%FT%TZ; }
say() { printf '\n### %s  [%s]\n' "$*" "$(ts)"; }
say "run $LABEL: install $RPM"
rpm -K "$RPM" | tail -1
( flock -x 9; rpm -Uvh --oldpackage --replacepkgs --quiet "$RPM" ) 9>/root/completion-20261212/L4/.qubesd.lock
echo "$(date -u +%FT%TZ) L4 $(rpm -q qubes-usb-proxy-dom0) from $RPM" >> /root/e2e/SWAP.log
qrestart; waitqubesd
rpm -q qubes-usb-proxy-dom0 qubes-core-dom0 qubes-core-admin-client; sha256sum $(python3 -c 'import qubesusbproxy,os;print(os.path.dirname(qubesusbproxy.__file__))')/core3ext.py
for vm in $F $B; do qvm-check -q $vm 2>/dev/null || qvm-create -q -C AppVM -t fedora-44-xfce -l red --prop netvm= --prop qrexec_timeout=1800 --prop memory=500 --prop maxmem=500 $vm; done
qvm-check -q --running $B || qvm-start -q $B
qvm-check -q --running $F || qvm-start -q $F
r $B 'rpm -q qubes-usb-proxy; uname -r'
r $B 'if [ ! -d /sys/kernel/config/usb_gadget/l4 ]; then
modprobe dummy_hcd && modprobe libcomposite && mountpoint -q /sys/kernel/config || mount -t configfs none /sys/kernel/config
dd if=/dev/zero of=/root/stick.img bs=1M count=16 status=none
G=/sys/kernel/config/usb_gadget/l4; mkdir -p $G; cd $G
echo 0x1d6b > idVendor; echo 0x0104 > idProduct; mkdir -p strings/0x409; echo L4TEST001 > strings/0x409/serialnumber; echo QubesL4 > strings/0x409/manufacturer; echo "L4 virtual stick" > strings/0x409/product
mkdir -p configs/c.1 functions/mass_storage.0; echo /root/stick.img > functions/mass_storage.0/lun.0/file; ln -s functions/mass_storage.0 configs/c.1/
ls /sys/class/udc | head -1 > UDC; fi; sleep 3; lsusb | grep -i 1d6b:0104'
sleep 5
say "dom0: qvm-usb list"
qvm-usb list
DEV=$(qvm-usb list | awk -v b=$B '$1 ~ "^"b":" && /1d6b|L4|Qubes/ {print $1; exit}')
echo "virtual stick: $DEV"
say "attach to $F"
qvm-usb attach $F $DEV; echo "attach rc=$?"
sleep 5; qvm-usb list | grep -E "$B|BACKEND"; r $F 'lsusb | grep -i 1d6b:0104 || echo "(not visible in frontend)"'
say "restart qubesd while attached"
qrestart; waitqubesd; sleep 5
qvm-usb list | grep -E "$B|BACKEND"
echo "[qvm-device usb list $F]"; qvm-device usb list $F 2>&1
say "detach from $F"
qvm-usb detach $F $DEV; echo "detach rc=$?"
sleep 5; r $F 'lsusb | grep -i 1d6b:0104 || echo "(stick no longer in frontend)"'
qvm-usb list | grep -E "$B|BACKEND"
say "regression: attach + list + detach again without restart"
qvm-usb attach $F $DEV; echo "attach rc=$?"; sleep 5; qvm-usb list | grep -E "$B"
qvm-usb detach $F $DEV; echo "detach rc=$?"; sleep 3; r $F 'lsusb | grep -c 1d6b:0104'
journalctl -u qubesd --since "-10min" --no-pager -o cat | grep -iE "traceback|usb.*error" | head -5; echo "(qubesd journal end)"
say "end $LABEL"

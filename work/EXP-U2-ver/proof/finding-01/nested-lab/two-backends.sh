#!/bin/bash
# EXP-U2-01 live: listing DoS across backends + start of a qube with a USB assignment
B=e2e-u2v-usb; F=e2e-u2v-fe; G=e2e-u2v-b2
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
rpm -q qubes-core-dom0 qubes-usb-proxy-dom0 python3-qubesadmin
qvm-check -q $G 2>/dev/null || qvm-create -C AppVM -t fedora-44-xfce -l red --prop memory=400 --prop maxmem=400 --prop netvm= --prop vcpus=1 $G
qvm-start --skip-if-running $G $B
wr() { qvm-run -p -u root $1 "qubesdb-write /qubes-usb-devices/1-1/desc '1234:5678 Manuf Name Serial1'; qubesdb-write /qubes-usb-devices/1-1/interfaces '$2'; qubesdb-write /qubes-usb-devices/1-1/usb-ver 2; qubesdb-write /qubes-usb-devices ''"; }
J0=$(date +%s)
set -x
qvm-shutdown --wait $F 2>/dev/null
wr $G ':080650:'
wr $B ':030101:'
sleep 2
qvm-usb list; echo "rc=$?"
# assign the (well-formed) device of backend B to frontend F, auto-attach
qvm-usb assign $F $B:1-1; echo "assign rc=$?"
qvm-usb assign $F $B:'*':1234:5678:Serial1:u030101 2>&1; echo "assign2 rc=$?"
qvm-usb list --assignments 2>&1 || qvm-usb assignments 2>&1 | head
grep -n "e2e-u2v" /var/lib/qubes/qubes.xml | grep -i -B2 -A6 "assignment" | head -30
: "=== backend B now writes a non-hex interfaces value ==="
wr $B ':zz0101:'
sleep 2
qvm-usb list; echo "qvm-usb list rc=$?"
qvm-device usb list $G; echo "list G rc=$?"
: "=== start frontend F that has the assignment ==="
qvm-start $F; echo "qvm-start rc=$?"
sleep 3
qvm-ls --raw-data --fields name,state $F $B $G
set +x
echo "### journal qubesd"
journalctl -u qubesd --since "@$J0" --no-pager | tail -80

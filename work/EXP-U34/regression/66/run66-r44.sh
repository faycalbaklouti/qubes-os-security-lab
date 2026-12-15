#!/bin/bash
# EXP-U34 regression run of qubes-app-linux-usb-proxy#66 (qubes-issues#11339) on the R4.4 development lab, adapted
# from the EXP-U2-ver lib.sh f01 with lane qube names: a USB backend qube writes a malformed "interfaces" value
# for a fake port into its own QubesDB; dom0 lists USB devices and starts a qube that holds an assignment from it.
D=/root/completion-20261212/EXP-U34/u66; B=e2e-u34-usb; F=e2e-u34-fe
mkdir -p $D
exec > >(tee $D/f01-r44-stock.log) 2>&1
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ) xen=$(xl info xen_version) dom0_kernel=$(uname -r) nested lab u34, KSM on at L0"
rpm -q qubes-core-dom0 qubes-usb-proxy-dom0 python3-qubesadmin qubes-core-admin-client
sha256sum /usr/lib/python3.13/site-packages/qubesusbproxy/core3ext.py; echo "(main 4591e95 core3ext.py: 9a69714d96bd1e94)"
r() { echo "\$ $*"; "$@"; local rc=$?; echo "[exit $rc]"; return $rc; }
quiet() { "$@" >/dev/null 2>&1; }
for q in $B $F; do
  qvm-check -q $q 2>/dev/null || qvm-create -C AppVM -t fedora-44-xfce -l red --prop memory=400 --prop maxmem=400 --prop netvm= --prop vcpus=1 $q
done
qvm-start --skip-if-running $B
usbwr() { # backend, interfaces value
  qvm-run -p -u root $1 "qubesdb-write /qubes-usb-devices/1-1/desc '1234:5678 Manuf Name Serial1' /qubes-usb-devices/1-1/interfaces '$2' /qubes-usb-devices/1-1/usb-ver 2; qubesdb-write /qubes-usb-devices ''"
  echo "[$1]# qubesdb-write /qubes-usb-devices/1-1/interfaces '$2'   (desc '1234:5678 Manuf Name Serial1')"
  sleep 2
}
usbclear() { qvm-run -p -u root $1 "qubesdb-rm /qubes-usb-devices/1-1/; qubesdb-write /qubes-usb-devices ''"; sleep 1; }
J0=$(date +%s)
echo "##### malformed /qubes-usb-devices/<port>/interfaces from a USB backend qube"
quiet qvm-shutdown --wait $F
echo "### 1. well-formed interfaces value: device listed, qube with an auto-attach assignment starts (normal use)"
usbwr $B ':030101:'
r qvm-usb list $B
r qvm-usb assign $F $B:1-1
r qvm-start $F
r qvm-ls --raw-data --fields name,state $F
quiet qvm-shutdown --wait $F
echo "### 2. backend writes a non-hex interfaces value"
usbwr $B ':zz0101:'
r qvm-usb list
r qvm-usb list $B
r qvm-start $F
r qvm-ls --raw-data --fields name,state $F
quiet qvm-shutdown --wait $F
echo "### 3. upper-case and over-long values (listing only)"
usbwr $B ':E00101:'
r qvm-usb list $B
usbwr $B ':03010100:'
r qvm-usb list $B
echo "### qubesd journal for this test"
journalctl -u qubesd --since "@$J0" --no-pager | grep -E "protocol error|Start failed|Traceback|ProtocolError|too long|Invalid characters" | cut -c1-220 | sed 's/^/    /'
echo "### cleanup"
usbwr $B ':030101:'
quiet qvm-usb unassign $F $B:1-1
usbclear $B
r qvm-usb list $B
for q in $F $B; do qvm-kill $q >/dev/null 2>&1; qvm-remove -f $q >/dev/null 2>&1; done
echo "done $(date -u +%FT%TZ)"

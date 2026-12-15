#!/bin/bash
# EXP-U25-ver, finding 01: the check and the removal for a system that was already upgraded with the official tool,
# including the case where the qube is not running. The official stage 5 code (cut verbatim from the package) puts
# the system back into the state the official upgrade leaves; the devices file from before is not kept.
set -u
R=/root/ver; DF=/etc/lvm/devices/system.devices
wait_qrexec() { local i; for i in $(seq 1 150); do
    if [ -S "/var/run/qubes/qrexec.$1" ] && timeout 15 qvm-run -p -u root "$1" true >/dev/null 2>&1; then return 0; fi; sleep 2; done
  echo "   WARN: qrexec wait timed out for $1"; return 1; }
wait_marker() { local i; for i in $(seq 1 150); do
    if timeout 15 qvm-run -p -u root sys-net 'dmesg | grep -q "ver: guest PV"' 2>/dev/null; then return 0; fi; sleep 2; done
  echo "   WARN: sys-net did not log its PV write"; return 1; }
echo "## TAG=VU-14-CHECK-AND-REMOVE start $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
rpm -q lvm2 qubes-core-dom0 qubes-dist-upgrade | paste -sd' '
echo "-- a system that is not affected (devices file as left by the removal earlier):"
echo '   $ sudo grep -E "@crypt|IDTYPE=loop_file" /etc/lvm/devices/system.devices'
grep -E '@crypt|IDTYPE=loop_file' $DF | sed 's/^/   /'; echo "   exit status ${PIPESTATUS[0]}"
echo "-- back to the state the official upgrade leaves (official stage 5 code, sys-net running with its PV)"
rm -f $DF /run/lvm/hints
bash -e $R/stage5-stock.sh 2>&1 | sed 's/^ */   | /'; echo "   exit status ${PIPESTATUS[0]}"
echo '   $ sudo grep -E "@crypt|IDTYPE=loop_file" /etc/lvm/devices/system.devices'
grep -E '@crypt|IDTYPE=loop_file' $DF | sed 's/^/   /'; echo "   exit status ${PIPESTATUS[0]}"
PVID=$(grep -E '@crypt|IDTYPE=loop_file' $DF | sed -E 's/.* PVID=([^ ]+).*/\1/' | head -1)
echo "-- sys-firewall and sys-net are shut down, so the device does not exist"
qvm-shutdown --wait --timeout 180 sys-firewall; qvm-shutdown --wait --timeout 180 sys-net; echo "   sys-net shutdown rc=$?"
echo "   sys-net's volatile device present: $(ls /dev/mapper | grep -c 'sys--net--volatile@crypt')"
echo '   $ sudo lvmdevices'
lvmdevices 2>&1 | sed -E 's/ DEVNAME=[^ ]+//; s/^ */   | /'
echo '   $ sudo lvmdevices --deldev /dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt'
lvmdevices --deldev /dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt 2>&1 | sed 's/^ */   | /'; echo "   rc=${PIPESTATUS[0]}"
if grep -qE '@crypt|IDTYPE=loop_file' $DF; then
  echo "   \$ sudo lvmdevices --delpvid $PVID"
  lvmdevices --delpvid "$PVID" 2>&1 | sed 's/^ */   | /'; echo "   rc=${PIPESTATUS[0]}"
fi
echo "   devices file now:"; grep -E '^IDTYPE=' $DF | sed -E 's/ DEVNAME=[^ ]+//; s/^/     /'
lvmdevices --check 2>&1 | sed 's/^ */   | /'; echo "   lvmdevices --check rc=${PIPESTATUS[0]}"
echo "-- sys-net and sys-firewall start again; sys-net writes its PV again"
timeout 900 qvm-start sys-net; echo "   sys-net start rc=$?"; wait_qrexec sys-net; wait_marker
timeout 900 qvm-start sys-firewall; echo "   sys-firewall start rc=$?"
echo "   pvs --nohints:"; pvs --nohints -o pv_name,vg_name 2>&1 | sed 's/^ */     /'
echo "   on sys-net's volume (devices file bypassed): $(pvs --nohints --devicesfile '' --noheadings -o pv_name,vg_name 2>/dev/null | grep volatile | sed 's/^ *//')"
echo "VU-14 DONE $(date -u +%FT%TZ)"

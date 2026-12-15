#!/bin/bash
# EXP-U25-ver, finding 01, control: a qube whose volatile volume is NOT ephemeral (the default: a plain thin LV)
# writes the same kind of LVM header. Is that volume visible to dom0's LVM, and does the official stage 5 code import it?
set -u
R=/root/ver; DF=/etc/lvm/devices/system.devices; T=$(qubes-prefs default_template); Q=e2e-u25v-plain
wait_qrexec() { local i; for i in $(seq 1 150); do
    if [ -S "/var/run/qubes/qrexec.$1" ] && timeout 15 qvm-run -p -u root "$1" true >/dev/null 2>&1; then return 0; fi; sleep 2; done
  echo "   WARN: qrexec wait timed out for $1"; return 1; }
echo "## TAG=VU-13-DEFAULT-VOLUME-CONTROL start $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
rpm -q lvm2 qubes-core-dom0 qubes-dist-upgrade | paste -sd' '
lvmconfig --typeconfig full devices/scan_lvs devices/use_devicesfile | paste -sd' '
sha256sum $R/stage5-stock.sh
qvm-create --class AppVM --template "$T" --label red --prop netvm= --prop memory=500 --prop maxmem=500 --prop qrexec_timeout=600 $Q; echo "create rc=$?"
qvm-volume config $Q:volatile ephemeral False; echo "set ephemeral=False on its volatile volume: rc=$?"
qvm-volume info $Q:volatile 2>&1 | grep -E '^(pool|vid|ephemeral)' | paste -sd' '
timeout 900 qvm-start $Q; echo "start rc=$?"; wait_qrexec $Q
timeout 120 qvm-run -p -u root $Q 'cat > /tmp/blob.img; swapoff -a 2>/dev/null; dd if=/tmp/blob.img of=/dev/xvdc bs=1M conv=notrunc,fsync oflag=direct status=none && echo QUBE_WROTE_PV_ON_ITS_PLAIN_VOLATILE_VOLUME' < $R/pv-ver-secpool.img
echo "dm devices of the two qubes' volatile volumes:"; ls /dev/mapper | grep -E "vm--(sys--net|e2e--u25v--plain)--volatile" | sed 's/^/   /'
echo "the header is on the plain volume (read through dom0, first 600 bytes): $(dd if=/dev/qubes_dom0/vm-$Q-volatile bs=1 skip=512 count=8 2>/dev/null | tr -d '\0')"
echo "pvs with the devices file bypassed (everything dom0's lvm is willing to scan):"
pvs --nohints --devicesfile '' -o pv_name,vg_name 2>&1 | sed 's/^ */   /'
cp -a $DF $R/system.devices.saved13; rm -f $DF /run/lvm/hints
echo "-- official stage 5 code, no devices file, both qubes running"
bash -e $R/stage5-stock.sh 2>&1 | sed 's/^ */   | /'; echo "   exit status: ${PIPESTATUS[0]}"
grep -E '^IDTYPE=' $DF | sed -E 's/ DEVNAME=[^ ]+//; s/^/   /'
cp -a $R/system.devices.saved13 $DF; rm -f /run/lvm/hints
echo "devices file put back:"; grep -E '^IDTYPE=' $DF | sed -E 's/ DEVNAME=[^ ]+//; s/^/   /'
qvm-kill $Q 2>/dev/null; qvm-remove -f $Q; echo "remove rc=$?"
echo "VU-13 DONE $(date -u +%FT%TZ)"

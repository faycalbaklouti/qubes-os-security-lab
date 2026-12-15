#!/bin/bash
# EXP-U25-ver, finding 01: what must keep working after an upgrade done with the patched package. Run after a reboot
# of the patched-upgraded system. Every exit status printed here is the status of the command itself.
set -u
DF=/etc/lvm/devices/system.devices; T=$(qubes-prefs default_template); Q=e2e-u25v-regr; START=$(date '+%F %T')
wait_qrexec() { local i; for i in $(seq 1 150); do
    if [ -S "/var/run/qubes/qrexec.$1" ] && timeout 15 qvm-run -p -u root "$1" true >/dev/null 2>&1; then return 0; fi; sleep 2; done
  echo "   WARN: qrexec wait timed out for $1"; return 1; }
stop_vm() { qvm-shutdown --wait --timeout 180 "$1" 2>/dev/null || qvm-kill "$1" 2>/dev/null || true; udevadm settle; sleep 1; }

echo "## TAG=VU-11-MUST-KEEP-WORKING start $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
cat /etc/qubes-release; uname -r; rpm -q lvm2 qubes-core-dom0 qubes-dist-upgrade | paste -sd' '
wait_qrexec sys-net
echo "running: $(qvm-ls --running --raw-list | paste -sd' ')"
echo "devices file:"; grep -E '^IDTYPE=' $DF | sed -E 's/ DEVNAME=[^ ]+//; s/^/   /'
echo "pvs --nohints:"; pvs --nohints -o pv_name,vg_name 2>&1 | sed 's/^ */   /'
echo "what the devices file hides: $(pvs --nohints --devicesfile '' --noheadings -o pv_name,vg_name 2>/dev/null | grep -v 'luks-' | sed 's/^ *//' | paste -sd';')"

echo; echo "=== K1: create, start, use and shut down a qube on the default pool ==="
qvm-create --class AppVM --template "$T" --label green --prop netvm= --prop memory=500 --prop maxmem=500 --prop qrexec_timeout=600 $Q; echo "   create rc=$?"
timeout 600 qvm-start $Q; echo "   start rc=$?"; wait_qrexec $Q
timeout 120 qvm-run -p $Q 'echo VER-REGR-OK; findmnt -no SOURCE,FSTYPE /rw; df -h --output=size /rw | tail -1' 2>&1 | sed 's/^/   | /'; echo "   run rc=${PIPESTATUS[0]}"
stop_vm $Q; echo "   state: $(qvm-ls --raw-data --fields NAME,STATE $Q | tr '|' ' ')"

echo; echo "=== K2: grow its private volume to 3 GiB ==="
qvm-volume extend $Q:private 3221225472; echo "   extend rc=$?"
timeout 600 qvm-start $Q; echo "   start rc=$?"; wait_qrexec $Q
timeout 120 qvm-run -p $Q 'df -h --output=size /rw | tail -1' 2>&1 | sed 's/^/   | size of \/rw now: /'
stop_vm $Q

echo; echo "=== K3: clone it and remove the clone ==="
qvm-clone $Q ${Q}c > /tmp/ver-op.out 2>&1; echo "   clone rc=$?"; tail -1 /tmp/ver-op.out | sed 's/^/   | /'
qvm-remove -f ${Q}c; echo "   remove of the clone rc=$?"

echo; echo "=== K4: back it up and verify the backup ==="
rm -rf /root/ver-bak; mkdir -p /root/ver-bak; echo verpass > /root/ver-bak/pp
timeout 900 qvm-backup --yes --passphrase-file /root/ver-bak/pp /root/ver-bak $Q < /dev/null > /root/ver-bak/backup.out 2>&1; echo "   backup rc=$?"
tail -n 3 /root/ver-bak/backup.out | sed 's/^/   | /'
BAK=$(ls -t /root/ver-bak/qubes-* 2>/dev/null | head -1); ls -la "${BAK:-/root/ver-bak}" | sed 's/^/   /'
if [ -n "$BAK" ]; then
  echo y | timeout 900 qvm-backup-restore --verify-only --passphrase-file /root/ver-bak/pp "$BAK" > /root/ver-bak/verify.out 2>&1; echo "   verify-only rc=${PIPESTATUS[1]}"
  grep -E 'Verifying|Done|rror' /root/ver-bak/verify.out | head -5 | sed 's/^/   | /'
else
  echo "   no backup file, verify not run"
fi
rm -rf /root/ver-bak

echo; echo "=== K5: a disposable (gets a new encrypted volatile volume) ==="
timeout 900 qvm-run -p --dispvm=default-dvm 'echo VER-DISP-OK' 2>&1 | tail -2 | sed 's/^/   | /'; echo "   disposable rc=${PIPESTATUS[0]}"

echo; echo "=== K6: remove the qube ==="
qvm-remove -f $Q; echo "   remove rc=$?"

echo; echo "=== K7: LVM and qubesd afterwards ==="
lvmdevices --check 2>&1 | sed 's/^ */   | /'; echo "   lvmdevices --check rc=${PIPESTATUS[0]}"
echo "devices file:"; grep -E '^IDTYPE=' $DF | sed -E 's/ DEVNAME=[^ ]+//; s/^/   /'
echo "   lvm lines in qubesd's journal since the start of this script: $(journalctl -u qubesd --since "$START" --no-pager 2>/dev/null | grep -ciE 'lvm|multiple vgs|volume group')"
journalctl -u qubesd --since "$START" --no-pager 2>/dev/null | grep -iE 'lvm|multiple vgs|volume group' | head -5 | cut -c1-200 | sed 's/^/   | /'
echo "VU-11 DONE $(date -u +%FT%TZ)"

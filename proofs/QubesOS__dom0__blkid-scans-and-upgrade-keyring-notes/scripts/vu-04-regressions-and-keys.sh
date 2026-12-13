#!/bin/bash
set -u
echo "## TAG=VU-04-REGRESSIONS-AND-KEYS date=$(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
echo "=== 1. EXP-U25-05 check: RPM GPG keyring after upgrade ==="
rpm -qa gpg-pubkey* --qf '%{NAME}-%{VERSION}-%{RELEASE} %{SUMMARY}\n' | sort

echo "=== 2. Must-keep-working checks ==="
echo "-- lvmdevices --check --"
lvmdevices --check 2>&1; echo "lvmdevices --check rc=$?"
echo "-- lvs --"
lvs --noheadings -o vg_name,lv_name,lv_attr | head -15
echo "-- create, start, exec, shutdown, backup, verify, remove AppVM --"
qvm-create --class AppVM --template fedora-41-xfce --label green --prop netvm="" --prop memory=500 --prop maxmem=800 e2e-u25v-regr
timeout 300 qvm-start e2e-u25v-regr && echo "regr start rc=0"
timeout 120 qvm-run -p e2e-u25v-regr 'echo VER-REGR-OK && findmnt /rw'
echo "regr run rc=$?"
qvm-shutdown --wait e2e-u25v-regr
mkdir -p /root/ver-bak
echo "verpass" > /root/ver-bak/pass.txt
qvm-backup -y -p /root/ver-bak/pass.txt /root/ver-bak e2e-u25v-regr 2>&1 | tail -5
echo "regr backup rc=$?"
BAKFILE=$(ls -t /root/ver-bak/qubes-backup-* | head -1)
qvm-backup-restore --verify-only -p /root/ver-bak/pass.txt "$BAKFILE" 2>&1 | tail -10
echo "regr backup-restore verify rc=$?"
rm -rf /root/ver-bak
qvm-remove -f e2e-u25v-regr && echo "regr remove rc=0"
echo "-- qvm-block list --"
qvm-block list 2>&1 | head -10
echo "-- qubesd journal lvm errors --"
journalctl -u qubesd --since "-15min" --no-pager | grep -iE 'lvm|error|multiple vg' | tail -15 || echo "(none)"

echo "=== 3. Edge-case checks for patched import_lvm_devices ==="
echo "-- custom global_filter preservation check --"
cp -a /etc/lvm/lvm.conf /etc/lvm/lvm.conf.ver-bak
python3 -c '
s = open("/etc/lvm/lvm.conf").read()
assert "devices {" in s
s = s.replace("devices {", "devices {\n\tglobal_filter = [ \"a|^/dev/disk/by-id/dm-uuid-CRYPT-LUKS2-|\", \"r|.*|\" ]", 1)
open("/etc/lvm/lvm.conf", "w").write(s)
'
GF_CUSTOM=$(lvmconfig --typeconfig full devices/global_filter 2>&1)
echo "custom lvmconfig output: $GF_CUSTOM"
if [ "$GF_CUSTOM" = 'global_filter=["a|.*|"]' ]; then
  echo "FAIL: custom global_filter not detected!"
else
  echo "OK: custom global_filter detected and preserved"
fi
mv /etc/lvm/lvm.conf.ver-bak /etc/lvm/lvm.conf
GF_DEF=$(lvmconfig --typeconfig full devices/global_filter 2>&1)
echo "default lvmconfig output: $GF_DEF"

echo "-- non-LVM/Btrfs else-branch check (0 accepted VGs -> empty devices file) --"
EMPTY_VGS=$(vgs --noheadings --devicesfile '' --config 'devices/global_filter=["r|.*|"]' 2>&1)
echo "0-VG vgs stdout: '$EMPTY_VGS'"
echo "VU-04 DONE"

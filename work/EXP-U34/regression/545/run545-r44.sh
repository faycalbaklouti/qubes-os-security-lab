#!/bin/bash
# EXP-U34 regression run of qubes-core-admin-client#545 on the R4.4 development lab (installed python3-qubesadmin,
# main 9bd168a here). Rebuilt from the proof's trace and craft545.py: honest backup of a throwaway qube, four
# tampered copies, qvm-backup-restore --verify-only on each (60 s limit), then a full restore of the honest backup.
set -u
K=/root/completion-20261212/EXP-U34; W=$K/r545; VM=e2e-u34-bk5
rm -rf $W; mkdir -p $W/crafted
exec > >(tee $K/r545-run.log) 2>&1
echo "== $(date -u +%FT%TZ) host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) (nested lab u34, KSM on at L0)"
rpm -q python3-qubesadmin qubes-core-admin-client qubes-core-dom0 scrypt
P=/usr/lib/python3.13/site-packages/qubesadmin
sha256sum $P/backup/restore.py $P/backup/core3.py
echo "(main 9bd168a: restore.py dd955e3129d02ccf, core3.py a3ab364cee9d5ca0)"
qvm-kill $VM >/dev/null 2>&1; qvm-remove -f $VM >/dev/null 2>&1
qvm-create -q -t fedora-44-xfce -l red --prop netvm= --prop memory=400 --prop maxmem=400 $VM
qvm-firewall $VM add --before 0 action=drop proto=icmp
qvm-start -q $VM
qvm-run -p -u root $VM 'head -c 8M /dev/urandom > /home/user/e2e-u34-marker; sha256sum /home/user/e2e-u34-marker' | tee $W/marker.sha256
qvm-shutdown --wait -q $VM
echo e2e-u34-545-passphrase > $W/pass
qvm-backup --yes --passphrase-file $W/pass $W $VM 2>&1 | tail -2
B=$(ls -d $W/qubes-20* | head -1); echo "honest backup: $B ($(stat -c %s $B) bytes)"
python3 $K/545/craft545.py $B $W/pass $W/crafted 2>&1 | tail -8
verify() { # $1 label, $2 file
  local t0=$(date +%s.%N) rc
  timeout 60 qvm-backup-restore --verify-only --passphrase-file $W/pass "$2" > $W/out 2>&1; rc=$?
  printf '[%s] verify-only %s: exit=%s after %ss; scrypt processes still running: %s\n' "$(date -u +%T)" "$1" "$rc" "$(awk -v a=$t0 -v b=$(date +%s.%N) 'BEGIN{printf "%.1f", b-a}')" "$(pgrep -c -x scrypt)"
  grep -vE '^\s*$' $W/out | tail -4 | cut -c1-200 | sed 's/^/      /'
}
verify honest "$B"
for f in $W/crafted/*.bk; do verify "$(basename $f)" "$f"; done
echo "[$(date -u +%T)] regression: full restore of the honest backup (--rename-conflicting)"
echo y | qvm-backup-restore --rename-conflicting --passphrase-file $W/pass "$B" 2>&1 | grep -vE '^\s*$' | tail -3
echo "restore exit=${PIPESTATUS[0]}"
R=$(qvm-ls --raw-list | grep -E "^${VM}[0-9]+$" | head -1); echo "restored qube: ${R:-none}"
if [ -n "$R" ]; then
  qvm-firewall $R list; qvm-start -q $R && qvm-run -p -u root $R 'sha256sum /home/user/e2e-u34-marker'; echo "marker before backup: $(cat $W/marker.sha256)"
  qvm-shutdown --wait -q $R; qvm-remove -f $R >/dev/null
fi
qvm-remove -f $VM >/dev/null; rm -rf $W
echo "== done $(date -u +%FT%TZ)"

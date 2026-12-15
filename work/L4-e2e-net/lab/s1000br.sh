#!/bin/bash
# #1000 regression: backup + restore of a named disposable whose template has firewall rules
# usage: s1000br.sh <label>   (run with the dom0 package under test installed)
set -u
source /root/completion-20261212/L4/lib.sh
D=e2e-l4-d10b N=e2e-l4-n10b BK=/var/tmp/e2e-l4-bk PW=/var/tmp/e2e-l4-bk.pass
say() { printf '\n### %s  [%s]\n' "$*" "$(date -u +%FT%TZ)"; }
say "run $1"; rpm -q qubes-core-dom0
for vm in $N $D; do qvm-remove -f $vm >/dev/null 2>&1; done
qvm-create -q -C AppVM -t debian-13-xfce -l red --prop netvm=e2e-l4-fws --prop template_for_dispvms=True $D
qvm-firewall $D add action=drop; qvm-firewall $D del --rule-no 0
qvm-create -q -C DispVM -t $D -l red --prop netvm=e2e-l4-fws $N
echo "[before backup] $N:"; qvm-firewall $N list; ls -l /var/lib/qubes/appvms/$N/firewall.xml 2>&1
rm -rf $BK; mkdir -p $BK; echo l4test > $PW
qvm-backup --yes --no-compress --passphrase-file $PW $BK $N 2>&1 | tail -3; echo "backup rc=${PIPESTATUS[0]}"
qvm-remove -f $N >/dev/null; echo "removed: $(qvm-check $N 2>&1)"
qvm-backup-restore --yes --passphrase-file $PW $BK/qubes-backup-* 2>&1 | tail -8; echo "restore rc=${PIPESTATUS[0]}"
echo "[after restore] $N:"; qvm-firewall $N list 2>&1; ls -l /var/lib/qubes/appvms/$N/firewall.xml 2>&1
for vm in $N $D; do qvm-remove -f $vm >/dev/null 2>&1; done; rm -rf $BK $PW
say "end $1"

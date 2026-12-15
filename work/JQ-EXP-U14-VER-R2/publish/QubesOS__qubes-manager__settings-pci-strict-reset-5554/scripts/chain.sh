#!/bin/bash
# chain.sh: official packages, the two PR builds, official packages again; then the qubes-issues#10754
# report steps on 4.3.26 and on 4.3.24. Runs as root in the lab dom0 (lane EXP-U14-VER-R2).
U=/home/user/exp-u14-r2; D=/root/completion-20261212/EXP-U14-VER-R2; R=$D/rpms; O=$D/official; L=$D/re
mkdir -p $L
p() { echo "$1 $(date -u +%FT%TZ)" >> $D/chain.progress; }
pk() {
  { echo "## host: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
    rpm -q qubes-manager qubes-desktop-linux-manager qubes-core-dom0 python3-qubesadmin
    echo "\$ rpm -V qubes-manager qubes-desktop-linux-manager"
    rpm -V qubes-manager qubes-desktop-linux-manager && echo "  (no differences)"; } > $L/$1-packages.log 2>&1
}
arm() {
  T=$1; rm -f /home/user/exp-u14-r2-shots/REQ; p "$T start"
  bash $U/run-t02.sh $T strict-off strict-on devices-normal prohibit > $L/$T-t02.log 2>&1; p "$T t02"
  bash $U/run-t04.sh $T updatevm checker-exceptions-none checker-exceptions checker-remove mem updatevm-reset > $L/$T-t04.log 2>&1; p "$T t04"
}
echo "$(date -u +%FT%TZ) EXP-U14-VER-R2 SWAP START qubes-manager/qubes-desktop-linux-manager -> PR test builds 4.3.25-1.0.u14r2pr / 4.3.26-1.0.u14r2pr and official 4.3.24-1, official 4.3.25-1/4.3.26-1 restored after (boot_id $(cat /proc/sys/kernel/random/boot_id))" >> /root/e2e/SWAP.log
pk stock1; arm stock1
bash $U/run-t03.sh new-dvm clone-dvm settings-dvm issue-10754 > $L/v4326-t03.log 2>&1; p "v4326 t03"
bash $U/tray10754s.sh v4326 > $L/v4326-tray10754s.log 2>&1
bash $U/tray10754.sh v4326 > $L/v4326-tray10754.log 2>&1; p "v4326 tray"
bash $U/install-rpm.sh $R/qubes-manager-4.3.25-1.0.u14r2pr.fc41.noarch.rpm $R/qubes-desktop-linux-manager-4.3.26-1.0.u14r2pr.fc41.noarch.rpm > $L/install-pr.log 2>&1
pk pr; arm pr
bash $U/install-rpm.sh $O/qubes-manager-4.3.25-1.fc41.noarch.rpm $O/qubes-desktop-linux-manager-4.3.26-1.fc41.noarch.rpm > $L/install-stock2.log 2>&1
pk stock2; arm stock2
bash $U/install-rpm.sh $O/qubes-desktop-linux-manager-4.3.24-1.fc41.noarch.rpm > $L/install-4.3.24.log 2>&1
pk v4324
bash $U/run-t03.sh new-dvm settings-dvm issue-10754 > $L/v4324-t03.log 2>&1; p "v4324 t03"
bash $U/tray10754s.sh v4324 > $L/v4324-tray10754s.log 2>&1
bash $U/tray10754.sh v4324 > $L/v4324-tray10754.log 2>&1; p "v4324 tray"
bash $U/install-rpm.sh $O/qubes-desktop-linux-manager-4.3.26-1.fc41.noarch.rpm > $L/install-final.log 2>&1
$D/u.sh systemctl --user restart qubes-widget@qui-devices.service
pk final
V=$(rpm -V qubes-manager qubes-desktop-linux-manager | wc -l)
echo "$(date -u +%FT%TZ) EXP-U14-VER-R2 SWAP END $(rpm -q qubes-manager qubes-desktop-linux-manager | tr '\n' ' ')restored; rpm -V output lines: $V; qui-devices restarted on the restored package" >> /root/e2e/SWAP.log
p ALLDONE

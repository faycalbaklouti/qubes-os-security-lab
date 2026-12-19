#!/bin/bash
# REV-1047-BEN-R3, R4.4 lab: creating-cache and with-cache listing times at 8, 10, 20 and 30 running qubes
# (qvm-ls --running, dom0 included). Base scene of the earlier runs (setup44.sh): dom0, sys-net, sys-firewall,
# sys-usb with the 50 USB storage devices, the four frontends e2e-p855-f1..f4. Extra running qubes: minimal
# HVM StandaloneVMs without an OS (128 MiB, no network, no GUI qube), which sit at the firmware's boot screen.
# Per level the arms alternate main, this branch, main, this branch; each block runs bench3.py with 10 cold
# listings per command and 20 warm ones, so every arm gets 20 cold and 40 warm listings per command per level.
# The four frontends and sys-firewall get maxmem 1000 MiB: with 4000 MiB qmemman gave them the memory the extra
# qubes need, and the first attempt stopped at 17 of 20 running qubes.
set -u
D=/root/r3
MAIN=$D/rpms/qubes-core-dom0-4.4.1-1.p855main.fc41.noarch.rpm
PR=$D/rpms/qubes-core-dom0-4.4.1-1.r1047r3.fc41.noarch.rpm
STOCK=qubes-core-dom0-4.4.1-1.99.fc41.noarch
STOCK_RPM=/var/lib/qubes/updates/rpm/$STOCK.rpm
cd $D
mkdir -p results logs
exec 9>$D/run.lock
flock -n 9 || { echo "run3 already running"; exit 1; }
exec > >(tee -a $D/logs/run3.log) 2>&1
BOOT=$(cat /proc/sys/kernel/random/boot_id)
echo "== run3 start $(date -u +%FT%TZ) boot_id $BOOT ksm(host)=off stock=$STOCK"
[ -f "$STOCK_RPM" ] || { echo "no $STOCK_RPM"; exit 1; }
trap 'rpm -Uvh --oldpackage --replacepkgs "$STOCK_RPM" > /dev/null; systemctl restart qubesd; echo "$(date -u +%FT%TZ) SWAP restored $(rpm -q qubes-core-dom0) on exit (boot_id $BOOT)" >> $D/SWAP.log' EXIT
for q in sys-firewall e2e-p855-f1 e2e-p855-f2 e2e-p855-f3 e2e-p855-f4; do
    [ "$(qvm-prefs $q maxmem)" = 1000 ] && continue
    qvm-shutdown --force --wait --timeout 120 $q
    qvm-prefs $q maxmem 1000
done
qvm-start --skip-if-running sys-firewall
bash $D/setup44.sh
for i in $(seq -w 1 22); do
    q=e2e-r3-t$i
    qvm-check -q $q 2>/dev/null || qvm-create --class StandaloneVM --label gray --property virt_mode=hvm \
        --property kernel= --property memory=128 --property maxmem=0 --property netvm= --property guivm= \
        --property audiovm= $q || { echo "create $q failed"; exit 1; }
done
level() {
    local want=$1 base extra i q
    base=8
    extra=$((want - base))
    for i in $(seq 1 22); do
        q=e2e-r3-t$(printf %02d $i)
        if [ $i -le $extra ]; then qvm-start --skip-if-running $q >/dev/null; else qvm-kill $q >/dev/null 2>&1; fi
    done
    sleep 10
    echo "== level $want: running $(qvm-ls --running --raw-list | wc -l), xl domains $(xl list | tail -n +2 | wc -l), free $(xl info | awk '/^free_memory/{print $3}') MB"
}
arm() {
    rpm -Uvh --oldpackage --replacepkgs "$2" > /dev/null || { echo "install $2 failed"; exit 1; }
    echo "$(date -u +%FT%TZ) SWAP installed $(rpm -q qubes-core-dom0) for $1 (boot_id $BOOT)" >> $D/SWAP.log
    python3 $D/bench3.py --label "$1" --out $D/results --cold 10 --warm 20
}
for n in 8 10 20 30; do
    level $n
    [ "$(qvm-ls --running --raw-list | wc -l)" = $n ] || { echo "level $n not reached"; qvm-ls --running --raw-list; exit 1; }
    arm r$n-main-a $MAIN
    arm r$n-pr-a $PR
    arm r$n-main-b $MAIN
    arm r$n-pr-b $PR
done
trap - EXIT
rpm -Uvh --oldpackage --replacepkgs "$STOCK_RPM" > /dev/null || echo "RESTORE FAILED"
systemctl restart qubesd
echo "$(date -u +%FT%TZ) SWAP restored $(rpm -q qubes-core-dom0) (boot_id $BOOT)" >> $D/SWAP.log
echo "RUN3_DONE $(date -u +%FT%TZ) installed $(rpm -q qubes-core-dom0); rpm -V: $(rpm -V qubes-core-dom0 | tr '\n' ' ')"

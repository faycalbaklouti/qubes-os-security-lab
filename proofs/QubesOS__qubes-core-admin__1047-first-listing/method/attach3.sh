#!/bin/bash
# REV-1047-BEN-R3, R4.4 lab: attach check at the running-qubes level run3.sh ends with (30), arms interleaved
# main, this branch, main, this branch; stock package restored afterwards. Each arm starts the frontend afresh and
# runs 3 cycles 5 s apart: longer series crashed the frontend's kernel (xen-blkfront BUG in negotiate_mq).
set -u
D=/root/r3
MAIN=$D/rpms/qubes-core-dom0-4.4.1-1.p855main.fc41.noarch.rpm
PR=$D/rpms/qubes-core-dom0-4.4.1-1.r1047r3.fc41.noarch.rpm
STOCK_RPM=/var/lib/qubes/updates/rpm/qubes-core-dom0-4.4.1-1.99.fc41.noarch.rpm
exec 9>$D/run.lock
flock -n 9 || { echo "another run holds the lock"; exit 1; }
exec > >(tee -a $D/logs/attach3.log) 2>&1
trap 'rpm -Uvh --oldpackage --replacepkgs "$STOCK_RPM" > /dev/null; systemctl restart qubesd; echo "$(date -u +%FT%TZ) SWAP restored $(rpm -q qubes-core-dom0) on exit (boot_id $BOOT)" >> $D/SWAP.log' EXIT
BOOT=$(cat /proc/sys/kernel/random/boot_id)
wait_qubesd() { for i in $(seq 120); do qvm-ls --raw-list >/dev/null 2>&1 && return 0; sleep 1; done; return 1; }
grep -q RUN3_DONE $D/nohup.log || { echo "run3 did not finish"; exit 1; }
echo "== attach3 start $(date -u +%FT%TZ) boot_id $BOOT running $(qvm-ls --running --raw-list | wc -l)"
USB=$(qvm-usb ls 2>/dev/null | awk '$1 ~ /^sys-usb:/ && $0 !~ /e2e-/ {print $1}' | sed -n 10p)
echo "usb devices listed: $(qvm-usb ls 2>/dev/null | tail -n +2 | wc -l); usb device for the usb arm: ${USB:-none}"
for arm in main-a:$MAIN pr-a:$PR main-b:$MAIN pr-b:$PR; do
    label=${arm%%:*}; rpm=${arm#*:}
    rpm -Uvh --oldpackage --replacepkgs "$rpm" > /dev/null || { echo "install $rpm failed"; exit 1; }
    echo "$(date -u +%FT%TZ) SWAP installed $(rpm -q qubes-core-dom0) for attach-$label (boot_id $BOOT)" >> $D/SWAP.log
    systemctl restart qubesd; wait_qubesd
    qvm-shutdown --wait e2e-p855-f4 2>/dev/null
    qvm-start e2e-p855-f4 || { echo "start e2e-p855-f4 failed"; exit 1; }
    [ "$(qvm-ls --running --raw-list | wc -l)" = 30 ] || { echo "not 30 running"; exit 1; }
    sleep 5
    python3 $D/attach3.py --label attach-$label --out $D/results --frontend e2e-p855-f4 --block sys-usb:sdd \
        ${USB:+--usb $USB} --cycles 3 || { echo "attach3.py failed for $label"; exit 1; }
done
trap - EXIT
rpm -Uvh --oldpackage --replacepkgs "$STOCK_RPM" > /dev/null || echo "RESTORE FAILED"
systemctl restart qubesd; wait_qubesd
echo "$(date -u +%FT%TZ) SWAP restored $(rpm -q qubes-core-dom0) (boot_id $BOOT)" >> $D/SWAP.log
echo "ATTACH3_DONE $(date -u +%FT%TZ) installed $(rpm -q qubes-core-dom0); rpm -V: $(rpm -V qubes-core-dom0 | tr '\n' ' ')"

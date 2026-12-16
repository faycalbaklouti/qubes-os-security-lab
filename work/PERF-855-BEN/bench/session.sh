#!/bin/bash
# One benchmark session on the bare-metal host, run under the host lock.
# usage: session.sh <label> [rpm-to-install]   (no rpm: measure the installed package as it is)
set -u
D=/root/e2e/PERF-855-BEN
LABEL=$1
RPM=${2:-}
STOCK=/root/e2e/RESUBMIT-CODE-core-admin-client-w2a/stock/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
LOG=$D/logs/session-$LABEL.log
exec > >(tee -a "$LOG") 2>&1
BOOT=$(cat /proc/sys/kernel/random/boot_id)
KSM=$(cat /sys/kernel/mm/ksm/run)
echo "$(date -u +%FT%TZ) PERF-855-BEN START: benchmark session $LABEL (installed: $(rpm -q qubes-core-dom0); package to test: ${RPM:-none}), throwaway qubes e2e-p855-*, loop devices in dom0 and in e2e-p855-back, qubesd restarts for timing, holding LOCK (boot_id $BOOT, KSM run=$KSM)" >> /root/e2e/SWAP.log

if [ -n "$RPM" ]; then
    rpm -K "$STOCK" || { echo "stock rpm signature check failed"; exit 1; }
    rpm -Uvh --oldpackage --replacepkgs "$RPM" || { echo "install $RPM failed"; exit 1; }
    echo "$(date -u +%FT%TZ) PERF-855-BEN SWAP installed $(rpm -q qubes-core-dom0) (boot_id $BOOT)" >> /root/e2e/SWAP.log
    systemctl restart qubesd
    for i in $(seq 120); do qvm-ls --raw-list >/dev/null 2>&1 && break; sleep 1; done
    echo "qubesd answers after ${i}s"
fi
echo "== installed: $(rpm -q qubes-core-dom0)"
sha256sum /usr/lib/python3*/site-packages/qubes/ext/block.py /usr/lib/python3*/site-packages/qubes/ext/pci.py

bash $D/setup.sh
BACK=e2e-p855-back
SPARE=$(qvm-run -u root -p "$BACK" "losetup -j /rw/p855/disk6.img | cut -d: -f1 | xargs basename")
echo "== spare device for attach/detach timing: $BACK:$SPARE"
python3 $D/bench.py --label "$LABEL" --out "$D/results" --attach-device "$BACK:$SPARE" --restart
cp "$D/results/$LABEL.json" "$D/results/$LABEL.json.bak" 2>/dev/null
bash $D/checks.sh "$LABEL"

if [ -n "${INTEG:-}" ]; then
    echo "== integration test $INTEG with qubesd stopped $(date -u +%FT%TZ)"
    systemctl stop qubesd
    (cd / && timeout 1500 python3 -m qubes.tests.run -v "$INTEG" > "$D/results/integ-$LABEL.log" 2>&1; echo "integ exit=$?")
    systemctl start qubesd
    for i in $(seq 120); do qvm-ls --raw-list >/dev/null 2>&1 && break; sleep 1; done
    tail -15 "$D/results/integ-$LABEL.log"
    echo "test qubes left: $(qvm-ls --raw-list | grep -c '^test-')"
fi

if [ -n "$RPM" ]; then
    rpm -Uvh --oldpackage --replacepkgs "$STOCK" || echo "RESTORE FAILED"
    systemctl restart qubesd
    for i in $(seq 120); do qvm-ls --raw-list >/dev/null 2>&1 && break; sleep 1; done
    rpm -V qubes-core-dom0; echo "rpm -V exit=$?"
    echo "$(date -u +%FT%TZ) PERF-855-BEN SWAP END restored stock $(rpm -q qubes-core-dom0) (rpm -V: see session log) (boot_id $BOOT)" >> /root/e2e/SWAP.log
fi
echo "$(date -u +%FT%TZ) PERF-855-BEN END: session $LABEL done, throwaway qubes e2e-p855-* left halted for the next session (cleanup.sh removes them), LOCK released (boot_id $BOOT, KSM run=$KSM)" >> /root/e2e/SWAP.log
echo "== session $LABEL end $(date -u +%FT%TZ)"

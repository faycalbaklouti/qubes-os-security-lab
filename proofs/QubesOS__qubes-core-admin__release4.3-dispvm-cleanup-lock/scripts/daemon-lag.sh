#!/bin/bash
set -u
ts() { date -u +%FT%T.%3NZ; }
say() { echo "[$(ts)] $*"; }
say "package $(rpm -q qubes-core-dom0), boot_id $(cat /proc/sys/kernel/random/boot_id)"
qvm-create -q --class AppVM --template fedora-44-xfce --label red e2e-oqu-dvm9
qvm-prefs e2e-oqu-dvm9 template_for_dispvms True
for i in 1 2 3; do
    before=$(qvm-ls --raw-list | sort)
    ( timeout 150 qvm-run -p --dispvm=e2e-oqu-dvm9 -- true; echo "rc=$?" > /tmp/oqu-lag.rc ) &
    d=""
    for _ in $(seq 600); do
        d=$(comm -13 <(echo "$before") <(qvm-ls --raw-list | sort) | grep '^disp' | head -n 1)
        [ -n "$d" ] && break
        sleep 0.1
    done
    wait
    say "run $i: disposable $d, qvm-run $(cat /tmp/oqu-lag.rc)"
    gone_qvm=""
    for n in $(seq 100); do
        in_q=$(qvm-ls --raw-list | grep -cx "$d")
        db=$(pgrep -f "^/usr/sbin/qubesdb-daemon [0-9]+ $d\$" | wc -l)
        qx=$(pgrep -f "qrexec-daemon .* -- [0-9]+ $d( |\$)" | wc -l)
        [ -z "$gone_qvm" ] && [ "$in_q" = 0 ] && gone_qvm=$(ts)
        if [ "$in_q" = 0 ] && [ "$db" = 0 ] && [ "$qx" = 0 ]; then
            say "run $i: $d gone from qvm-ls at $gone_qvm; qubesdb-daemon and qrexec-daemon gone by sample $n (0.2 s apart)"
            break
        fi
        sleep 0.2
    done
    [ "$n" = 100 ] && say "run $i: after 20 s: qvm-ls=$in_q qubesdb-daemon=$db qrexec-daemon=$qx"
done
rm -f /tmp/oqu-lag.rc
qvm-remove -f e2e-oqu-dvm9
say "left: $(qvm-ls --raw-list | grep -c e2e-oqu) e2e-oqu qubes"

#!/bin/bash
LOG=/srv/e2e/u27v/vm/com1-boot.log
echo "== com1 lines mentioning time/tsc/hpet/S3 (last 60)"
grep -a -n -i -E "platform timer|tsc|hpet|clocksource|S3|suspend|resume|wak|Breaking|enter.*state|CPU[0-9]+ .*(up|down)|Time went|calibrat" $LOG | tail -n 60 | cut -c1-220
echo "== last 25 com1 lines"
tail -n 25 $LOG | cut -c1-220
X() { timeout 60 python3 /srv/e2e/scripts/dom0-exec.py /srv/e2e/u27v/vm/hvc1.sock "$1" 50; echo "[rc=$?]"; }
X "cat /sys/devices/system/clocksource/clocksource0/current_clocksource /sys/devices/system/clocksource/clocksource0/available_clocksource; xl dmesg | grep -i -E 'platform timer|tsc|hpet|time' | tail -n 15; wc -l /root/completion-20261212/EXP-U27-ver/runs/f1-s3-stock-1/arrivals.log; tail -n 2 /root/completion-20261212/EXP-U27-ver/runs/f1-s3-stock-1/events.log"

#!/bin/bash
cd /root/e2e/FORUM-TB-FREEZE-20261218
while pgrep -f '[c]hain9.sh' >/dev/null; do sleep 5; done
grep -q "CHAIN9 STOPPED ON FREEZE" logs/all.out && exit 0
SCREEN=1920x1200 bash scripts/batch.sh C1-firefox-esr preload 4 30 --dvm e2e-tbf-dvm-ff --app qubes.StartApp+firefox-esr --browser-bin firefox-esr --wait-sdwdate 150 --settle 10
SCREEN=1920x1200 bash scripts/batch.sh C2-debian-tb preload 4 30 --dvm e2e-tbf-deb-dvm --app qubes.StartApp+tbf-torbrowser --settle 10
SCREEN=1920x1200 bash scripts/batch.sh C3-noletterbox preload 4 30 --dvm e2e-tbf-dvm-nolb --wait-sdwdate 150 --settle 10
SCREEN=1920x1200 bash scripts/batch.sh C4-no-swrender preload 4 30 --dvm e2e-tbf-dvm-hw --wait-sdwdate 150 --settle 10
echo "CHAIN10DONE" | tee -a logs/all.out

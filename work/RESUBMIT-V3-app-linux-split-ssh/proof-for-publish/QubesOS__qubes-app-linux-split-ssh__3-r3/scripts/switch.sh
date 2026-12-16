#!/bin/bash
# Wait for the full Fedora suite on the shipped package to end, then replace the long driver with proof-v3-rest.sh.
P=/root/proof/logs/PROGRESS
until grep -q "END rc=.* run-tests.sh fedora-44-xfce 1-stock" <(tail -n 3 $P); do sleep 2; done
systemctl stop splitssh-proof-v3t
for p in $(pgrep -f '^python3 -m qubes[.]tests[.]run'); do kill "$p"; done
sleep 5
[ -f /root/proof/logs/tests-debian-13-xfce-1-stock.log ] && mv /root/proof/logs/tests-debian-13-xfce-1-stock.log /root/proof/logs/aborted-switch-tests-debian-13-xfce-1-stock.log
echo "$(date -u +%FT%TZ) SWITCH to proof-v3-rest.sh (shortened plan: no revert arm, which would install the same shipped package as arm 1; fix-commit suite on Debian only; Fedora scenarios only)" >> $P
systemd-run --unit=splitssh-proof-v3u --collect bash /root/proof/scripts/proof-v3-rest.sh

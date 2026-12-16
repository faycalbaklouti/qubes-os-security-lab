#!/bin/bash
# Wait until the Debian template install of the fix build has ended, then replace the driver with proof-v3-rest2.sh.
P=/root/proof/logs/PROGRESS
until tail -n 2 $P | grep -q "END rc=[0-9]* bash /root/proof/scripts/tpl-install.sh debian-13-xfce fix 2-fix"; do sleep 1; done
systemctl stop splitssh-proof-v3u
for p in $(pgrep -f '^python3 -m qubes[.]tests[.]run'); do kill "$p"; done
sleep 5
[ -f /root/proof/logs/tests-debian-13-xfce-2-fix.log ] && mv /root/proof/logs/tests-debian-13-xfce-2-fix.log /root/proof/logs/aborted-switch2-tests-debian-13-xfce-2-fix.log
echo "$(date -u +%FT%TZ) SWITCH to proof-v3-rest2.sh (the shipping tree's suite first; scenario waits raised to 600 s for the vault and 120 s per client call, because the 1.1.0 scenario's vault took 100 s to start its agent and the client's 30 s calls returned nothing)" >> $P
systemd-run --unit=splitssh-proof-v3w --collect bash /root/proof/scripts/proof-v3-rest2.sh

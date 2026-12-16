#!/bin/sh
set -eu
. /root/e2e/U45A2/env.sh
mkdir -p "$d/logs"
touch "$d/hold"
rm -f "$d/holder.pid"
setsid nohup flock /root/e2e/LOCK sh -c "echo \$\$ > $d/holder.pid; while [ -e $d/hold ]; do sleep 5; done" > "$d/holder.log" 2>&1 < /dev/null &
i=0
while [ ! -s "$d/holder.pid" ]; do
    i=$((i + 1))
    [ "$i" -gt 720 ] && { echo "LOCK WAIT TIMEOUT"; exit 1; }
    sleep 5
done
echo "LOCK HELD by pid $(cat "$d/holder.pid")"
swaplog "START: dom0 gets ansible, ansible-core, python3-pytest and their missing deps, qubes-ansible (1.4.3 as shipped, test builds of main 81a852b and of the fix) and qubes-ansible-tests; throwaway qubes e2e-u45a2-* and disp-mgmt-e2e-u45a2-*; qubes-prefs management_dispvm set only during the pytest runs"

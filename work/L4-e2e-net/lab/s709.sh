#!/bin/bash
# L4 lane, PR QubesOS/qubes-core-agent-linux#709 (no daemon-reload in mount-dirs.sh).
# Boot a throwaway AppVM from the template under test, normal and with custom-persist.
# usage: s709.sh <label> <template>
set -u
source /root/completion-20261212/L4/lib.sh
LABEL=$1 T=$2 VM=e2e-l4-m
ts() { date -u +%FT%TZ; }
say() { printf '\n### %s  [%s]\n' "$*" "$(ts)"; }
probe() {
  r $VM 'rpm -q qubes-core-agent; sha256sum /usr/lib/qubes/init/mount-dirs.sh
echo "[reloads requested during boot (PID 1 journal)]"; journalctl -b -o short-monotonic _PID=1 --no-pager | grep -E "Reloading requested|Reloading\.\.\.|Reload requested" ; echo "count=$(journalctl -b _PID=1 --no-pager -o cat | grep -cE "^Reloading requested")"
echo "[qubes-mount-dirs]"; systemctl show -p ActiveState -p Result -p ExecMainStatus qubes-mount-dirs | tr "\n" " "; echo
echo "[mounts]"; findmnt -n -o TARGET,SOURCE /rw /home /usr/local | sed "s/  */ /g"
echo "[flags]"; ls /run/qubes-service/ 2>/dev/null | grep -iE "persist|home|usrlocal" ; ls -d /var/run/qubes/persistent-* 2>/dev/null; echo "(end)"
echo "[failed units]"; systemctl list-units --failed --no-legend --plain | grep -v "^$" ; echo "(end)"
echo "[unit count active]"; systemctl list-units --no-legend --plain --state=active | grep -vE "dev-disk-by|^sys-" | wc -l
echo "[boot]"; systemd-analyze 2>/dev/null | head -1
echo "[home works]"; su - user -c "touch ~/l4-ok && ls ~/l4-ok"'
}
qvm-kill $VM >/dev/null 2>&1; qvm-remove -f $VM >/dev/null 2>&1
say "run $LABEL: template $T"
qvm-create -q -C AppVM -t $T -l red --prop netvm= --prop qrexec_timeout=1800 --prop memory=400 --prop maxmem=400 $VM
qvm-start -q $VM || { echo START_FAILED; exit 1; }
say "A: normal boot"
probe
qvm-shutdown --wait -q $VM
qvm-features $VM service.custom-persist 1
qvm-features $VM custom-persist.usrlocal /usr/local
qvm-start -q $VM || { echo START_FAILED; exit 1; }
say "B: custom-persist on, only /usr/local persistent"
probe
qvm-kill $VM >/dev/null 2>&1; qvm-remove -f $VM >/dev/null 2>&1
say "end $LABEL"

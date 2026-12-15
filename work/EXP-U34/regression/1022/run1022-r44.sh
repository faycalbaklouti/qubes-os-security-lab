#!/bin/bash
# EXP-U34 regression run of qubes-core-admin#1022 on the R4.4 development lab: the stock phase of the EXP-U5-ver
# run.sh with the installed packages (main here), lane names, and the lab's real X session on :0 instead of Xvnc :19.
# A throwaway qube writes 24 QubesDB values of 3000 bytes and calls qubes.FeaturesRequest; the check is whether
# dom0's admin.Events clients (qvm-start-daemon --watch and a plain listener) keep running.
set -u
K=/root/completion-20261212/EXP-U34/1022; VM=e2e-u34-atk; U=/tmp/u34-1022
mkdir -p $K $U
exec > >(tee $K/live-r44.log) 2>&1
say(){ echo; echo "### $*"; }
run(){ echo "\$ $*"; "$@" 2>&1; }
SP=$(pgrep -u user -x xfce4-session | head -1)
XA=$( [ -n "$SP" ] && tr '\0' '\n' < /proc/$SP/environ | sed -n 's/^XAUTHORITY=//p')
XA=${XA:-/home/user/.Xauthority}
start_clients(){ # $1 = phase label
  rm -f $U/qsd-$1.log $U/ev-$1.log
  runuser -u user -- bash -c "cd /tmp; DISPLAY=:0 XAUTHORITY=$XA setsid qvm-start-daemon --watch --pidfile $U/qsd-$1.pid $VM > $U/qsd-$1.log 2>&1 & echo \$! > $U/qsd-$1.ppid"
  runuser -u user -- bash -c "cd /tmp; setsid python3 $U/printer.py > $U/ev-$1.log 2>&1 & echo \$! > $U/ev-$1.ppid"
  sleep 4
  echo "qvm-start-daemon pid $(cat $U/qsd-$1.ppid), listener pid $(cat $U/ev-$1.ppid)"
}
alive(){ for n in qsd ev; do p=$(cat $U/$n-$1.ppid); if kill -0 $p 2>/dev/null; then echo "$n ($p): RUNNING"; else echo "$n ($p): EXITED"; fi; done | sed 's/^qsd/qvm-start-daemon/; s/^ev/admin.Events listener/'; }
phase(){ # $1 label
  say "[$1] start qvm-start-daemon --watch (same event loop as the session autostart --all --watch, limited to the test qube) and an admin.Events listener (as user)"
  start_clients $1
  say "[$1] attack: inside $VM as the normal user, 24 QubesDB values of 3000 bytes + qubes.FeaturesRequest"
  echo "\$ qvm-run -p $VM 'bash -s' < attack.sh"
  qvm-run -p $VM 'bash -s' < $U/attack.sh 2>&1
  sleep 5
  say "[$1] are the dom0 event clients still running?"
  alive $1
  say "[$1] normal use: restart the qube, set a feature, send a normal features request"
  run qvm-shutdown --wait --timeout 120 $VM; run qvm-start $VM
  run qvm-features $VM u5v-regression-$1 1
  echo "\$ qvm-run -p $VM 'bash -s' < valid.sh"; qvm-run -p $VM 'bash -s' < $U/valid.sh 2>&1
  sleep 3
  run qvm-features $VM supported-service.u5vtest
  run qvm-ls --raw-data --fields name,state $VM
  echo "qubes-guid for $VM (started by qvm-start-daemon): $(pgrep -af "qubes-guid.*-N $VM" | head -1 | cut -c1-120)"
  sleep 2
  say "[$1] clients after normal use"
  alive $1
  say "[$1] qvm-start-daemon log"; cat $U/qsd-$1.log
  say "[$1] admin.Events listener log"; cat $U/ev-$1.log
  pkill -u user -f "qvm-start-daemon --watch --pidfile $U" ; pkill -u user -f "$U/printer.py"; sleep 1
  qvm-features -D $VM u5v-regression-$1; qvm-features -D $VM supported-service.u5vtest
}
say "host / versions"
hostname; echo "boot_id $(cat /proc/sys/kernel/random/boot_id)"; date -u; echo "nested lab u34, KSM on at L0; X display :0, XAUTHORITY $XA"
run rpm -q qubes-core-dom0 python3-qubesadmin qubes-core-admin-client qubes-desktop-linux-manager
sha256sum /usr/lib/python3.13/site-packages/qubes/api/admin.py; echo "(main e4f81ba api/admin.py: c89eefce7fb2c8b1)"
grep -n FeaturesRequest /etc/qubes/policy.d/90-default.policy
cp $K/printer.py $K/attack.sh $K/valid.sh $U/; chown -R user $U
say "create throwaway qube"
qvm-check $VM >/dev/null 2>&1 && { qvm-kill $VM >/dev/null 2>&1; qvm-remove -f $VM; }
run qvm-create -t debian-13-xfce -l red --prop netvm= --prop memory=400 --prop maxmem=400 $VM
run qvm-start $VM
phase r44-stock
say "cleanup"
qvm-kill $VM >/dev/null 2>&1; sleep 2; qvm-remove -f $VM >/dev/null 2>&1
echo "$VM exists: $(qvm-check $VM >/dev/null 2>&1 && echo yes || echo no)"
echo "done $(date -u +%FT%TZ)"

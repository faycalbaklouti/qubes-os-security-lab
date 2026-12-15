#!/bin/bash
# EXP-U5-ver live test: qubes.FeaturesRequest with 24 x 3000 B values vs qvm-start-daemon / admin.Events clients
# phases: stock, core-dom0 with features-request filter, python3-qubesadmin with reconnect fix. Runs under /root/e2e/LOCK.
set -u
K=/root/e2e/exp-u5-ver; P=$K/rpms; VM=e2e-u5v-atk; U=/tmp/u5v
log(){ echo "$(date -u +%FT%TZ) EXP-U5-ver $*" | tee -a /root/e2e/SWAP.log; }
say(){ echo; echo "### $*"; }
run(){ echo "\$ $*"; "$@" 2>&1; }
STOCK="$P/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm $P/python3-qubesadmin-4.3.36-1.fc41.noarch.rpm $P/qubes-core-admin-client-4.3.36-1.fc41.noarch.rpm"
qrestart(){
  for d in $(xl list | awk 'NR>2{print $1}'); do pf=/var/run/qubes/qubesdb.$d.pid; [ -f $pf ] && ! kill -0 $(cat $pf) 2>/dev/null && echo "WARNING: qubesdb-daemon of running $d is gone, qubesd restart would fail"; done
  systemctl restart qubesd
  for i in $(seq 60); do qvm-ls --raw-data --fields name >/dev/null 2>&1 && break; sleep 1; done
  echo "qubesd $(systemctl is-active qubesd) (ready after ${i}s)"
}
restore(){
  say "restore stock packages"
  pkill -u user -f "qvm-start-daemon --watch --pidfile $U" ; pkill -u user -f "$U/printer.py"
  rpm -Uvh --oldpackage --replacepkgs $STOCK >/dev/null 2>&1
  pkill -u user -f "Xvnc :19"
  qrestart
  qvm-kill $VM >/dev/null 2>&1; sleep 2; qvm-remove -f $VM >/dev/null 2>&1
  run rpm -q qubes-core-dom0 python3-qubesadmin qubes-core-admin-client
  echo "rpm -V: [$(rpm -V qubes-core-dom0 python3-qubesadmin qubes-core-admin-client | tr '\n' ' ')]"
  echo "qubesd $(systemctl is-active qubesd); $VM exists: $(qvm-check $VM >/dev/null 2>&1 && echo yes || echo no)"
  log "END restored stock qubes-core-dom0 4.3.53-1 + python3-qubesadmin/qubes-core-admin-client 4.3.36-1, rpm -V=[$(rpm -V qubes-core-dom0 python3-qubesadmin qubes-core-admin-client | tr '\n' ' ')], qubesd $(systemctl is-active qubesd), boot_id $(cat /proc/sys/kernel/random/boot_id)"
}
start_clients(){ # $1 = phase label
  rm -f $U/qsd-$1.log $U/ev-$1.log
  runuser -u user -- bash -c "cd /tmp; DISPLAY=:19 setsid qvm-start-daemon --watch --pidfile $U/qsd-$1.pid $VM > $U/qsd-$1.log 2>&1 & echo \$! > $U/qsd-$1.ppid"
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
  run qvm-shutdown --wait --timeout 60 $VM; run qvm-start $VM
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
exec 9>/root/e2e/LOCK; echo "waiting for /root/e2e/LOCK $(date -u +%T)"; flock 9; echo "lock taken $(date -u +%T)"
trap restore EXIT
say "host / versions"
hostname; echo "boot_id $(cat /proc/sys/kernel/random/boot_id)"; date -u
run rpm -q qubes-core-dom0 python3-qubesadmin qubes-core-admin-client qubes-desktop-linux-manager
echo "rpm -V before: [$(rpm -V qubes-core-dom0 python3-qubesadmin qubes-core-admin-client | tr '\n' ' ')]"
echo "dom0 KSM run: $(cat /sys/kernel/mm/ksm/run 2>/dev/null)"
grep -n FeaturesRequest /etc/qubes/policy.d/90-default.policy
mkdir -p $U; cp $K/printer.py $K/attack.sh $K/valid.sh $U/; chown -R user $U
log "START create $VM (debian-13-xfce, netvm none); phases stock -> core-dom0 4.3.53-1.u5vcore -> python3-qubesadmin 4.3.36-1.u5vcli"
say "X display for qvm-start-daemon (dom0 here has no monitor; Xvnc :19 stands in for the session's :0)"
runuser -u user -- bash -c "setsid Xvnc :19 -SecurityTypes None -localhost -geometry 1280x800 > $U/xvnc.log 2>&1 &"; sleep 2; pgrep -af "Xvnc :19"
say "create throwaway qube"
qvm-check $VM >/dev/null 2>&1 && { qvm-kill $VM >/dev/null 2>&1; qvm-remove -f $VM; }
run qvm-create -t debian-13-xfce -l red --prop netvm= --prop memory=400 --prop maxmem=400 $VM
run qvm-start $VM
phase stock
say "install core-dom0 with the features-request filter"
log "SWAP qubes-core-dom0 -> 4.3.53-1.u5vcore (api/admin: do not send features-request on admin.Events), qubesd restart"
run rpm -Uvh --oldpackage $P/qubes-core-dom0-4.3.53-1.u5vcore.fc41.noarch.rpm
qrestart
run rpm -q qubes-core-dom0 python3-qubesadmin
phase core-fix
say "back to stock core-dom0, install python3-qubesadmin with the reconnect fix"
log "SWAP qubes-core-dom0 -> 4.3.53-1 stock, python3-qubesadmin+qubes-core-admin-client -> 4.3.36-1.u5vcli (events: reconnect on oversized field)"
run rpm -Uvh --oldpackage --replacepkgs $P/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
run rpm -Uvh --oldpackage $P/python3-qubesadmin-4.3.36-1.u5vcli.fc41.noarch.rpm $P/qubes-core-admin-client-4.3.36-1.u5vcli.fc41.noarch.rpm
qrestart
run rpm -q qubes-core-dom0 python3-qubesadmin qubes-core-admin-client
phase client-fix

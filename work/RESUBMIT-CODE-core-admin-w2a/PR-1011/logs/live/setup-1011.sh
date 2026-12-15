#!/bin/bash
# Qubes for QubesOS/qubes-core-admin#1011, created with the stock package and without the host lock:
# a net qube, a firewall qube behind it, an app qube with a manually set IP and one "drop" rule,
# a disposable template with a manually set IP, and two more app qubes that share one manually set IP.
set -u
source /root/e2e/RESUBMIT-CODE-core-admin-w2a/lib.sh
N=e2e-w2a-net F=e2e-w2a-fw A=e2e-w2a-a D=e2e-w2a-dvm X=e2e-w2a-x Y=e2e-w2a-y
IP=10.137.77.33
say "setup on $(hostname), boot_id $(cat /proc/sys/kernel/random/boot_id), $(rpm -q qubes-core-dom0)"
for vm in e2e-w2a-b e2e-w2a-x2 e2e-w2a-x3 $A $D $X $Y $F $N; do qvm-kill $vm >/dev/null 2>&1; qvm-remove -f $vm >/dev/null 2>&1; done
mk() { qvm-create -q -C AppVM -t fedora-44-xfce -l red --prop memory=400 --prop maxmem=400 "$@"; }
mk --prop netvm= --prop provides_network=True $N
mk --prop netvm=$N --prop provides_network=True $F
mk --prop netvm=$F $A; qvm-prefs $A ip $IP
mk --prop netvm=$F --prop template_for_dispvms=True $D; qvm-prefs $D ip 10.137.77.44
mk --prop netvm=$F $X; qvm-prefs $X ip 10.137.77.55
mk --prop netvm=$F $Y; qvm-prefs $Y ip 10.137.77.55
qvm-firewall $A del --rule-no 0; qvm-firewall $A add action=drop
say "the two qubes with one address are started and halted once each, so libvirt knows both"
for vm in $X $Y; do timeout 180 qvm-start -q $vm && echo "$vm started" && qvm-shutdown -q --wait --timeout 120 $vm && echo "$vm halted"; done
say "net qube, firewall qube and the app qube"
timeout 180 qvm-start -q $A; echo "qvm-start $A exit code: $?"
for vm in $N $F $A; do for i in $(seq 1 60); do RT=30 r $vm true >/dev/null 2>&1 && break; sleep 3; done; done
qvm-ls --raw-data --fields NAME,STATE,CLASS,NETVM,IP $N $F $A $D $X $Y
T=$(qvm-prefs $F visible_gateway)
echo "address of the net qube, used as the ping target: $T"
say "the test rig: with an accept rule the app qube reaches the net qube, with the drop rule it does not"
qvm-firewall $A del --rule-no 0; qvm-firewall $A add action=accept; sleep 3
echo "accept: $(r $A "ping -c 1 -W 2 $T >/dev/null 2>&1 && echo reply || echo 'no reply'")"
qvm-firewall $A del --rule-no 0; qvm-firewall $A add action=drop; sleep 3
echo "drop: $(r $A "ping -c 1 -W 2 $T >/dev/null 2>&1 && echo reply || echo 'no reply'")"
echo "QubesDB in $F: /qubes-firewall/$IP/0000 = $(qubesdb-read -d $F /qubes-firewall/$IP/0000 2>&1)"
r $F "nft list table ip qubes-firewall 2>&1 | sed -n 1,40p"
say "SETUP_DONE"

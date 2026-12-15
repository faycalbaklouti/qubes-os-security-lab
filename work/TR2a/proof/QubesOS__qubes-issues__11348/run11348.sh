#!/bin/bash
# qubes-issues#11348: the issue's steps on stock Qubes OS 4.3.2 dom0 (fedora-44-xfce instead of fedora-41-xfce).
D=e2e-tr2a-dvm-oom; C=e2e-tr2a-c
ts(){ date -u +%FT%TZ; }
echo "== $(ts) host: $(cat /etc/qubes-release) kernel $(uname -r) xen $(xl info | awk '/xen_version/{print $3}') ksm_run=$(cat /sys/kernel/mm/ksm/run)"
[ "$(rpm -q qubes-core-dom0)" = qubes-core-dom0-4.3.53-1.fc41.noarch ] || { echo "ABORT: qubes-core-dom0 is not stock: $(rpm -q qubes-core-dom0)"; exit 3; }
rpm -q qubes-core-dom0 qubes-core-admin-client qubes-core-qrexec-dom0; rpm -V qubes-core-dom0 | grep -v '/var/run/qubes' ; echo "rpm -V qubes-core-dom0 done"
for v in $(qvm-ls --raw-data --fields NAME,TEMPLATE --class DispVM | awk -F'|' -v d=$D '$2==d{print $1}'); do qvm-remove -f $v >/dev/null && echo "(removed leftover $v from an earlier, interrupted attempt)"; done; qvm-remove -f $D >/dev/null 2>&1 && echo "(removed leftover $D)"
echo "xl info total_memory: $(xl info | awk '/total_memory/{print $3}') MiB"
x(){ echo "\$ $*"; "$@"; echo "rc=$?"; }
x qvm-create --class=AppVM --template=fedora-44-xfce --label=red --property=template_for_dispvms=True --property=memory=999999 --property=maxmem=999999 --property=netvm= $D
dlist(){ echo "\$ qvm-ls --class DispVM  (only qubes based on $D)"; qvm-ls --raw-data --fields NAME,CLASS,STATE,TEMPLATE --class DispVM | awk -F'|' -v d=$D '$4==d'; echo "(end of list)"; }
dlist
for i in 1 2; do x qvm-run -p --dispvm=$D true 2>&1 | tail -3; done
dlist
echo "\$ grep -c 'dispvm-of-$D-like' qubes.xml -> template of each:"; for v in $(qvm-ls --raw-data --fields NAME,TEMPLATE --class DispVM | awk -F'|' -v d=$D '$2==d{print $1}'); do echo "$v: auto_cleanup=$(qvm-prefs $v auto_cleanup) in qubes.xml: $(grep -c "name=\"name\">$v<" /var/lib/qubes/qubes.xml) volumes: $(lvs --noheadings -o lv_name qubes_dom0 2>/dev/null | grep -c "vm-$v-")"; done
echo; echo "== via qrexec from a qube ($C -> @dispvm:$D)"
echo "qubes.VMShell * $C @dispvm:$D allow" > /etc/qubes/policy.d/29-e2e-tr2a.policy
qvm-create --class AppVM --template fedora-44-xfce --label green --property memory=400 --property maxmem=400 --property netvm= $C && qvm-start $C
echo "\$ qvm-run -p $C 'qrexec-client-vm @dispvm:$D qubes.VMShell </dev/null'"
qvm-run -p $C "qrexec-client-vm @dispvm:$D qubes.VMShell </dev/null; echo rc=\$?" 2>&1 | tail -3
sleep 3
dlist
echo "\$ journalctl -u qubesd (this run, dispvm lines)"; journalctl -u qubesd --since "-5min" --no-pager | grep -E "disp[0-9]+|Not enough memory|NotStarted" | tail -12
rm -f /etc/qubes/policy.d/29-e2e-tr2a.policy
echo "== $(ts) cleanup"
for v in $(qvm-ls --raw-data --fields NAME,TEMPLATE --class DispVM | awk -F'|' -v d=$D '$2==d{print $1}'); do qvm-remove -f $v && echo "removed $v"; done
qvm-remove -f $D && echo "removed $D"
qvm-shutdown --wait $C; qvm-remove -f $C && echo "removed $C"
echo "after: $(rpm -q qubes-core-dom0)"

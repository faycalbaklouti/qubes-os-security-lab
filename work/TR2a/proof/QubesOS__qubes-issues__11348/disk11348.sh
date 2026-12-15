#!/bin/bash
D=e2e-tr2a-dvm-oom
[ "$(rpm -q qubes-core-dom0)" = qubes-core-dom0-4.3.53-1.fc41.noarch ] || { echo "ABORT: not stock: $(rpm -q qubes-core-dom0)"; exit 3; }
echo "== $(date -u +%FT%TZ) $(rpm -q qubes-core-dom0): what a leftover disposable keeps on disk"
qvm-create --class=AppVM --template=fedora-44-xfce --label=red --property=template_for_dispvms=True --property=memory=999999 --property=maxmem=999999 --property=netvm= $D
echo "\$ qvm-run -p --dispvm=$D true"; qvm-run -p --dispvm=$D true 2>&1 | tail -1
V=$(qvm-ls --raw-data --fields NAME,TEMPLATE --class DispVM | awk -F"|" -v d=$D "\$2==d{print \$1}")
echo "leftover: $V"
for v in $V; do
 echo "\$ qvm-ls --raw-data --fields NAME,CLASS,STATE,TEMPLATE $v"; qvm-ls --raw-data --fields NAME,CLASS,STATE,TEMPLATE $v
 echo "\$ qvm-prefs $v auto_cleanup"; qvm-prefs $v auto_cleanup
 echo "\$ grep -c \"<property name=\\\"name\\\">$v</property>\" /var/lib/qubes/qubes.xml"; grep -c "<property name=\"name\">$v</property>" /var/lib/qubes/qubes.xml
 echo "\$ qvm-volume list $v"; qvm-volume list $v
 echo "\$ lvs --noheadings -o lv_name,lv_size qubes_dom0 | grep $v"; lvs --noheadings -o lv_name,lv_size qubes_dom0 | grep "$v" || echo "(no LVs)"
 echo "\$ ls -la /var/lib/qubes/appvms/$v"; ls -la /var/lib/qubes/appvms/$v 2>&1
 qvm-remove -f $v && echo "removed $v"
done
qvm-remove -f $D && echo "removed $D"

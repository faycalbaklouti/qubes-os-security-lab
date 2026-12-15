#!/bin/bash
D=/root/completion-20261212/EXP-U36
exec > >(tee $D/logs/d3c_recover.log) 2>&1
echo "== $(date -u +%T) boot_id=$(cat /proc/sys/kernel/random/boot_id) qubesd: $(systemctl is-active qubesd)"
echo "== qvm-ls while qubesd is down"
timeout 20 qvm-ls 2>&1 | tail -3
echo "== running domains (Xen)"
xl list | awk '{print $1, $2, $5}'
echo "== the two entries that break loading"
grep -n -B8 -A3 'name="active_template"' /var/lib/qubes/qubes.xml | grep -E 'class=|active_template|name="name"|name="template"|auto_cleanup|dispid'
echo "== manual repair: drop the active_template property of the leftover disposables"
cp -a /var/lib/qubes/qubes.xml $D/qubes.xml.broken
sed -i '/<property name="active_template">fedora-44-xfce<\/property>/d' /var/lib/qubes/qubes.xml
grep -c active_template /var/lib/qubes/qubes.xml
systemctl reset-failed qubesd
systemctl start qubesd; sleep 15
echo "qubesd: $(systemctl is-active qubesd)"
timeout 60 qvm-ls --raw-data --fields NAME,STATE,CLASS,TEMPLATE 2>&1 | grep -E 'DispVM|test-dvm'
journalctl -u qubesd --since '-40s' --no-pager -o short-iso | grep -E 'Traceback|rror|disp[0-9]+' | tail -20

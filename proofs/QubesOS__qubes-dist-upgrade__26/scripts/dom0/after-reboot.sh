#!/bin/bash
# After a reboot of the upgraded system: what the devices file holds and what LVM in dom0 reads.
set -u
T=/root/t
. $T/lib.sh
wait_written sys-net; wait_written work
bash $T/observe.sh AFTER-A-REBOOT
echo "## lvmdevices --check"; lvmdevices --check 2>&1; echo "rc=$?"
echo "## volume groups other than qubes_dom0 in the lvs command that qubesd runs:"
lvm lvs --noheadings -o vg_name,lv_name,lv_attr "${NH[@]}" 2>&1 | grep -v -E '^ *qubes_dom0 ' || echo "(none)"

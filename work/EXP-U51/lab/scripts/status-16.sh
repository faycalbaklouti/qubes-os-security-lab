#!/bin/bash
exec 2>&1
echo "=== EXP-U51 status-16 $(date -u +%FT%TZ) host=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) (nested lab u51 on aws4, KSM on at L0)"
n=80-vmupdate; echo "== $n $(ls /root/completion-20261212/EXP-U51/logs/$n.done 2>/dev/null)"; sed -n '/ARM 3/,$p' /root/completion-20261212/EXP-U51/logs/$n.log | cut -c1-200 | tail -n 20; for q in sys-net sys-firewall sys-usb; do echo "$q servicevm=$(qvm-features $q servicevm 2>/dev/null) provides_network=$(qvm-prefs $q provides_network) restart-after-update=$(qvm-features $q restart-after-update 2>/dev/null)"; done; qvm-features fedora-44-xfce | grep -i -E "update|last" 

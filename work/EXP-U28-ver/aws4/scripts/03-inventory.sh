#!/bin/bash
echo "== EXP-U28-ver inventory: dom0 hostname=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
cat /etc/qubes-release; uname -r; xl info | grep -E "xen_version|xen_extra|total_memory|free_memory"
rpm -q qubes-core-dom0 qubes-core-qrexec-dom0 qubes-core-admin-client qubes-manager qubes-core-dom0-linux qubes-gui-daemon scrypt tar gzip python3-qubesadmin gnupg2 qubes-release 2>&1
echo "== qubes"; qvm-ls --raw-data --fields name,class,state,template,netvm,memory,maxmem,autostart 2>&1 | column -t -s '|'
echo "== templates feature"; for t in $(qvm-ls --raw-list --class TemplateVM 2>/dev/null); do echo "$t: $(qvm-features $t template-release 2>/dev/null) os=$(qvm-features $t os-distribution 2>/dev/null)-$(qvm-features $t os-version 2>/dev/null)"; done
echo "== dom0 memory/disk"; free -m | sed -n 1,2p; df -h / | tail -1; lvs --noheadings -o lv_name,lv_size,data_percent qubes_dom0/vm-pool 2>/dev/null
echo "== policy dir"; ls -la /etc/qubes/policy.d/ /etc/qubes-rpc/policy/ 2>&1 | head -40
echo "== keys"; ls /etc/pki/rpm-gpg/ 2>&1
echo "== global"; qubes-prefs default_template default_netvm updatevm clockvm default_dispvm 2>&1
echo "== X"; pgrep -a Xorg | cut -c1-160; loginctl list-sessions --no-legend 2>&1 | head

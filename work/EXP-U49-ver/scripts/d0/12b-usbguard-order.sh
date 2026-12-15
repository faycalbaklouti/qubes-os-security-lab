#!/bin/bash
echo "### 12b-usbguard-order $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
systemctl cat usbguard.service 2>/dev/null | grep -E '^# /|Before=|After=|DefaultDependencies|WantedBy|RequiredBy'
systemctl cat systemd-ask-password-wall.path 2>/dev/null | grep -E '^# /'
rpm -qf $(systemctl show -p FragmentPath --value usbguard.service) $(systemctl show -p DropInPaths --value usbguard.service) 2>&1 | sort -u
systemctl show -p After --value usbguard.service | tr ' ' '\n' | grep -E 'tmpfiles|local-fs|sysinit|basic' 
journalctl -b -q --no-pager | grep -E 'ordering cycle|deleted to break' | head -4
findmnt -t zfs -o TARGET,SOURCE | head

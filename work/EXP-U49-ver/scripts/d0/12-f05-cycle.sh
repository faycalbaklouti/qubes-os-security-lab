#!/bin/bash
echo "### 12-f05-cycle $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) kernel=$(uname -r) env=nested-lab-u49v-on-aws3 KSM=on-at-L0"
rpm -q zfs systemd
journalctl -b -q --no-pager -o short-iso | grep -E 'ordering cycle|Found dependency on|deleted to break' | head -20
for u in zfs-import-cache.service zfs-mount.service cryptsetup.target systemd-ask-password-wall.path; do
  echo "--- $u"; systemctl show -p After -p Before -p DefaultDependencies "$u" | sed 's/^/  /' | cut -c1-400
done
systemctl cat systemd-ask-password-wall.path 2>/dev/null | grep -v '^#' | grep -v '^$'
cat /etc/crypttab 2>/dev/null | sed 's/^/crypttab: /'
systemctl is-active zfs-mount.service cryptsetup.target zfs-import-cache.service | paste -sd' '

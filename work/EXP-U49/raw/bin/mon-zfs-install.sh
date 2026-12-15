#!/bin/bash
S="ssh -o BatchMode=yes -o ControlMaster=no -o ControlPath=none -o ConnectTimeout=20"
while :; do
  out=$($S e2e1 'timeout 40 ssh -F /srv/e2e/u49/vm/mux/ssh_config -o ControlMaster=no -S /srv/e2e/u49/vm/mux/dom0.cm dom0-master "tail -2 /root/exp-u49/logs/zfs-install.log" < /dev/null' 2>&1 | tr '\n' ' ' | cut -c1-160)
  echo "$(date -u +%T) $out"
  case "$out" in *INSTALL_DONE*) echo "ZFS_INSTALL_READY"; exit 0;; esac
  sleep 45
done

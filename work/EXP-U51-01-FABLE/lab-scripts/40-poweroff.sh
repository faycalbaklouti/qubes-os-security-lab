#!/bin/bash
date -u +%FT%TZ
rpm -q qubes-mgmt-salt-dom0-virtual-machines
qvm-ls --no-spinner --fields NAME,STATE | grep -E "sys-gui|created-from-gui|^test " || echo "no sys-gui, no created-from-gui, no test qube"
qvm-shutdown --all --wait --timeout 180 2>&1 | tail -3
sync
(sleep 5; systemctl poweroff) > /dev/null 2>&1 &
echo POWEROFF_REQUESTED

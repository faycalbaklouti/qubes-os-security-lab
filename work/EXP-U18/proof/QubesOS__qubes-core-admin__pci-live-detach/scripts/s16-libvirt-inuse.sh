#!/bin/bash
# EXP-U18 S16: after a successful live PV detach, why does the next start say "in use by driver xenlight"?
say(){ echo; echo "### $(date -u +%H:%M:%S) $*"; }
. /root/u18/env.sh
for d in 0000:00:05.0 0000:00:06.0; do echo "$d dom0 driver: $(basename $(readlink /sys/bus/pci/devices/$d/driver 2>/dev/null) 2>/dev/null)"; done
say "xl pci-assignable-list"; xl pci-assignable-list
say "libvirt libxl driver log around the detaches and the failed start"
grep -E '2026-12-13 00:0[4-6]' /var/log/libvirt/libxl/libxl-driver.log | cut -c1-260 | tail -15
journalctl -u virtxend --since '2026-12-13 00:04:30' --no-pager -o short-iso | cut -c1-260 | tail -12
say "qubes state"; qvm-ls --raw-data --fields NAME,STATE,VIRT_MODE | grep e2e-u18; qvm-device pci list --assignments e2e-u18-pv | grep -v attached
say "restart virtxend (drops libvirt's in-memory active hostdev list), then start the PV qube again"
systemctl restart virtxend; sleep 3; systemctl is-active virtxend
qvm-start e2e-u18-pv; echo "start rc=$?"
guest(){ for i in $(seq 1 30); do n=$(qvm-run -p -u root $1 'ls /sys/bus/pci/devices | wc -l' </dev/null); [ "${n:-0}" -gt 0 ] && break; sleep 1; done
  qvm-run -p -u root $1 'for d in /sys/bus/pci/devices/*; do [ -e "$d" ] || continue; b=$(basename $d); echo "$b $(cat $d/vendor):$(cat $d/device) driver=$(basename $(readlink $d/driver 2>/dev/null) 2>/dev/null)"; done; ip -br link | grep -v "^lo"' </dev/null; }
guest e2e-u18-pv
for d in 0000:00:05.0 0000:00:06.0; do echo "$d dom0 driver: $(basename $(readlink /sys/bus/pci/devices/$d/driver 2>/dev/null) 2>/dev/null)"; done

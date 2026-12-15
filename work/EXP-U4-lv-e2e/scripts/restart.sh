#!/bin/bash
# next start of the same qube after the failed detach (qubesd re-defines the libvirt domain)
VM=e2e-u4lv-pci
say(){ echo; echo "### $(date -u +%H:%M:%S) $*"; }
systemctl show -p MainPID,NRestarts,ActiveState virtxend
say "virsh dumpxml --inactive $VM (persistent definition)"
virsh -c xen:/// dumpxml --inactive $VM | grep -c "<hostdev" | sed 's/^/hostdevs in persistent XML: /'
say "qvm-start $VM"
S=$(date +%s); qvm-start $VM; echo "start rc=$? ($(( $(date +%s)-S ))s)"
sleep 3
say "virtxend after the start"
systemctl show -p MainPID,NRestarts,ActiveState virtxend
journalctl -u virtxend --since "-3min" --no-pager -o cat | grep -E "SEGV|ABRT|dumped|free\(\)|double|corrupt|Main process|Failed" | tail -6
coredumpctl list virtxend --no-pager --since "-4min" 2>&1 | tail -2
for f in /var/log/libvirt/u4lv-asan.*; do [ -f "$f" ] && case "$f" in *.seen) ;; *) say "ASan report $f"; grep -v "^$" "$f" | head -60; mv "$f" "$f.seen";; esac; done
qvm-ls --raw-data --fields NAME,STATE $VM

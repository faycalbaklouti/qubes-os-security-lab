#!/bin/bash
L=/root/completion-20261212/IF10
exec > >(tee -a $L/02-inspect.log) 2>&1
echo "== 02-inspect $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
xl list
HVM=e2e-if10-hvm
XID=$(xl domid $HVM); SXID=$(xl domid $HVM-dm)
echo "hvm xid=$XID stubdom xid=$SXID qubes-stubdom_xid=$(qvm-prefs $HVM stubdom_xid) fwa=$(xl domid e2e-if10-fwa) fwb=$(xl domid e2e-if10-fwb) sys-net=$(xl domid sys-net)"
echo "-- xl network-list $HVM"; xl network-list $HVM
echo "-- xl network-list $HVM-dm"; xl network-list $HVM-dm
echo "-- xenstore stubdom device/vif"; xenstore-ls -f /local/domain/$SXID/device/vif 2>&1 | head -12
echo "-- xenstore guest device/vif state"; xenstore-read /local/domain/$XID/device/vif/0/state 2>&1
echo "-- libvirt interface"; virsh dumpxml $HVM | grep -A8 '<interface'
echo "-- guest view"
qvm-run -p -u root $HVM 'cat /proc/cmdline; ip -br link; ip -br addr; for i in /sys/class/net/*; do echo "$i $(readlink $i/device/driver 2>/dev/null)"; done; command -v tcpdump curl nc ncat python3' 2>&1
echo "-- fwa view"
qvm-run -p -u root e2e-if10-fwa 'ip -br link; ip -br addr; command -v tcpdump; nft list set ip qubes allowed 2>&1 | grep -A4 elements' 2>&1
echo "== 02-inspect end"

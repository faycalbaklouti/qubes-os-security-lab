#!/bin/bash
# XL-003 X44-0020-01 and V-002-01: run the hvm32pae XTF test xl003-pae-l3 as a PVH domain.
# usage: run-pae.sh TAG
set -u
. /root/xl003/common.sh
tag=$1
name=xl003-pae-l3-$tag
out=$X/logs/$name.console
exec > >(tee "$X/logs/$name.log") 2>&1

hdr
sed -e "s/@NAME@/$name/" "$X/cfg/pae.cfg.in" > "$X/cfg/$name.cfg"
cat "$X/cfg/$name.cfg"
xl dmesg -c > /dev/null
xl create -p "$X/cfg/$name.cfg" || exit 1
echo "== $name domid $(xl domid "$name") created $(date -u +%T)"
timeout 300 xl console "$name" > "$out" 2>&1 &
cons=$!
xl unpause "$name"
wait $cons
echo "== console closed $(date -u +%T)"
cat "$out"
xl domid "$name" > /dev/null 2>&1 && { echo "== $name still running, destroying"; xl destroy "$name"; }
echo "== Xen console ring since the domain was created:"
xl dmesg
xl list

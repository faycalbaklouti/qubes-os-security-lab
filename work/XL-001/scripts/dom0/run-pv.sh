#!/bin/bash
# XL-001: run one PV XTF test domain and report what is left of it afterwards.
# usage: run-pv.sh oldgt|gtleak TAG EXTRA   (EXTRA is the guest command line: lead, control, n=4, ...)
set -u
. /root/xl001/common.sh
test=$1 tag=$2 extra=$3
name=xl001-$test-$tag
mkdir -p "$X/logs"
log=$X/logs/$name.log
out=$X/logs/$name.console
exec > >(tee "$log") 2>&1

hdr
sed -e "s/@NAME@/$name/" -e "s/@EXTRA@/$extra/" "$X/cfg/$test.cfg.in" > "$X/cfg/$name.cfg"
cat "$X/cfg/$name.cfg"
echo "== free_memory before: $(xl info free_memory) MiB"

xl create -p "$X/cfg/$name.cfg" || exit 1
domid=$(xl domid "$name")
echo "== $name domid $domid created $(date -u +%T)"
timeout 300 xl console "$name" > "$out" 2>&1 &
cons=$!
xl unpause "$name"

if [ "$test" = oldgt ]; then
    wait_line "$out" '^(Fail|Success|Error)' 120
    cat "$out"
    sync
    echo "== $(date -u +%T) writing data/xl001 = go; the domain powers off and is destroyed next"
    xenstore-write "/local/domain/$domid/data/xl001" go
fi

wait $cons
echo "== console closed $(date -u +%T)"
cat "$out"
xl domid "$name" > /dev/null 2>&1 && { echo "== $name still running, destroying"; xl destroy "$name"; }

echo "== xl list after destroy"
xl list
dump_key q "$X/logs/$name.q"
echo "== debug key q, domain $domid"
show_dom "$domid" "$X/logs/$name.q" | grep -E 'General information|refcnt=|nr_pages=' || echo "== domain $domid not in the q dump"
echo "== free_memory after: $(xl info free_memory) MiB"

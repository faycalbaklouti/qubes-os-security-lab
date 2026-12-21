#!/bin/bash
# XL-003 X44-0011-02: start the PV test domain xl003-msileak paused, make it the device-model
# domain of QUBE (what libxl does for a stub domain), then let it make CALLS PHYSDEVOP_map_pirq
# calls (type MSI, index -1) on PIRQ of QUBE. usage: run-msileak.sh TAG LABEL QUBE PIRQ CALLS
set -u
. /root/xl003/common.sh
tag=$1 label=$2 qube=$3 pirq=$4 calls=$5
name=xl003-msileak-$tag-$label
out=$X/logs/$name.console
exec > >(tee "$X/logs/$name.log") 2>&1

hdr
tid=$(xl domid "$qube") || exit 1
echo "== target $qube domid $tid, pirq $pirq, $calls calls"
sed -e "s/@NAME@/$name/" -e "s/@EXTRA@/target=$tid pirq=$pirq calls=$calls/" \
    "$X/cfg/msileak.cfg.in" > "$X/cfg/$name.cfg"
cat "$X/cfg/$name.cfg"
xl create -p "$X/cfg/$name.cfg" || exit 1
domid=$(xl domid "$name")
echo "== $name domid $domid created $(date -u +%T)"
python3 "$X/set_target.py" "$domid" "$tid" || { xl destroy "$name"; exit 1; }
timeout 600 xl console "$name" > "$out" 2>&1 &
cons=$!
xl unpause "$name"
wait $cons
echo "== console closed $(date -u +%T)"
cat "$out"
xl domid "$name" > /dev/null 2>&1 && { echo "== $name still running, destroying"; xl destroy "$name"; }
echo "== domains after the run:"
xl list

#!/bin/bash
# XL-001: observer domain B (xl001-dummy-b) first, sender domain A (xl001-dummy-a) once B is
# ready, with debug-key q and e dumps before and after A. usage: run-dummy.sh TAG
set -u
. /root/xl001/common.sh
tag=$1
mkdir -p "$X/logs"
log=$X/logs/dummy-$tag.log
bout=$X/logs/dummy-$tag-b.console
aout=$X/logs/dummy-$tag-a.console
exec > >(tee "$log") 2>&1

hdr
xl list

xl create -p "$X/cfg/xl001-dummy-b.cfg" || exit 1
b=$(xl domid xl001-dummy-b)
echo "== B domid $b created $(date -u +%T)"
timeout 600 xl console xl001-dummy-b > "$bout" 2>&1 &
cons=$!
xl unpause xl001-dummy-b
wait_line "$bout" 'B: READY' 120 || { cat "$bout"; xl destroy xl001-dummy-b; exit 1; }

echo "== $(date -u +%T) debug keys before A"
dump_key q "$X/logs/dummy-$tag-before.q"
dump_key e "$X/logs/dummy-$tag-before.e"
show_dom "$b" "$X/logs/dummy-$tag-before.q" | grep -E 'General information|VCPU(0|32):'
show_dom "$b" "$X/logs/dummy-$tag-before.e"

echo "== $(date -u +%T) start A"
xl create -p "$X/cfg/xl001-dummy-a.cfg" || exit 1
a=$(xl domid xl001-dummy-a)
echo "== A domid $a"
timeout 120 xl console xl001-dummy-a > "$aout" 2>&1 &
acons=$!
xl unpause xl001-dummy-a
wait $acons
echo "== $(date -u +%T) A finished"
cat "$aout"

wait_line "$bout" 'B: phase 2 done' 330

echo "== $(date -u +%T) debug keys after A"
dump_key q "$X/logs/dummy-$tag-after.q"
dump_key e "$X/logs/dummy-$tag-after.e"
show_dom "$b" "$X/logs/dummy-$tag-after.q" | grep -E 'General information|VCPU(0|32):'
show_dom "$b" "$X/logs/dummy-$tag-after.e"

xenstore-write "/local/domain/$b/data/xl001" done
wait $cons
echo "== $(date -u +%T) B finished"
cat "$bout"
xl list

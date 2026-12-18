#!/bin/bash
# Bare-metal A/B of the qubes.xml load (dom0 as root, read-only): stock and fix trees of qubes/ on PYTHONPATH,
# copies of qubes.xml with N qubes loaded in offline mode by inproc.py, fresh process per run, arms alternated
# for ROUNDS rounds (stock, fix, stock, fix, ...). Nothing on the system changes: no package swap, no qubesd
# restart, no qube created. usage: [SIZES="116 316"] [OUT=<dir>/results] bm-ab.sh <dir with stock/ fix/ inproc.py
# synth-store.py> <rounds>
set -u
D=$1
ROUNDS=$2
SIZES=${SIZES:-116 316}
O=${OUT:-$D/results}
mkdir -p "$O"
{
echo "== bm-ab start $(date -u +%FT%TZ) host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) ksm_run $(cat /sys/kernel/mm/ksm/run 2>/dev/null) $(rpm -q qubes-core-dom0 python3 | tr '\n' ' ')"
echo "cpu: $(grep -m1 'model name' /proc/cpuinfo | cut -d: -f2) nproc $(nproc); load $(cat /proc/loadavg)"
for arm in stock fix; do echo "$arm tree: $(cat "$D/$arm/TREE") qubes/app.py sha256 $(sha256sum "$D/$arm/qubes/app.py" | cut -c1-16)"; done
for n in $SIZES; do
    [ -f "$D/store-$n.xml" ] || python3 "$D/synth-store.py" /var/lib/qubes/qubes.xml vault "$n" "$D/store-$n.xml" \
        || { echo "BM_SETUP_FAILED store-$n.xml"; exit 1; }
    echo "store-$n.xml sha256 $(sha256sum "$D/store-$n.xml" | cut -c1-16)"
done
for r in $(seq 1 "$ROUNDS"); do
    for n in $SIZES; do
        for arm in stock fix; do
            PYTHONPATH="$D/$arm" python3 "$D/inproc.py" --offline --store "$D/store-$n.xml" \
                --label "bm-$arm-$n-r$r" --out "$O" --runs 10 | grep -E "load ms|calls during" | sed "s/^/$arm $n r$r /"
        done
    done
    echo "round $r done $(date -u +%FT%TZ) load $(cat /proc/loadavg)"
done
echo "== bm-ab end $(date -u +%FT%TZ)"
} 2>&1 | tee "$O/bm-ab.log"

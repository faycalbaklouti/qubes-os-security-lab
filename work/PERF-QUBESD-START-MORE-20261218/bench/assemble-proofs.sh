#!/bin/bash
# Fill the three proof folders with the lab and bare-metal results, replacing host and lane names in the copies.
# usage: assemble-proofs.sh
set -eu
S=/srv/lanes/PERF-QUBESD-START-MORE-20261218
R=$S/out/results
for name in QubesOS__qubes-core-admin__entry-points-once QubesOS__qubes-core-admin__domains-sort-key QubesOS__qubes-core-admin__netvm-loop-walk; do
    P=$S/out/proof/$name
    rm -rf "$P/results/lab" "$P/results/bare-metal"
    mkdir -p "$P/results/lab" "$P/results/bare-metal"
    cp -r "$R/lab/ab-main4" "$P/results/lab/"
    [ -d "$R/lab/inproc" ] && cp -r "$R/lab/inproc" "$P/results/lab/"
    cp "$R/bare-metal/bm-ab.log" "$P/results/bare-metal/"
    case $name in
        *domains-sort-key) cp -r "$R/lab/ab-on1046" "$R/lab/ab-sk2" "$P/results/lab/" ;;
        *netvm-loop-walk) [ -d "$R/lab/loop" ] && cp -r "$R/lab/loop" "$P/results/lab/" ;;
    esac
    rm -f "$P/results/lab/inproc/qubes-316.xml" "$P/results/lab/inproc/store-"*.xml "$P/results/lab/loop/qubes-loop.xml"
    find "$P" -name '*.prof' -delete
    grep -rlI -E "amd1bm|REV-1045-BEN-20261218|/root/e2e/PERF-QUBESD-START-MORE-20261218|qubes-lab-aws2|<cloud-host>" "$P" | while read -r f; do
        sed -i -e 's/amd1bm/bare-metal-host/g' -e 's/REV-1045-BEN-20261218/another test lane/g' \
            -e 's#/root/e2e/PERF-QUBESD-START-MORE-20261218#/root/bench#g' \
            -e 's/qubes-lab-aws2/build-host/g' -e 's/<cloud-host>/lab-host/g' "$f"
    done
    echo "$name: $(find "$P" -type f | wc -l) files, $(du -sh "$P" | cut -f1)"
done

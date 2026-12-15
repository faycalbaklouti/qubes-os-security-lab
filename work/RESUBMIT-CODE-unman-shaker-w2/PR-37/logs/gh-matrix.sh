#!/bin/bash
# Container matrix for unman/shaker#37: the formula's rpm --import and dnf install steps, per Fedora release and key-file variant.
set -u
W=/srv/lanes/RESUBMIT-CODE-unman-shaker-w2/tmp/work
OUT=$W/gh-matrix; mkdir -p $OUT
echo "host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) start $(date -u +%FT%TZ)" > $OUT/host.txt
for rel in 42 43 44; do
  ( mkdir -p $W/dnfcache-$rel
    podman pull -q registry.fedoraproject.org/fedora:$rel > $OUT/pull-$rel.txt 2>&1
    for var in main pr asc-only; do
      { echo "=== fedora:$rel variant=$var $(date -u +%FT%TZ)"
        timeout 1500 podman run --rm --network=host -v $W/gh-variants/$var:/v:ro -v $W/gh-inner.sh:/inner.sh:ro -v $W/dnfcache-$rel:/var/cache/libdnf5 registry.fedoraproject.org/fedora:$rel bash /inner.sh
        echo "podman-rc=$? end $(date -u +%FT%TZ)"; } > $OUT/f$rel-$var.log 2>&1
    done ) &
done
wait
echo "end $(date -u +%FT%TZ)" >> $OUT/host.txt
echo GH-MATRIX-DONE

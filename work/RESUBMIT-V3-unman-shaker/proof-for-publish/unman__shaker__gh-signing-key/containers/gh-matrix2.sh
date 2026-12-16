#!/bin/bash
set -u
W=/srv/lanes/RESUBMIT-CODE-unman-shaker-w2/tmp/work
OUT=$W/gh-matrix; mkdir -p $OUT
for rel in 42 43 44; do
  ( for spec in reverted:0 main:1 pr:1; do
      var=${spec%%:*}; skip=${spec##*:}; tag=$var; [ "$skip" = 1 ] && tag=$var-noimport
      { echo "=== fedora:$rel variant=$tag $(date -u +%FT%TZ)"
        timeout 1500 podman run --rm --network=host -e SKIP_IMPORT=$skip -v $W/gh-variants/$var:/v:ro -v $W/gh-inner.sh:/inner.sh:ro -v $W/dnfcache-$rel:/var/cache/libdnf5 registry.fedoraproject.org/fedora:$rel bash /inner.sh
        echo "podman-rc=$? end $(date -u +%FT%TZ)"; } > $OUT/f$rel-$tag.log 2>&1
    done ) &
done
wait
echo GH-MATRIX2-DONE

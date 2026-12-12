#!/bin/bash
L=/srv/qubes-lab/runs/B2B
cd $L
for spec in "usbproxy usbproxy-main 41" "usbproxy usbproxy-pr65 41" "qvc qvc-main 44" "qvc qvc-pr48 44" "cal cal-fix05 44" "cal cal-fix24 44"; do
  set -- $spec
  echo "=== $2 $(date -u +%T)"
  nice -n 19 podman run --rm -v $L/build:/b:Z -v $L/inner.sh:/inner.sh:ro registry.fedoraproject.org/fedora:$3 bash /inner.sh $1 $2 > $L/build/$2.out 2>&1; echo "rc=$?"
  tail -5 $L/build/$2.out
done
echo ALLDONE

#!/bin/bash
cd /srv/lanes/ARCH-XORG26-20261218/build
for job in 4.3:w43 devel:wmain; do
  q=${job%%:*}; wt=${job##*:}
  nice -n 19 podman run --rm --name archxorg26-$wt --cpus 4 -v /srv/lanes/ARCH-XORG26-20261218/build:/work:Z docker.io/library/archlinux:base-devel bash /work/container-build.sh $q $wt &
done
wait
echo "both builds finished $(date -u +%FT%TZ)"

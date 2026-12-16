#!/bin/bash
# usage: build.sh <commit> <dist-suffix>; builds qubes-db for fc41 (dom0) and fc44 (qube)
set -euo pipefail
B=/srv/lanes/RESUBMIT-V3-core-qubesdb/work/build
REPO=/srv/lanes/RESUBMIT-V3-core-qubesdb/tmp/qdb
commit=$1 dist=$2
for fv in 41 44; do
  podman image exists localhost/rv3qdb-f$fv || podman build -q -t localhost/rv3qdb-f$fv -f $B/img/Containerfile.f$fv $B/img
  out=$B/out/$dist-f$fv; rm -rf $out; mkdir -p $out
  stage=$B/stage-$dist-f$fv; rm -rf $stage
  git clone -q --no-local --no-checkout $REPO $stage && git -C $stage checkout -q --detach $commit
  podman run --rm --cpus 4 --memory 4g -v $stage:/src:ro -v $out:/out -v $B/img/qb-scripts:/qb:ro -v $B/in-container.sh:/ic.sh:ro \
    localhost/rv3qdb-f$fv bash /ic.sh ".fc$fv.$dist" rpm_spec/qubes-db.spec rpm_spec/qubes-db-$( [ $fv = 41 ] && echo dom0 || echo vm ).spec \
    > $out/build.out 2>&1 && echo "BUILD $dist f$fv OK" || { echo "BUILD $dist f$fv FAIL"; tail -30 $out/build.out; }
  rm -rf $stage
done

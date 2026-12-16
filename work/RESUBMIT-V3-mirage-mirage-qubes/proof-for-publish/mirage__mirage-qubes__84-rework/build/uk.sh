#!/bin/bash
# usage: uk.sh <name> <peer|fw> <mirage-qubes commit>
N=$1; S=$2; MQ=$3; B=.; T=$B/uk/$N
rm -rf $T; mkdir -p $T $B/kernels
if [ $S = peer ]; then cp $B/peer-src/* $T/; TGT=build; else cp -a $B/fw/. $T/; TGT=unikernel; fi
INNER="opam exec -- sh -exc 'opam pin add -yn mirage-qubes.2.1.0 git+file:///mq#$MQ && opam pin add -yn mirage-qubes-ipv4.2.1.0 git+file:///mq#$MQ && cd /tmp/orb-build && mirage configure -t xen --extra-repos=opam-overlays:https://github.com/dune-universe/opam-overlays.git#632df22c65362cb34fd792f701d7d2a6518cdb60 && make depend && make $TGT'"
timeout 5400 nice podman run --rm --network=host --name rv3mq-$N -v $T:/tmp/orb-build:Z -v <mirage-qubes clone>:/mq:ro localhost/l6-dnshole-builder sh -c "$INNER" > $B/build-$N.log 2>&1
echo "build $N rc=$?" >> $B/build-$N.log
for f in $T/dist/*.xen; do cp $f $B/kernels/$N.xen; done
cp $T/mirage/*.opam.locked $B/kernels/$N.opam.locked 2>/dev/null
sha256sum $B/kernels/$N.xen >> $B/build-$N.log
grep -h -E "mirage-qubes" $T/mirage/*.opam.locked | head -3 >> $B/build-$N.log

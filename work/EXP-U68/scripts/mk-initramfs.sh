#!/bin/bash
# usage: mk-initramfs.sh <tools-version> <out.cpio.gz>
set -eu
L=/srv/lanes/EXP-U68/live; v=$1; out=$2
I=$(mktemp -d /srv/lanes/EXP-U68/live/irfs.XXXX)
mkdir -p $I/{bin,sbin,proc,sys,dev,run,tmp,etc/xen,tests,lib/xenmods,var/log,var/lib,usr/lib64}
cp /bin/busybox $I/bin/busybox
cp -a $L/root-$v/usr $I/
rm -rf $I/usr/share $I/usr/lib/debug $I/usr/src
cp -a $L/root-$v/etc/xen $I/etc/ 2>/dev/null || true
cp -L $L/libs-$v/*.so* $I/usr/lib64/
ln -s usr/lib64 $I/lib64
for m in xen-evtchn xen-gntdev xen-gntalloc xen-privcmd xenfs; do find $L/mods -name "$m.ko*" -exec cp {} $I/lib/xenmods/ \; ; done
ls $I/lib/xenmods
: > $I/tests/list
for env in hvm64 hvm32; do
  for t in ${TESTS:-gfn-bounds example}; do
    n=$t-$env; cp $L/xtf/tests/$t/test-$env-$t $I/tests/
    printf 'name = "%s"\ntype = "pvh"\nkernel = "/tests/test-%s-%s"\nmemory = 32\nvcpus = 1\non_crash = "preserve"\n' $n $env $t > $I/etc/xen/$n.cfg
    echo $n >> $I/tests/list
  done
done
cp $L/xdom-init $I/init; chmod 755 $I/init
(cd $I && find . | cpio -o -H newc --quiet | gzip -6) > $out
rm -rf $I
ls -la $out; sha256sum $out

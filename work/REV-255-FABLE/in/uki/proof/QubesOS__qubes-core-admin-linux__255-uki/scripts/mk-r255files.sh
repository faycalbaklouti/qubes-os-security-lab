#!/bin/bash
set -eu
W=/srv/qubes-lab/runs/REV-255-UKI; VM=/srv/e2e/r255b/vm; D=$W/build/r255files
rm -rf $D; mkdir -p $D
cp $W/build/patched/qubes-core-dom0-linux-4.3.26-1.1.r255.fc41.x86_64.rpm $W/build/patched/qubes-core-dom0-linux-kernel-install-4.3.26-1.1.r255.fc41.x86_64.rpm $D/
cp $W/bin/btrfs-test.sh $D/
rm -f $VM/files.img; mke2fs -q -t ext4 -L R255FILES -d $D $VM/files.img 32M
sha256sum $D/*

#!/bin/bash
set -e
L=/srv/qubes-lab/runs/completion-20261212/EXP-U2-ver; T=$L/work/src; rm -rf $T; mkdir -p $T/orig
for r in qubes-core-admin qubes-app-linux-usb-proxy qubes-core-admin-client; do
  mkdir -p $T/$r; git -C $L/build/$r archive u2v-main | tar -x -C $T/$r
  echo "$r u2v-main $(git -C $L/build/$r rev-parse --short u2v-main) on upstream main $(git -C $L/build/$r rev-parse --short origin/main)" > $T/$r/COMMIT
done
git -C $L/build/qubes-core-admin show origin/main:qubes/ext/block.py > $T/orig/block.py
git -C $L/build/qubes-core-admin show origin/main:templates/libvirt/devices/block.xml > $T/orig/block.xml
git -C $L/build/qubes-app-linux-usb-proxy show origin/main:qubesusbproxy/core3ext.py > $T/orig/core3ext.py
tar -C $L/work -czf $L/work/src.tgz src; ls -la $L/work/src.tgz

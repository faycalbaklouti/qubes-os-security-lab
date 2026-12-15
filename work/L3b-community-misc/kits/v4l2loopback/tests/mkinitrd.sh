#!/bin/bash
# Builds a tiny initramfs: static busybox, static poc, mc/videodev from the host kernel, and both v4l2loopback builds.
set -euo pipefail
L=/srv/qubes-lab/runs/completion-20261212/L3b-community-misc; T=$L/kits/v4l2loopback/tests; R=$L/work/rootfs; KV=7.0.0-1018-aws
rm -rf "$R"; mkdir -p "$R"/{bin,proc,sys,dev,ko}
cp /usr/bin/busybox "$R/bin/"; for a in $(/usr/bin/busybox --list | grep -vx busybox); do ln -sf busybox "$R/bin/$a"; done
cp "$T/init" "$T/poc" "$R/"; chmod +x "$R/init"
for m in media/mc/mc media/v4l2-core/videodev; do zstd -q -d -c /lib/modules/$KV/kernel/drivers/$m.ko.zst > "$R/ko/$(basename $m).ko"; done
cp $L/work/b-pre/v4l2loopback.ko "$R/ko/upstream-10231486.ko"; cp $L/work/b-post/v4l2loopback.ko "$R/ko/patched.ko"
(cd "$R" && find . | cpio -o -H newc 2>/dev/null | gzip -1) > $L/work/initrd.gz

#!/bin/bash
set -euo pipefail
W=/srv/e2e/EXP-U69
QK=/srv/qubes-lab/repos/qubes-linux-kernel
KD=$W/kdevel/6.18.66-2.qubes.fc41.x86_64
B=$W/bm
rm -rf $B && mkdir -p $B
git -C $QK show 733174787f5f9df892d8bffb3000fb5ddbcb2d50:xsa546-linux.patch > $B/xsa546-linux.patch
sha256sum $B/xsa546-linux.patch
for v in base widen fixwiden; do
	mkdir -p $B/$v
	cp $W/src/linux-6.18.66-netback/xen-netback/* $B/$v/
	(cd $B/$v && sed -e 's#^--- a/drivers/net/xen-netback/#--- a/#' -e 's#^+++ b/drivers/net/xen-netback/#+++ b/#' ../xsa546-linux.patch | patch -p1 -s)
done
(cd $B/widen && patch -p1 -s < $W/lab2/harness/test-widen.patch.p1)
(cd $B/fixwiden && patch -p1 -s < $W/lab2/harness/test-fix-widen.patch.p1)
diff -u $B/widen/interface.c $B/fixwiden/interface.c | head -30 || true
sudo -n podman run --rm -v $W:$W:Z localhost/exp-u69-kbuild bash -c "
set -e
for v in base widen fixwiden; do make -s -C $KD M=$B/\$v modules 2>&1 | grep -vE 'Skipping BTF|^\s*$' || true; done
"
for v in base widen fixwiden; do ls -la $B/$v/xen-netback.ko; modinfo -F vermagic $B/$v/xen-netback.ko; done
sha256sum $B/*/xen-netback.ko
modinfo -p $B/widen/xen-netback.ko | grep test_
echo BM_BUILD_DONE

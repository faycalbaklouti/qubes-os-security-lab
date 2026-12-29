#!/bin/bash
# Build upstream stable-4.19 with the RFC patch applied (zero fuzz), -Werror as
# the Xen tools build sets it, and keep the libs build log.
. <workdir>/env.sh
cd $W/work/xen
git worktree remove --force $W/work/x419-upstream-build 2>/dev/null
git worktree add -q --detach $W/work/x419-upstream-build origin/stable-4.19
cd $W/work/x419-upstream-build
git rev-parse HEAD > $W/logs/stable419-base.txt
patch -p1 --fuzz=0 --no-backup-if-mismatch -i $W/upstream-xen/0001-RFC-libxl-pci-restrict-IGD-and-revoke-VGA-iomem.patch > $W/logs/stable419-patch-apply.log 2>&1; echo "apply exit=$?" >> $W/logs/stable419-patch-apply.log
(./configure --disable-stubdom --disable-docs --disable-ocamltools --disable-golang --disable-pvshim --disable-qemu-traditional --disable-rombios --disable-seabios --disable-ipxe --disable-systemd > $W/logs/stable419-configure.log 2>&1; echo "configure exit=$?" >> $W/logs/stable419-configure.log)
(make -C tools/include > $W/logs/stable419-make-include.log 2>&1; echo "include exit=$?")
(make -j12 -C tools/libs > $W/logs/stable419-make-libs.log 2>&1; echo "libs exit=$?")
echo STABLE419_BUILD_DONE

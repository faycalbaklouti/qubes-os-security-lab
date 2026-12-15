#!/bin/bash
# Build Gentoo binary packages for qubes-gentoo PR #41 (head 6a364048) inside an overlay of the
# official gentoo-minimal 4.2.0-202311241320 template root (read-only lower layer).
set -eu
W=/srv/qubes-lab/runs/completion-20261212/QI-fix/work
M=$W/mnt; O=$W/ovl; R=$O/root
mkdir -p $O/upper $O/work $R
mountpoint -q $R || mount -t overlay overlay -o lowerdir=$M,upperdir=$O/upper,workdir=$O/work $R
for d in proc sys dev dev/pts; do mountpoint -q $R/$d || mount --bind /$d $R/$d; done
cp -L /etc/resolv.conf $R/etc/resolv.conf
D=$R/var/db/repos/qubes
cp $W/gentoo-pr/app-emulation/qubes-core-agent-linux/.qubes-core-agent-linux.ebuild.0 $D/app-emulation/qubes-core-agent-linux/qubes-core-agent-linux-4.2.26.ebuild
cp $W/gentoo-pr/eclass/qubes.eclass $D/eclass/qubes.eclass
sha256sum $D/app-emulation/qubes-core-agent-linux/qubes-core-agent-linux-4.2.26.ebuild $D/eclass/qubes.eclass
chroot $R /bin/bash -lc '
set -e
cd /var/db/repos/qubes/app-emulation/qubes-core-agent-linux && ebuild qubes-core-agent-linux-4.2.26.ebuild manifest 2>&1 | tail -2
export FEATURES="buildpkg -sandbox -usersandbox -ipc-sandbox -network-sandbox -pid-sandbox" MAKEOPTS=-j8
emerge --pretend --oneshot --color=n =app-emulation/qubes-core-agent-linux-4.2.26 2>&1 | grep -E "^\[|Total"
emerge --oneshot --color=n --quiet-build=y =app-emulation/qubes-core-agent-linux-4.2.26 2>&1 | tail -25
ls -la /var/cache/binpkgs/*/ 2>/dev/null
'

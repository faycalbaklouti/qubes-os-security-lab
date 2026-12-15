#!/bin/bash
# Build one GX kernel variant: build.sh stock|patched
set -euo pipefail
V=$1
D=/srv/qubes-lab/runs/completion-20261212/GX-kernels
case $V in
  stock) S=$D/src ;;
  patched) S=$D/src-patched ;;
  *) exit 2 ;;
esac
B=$D/$V/build
mkdir -p $B
cp $D/config/gx.config $B/.config
export LOCALVERSION=-gx$V
cd $S
echo "== $(date -u) start $V at $(git rev-parse HEAD)"
nice -n 19 make -s O=$B olddefconfig
cmp <(grep -v '^#' $B/.config | sort) <(grep -v '^#' $D/config/gx.config | sort)
KVER=$(make -s O=$B kernelrelease)
echo "kernelrelease=$KVER"
nice -n 19 make O=$B -j12 bzImage modules
rm -rf $D/$V/staging
nice -n 19 make -s O=$B INSTALL_MOD_PATH=$D/$V/staging INSTALL_MOD_STRIP=1 DEPMOD=/sbin/depmod modules_install
rm -f $D/$V/staging/lib/modules/$KVER/build $D/$V/staging/lib/modules/$KVER/source
cp $B/arch/x86/boot/bzImage $D/$V/vmlinuz-$KVER
cp $B/System.map $D/$V/System.map-$KVER
cp $B/.config $D/$V/config-$KVER
echo "$KVER" > $D/$V/KVER
git rev-parse HEAD > $D/$V/SHA
echo "== $(date -u) done $V"

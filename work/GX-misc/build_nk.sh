#!/bin/bash
# Build a GX kernel variant WITHOUT KASAN (the shared KASAN kernels triple-fault / crash
# in early boot as Xen PV and PVH guests on perf2bm). Same sources and same config
# otherwise: GX-kernels/config/gx.config with CONFIG_KASAN disabled.
set -euo pipefail
V=$1
D=/srv/qubes-lab/runs/completion-20261212/GX-kernels
L=/srv/qubes-lab/runs/completion-20261212/GX-misc/knk
case $V in stock) S=$D/src ;; patched) S=$D/src-patched ;; *) exit 2 ;; esac
B=$L/$V/build
mkdir -p $B
cp $D/config/gx.config $B/.config
cd $S
$S/scripts/config --file $B/.config -d KASAN -d KASAN_GENERIC -d KASAN_INLINE -d KASAN_VMALLOC -d KASAN_STACK -d BPF_JIT_KASAN -d HAVE_EBPF_JIT_KASAN -d KASAN_KUNIT_TEST
export LOCALVERSION=-gxnk$V
echo "== $(date -u) start $V at $(git rev-parse HEAD)"
nice -n 19 make -s O=$B olddefconfig
grep -E "^CONFIG_(KASAN|DEBUG_VM|PAGE_OWNER|DEBUG_KMEMLEAK|KPROBES)=" $B/.config || true
diff <(grep -v '^#' $D/config/gx.config | sort) <(grep -v '^#' $B/.config | sort) > $L/$V/config-diff.txt || true
KVER=$(make -s O=$B kernelrelease)
echo "kernelrelease=$KVER"
nice -n 19 make O=$B -j14 bzImage modules > $L/$V/make.log 2>&1
rm -rf $L/$V/staging
nice -n 19 make -s O=$B INSTALL_MOD_PATH=$L/$V/staging INSTALL_MOD_STRIP=1 DEPMOD=/sbin/depmod modules_install
rm -f $L/$V/staging/lib/modules/$KVER/build $L/$V/staging/lib/modules/$KVER/source
cp $B/arch/x86/boot/bzImage $L/$V/vmlinuz-$KVER
cp $B/System.map $L/$V/System.map-$KVER
cp $B/.config $L/$V/config-$KVER
echo "$KVER" > $L/$V/KVER
git rev-parse HEAD > $L/$V/SHA
echo "== $(date -u) done $V"

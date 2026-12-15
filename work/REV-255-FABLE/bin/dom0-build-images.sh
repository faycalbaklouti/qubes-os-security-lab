#!/bin/bash
# Run in a Qubes OS 4.3.2 dom0. Builds hostonly and no-hostonly initramfs images
# with dom0's dracut for three module sets: the installed package (stock), and
# the 90qubes-udev files of the patched and of the reverted RPM, given to dracut
# through dracutbasedir. Nothing installed in dom0 is changed.
#   dom0-build-images.sh <workdir with the two RPMs>
set -eu
D=${1:?workdir}
KVER=$(uname -r)
cd "$D"
echo "## dom0 boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ) kver=$KVER"
rpm -q dracut lvm2 cryptsetup systemd qubes-core-dom0-linux xen-hypervisor "kernel-${KVER%.x86_64}"
sha256sum ./*.rpm
echo "== installed module (stock)"; sha256sum /usr/lib/dracut/modules.d/90qubes-udev/*
for set in patched reverted; do
    case $set in
        patched) rpm=qubes-core-dom0-linux-4.3.26-1.1.pr255.fc41.x86_64.rpm ;;
        reverted) rpm=qubes-core-dom0-linux-4.3.26-1.2.pr255rev.fc41.x86_64.rpm ;;
    esac
    rm -rf "dracut-$set" "rpm-$set"
    mkdir "rpm-$set"
    (cd "rpm-$set" && rpm2cpio "../$rpm" | cpio -idm --quiet './usr/lib/dracut/modules.d/90qubes-udev/*')
    cp -a /usr/lib/dracut "dracut-$set"
    rm -rf "dracut-$set/modules.d/90qubes-udev"
    cp -a "rpm-$set/usr/lib/dracut/modules.d/90qubes-udev" "dracut-$set/modules.d/"
    echo "== module files from $rpm"; (cd "dracut-$set/modules.d/90qubes-udev" && sha256sum ./* && ls -la)
    diff -r /usr/lib/dracut "dracut-$set" && echo "dracut-$set is identical to the installed /usr/lib/dracut" || echo "(the lines above are the only differences from the installed /usr/lib/dracut)"
done
build() { # <set> <mode: hostonly|noho>
    local set=$1 mode=$2 out="initramfs-$2-$1.img" args=()
    [ "$mode" = noho ] && args=(--no-hostonly)
    rm -f "$out"
    if [ "$set" = stock ]; then
        nice -n 19 dracut "${args[@]}" --kver "$KVER" "$D/$out" 2>&1 | tail -3
    else
        dracutbasedir="$D/dracut-$set" nice -n 19 dracut "${args[@]}" --kver "$KVER" "$D/$out" 2>&1 | tail -3
    fi
    echo "== $out: $(stat -c %s "$out") bytes, sha256 $(sha256sum "$out" | cut -d' ' -f1)"
    lsinitrd "$out" | grep -E 'etc/lvm|qubes-lvm-devices|etc/crypttab|etc/hostname' || echo "(no etc/lvm, hook, crypttab or hostname in the image)"
}
for mode in hostonly noho; do
    for set in stock patched reverted; do
        build "$set" "$mode"
    done
done
echo "== installed package untouched"; rpm -V qubes-core-dom0-linux dracut && echo "rpm -V qubes-core-dom0-linux dracut: clean"
sha256sum /usr/lib/dracut/modules.d/90qubes-udev/*
ls -la "$D"/*.img
echo BUILD_IMAGES_DONE

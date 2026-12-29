#!/bin/bash
# Run grub-xen.cfg in grub2-emu on a model of the disks GRUB sees, to check
# which disk it boots from.
#
# GRUB with the xendisk patch sees only the qube's own xvda, so each xvda
# layout that pvgrub2 supports must still boot from it. Without the patch
# GRUB also sees xvdi, a disk assigned from another qube. The "model" lines
# show what grub-xen.cfg does with it; they do not change the result.
#
# Needs grub2-emu (>= 2.12), e2fsprogs, util-linux and tar.
# Usage: tests/xvda-only/emu-search.sh
set -eu

top=$(cd "$(dirname "$0")/../.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
fail=0

# mkdisk NAME LAYOUT FILE...: disk image NAME.img, with the FILEs (given as
# PATH=CONTENT) in the root of a single filesystem.
# LAYOUT is raw, gpt, msdos, or boot2 (msdos, /boot on the second partition
# and a boot -> . symlink, like pvgrub needs).
mkdisk() {
    name=$1 layout=$2
    shift 2
    tree=$work/$name.tree
    mkdir -p "$tree"
    for f in "$@"; do
        mkdir -p "$tree/$(dirname "${f%%=*}")"
        printf '%s\n' "${f#*=}" >"$tree/${f%%=*}"
    done
    img=$work/$name.img
    truncate -s 48M "$img"
    case $layout in
    raw)
        mke2fs -q -t ext4 -d "$tree" "$img"
        ;;
    gpt | msdos)
        echo "label: ${layout/msdos/dos}
start=2048, type=linux" | sfdisk -q "$img"
        mke2fs -q -t ext4 -d "$tree" -E offset=1048576 "$img" 40000
        ;;
    boot2)
        # Move everything under /boot of a separate partition.
        mkdir -p "$work/$name.boot"
        mv "$tree/boot" "$work/$name.boot/boot-content"
        ln -s . "$work/$name.boot/boot"
        cp -a "$work/$name.boot/boot-content/." "$work/$name.boot/"
        rm -r "$work/$name.boot/boot-content"
        echo "label: dos
start=2048, size=8192, type=linux
start=10240, size=40000, type=linux" | sfdisk -q "$img"
        mke2fs -q -t ext4 -d "$work/$name.boot" -E offset=$((10240 * 512)) \
            "$img" 20000
        ;;
    esac
}

# run NAME DISK...: run grub-xen.cfg with DISK images as hd0, hd1, ...
run() {
    name=$1
    shift
    dir=$work/$name.d
    mkdir -p "$dir"
    # grub-bootstrap.cfg runs "normal", which would wait for input.
    printf 'source (memdisk)/grub-xen.cfg\nexit 0\n' >"$dir/grub.cfg"
    tar -C "$top" -cf "$dir/memdisk.tar" grub-xen.cfg
    : >"$dir/device.map"
    i=0
    for d in "$@"; do
        echo "(hd$i) $work/$d.img" >>"$dir/device.map"
        i=$((i + 1))
    done
    timeout 60 grub2-emu -d "$dir" -m "$dir/device.map" \
        --memdisk "$dir/memdisk.tar" </dev/null 2>&1 || true
}

# expect NAME WANT DISK...: GRUB output must contain WANT.
expect() {
    name=$1 want=$2
    shift 2
    out=$(run "${name//\//_}" "$@")
    if grep -qF -- "$want" <<<"$out"; then
        echo "ok   $name: $want"
    else
        echo "FAIL $name: wanted '$want' in:"
        sed 's/^/    /' <<<"$out"
        fail=1
    fi
}

# model NAME DISK...: print which of the disks GRUB boots from, taken from
# its first "Chainloading (hdN" or "Reading (hdN" line.
model() {
    name=$1
    shift
    out=$(run "${name//\//_}" "$@")
    n=$(sed -nE 's/.*(Chainloading|Reading) \(hd([0-9]+).*/\2/p' <<<"$out" |
        head -n1)
    # Disk arguments are numbered from hd0.
    set -- "$@" -
    shift "${n:-$#}"
    echo "model $name: boots ${1:--}"
}

# Legitimate xvda layouts.
dsk=/boot/grub/grub.cfg
fed=/boot/grub2/grub.cfg
pvb=/boot/xen/pvboot-x86_64.elf
mkdisk a_raw_debian raw "$dsk=echo BOOT a_raw_debian; exit 0"
mkdisk a_gpt_fedora gpt "$fed=echo BOOT a_gpt_fedora; exit 0"
mkdisk a_msdos_arch msdos "$dsk=echo BOOT a_msdos_arch; exit 0"
mkdisk a_boot2_debian boot2 "$dsk=echo BOOT a_boot2_debian; exit 0"
mkdisk a_gpt_pvboot gpt "$pvb=x"

for a in a_raw_debian a_gpt_fedora a_msdos_arch a_boot2_debian; do
    expect "$a/only" "BOOT $a" "$a"
done
expect a_gpt_pvboot/only "Chainloading (hd0,gpt1/boot/xen/pvboot" a_gpt_pvboot

# Disks an attacker can assign as xvdi.
mkdisk x_pvboot msdos "$pvb=evil"
mkdisk x_debian gpt "$dsk=echo BOOT x_debian; exit 0"
mkdisk x_fedora raw "$fed=echo BOOT x_fedora; exit 0"

for a in a_raw_debian a_gpt_fedora a_msdos_arch a_boot2_debian a_gpt_pvboot; do
    for x in x_pvboot x_debian x_fedora; do
        model "$a+$x" "$a" "$x"
        model "$x+$a" "$x" "$a"
    done
done

exit $fail

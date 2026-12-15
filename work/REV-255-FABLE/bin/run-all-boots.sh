#!/bin/bash
# Every boot of the direct-boot test, one after another.
#   run-all-boots.sh <workdir> [name prefix to run only some boots]
set -u
W=${1:?workdir}
ONLY=${2:-}
cd "$W" || exit 1
LAB=40b2c296-9944-486c-b67c-261fef8c126e
LUKS1=<redacted> disks/main-luks1.uuid)
TWO_A=$(cat disks/two-a.uuid)
TWO_B=$(cat disks/two-b.uuid)
MIXED=$(cat disks/mixed-luks.uuid)
BTRFS=$(cat disks/main-btrfs.uuid)
BTRFS_FS=$(cat disks/main-btrfs.fsuuid)
S=logs/boots-summary.txt
echo "## boots start $(date -u +%FT%TZ) kvm_host_boot_id=$(cat /proc/sys/kernel/random/boot_id)" | tee -a "$S"

boot() { # <name> <image> <expected root> <timeout s> <dom0 LUKS options> <disk>...
    local name=$1 image=$2 expected=$3 limit=$4 options=$5 file got verdict
    shift 5
    case $name in "$ONLY"*) ;; *) return ;; esac
    case $image in uki-*) file=$W/uki/$image.efi ;; *) file=$W/images/initramfs-$image.img ;; esac
    python3 bin/run-boot.py "$W" "$name" "$file" "$limit" "$options" "$@" > "logs/boot-$name.txt" 2>&1
    got=$(grep '^RESULT ' "logs/boot-$name.txt" | sed -E "s/^RESULT $name //; s/ \(after [0-9]+ s\)$//")
    case $got in "$expected"*) verdict=as-expected ;; *) verdict=UNEXPECTED ;; esac
    printf '%s | %s | %s | %s | expected: %s | got: %s | %s\n' "$name" "$image" "${options:-no LUKS option}" "$*" "$expected" "$got" "$verdict" | tee -a "$S"
}

MAIN=disks/main-luks2.qcow2
SECOND=disks/second-plain.qcow2
DEF="rd.luks.uuid=luks-$LAB"

boot N1-noho-stock      noho-stock        "the second disk"    240 "$DEF" $MAIN $SECOND
boot N2-noho-patched    noho-patched      "the encrypted disk (LUKS2)" 240 "$DEF" $MAIN $SECOND
boot N3-noho-reverted   noho-reverted     "the second disk"    240 "$DEF" $MAIN $SECOND
boot H1-hostonly-stock  hostonly-stock    "the second disk"    240 "$DEF" $MAIN $SECOND
boot H2-hostonly-patched hostonly-patched "the encrypted disk (LUKS2)" 240 "$DEF" $MAIN $SECOND
boot H3-hostonly-reverted hostonly-reverted "the second disk"  240 "$DEF" $MAIN $SECOND

boot U1-uki-stock       uki-stock         "the second disk"    300 "$DEF" $MAIN $SECOND
boot U2-uki-patched     uki-patched       "the encrypted disk (LUKS2)" 300 "$DEF" $MAIN $SECOND
boot U3-uki-reverted    uki-reverted      "the second disk"    300 "$DEF" $MAIN $SECOND

boot R1-noho-patched-one-disk     noho-patched     "the encrypted disk (LUKS2)" 240 "$DEF" $MAIN
boot R2-hostonly-patched-one-disk hostonly-patched "the encrypted disk (LUKS2)" 240 "$DEF" $MAIN
boot R3-noho-patched-luks1        noho-patched     "the encrypted disk (LUKS1)" 240 "rd.luks.uuid=luks-$LUKS1" disks/main-luks1.qcow2 $SECOND
boot R3b-noho-stock-luks1         noho-stock       "the second disk"            240 "rd.luks.uuid=luks-$LUKS1" disks/main-luks1.qcow2 $SECOND
boot R4-noho-patched-name-alone   noho-patched     "the encrypted disk (LUKS2)" 240 "rd.luks.name=$LAB=cryptroot" $MAIN $SECOND
boot R5-noho-patched-uuid-and-name noho-patched    "the encrypted disk (LUKS2)" 240 "$DEF rd.luks.name=$LAB=cryptroot" $MAIN $SECOND
boot R6-noho-patched-luks-uuid-no-rd noho-patched  "the encrypted disk (LUKS2)" 240 "luks.uuid=$LAB" $MAIN $SECOND
boot R7-noho-patched-two-luks     noho-patched     "the root VG on two encrypted disks" 240 "rd.luks.uuid=luks-$TWO_A rd.luks.uuid=luks-$TWO_B" disks/two-a.qcow2 disks/two-b.qcow2 $SECOND
boot R8-noho-patched-unencrypted  noho-patched     "the unencrypted main disk"  240 "" disks/main-plain.qcow2
boot R8b-noho-stock-unencrypted   noho-stock       "the unencrypted main disk"  240 "" disks/main-plain.qcow2
boot R9-noho-patched-journal-on-console noho-patched "the encrypted disk (LUKS2)" 300 "$DEF systemd.journald.forward_to_console=1" $MAIN
BTRFS_ROOT="root=UUID=$BTRFS_FS ro rootflags=subvol=root rd.luks.uuid=luks-$BTRFS"
boot R10-noho-patched-btrfs       noho-patched     "the encrypted Btrfs disk"   240 "$BTRFS_ROOT" disks/main-btrfs.qcow2 $SECOND
boot R10b-noho-stock-btrfs        noho-stock       "the encrypted Btrfs disk"   240 "$BTRFS_ROOT" disks/main-btrfs.qcow2 $SECOND

boot L1-noho-patched-mixed-vg     noho-patched     "NO ROOT"                    200 "rd.luks.uuid=luks-$MIXED" disks/mixed-luks.qcow2 disks/mixed-plain.qcow2
boot L1b-noho-stock-mixed-vg      noho-stock       "a root LV on an unencrypted PV of a mixed VG" 240 "rd.luks.uuid=luks-$MIXED" disks/mixed-luks.qcow2 disks/mixed-plain.qcow2
boot E1-noho-stock-partial-uuid   noho-stock       "NO ROOT"                    200 "rd.luks.uuid=luks-${LAB%%-*}" $MAIN
boot E2-noho-stock-uppercase-uuid noho-stock       "NO ROOT"                    200 "rd.luks.uuid=luks-$(echo "$LAB" | tr a-f A-F)" $MAIN

echo "## boots end $(date -u +%FT%TZ)" | tee -a "$S"
echo ALL_BOOTS_DONE

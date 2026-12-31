#!/bin/bash
# Runs qubes-rpc/resize-rootfs against fake disks and prints PASS or FAIL for
# every check.
#
#   test-resize-rootfs.sh PATH-TO-resize-rootfs
#
# The disks are image files that the real sfdisk edits. A copy of the script
# is rewritten so that /dev/xvda, /sys/, /proc/devices and /run/qubes point
# into a scratch directory, and blockdev, stat, partprobe, readlink, blkid,
# dmsetup, the resize tools and sleep are replaced by fakes that log their
# calls. partprobe copies the partition table of the image into the fake
# sysfs, as the kernel does. The script gets 15 seconds, so a hang shows up as
# a failed check.

SCRIPT=$(readlink -f "${1:?usage: $0 PATH-TO-resize-rootfs}")
RUN=$(mktemp -d)
trap 'rm -rf -- "$RUN"' EXIT
failures=0

check() {   # EXIT-STATUS MESSAGE
    if [ "$1" = 0 ]; then
        echo "PASS: $2"
    else
        echo "FAIL: $2"
        failures=$((failures + 1))
    fi
}

# new_disk NAME LABEL-TYPE PARTITIONS-SFDISK-INPUT DISK-MIB DMROOT-STAT
new_disk() {
    SB=$RUN/$1
    mkdir -p "$SB/bin" "$SB/dev" "$SB/state" "$SB/run/qubes" "$SB/sys/class/block" "$SB/sys/block/xvda"
    truncate -s "${4}M" "$SB/dev/xvda"
    printf '%s\n' "$3" | sfdisk -q "$SB/dev/xvda" > /dev/null || return 1
    : > "$SB/log"
    echo "$5" > "$SB/state/dmroot"
    echo 0 > "$SB/state/ro"
    echo "253 device-mapper" > "$SB/proc_devices"
    fake_tools
    "$SB/bin/sync-sysfs"
    sed -e "s|/proc/devices|$SB/proc_devices|g" -e "s|/sys/|$SB/sys/|g" \
        -e "s|/run/qubes|$SB/run/qubes|g" -e "s|/dev/xvda|$SB/dev/xvda|g" \
        "$SCRIPT" > "$SB/resize-rootfs"
}

fake_tools() {
    cat > "$SB/bin/stat" <<EOF
#!/bin/sh
cat "$SB/state/dmroot"
EOF
    cat > "$SB/bin/readlink" <<EOF
#!/bin/sh
case "\$(cat "$SB/state/dmroot")" in
    fd:*) echo /dev/dm-0 ;;
    *) echo "$SB/dev/xvda3" ;;
esac
EOF
    cat > "$SB/bin/blockdev" <<EOF
#!/bin/sh
echo "blockdev \$*" >> "$SB/log"
case "\$1:\$2" in
    --getro:$SB/dev/xvda) cat "$SB/state/ro" ;;
    --getsz:$SB/dev/xvda) echo \$(( \$(wc -c < "$SB/dev/xvda") / 512 )) ;;
    --getsz:$SB/dev/xvda[0-9]*) cat "$SB/sys/class/block/\${2##*/}/size" ;;
    *) echo "blockdev: cannot open \$2" >&2; exit 1 ;;
esac
EOF
    cat > "$SB/bin/sync-sysfs" <<EOF
#!/bin/sh
LC_ALL=C sfdisk -d "$SB/dev/xvda" | sed -n 's/^\\([^ ]*\\) *: start= *\\([0-9]*\\), size= *\\([0-9]*\\).*/\\1 \\2 \\3/p' |
  while read -r pdev start size; do
    mkdir -p "$SB/sys/class/block/\${pdev##*/}"
    echo "\$start" > "$SB/sys/class/block/\${pdev##*/}/start"
    echo "\$size" > "$SB/sys/class/block/\${pdev##*/}/size"
  done
EOF
    cat > "$SB/bin/partprobe" <<EOF
#!/bin/sh
echo "partprobe \$*" >> "$SB/log"
[ -e "$SB/state/stale" ] || "$SB/bin/sync-sysfs"
EOF
    cat > "$SB/bin/blkid" <<EOF
#!/bin/sh
echo ext4
EOF
    for tool in resize2fs dmsetup btrfs xfs_growfs; do
        cat > "$SB/bin/$tool" <<EOF
#!/bin/sh
echo "$tool \$*" >> "$SB/log"
EOF
    done
    printf '#!/bin/sh\n' > "$SB/bin/sleep"
    chmod +x "$SB"/bin/*
}

# run_script: runs the copy and sets RC
run_script() {
    (cd "$SB" && PATH="$SB/bin:$PATH" timeout 15 /bin/sh "$SB/resize-rootfs" > "$SB/output" 2>&1)
    RC=$?
}

table_of_image() {
    LC_ALL=C sfdisk -d "$SB/dev/xvda" | grep -v '^label-id\|^device'
}

calls() {   # TOOL
    grep -c "^$1 " "$SB/log" 2> /dev/null || true
}

GPT='label: gpt
start=2048, size=16384, type=0FC63DAF-8483-4772-9E3D-22E5C0E4A7CE
start=18432, size=16384, type=0FC63DAF-8483-4772-9E3D-22E5C0E4A7CE
start=34816, size=30720, type=0FC63DAF-8483-4772-9E3D-22E5C0E4A7CE'
GPT_FULL=${GPT%size=30720*}'size=96223, type=0FC63DAF-8483-4772-9E3D-22E5C0E4A7CE'
# The last partition is bootable, which adds a column to sfdisk -l
DOS='label: dos
start=2048, size=8192, type=83
start=10240, size=8192, type=83
start=18432, size=30720, type=83, bootable'
DOS_FULL=${DOS%size=30720*}'size=112640, type=83, bootable'

echo "== AppVM: dmroot is a snapshot over a read-only xvda"
new_disk appvm gpt "$GPT" 64 fd:0 || exit 1
echo 1 > "$SB/state/ro"
echo 1 > "$SB/sys/block/xvda/ro"
echo 41943040 > "$SB/sys/block/xvda/size"
run_script
[ "$RC" = 0 ]; check "$?" "the script exits 0 (rc=$RC)"
[ "$(calls dmsetup)" = 0 ]; check "$?" "dmsetup does not reload the dmroot table"
[ "$(calls resize2fs)" = 0 ]; check "$?" "no filesystem is resized"

echo "== TemplateVM, no growth, GPT"
new_disk gpt-noop gpt "$GPT_FULL" 64 ca:3 || exit 1
before=$(table_of_image)
run_script
[ "$RC" = 0 ]; check "$?" "the script exits 0 (rc=$RC)"
[ "$(calls partprobe)" = 0 ] && [ "$(table_of_image)" = "$before" ]
check "$?" "the partition table is left alone"
[ "$(calls resize2fs)" = 1 ]; check "$?" "the filesystem tool runs once"

echo "== TemplateVM, no growth, DOS table with a bootable last partition"
new_disk dos-noop dos "$DOS_FULL" 64 ca:3 || exit 1
before=$(table_of_image)
run_script
[ "$RC" = 0 ]; check "$?" "the script exits 0 (rc=$RC)"
[ "$(calls partprobe)" = 0 ] && [ "$(table_of_image)" = "$before" ]
check "$?" "the partition table is left alone"
[ "$(calls resize2fs)" = 1 ]; check "$?" "the filesystem tool runs once"

echo "== TemplateVM, disk grown, GPT"
new_disk gpt-grow gpt "$GPT" 128 ca:3 || exit 1
run_script
[ "$RC" = 0 ]; check "$?" "the script exits 0 (rc=$RC)"
[ "$(calls partprobe)" = 1 ]; check "$?" "the partition table is reread once"
[ "$(cat "$SB/sys/class/block/xvda3/size")" -gt 30720 ]
check "$?" "the root partition grew"
grep -q "^resize2fs $SB/dev/xvda3$" "$SB/log"
check "$?" "the filesystem tool runs on the root partition"

echo "== TemplateVM, disk grown, DOS table with a bootable last partition"
new_disk dos-grow dos "$DOS" 128 ca:3 || exit 1
run_script
[ "$RC" = 0 ]; check "$?" "the script exits 0 (rc=$RC)"
[ "$(calls partprobe)" = 1 ]; check "$?" "the partition table is reread once"
[ "$(cat "$SB/sys/class/block/xvda3/size")" -gt 30720 ]
check "$?" "the root partition grew"

echo "== TemplateVM, the kernel never rereads the partition table"
new_disk stale gpt "$GPT" 128 ca:3 || exit 1
touch "$SB/state/stale"
run_script
[ "$RC" = 1 ]; check "$?" "the script gives up with exit 1 instead of waiting forever (rc=$RC)"
[ "$(calls resize2fs)" = 0 ]; check "$?" "no filesystem is resized"

if [ "$failures" = 0 ]; then
    echo "all checks passed"
fi
exit "$((failures > 0))"
